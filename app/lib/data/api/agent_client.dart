// /v1/agent 클라이언트. docs/architecture.md '앱과 서버 사이 약속 (API)'의 POST /v1/agent와 '환경 변수'의
// agent_open(docs/decisions.md 2026-12-03 'AI 비서를 도구를 쓰는 에이전트로 바꾼다', '/v1/agent는 대화를 서명한
// state로 앱에 맡긴다').
//
// 요청 한 번이 AI 비서의 한 걸음이다. 루프(조회 도구를 실행해 다음 걸음을 부르기, 제안을 모아 카드로 보이기)는
// 06 AI 비서가 돈다. Remote Config `agent_open`과 `ai_open`이 모두 켜져 있을 때만 보내고, 아니면
// `ApiError(null, 'agent_closed')`다(06은 지금처럼 /v1/parse를 씀). 서버가 404(`AI_AGENT_ENABLED`가 꺼짐)를 주면
// 그 실행 동안 닫힌 것으로 기억한다. 응답이 약속의 꼴이 아니면 `ApiError(200, 'invalid_response')`다.

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/data/api/parse_client.dart';
import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/data/remote_config.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/parse_result.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';

/// 앱이 아는 도구 묶음 판. 서버의 `functions/src/ai/agent/tools.ts` `TOOLSET_VERSION`과 같게 둔다. 서버는 이 판보다
/// 새 도구를 보내지 않는다.
const int agentToolsetVersion = 1;

/// 앞 응답의 도구 호출 하나에 대한 폰의 결과.
final class AgentToolResult {
  const AgentToolResult(this.id, this.output);

  /// 제안·표시 카드에서 학생이 한 일.
  static const saved = {'status': 'saved'};
  static const edited = {'status': 'edited'};
  static const cancelled = {'status': 'cancelled'};
  static const ignored = {'status': 'ignored'};

  /// 조회와 같은 응답에서 부른 제안·표시 호출. 앱이 들고 있다가 그 차례 끝에 함께 보인다.
  static const pending = {'status': 'pending'};

  final String id;

  /// JSON으로 바꿀 수 있는 값.
  final Object? output;

  Map<String, Object?> toJson() => {'id': id, 'output': output};
}

/// /v1/agent 요청 본문. 학생이 새로 말한 걸음은 [text]와 [context]가 있고, 조회를 이어 가는 걸음은 [results]만 있다.
final class AgentRequest {
  const AgentRequest._({
    this.state,
    required this.results,
    this.text,
    this.context,
  });

  /// 학생이 새로 말한 걸음. [results]는 앞 응답의 제안·표시 호출에 대한 결과다(빠진 것은 서버가 ignored로 채움).
  /// [context]는 /v1/parse 요청과 같은 규칙(과목 이름 20개·40자, 한국 시각의 달력 날짜)으로 만든다.
  factory AgentRequest.say(
    String text, {
    String? state,
    required DateTime now,
    required Iterable<String> courseNames,
    List<AgentToolResult> results = const [],
  }) {
    final parse = ParseRequest.at(text, now: now, courseNames: courseNames);
    return AgentRequest._(
      state: state,
      results: results,
      text: text,
      context: {
        'today': parse.today,
        'weekday': parse.weekday,
        'now': parse.now,
        'courses': [
          for (final name in parse.courses) {'name': name},
        ],
      },
    );
  }

  /// 조회를 이어 가는 걸음. 앞 응답의 모든 호출에 결과가 있어야 한다.
  factory AgentRequest.continueWith(
    String state,
    List<AgentToolResult> results,
  ) => AgentRequest._(state: state, results: results);

  /// 서버가 받는 결과 수.
  static const int maxResults = 20;

  final String? state;
  final List<AgentToolResult> results;
  final String? text;
  final Map<String, Object?>? context;

  /// 보낼 수 있는지(문장 길이, 결과 수, 조회를 이어 가는 걸음은 state와 결과가 있음).
  bool get isValid {
    if (results.length > maxResults) return false;
    final said = text;
    if (said == null) return state != null && results.isNotEmpty;
    return said.trim().isNotEmpty &&
        said.runes.length <= ParseRequest.maxTextLength;
  }

  Map<String, Object?> toJson() => {
    'state': ?state,
    'toolset': agentToolsetVersion,
    'results': [for (final result in results) result.toJson()],
    'text': ?text,
    'context': ?context,
  };
}

/// 모델이 부른 도구 하나.
final class AgentToolCall {
  const AgentToolCall({
    required this.id,
    required this.name,
    required this.input,
    this.parse,
  });

  /// 응답의 `toolCalls[]` 하나. 꼴이 틀리면 [FormatException]이다.
  factory AgentToolCall.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('tool call');
    }
    final id = json['id'];
    final name = json['name'];
    final input = json['input'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      throw const FormatException('tool call id or name');
    }
    if (input is! Map<String, Object?>) {
      throw const FormatException('tool call input');
    }
    final parse = json['parse'];
    return AgentToolCall(
      id: id,
      name: name,
      input: input,
      parse: parse == null ? null : ParseResult.fromJson(parse),
    );
  }

  final String id;
  final String name;

  /// 서버가 빈 칸을 채우고 검증한 입력.
  final Map<String, Object?> input;

  /// `propose`면 `input.result`를 /v1/parse 응답 꼴로 바꾼 것. 06의 지금 카드 파이프라인이 그대로 쓴다.
  final ParseResult? parse;
}

/// /v1/agent 응답.
final class AgentResponse {
  const AgentResponse({
    required this.state,
    required this.text,
    required this.toolCalls,
    required this.isFinal,
  });

  /// 꼴이 틀리면 [FormatException]이다. 모르는 키는 무시한다.
  factory AgentResponse.fromJson(Object? json) {
    if (json is! Map<String, Object?>) throw const FormatException('response');
    final state = json['state'];
    final text = json['text'];
    final calls = json['toolCalls'];
    final isFinal = json['final'];
    if (state is! String || state.isEmpty) {
      throw const FormatException('state');
    }
    if (text is! String) throw const FormatException('text');
    if (calls is! List<Object?>) throw const FormatException('toolCalls');
    if (isFinal is! bool) throw const FormatException('final');
    return AgentResponse(
      state: state,
      text: text,
      toolCalls: [for (final call in calls) AgentToolCall.fromJson(call)],
      isFinal: isFinal,
    );
  }

  /// 다음 요청에 그대로 보낼 서명한 대화. 열어 보지 않는다.
  final String state;

  /// AI 비서가 학생에게 한 말. 도구를 부른 응답이면 빈 문자열이다.
  final String text;

  final List<AgentToolCall> toolCalls;

  /// 조회 도구 호출이 없으면 true(이 차례의 글과 카드를 보이고 학생의 다음 말을 기다림).
  final bool isFinal;
}

/// `agent_open`을 지금 읽는다. Remote Config를 읽지 못하면 닫힌 것으로 본다.
bool readAgentOpen() {
  try {
    return FirebaseRemoteConfig.instance.getBool(RemoteConfigKeys.agentOpen);
  } on Exception catch (error) {
    appLog(
      'agent_open_read_failed',
      area: 'api',
      data: {'error': errorKind(error)},
    );
    return false;
  }
}

/// AI 비서의 한 걸음을 /v1/agent로 보낸다.
class AgentClient {
  AgentClient(this._api, {required this._agentOpen, required this._aiOpen});

  static const String path = '/v1/agent';

  final ServerApi _api;
  final bool Function() _agentOpen;
  final bool Function() _aiOpen;

  /// 서버가 404를 준 뒤로는(서버 스위치가 꺼짐) 이 실행 동안 보내지 않는다.
  bool _serverClosed = false;

  /// 에이전트 경로가 열려 있는지. 닫혀 있으면 06은 /v1/parse를 쓴다.
  bool get isOpen => !_serverClosed && _agentOpen() && _aiOpen();

  /// [timeout]은 이 걸음을 기다릴 상한이다(말 한 번의 남은 시간. 없으면 서버 요청의 기본 상한).
  Future<Result<AgentResponse>> step(
    AgentRequest request, {
    Duration? timeout,
  }) async {
    if (!isOpen) return const Err(ApiError(null, 'agent_closed'));
    if (!request.isValid) return const Err(ApiError(null, 'invalid_request'));
    // 데모 모드의 06 AI 비서도 실제 모드처럼 AI에 묻는다(/v1/parse와 같음).
    switch (await _api.postJson(
      path,
      request.toJson(),
      inDemo: true,
      timeout: timeout,
    )) {
      case Err(:final error):
        if (error is ApiError && error.status == 404) {
          _serverClosed = true;
          return const Err(ApiError(null, 'agent_closed'));
        }
        return Err(error);
      case Ok(:final value):
        try {
          return Ok(AgentResponse.fromJson(value));
        } on FormatException {
          return const Err(ApiError(200, 'invalid_response'));
        }
    }
  }
}

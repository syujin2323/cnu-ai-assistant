// /v1/agent 클라이언트 테스트. docs/architecture.md 'POST /v1/agent', '환경 변수'의 agent_open.
//
// 네트워크 없이 dio 어댑터를 가짜로 바꾼다. 문장·과목 이름·state는 합성 값이다.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cnu_ai_assistant/data/api/agent_client.dart';
import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/parse_result.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 10, 12, 9, 5); // 월요일

Object? _sample(String name) => jsonDecode(
  File('../schema/samples/parse_result.$name.json').readAsStringSync(),
);

Map<String, Object?> _response({
  String text = '',
  List<Object?> calls = const [],
  bool isFinal = true,
}) => {
  'state': 'synthetic-state.signature',
  'text': text,
  'toolCalls': calls,
  'final': isFinal,
};

void main() {
  group('AgentRequest', () {
    test('새 말은 /v1/parse와 같은 규칙으로 context를 만들고 판을 붙인다', () {
      final request = AgentRequest.say(
        '선대 과제 다 했어',
        state: 'prev',
        now: _now,
        courseNames: [' 선형대수 ', '선형대수', ''],
        results: const [AgentToolResult('toolu_1', AgentToolResult.saved)],
      );
      expect(request.toJson(), {
        'state': 'prev',
        'toolset': agentToolsetVersion,
        'results': [
          {
            'id': 'toolu_1',
            'output': {'status': 'saved'},
          },
        ],
        'text': '선대 과제 다 했어',
        'context': {
          'today': '2026-10-12',
          'weekday': '월',
          'now': '09:05',
          'courses': [
            {'name': '선형대수'},
          ],
        },
      });
      expect(request.isValid, isTrue);
    });

    test('첫 말은 state가 없고, 이어 가는 걸음은 text·context가 없다', () {
      final first = AgentRequest.say('안녕', now: _now, courseNames: const []);
      expect(first.toJson().containsKey('state'), isFalse);
      final next = AgentRequest.continueWith('s', const [
        AgentToolResult('toolu_2', {'tasks': <Object?>[]}),
      ]);
      expect(next.toJson(), {
        'state': 's',
        'toolset': agentToolsetVersion,
        'results': [
          {
            'id': 'toolu_2',
            'output': {'tasks': <Object?>[]},
          },
        ],
      });
      expect(next.isValid, isTrue);
    });

    test('빈 말·300자를 넘는 말·결과 없는 이어 가기는 보내지 않는다', () {
      bool valid(String text) =>
          AgentRequest.say(text, now: _now, courseNames: const []).isValid;
      expect(valid(' '), isFalse);
      expect(valid('가' * 301), isFalse);
      expect(valid('가' * 300), isTrue);
      expect(AgentRequest.continueWith('s', const []).isValid, isFalse);
    });
  });

  group('AgentResponse.fromJson', () {
    test('propose의 parse를 /v1/parse 응답으로 읽는다', () {
      final response = AgentResponse.fromJson(
        _response(
          calls: [
            {
              'id': 'toolu_3',
              'name': 'propose',
              'input': {'result': <String, Object?>{}},
              'parse': _sample('create_event_once'),
            },
            {
              'id': 'toolu_4',
              'name': 'propose_task_done',
              'input': {'task_id': 7, 'actual_minutes': '120'},
            },
          ],
        ),
      );
      expect(response.state, 'synthetic-state.signature');
      expect(response.isFinal, isTrue);
      expect(response.toolCalls.first.parse?.intent, ParseIntent.createEvent);
      expect(response.toolCalls.last.parse, isNull);
      expect(response.toolCalls.last.input['task_id'], 7);
    });

    test('꼴이 틀리면 FormatException이다', () {
      for (final body in [
        null,
        {..._response(), 'state': ''},
        {..._response(), 'final': 'yes'},
        _response(
          calls: [
            {'id': 'x', 'name': 'propose'},
          ],
        ),
        _response(
          calls: [
            {
              'id': 'x',
              'name': 'propose',
              'input': <String, Object?>{},
              'parse': {'intent': 'create_note'},
            },
          ],
        ),
      ]) {
        expect(
          () => AgentResponse.fromJson(body),
          throwsFormatException,
          reason: '$body',
        );
      }
    });
  });

  group('AgentClient.step', () {
    ({AgentClient client, _FakeAdapter adapter}) clientWith(
      _FakeAdapter adapter, {
      bool agentOpen = true,
      bool aiOpen = true,
    }) {
      final api = ServerApi(
        baseUrl: 'https://api.example.invalid/api',
        demo: false,
        adapter: adapter,
      );
      addTearDown(api.close);
      return (
        client: AgentClient(
          api,
          agentOpen: () => agentOpen,
          aiOpen: () => aiOpen,
        ),
        adapter: adapter,
      );
    }

    final request = AgentRequest.say('고마워', now: _now, courseNames: const []);

    test('agent_open이나 ai_open이 꺼져 있으면 보내지 않는다', () async {
      for (final (agentOpen, aiOpen) in [(false, true), (true, false)]) {
        final (:client, :adapter) = clientWith(
          _FakeAdapter((_) => _json(200, _response())),
          agentOpen: agentOpen,
          aiOpen: aiOpen,
        );
        expect(client.isOpen, isFalse);
        expect(
          await client.step(request),
          const Err<AgentResponse>(ApiError(null, 'agent_closed')),
        );
        expect(adapter.requests, isEmpty);
      }
    });

    test('/v1/agent로 보내고 응답을 읽는다', () async {
      final (:client, :adapter) = clientWith(
        _FakeAdapter((_) => _json(200, _response(text: '네.'))),
      );
      final result = await client.step(request);
      expect((result as Ok<AgentResponse>).value.text, '네.');
      expect(adapter.requests.single.path, endsWith('/v1/agent'));
      expect(jsonDecode(adapter.bodies.single), request.toJson());
    });

    test('서버가 404를 주면 그 실행 동안 닫힌 것으로 기억한다', () async {
      final (:client, :adapter) = clientWith(
        _FakeAdapter(
          (_) => _json(404, {
            'error': {'code': 'not_found', 'message': 'Not found.'},
          }),
        ),
      );
      expect(
        await client.step(request),
        const Err<AgentResponse>(ApiError(null, 'agent_closed')),
      );
      expect(client.isOpen, isFalse);
      await client.step(request);
      expect(adapter.requests, hasLength(1));
    });

    test('409 state_expired와 응답 꼴 오류를 그대로 알린다', () async {
      final (client: expired, adapter: _) = clientWith(
        _FakeAdapter(
          (_) => _json(409, {
            'error': {'code': 'state_expired', 'message': 'expired'},
          }),
        ),
      );
      expect(
        await expired.step(request),
        const Err<AgentResponse>(ApiError(409, 'state_expired')),
      );
      final (client: broken, adapter: _) = clientWith(
        _FakeAdapter((_) => _json(200, {'state': 's'})),
      );
      expect(
        await broken.step(request),
        const Err<AgentResponse>(ApiError(200, 'invalid_response')),
      );
    });
  });
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._respond);

  final ResponseBody Function(RequestOptions options) _respond;
  final requests = <RequestOptions>[];
  final bodies = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (requestStream != null) {
      bodies.add(
        utf8.decode(await requestStream.expand((chunk) => chunk).toList()),
      );
    }
    return _respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

// 06 AI 비서의 에이전트 루프 테스트. docs/architecture.md 'POST /v1/agent', docs/screens.md 'AI 사용 동의'의
// 다시 묻기, docs/decisions.md 2026-12-03 'AI 비서를 도구를 쓰는 에이전트로 바꾼다'.
//
// 2026-11-19(목) 10:30이다. /v1/agent와 /v1/parse는 가짜 클라이언트가 답한다(받은 요청을 모아 둠).

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/data/api/agent_client.dart';
import 'package:cnu_ai_assistant/data/api/parse_client.dart';
import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/models/parse_result.dart';
import 'package:cnu_ai_assistant/features/assistant/assistant_args.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/finders.dart';
import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 11, 19, 10, 30);

class _FakeAgent extends AgentClient {
  _FakeAgent(this.replies)
    : super(
        ServerApi(baseUrl: 'https://example.invalid'),
        agentOpen: () => true,
        aiOpen: () => true,
      );

  /// 걸음마다 차례로 돌려줄 답.
  final List<Result<AgentResponse>> replies;
  final requests = <AgentRequest>[];
  final timeouts = <Duration?>[];

  @override
  bool get isOpen => true;

  @override
  Future<Result<AgentResponse>> step(
    AgentRequest request, {
    Duration? timeout,
  }) async {
    requests.add(request);
    timeouts.add(timeout);
    return replies.removeAt(0);
  }
}

class _FakeParse extends ParseClient {
  _FakeParse()
    : super(ServerApi(baseUrl: 'https://example.invalid'), aiOpen: () => true);

  final requests = <ParseRequest>[];

  @override
  bool get isOpen => true;

  @override
  Future<Result<ParseResult>> parse(ParseRequest request) async {
    requests.add(request);
    return const Ok(ParseResult(intent: ParseIntent.other));
  }
}

/// 내일(11/20 금) 오후 3시 '회의'.
final _meeting = ParseResult(
  intent: ParseIntent.createEvent,
  items: [
    ParseItem(
      title: '회의',
      kind: ParseItemKind.event,
      category: ParseCategory.personal,
      date: DateTime(2026, 11, 20),
      weekday: 5,
      dateExpression: '내일',
      timeExpression: '오후 3시',
      startMin: 15 * 60,
    ),
  ],
);

Result<AgentResponse> _reply({
  String text = '',
  List<AgentToolCall> calls = const [],
  bool isFinal = true,
  String state = 'state-1',
}) => Ok(
  AgentResponse(state: state, text: text, toolCalls: calls, isFinal: isFinal),
);

Future<(TestApp, _FakeAgent, _FakeParse)> _open(
  WidgetTester tester,
  List<Result<AgentResponse>> replies, {
  Map<String, Object?> settings = const {
    SettingKeys.aiEnabled: true,
    SettingKeys.aiConsentVersion: 2,
  },
}) async {
  final agent = _FakeAgent(replies);
  final parse = _FakeParse();
  final app = await pumpTestApp(
    tester,
    now: _now,
    settings: settings,
    overrides: [
      agentClientProvider.overrideWithValue(agent),
      parseClientProvider.overrideWithValue(parse),
    ],
  );
  app.router.push(Routes.assistant, extra: const AssistantArgs());
  await tester.pumpAndSettle();
  return (app, agent, parse);
}

/// 화면을 내리고 DB 스트림이 닫히며 남긴 타이머를 비운다.
Future<void> _done(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(Duration.zero);
}

Future<void> _say(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.byTooltip('보내기'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('글로 답하면 AI 비서의 말 한 줄을 보인다', (tester) async {
    final (_, agent, parse) = await _open(tester, [
      _reply(text: '수요일 오후에는 3시부터 5시까지 비어 있어요.'),
    ]);
    await _say(tester, '수요일 오후에 시간 돼?');

    expect(find.text('수요일 오후에는 3시부터 5시까지 비어 있어요.'), findsOneWidget);
    expect(agent.requests.single.text, '수요일 오후에 시간 돼?');
    expect(agent.requests.single.state, isNull);
    expect(parse.requests, isEmpty);

    await _done(tester);
  });

  testWidgets('조회 도구는 폰 데이터로 답해 다음 걸음을 부르고, 제안은 지금 카드로 보인다', (tester) async {
    final (_, agent, _) = await _open(tester, [
      _reply(
        isFinal: false,
        calls: const [
          AgentToolCall(
            id: 'toolu_1',
            name: 'get_tasks',
            input: {'from': '', 'to': '', 'course': '', 'include_done': false},
          ),
        ],
      ),
      _reply(
        state: 'state-2',
        calls: [
          AgentToolCall(
            id: 'toolu_2',
            name: 'propose',
            input: const {},
            parse: _meeting,
          ),
        ],
      ),
    ]);
    await _say(tester, '내일 3시 회의');

    expect(agent.requests, hasLength(2));
    // 걸음마다 말 한 번의 8초에서 지난 시간을 뺀 만큼만 기다린다(답변 C-12).
    for (final timeout in agent.timeouts) {
      expect(timeout, isNotNull);
      expect(timeout!, lessThanOrEqualTo(const Duration(seconds: 8)));
    }
    expect(agent.timeouts[1]!, lessThanOrEqualTo(agent.timeouts[0]!));
    final next = agent.requests.last;
    expect(next.state, 'state-1');
    expect(next.text, isNull);
    final output = next.results.single.output! as Map<String, Object?>;
    expect(output.containsKey('tasks'), isTrue);
    expect(find.text('회의'), findsWidgets);

    await _done(tester);
  });

  testWidgets('다음 말에는 앞 카드에서 한 일을 함께 보낸다', (tester) async {
    final (_, agent, _) = await _open(tester, [
      _reply(
        calls: [
          AgentToolCall(
            id: 'toolu_2',
            name: 'propose',
            input: const {},
            parse: _meeting,
          ),
        ],
      ),
      _reply(text: '네, 필요하면 또 말해 주세요.', state: 'state-2'),
    ]);
    await _say(tester, '내일 3시 회의');
    await _say(tester, '고마워');

    final second = agent.requests.last;
    expect(second.state, 'state-1');
    expect(second.results.single.id, 'toolu_2');
    expect(second.results.single.output, {'status': 'ignored'});

    await _done(tester);
  });

  testWidgets('대화가 오래되었으면(409) 새 대화로 한 번 다시 보낸다', (tester) async {
    final (_, agent, _) = await _open(tester, [
      _reply(text: '네.'),
      const Err(ApiError(409, 'state_expired')),
      _reply(text: '다시 시작했어요.', state: 'state-9'),
    ]);
    await _say(tester, '안녕');
    await _say(tester, '내일 일정 알려 줘');

    expect(agent.requests, hasLength(3));
    expect(agent.requests[1].state, 'state-1');
    expect(agent.requests[2].state, isNull);
    expect(find.text('다시 시작했어요.'), findsOneWidget);

    await _done(tester);
  });

  testWidgets('서버 스위치가 꺼져 있으면 그 문장을 /v1/parse로 보낸다', (tester) async {
    final (_, _, parse) = await _open(tester, [
      const Err(ApiError(null, 'agent_closed')),
    ]);
    await _say(tester, '안녕');

    expect(parse.requests.single.text, '안녕');

    await _done(tester);
  });

  testWidgets('예전 문구에 동의한 사람은 보낼 때 새 문구로 다시 묻고, 동의하지 않으면 AI를 끈다', (
    tester,
  ) async {
    final (app, agent, _) = await _open(
      tester,
      [_reply(text: '네.')],
      settings: const {SettingKeys.aiEnabled: true},
    );
    await _say(tester, '안녕');

    expect(findKeepAllText('AI 비서 이용을 위한 개인정보 국외 이전 동의'), findsOneWidget);
    expect(find.textContaining('다시 동의해 주세요'), findsOneWidget);
    await tapText(tester, '동의하지 않음');

    expect(agent.requests, isEmpty);
    // AI를 끄는 쓰기는 기다리지 않고 보낸다.
    await tester.pump(const Duration(milliseconds: 10));
    final settings = await app.container
        .read(settingsRepositoryProvider)
        .read();
    expect((settings as Ok<AppSettings>).value.aiEnabled, isFalse);

    await _done(tester);
  });

  testWidgets('끝내기 카드에서 걸린 시간을 고르고 끝내면 할 일을 끝내고 걸린 시간을 적는다', (tester) async {
    final (app, agent, _) = await _open(tester, [
      _reply(
        calls: const [
          AgentToolCall(
            id: 'toolu_5',
            name: 'propose_task_done',
            input: {'task_id': 1, 'actual_minutes': ''},
          ),
        ],
      ),
    ]);
    await app.db
        .into(app.db.tasks)
        .insert(
          TasksCompanion.insert(
            title: '보고서',
            kind: TaskKind.personal,
            dueAt: Value(DateTime(2026, 11, 21, 12)),
            dueTimeUnknown: false,
            status: TaskStatus.todo,
          ),
        );
    await tester.pumpAndSettle();
    await _say(tester, '보고서 다 했어');

    expect(find.text('보고서'), findsWidgets);
    await tapText(tester, '1시간 30분');
    await tapText(tester, '끝내기');

    final task = await (app.db.select(app.db.tasks)).getSingle();
    expect(task.status, TaskStatus.done);
    expect(task.actualMin, 90);
    expect(find.text('끝냈어요'), findsOneWidget);
    expect(agent.requests, hasLength(1));

    await _done(tester);
  });

  testWidgets('후보를 고르면 고른 id를 결과로 보내 이어서 듣는다', (tester) async {
    final (app, agent, _) = await _open(tester, [
      _reply(
        calls: const [
          AgentToolCall(
            id: 'toolu_6',
            name: 'choose_task',
            input: {
              'candidate_ids': [1, 2],
              'question': '어떤 과제를 끝냈어요?',
            },
          ),
        ],
      ),
      _reply(text: '보고서 2를 끝낼게요.', state: 'state-2'),
    ]);
    for (final title in ['보고서 1', '보고서 2']) {
      await app.db
          .into(app.db.tasks)
          .insert(
            TasksCompanion.insert(
              title: title,
              kind: TaskKind.personal,
              dueTimeUnknown: false,
              status: TaskStatus.todo,
            ),
          );
    }
    await tester.pumpAndSettle();
    await _say(tester, '과제 끝냈어');

    expect(find.text('어떤 과제를 끝냈어요?'), findsOneWidget);
    await tapText(tester, '보고서 2');

    final next = agent.requests.last;
    expect(next.text, isNull);
    expect(next.state, 'state-1');
    expect(next.results.single.id, 'toolu_6');
    expect(next.results.single.output, {'task_id': 2});
    expect(find.text('보고서 2를 끝낼게요.'), findsOneWidget);

    await _done(tester);
  });

  testWidgets('제안이 들은 중요도·난이도·급함을 넣는 할 일에 함께 저장한다', (tester) async {
    final (app, _, _) = await _open(tester, [
      _reply(
        calls: [
          AgentToolCall(
            id: 'toolu_7',
            name: 'propose',
            input: const {
              'importance': 'high',
              'difficulty': 'low',
              'urgent': true,
            },
            parse: ParseResult(
              intent: ParseIntent.createTask,
              items: [
                ParseItem(
                  title: '보고서',
                  kind: ParseItemKind.task,
                  category: ParseCategory.personal,
                  due: DateTime(2026, 11, 20),
                  weekday: 5,
                  dateExpression: '내일',
                  estimatedMinutes: 60,
                ),
              ],
            ),
          ),
        ],
      ),
    ]);
    await _say(tester, '내일까지 보고서, 중요하고 급해');
    await tapText(tester, '할 일에 추가');
    await tester.pump(const Duration(milliseconds: 10));

    final task = await (app.db.select(app.db.tasks)).getSingle();
    expect(task.importance, TaskLevel.high);
    expect(task.difficulty, TaskLevel.low);
    expect(task.urgent, isTrue);

    await _done(tester);
  });
}

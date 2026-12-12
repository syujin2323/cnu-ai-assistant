// 02 홈 알림 카드 테스트. docs/screens.md '02 홈'의 알림 카드 표.
//
// 2026-11-16(월) 11:02. 카드는 재계산이 만들지만 여기서는 `home_notices` 표에 바로 넣고, 그 할 일에는 오늘 확정
// 블록이 없어 알림 카드를 닫으면 맨 위 카드가 없다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/design/widgets/day_timeline.dart';
import 'package:cnu_ai_assistant/design/widgets/move_sheet.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/features/tasks/widgets/took_sheet.dart';
import 'package:cnu_ai_assistant/features/today/widgets/feedback_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/notice_card.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/finders.dart';
import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 11, 16, 11, 2);

DateTime _at(int day, int hour, [int minute = 0]) =>
    DateTime(2026, 11, day, hour, minute);

/// 할 일 '운영체제 과제'(id 1, 예상 2시간)를 넣은 02 홈.
Future<TestApp> _open(WidgetTester tester, {double textScale = 1.0}) async {
  final app = await pumpTestApp(tester, now: _now, textScale: textScale);
  await app.db
      .into(app.db.tasks)
      .insert(
        TasksCompanion.insert(
          title: '운영체제 과제',
          kind: TaskKind.assignment,
          dueAt: Value(_at(20, 23, 59)),
          dueTimeUnknown: false,
          status: TaskStatus.todo,
          estimateMin: const Value(120),
          source: const Value(EntrySource.manual),
        ),
      );
  await tester.pumpAndSettle();
  return app;
}

Future<int> _notice(
  TestApp app,
  HomeNoticeKind kind, {
  int taskId = 1,
  int? blockId,
  DateTime? start,
  DateTime? end,
  String? title,
}) => app.db
    .into(app.db.homeNotices)
    .insert(
      HomeNoticesCompanion.insert(
        key: '${kind.name}:$taskId:${blockId ?? 0}',
        kind: kind,
        taskId: taskId,
        blockId: Value(blockId),
        startAt: Value(start),
        endAt: Value(end),
        title: Value(title),
        createdAt: _now,
      ),
    );

Future<bool> _resolved(TestApp app, int id) async =>
    (await (app.db.select(
      app.db.homeNotices,
    )..where((n) => n.id.equals(id))).getSingle()).resolvedAt !=
    null;

Future<Task> _task(TestApp app) async =>
    switch (await TaskRepository(app.db).read()) {
      Ok(:final value) => value.firstWhere((e) => e.task.id == 1).task,
      Err(:final error) => fail('$error'),
    };

Finder _inCard(Finder finder) =>
    find.descendant(of: find.byType(NoticeCardView), matching: finder);

Future<void> _tapInCard(WidgetTester tester, String text) async {
  await scrollTo(tester, _inCard(find.text(text)));
  await tester.tap(_inCard(find.text(text)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('LMS에서 사라짐은 [확인]으로 닫고, 답할 블록이 없으면 맨 위 카드를 두지 않는다', (
    tester,
  ) async {
    final app = await _open(tester);
    // 맨 위 카드 자리가 생기고 사라져도 시간표는 다시 만들지 않는다(카드마다 rise가 다시 돌지 않게).
    final timeline = tester.state(find.byType(DayTimeline));
    final id = await _notice(app, HomeNoticeKind.lmsGone);
    await tester.pumpAndSettle();
    expect(findKeepAllText('LMS에서 운영체제 과제가 사라져서 일정에서 뺐어요'), findsOneWidget);
    expect(tester.state(find.byType(DayTimeline)), same(timeline));
    await _tapInCard(tester, '확인');
    expect(await _resolved(app, id), isTrue);
    expect(find.byType(NoticeCardView), findsNothing);
    expect(find.byType(FeedbackCard), findsNothing);
    expect(tester.state(find.byType(DayTimeline)), same(timeline));
    await app.dispose(tester);
  });

  testWidgets('일정 겹침이 제출 확인보다 먼저 보인다', (tester) async {
    final app = await _open(tester);
    await _notice(app, HomeNoticeKind.submitted);
    await _notice(
      app,
      HomeNoticeKind.eventOverlap,
      blockId: 9,
      start: _at(16, 16),
      end: _at(16, 17),
      title: '동아리 회의',
    );
    await tester.pumpAndSettle();
    expect(
      findKeepAllText('동아리 회의 때문에 운영체제 과제 블록이 겹쳐요. 옮길까요?'),
      findsOneWidget,
    );
    expect(findKeepAllText('오늘 16:00–17:00 블록은 빼 두었어요'), findsOneWidget);
    expect(find.textContaining('제출했네요'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('제출 확인은 칩으로 걸린 시간을 적고 닫으며, 되돌릴 수 있다', (tester) async {
    final app = await _open(tester);
    final id = await _notice(app, HomeNoticeKind.submitted);
    await tester.pumpAndSettle();
    expect(findKeepAllText('운영체제 과제 제출했네요. 얼마나 걸렸어요?'), findsOneWidget);
    expect(_inCard(find.text('3시간 이상')), findsOneWidget);
    await _tapInCard(tester, '1시간');
    expect((await _task(app)).actualMin, 60);
    expect(await _resolved(app, id), isTrue);
    expect(find.text('운영체제 과제 · 1시간 걸렸다고 기록했어요'), findsOneWidget);
    await tapText(tester, '되돌리기');
    expect((await _task(app)).actualMin, isNull);
    await app.dispose(tester);
  });

  testWidgets('걸린 시간을 직접 입력했는데 이상하면 한 번 더 묻는다', (tester) async {
    final app = await _open(tester);
    await _notice(app, HomeNoticeKind.submitted);
    await tester.pumpAndSettle();
    await _tapInCard(tester, '직접 입력');
    await tester.enterText(_inCard(find.byType(TextField)), '3');
    await _tapInCard(tester, '저장');
    expect(find.text('3분이 맞나요?'), findsOneWidget);
    expect((await _task(app)).actualMin, isNull);
    await _tapInCard(tester, '다시 입력');
    await tester.enterText(_inCard(find.byType(TextField)), '90');
    await _tapInCard(tester, '저장');
    expect((await _task(app)).actualMin, 90);
    await app.dispose(tester);
  });

  testWidgets("다 끝났어요?의 '아직이에요'는 남은 시간 칩을 펴고 고르면 더한다", (tester) async {
    final app = await _open(tester);
    final id = await _notice(app, HomeNoticeKind.askDone);
    await tester.pumpAndSettle();
    expect(findKeepAllText('운영체제 과제 다 끝났어요?'), findsOneWidget);
    expect(_inCard(find.text('얼마나 더 걸릴까요?')), findsNothing);
    await _tapInCard(tester, '아직이에요');
    expect(_inCard(find.text('얼마나 더 걸릴까요?')), findsOneWidget);
    await _tapInCard(tester, '30분');
    expect((await _task(app)).extraMin, 30);
    expect(await _resolved(app, id), isTrue);
    expect(find.text('운영체제 과제 · 30분 더 놓을게요'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('[네, 끝났어요]는 끝내고 걸린 시간을 묻는다', (tester) async {
    final app = await _open(tester);
    final id = await _notice(app, HomeNoticeKind.askDone);
    await tester.pumpAndSettle();
    await _tapInCard(tester, '네, 끝났어요');
    expect((await _task(app)).status, TaskStatus.done);
    expect(await _resolved(app, id), isTrue);
    expect(find.byType(TookSheet), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('세 번 못 함의 [부분 목표]는 칩으로 고른 만큼만 놓고, [그대로]는 닫기만 한다', (tester) async {
    final app = await _open(tester);
    final first = await _notice(app, HomeNoticeKind.missedThrice);
    await tester.pumpAndSettle();
    await _tapInCard(tester, '부분 목표');
    expect(_inCard(find.text('얼마만큼만 놓을까요?')), findsOneWidget);
    // 남은 2시간보다 짧은 것만 둔다.
    expect(_inCard(find.text('2시간')), findsNothing);
    await _tapInCard(tester, '1시간');
    expect((await _task(app)).partialGoalMin, 60);
    expect(await _resolved(app, first), isTrue);

    await tapText(tester, '되돌리기');
    final second = await app.db
        .into(app.db.homeNotices)
        .insert(
          HomeNoticesCompanion.insert(
            key: 'missedThrice:again',
            kind: HomeNoticeKind.missedThrice,
            taskId: 1,
            createdAt: _now,
          ),
        );
    await tester.pumpAndSettle();
    await _tapInCard(tester, '그대로');
    expect(await _resolved(app, second), isTrue);
    expect((await _task(app)).partialGoalMin, isNull);
    await app.dispose(tester);
  });

  testWidgets('마감 앞당김 [옮기기]는 그 블록의 옮기기 시트를 열고, 옮기지 않고 닫으면 카드를 둔다', (
    tester,
  ) async {
    final app = await _open(tester);
    final block = await app.db
        .into(app.db.planBlocks)
        .insert(
          PlanBlocksCompanion.insert(
            taskId: 1,
            startAt: _at(16, 16),
            endAt: _at(16, 17),
            status: PlanBlockStatus.confirmed,
            source: BlockSource.manual,
          ),
        );
    final id = await _notice(
      app,
      HomeNoticeKind.dueEarlier,
      blockId: block,
      start: _at(16, 16),
      end: _at(16, 17),
    );
    await tester.pumpAndSettle();
    expect(
      findKeepAllText('마감이 앞당겨졌어요. 오늘 16:00–17:00 운영체제 과제 블록을 옮길까요?'),
      findsOneWidget,
    );
    await _tapInCard(tester, '옮기기');
    expect(find.byType(MoveSheet), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.byType(MoveSheet), findsNothing);
    expect(await _resolved(app, id), isFalse);
    expect(find.byType(NoticeCardView), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('글자 2.0에서도 칩과 직접 입력이 넘치지 않는다', (tester) async {
    final app = await _open(tester, textScale: 2.0);
    await _notice(app, HomeNoticeKind.submitted);
    await tester.pumpAndSettle();
    await _tapInCard(tester, '직접 입력');
    await scrollTo(tester, _inCard(find.text('저장')));
    await app.dispose(tester);
  });
}

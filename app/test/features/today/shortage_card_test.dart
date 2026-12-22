// 02 홈 '시간이 부족해요' 카드와 선택지 시트 테스트. docs/screens.md '시간 부족'.
//
// 카드 내용은 `domain/shortage.dart`의 테스트가 따로 보고, 여기서는 [shortageCardProvider]를 바꿔 끼워 그리기와
// 저장·토스트·되돌리기를 본다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/shortage.dart';
import 'package:cnu_ai_assistant/features/today/shortage_actions.dart';
import 'package:cnu_ai_assistant/features/today/shortage_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/shortage_card.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/finders.dart';
import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 11, 16, 11, 2);

const _all = ShortageCard(
  taskId: 1,
  title: '시간이 부족해요',
  body: '운영체제 과제 · 마감 전 빈 시간이 1시간 모자라요',
  options: [
    ShortageOption(
      choice: ShortageChoice.night,
      label: '밤 시간 쓰기',
      detail: '마감일까지 밤 1시까지도 놓아요',
    ),
    ShortageOption(
      choice: ShortageChoice.defer,
      label: '다른 일 미루기',
      detail: '독후감을 이번 계획에서 빼요',
    ),
    ShortageOption(
      choice: ShortageChoice.partial,
      label: '부분 목표',
      detail: '2시간만 놓고 부분으로 표시해요',
    ),
  ],
  nightFrom: '2026-11-16',
  deferTaskId: 2,
  deferUntil: '2026-11-19',
  partialGoalMin: 120,
);

Future<TestApp> _open(
  WidgetTester tester, {
  ShortageCard? card = _all,
  double textScale = 1.0,
}) async {
  final app = await pumpTestApp(
    tester,
    now: _now,
    textScale: textScale,
    overrides: [shortageCardProvider.overrideWithValue(card)],
  );
  for (final (title, due) in [
    ('운영체제 과제', DateTime(2026, 11, 18, 23, 59)),
    ('독후감', DateTime(2026, 11, 25, 23, 59)),
  ]) {
    await app.db
        .into(app.db.tasks)
        .insert(
          TasksCompanion.insert(
            title: title,
            kind: TaskKind.personal,
            dueAt: Value(due),
            dueTimeUnknown: false,
            status: TaskStatus.todo,
            source: const Value(EntrySource.manual),
          ),
        );
  }
  await tester.pumpAndSettle();
  return app;
}

Future<Task> _task(TestApp app, int id) async =>
    switch (await TaskRepository(app.db).read()) {
      Ok(:final value) => value.firstWhere((e) => e.task.id == id).task,
      Err(:final error) => fail('할 일을 읽지 못했다: $error'),
    };

Future<void> _pick(WidgetTester tester, String label) async {
  await tapText(tester, '방법 보기');
  expect(find.byType(ShortageSheet), findsOneWidget);
  await tester.tap(
    find.descendant(of: find.byType(ShortageSheet), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('카드는 제목·본문과 [방법 보기]를 보이고, 시트는 선택지마다 이름과 한 줄을 보인다', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(find.text('시간이 부족해요'), findsOneWidget);
    expect(findKeepAllText('운영체제 과제 · 마감 전 빈 시간이 1시간 모자라요'), findsOneWidget);
    await tapText(tester, '방법 보기');
    for (final text in [
      '밤 시간 쓰기',
      '마감일까지 밤 1시까지도 놓아요',
      '다른 일 미루기',
      '독후감을 이번 계획에서 빼요',
      '부분 목표',
      '2시간만 놓고 부분으로 표시해요',
    ]) {
      expect(
        find.descendant(
          of: find.byType(ShortageSheet),
          matching: find.text(text),
        ),
        findsOneWidget,
        reason: text,
      );
    }
    await app.dispose(tester);
  });

  testWidgets('밤 시간 쓰기를 고르면 저장하고 토스트를 띄우며, 되돌릴 수 있다', (tester) async {
    final app = await _open(tester);
    await _pick(tester, '밤 시간 쓰기');
    expect(find.byType(ShortageSheet), findsNothing);
    expect((await _task(app, 1)).nightWindowFrom, '2026-11-16');
    expect(find.text('운영체제 과제 · 마감일까지 밤 1시까지도 놓아요'), findsOneWidget);
    await tapText(tester, '되돌리기');
    expect((await _task(app, 1)).nightWindowFrom, isNull);
    await app.dispose(tester);
  });

  testWidgets('다른 일 미루기는 그 할 일을 미룬다', (tester) async {
    final app = await _open(tester);
    await _pick(tester, '다른 일 미루기');
    expect((await _task(app, 2)).deferredUntil, '2026-11-19');
    expect(find.text('독후감을 이번 계획에서 뺐어요'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('부분 목표는 들어가는 만큼을 적는다', (tester) async {
    final app = await _open(tester);
    await _pick(tester, '부분 목표');
    expect((await _task(app, 1)).partialGoalMin, 120);
    expect(find.text('운영체제 과제 · 2시간만 놓고 부분으로 표시했어요'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('선택지가 없으면 [방법 보기]를 두지 않고, 카드가 없으면 그리지 않는다', (tester) async {
    var app = await _open(
      tester,
      card: const ShortageCard(
        taskId: 1,
        title: '시간이 부족해요',
        body: '운영체제 과제 · 마감 전 빈 시간이 1시간 모자라요',
        options: [],
        nightFrom: '2026-11-16',
      ),
    );
    expect(find.text('시간이 부족해요'), findsOneWidget);
    expect(find.text('방법 보기'), findsNothing);
    await app.dispose(tester);

    app = await _open(tester, card: null);
    expect(find.byType(ShortageCardView), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('글자 2.0에서도 카드와 시트가 넘치지 않는다', (tester) async {
    final app = await _open(tester, textScale: 2.0);
    await scrollTo(tester, find.text('방법 보기'));
    await tapText(tester, '방법 보기');
    expect(find.byType(ShortageSheet), findsOneWidget);
    await app.dispose(tester);
  });

  test('토스트 문구', () {
    expect(
      shortageChoiceToast(_all, ShortageChoice.defer, title: '운영체제 과제'),
      '다른 할 일을 이번 계획에서 뺐어요',
    );
  });
}

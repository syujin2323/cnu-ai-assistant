// 03 할 일 주간 할 일의 새 표시 테스트. docs/screens.md '03 할 일'의 주간 할 일 새 표시.
//
// 2026-11-16(월) 10:00, 하루 창 09:00–18:00, 점심 0분, 화요일 수업. '과제 A'는 수요일 마감(필수), '책 정리'는 마감이
// 없어 주간 리스트에 없다. 재계산이 돈 뒤 03 할 일을 연다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/week_pin_repository.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/features/tasks/week_pin_actions.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 11, 16, 10);

Future<({int a, int book})> _seed(AppDatabase db) async {
  final made = DateTime(2026, 11, 1);
  for (final (kind, params) in [
    (RuleKind.workWindow, const RuleParams(startMin: 540, endMin: 1080)),
    (RuleKind.meal, const RuleParams(startMin: 690, endMin: 810, minutes: 0)),
  ]) {
    await db
        .into(db.rules)
        .insert(
          RulesCompanion.insert(
            kind: kind,
            params: params,
            active: true,
            source: EntrySource.manual,
            createdAt: made,
            updatedAt: made,
          ),
        );
  }
  final course = await db
      .into(db.courses)
      .insert(CoursesCompanion.insert(name: '자료구조'));
  await db
      .into(db.classSlots)
      .insert(
        ClassSlotsCompanion.insert(
          courseId: course,
          weekday: DateTime.tuesday,
          startMin: 780,
          endMin: 840,
          online: false,
          source: SlotSource.manual,
        ),
      );
  Future<int> task(String title, DateTime? due, TaskKind kind) => db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: title,
          kind: kind,
          dueAt: Value(due),
          dueTimeUnknown: false,
          status: TaskStatus.todo,
          estimateMin: const Value(60),
        ),
      );
  return (
    a: await task('과제 A', DateTime(2026, 11, 18, 23, 59), TaskKind.assignment),
    book: await task('책 정리', null, TaskKind.personal),
  );
}

Future<(TestApp, ({int a, int book}))> _open(WidgetTester tester) async {
  final app = await pumpTestApp(tester, now: _now);
  final ids = await _seed(app.db);
  // 표가 바뀌고 300ms 뒤 재계산이 돌아 주간 리스트를 만든다.
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tapTab(tester, AppStrings.tabTasks);
  return (app, ids);
}

/// [title] 줄을 왼쪽으로 민다.
Future<void> _swipe(WidgetTester tester, String title) async {
  await tester.drag(find.text(title), const Offset(-600, 0));
  await tester.pumpAndSettle();
}

Future<Map<int, bool>> _pins(TestApp app) async =>
    switch (await WeekPinRepository(app.db).read('2026-11-16')) {
      Ok(:final value) => value,
      Err(:final error) => fail('고정을 읽지 못했다: $error'),
    };

void main() {
  testWidgets('필수가 아닌 할 일은 묻지 않고 빼고, 줄은 제자리로 돌아온다', (tester) async {
    final (app, ids) = await _open(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^전체 할 일')));
    await tester.pumpAndSettle();
    await _swipe(tester, '책 정리');
    await tapText(tester, '넣기');
    await tester.tap(find.bySemanticsLabel(RegExp('^주간 할 일')));
    await tester.pumpAndSettle();
    expect(await _pins(app), {ids.book: true});
    expect(find.text('책 정리'), findsOneWidget);

    await _swipe(tester, '책 정리');
    expect(find.text(weekRemoveRequiredText), findsNothing);
    expect(await _pins(app), {ids.book: false});
    expect(find.text('책 정리를 이번 주 할 일에서 뺐어요'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('주간 할 일 맨 위에 합계 막대를 보이고, 요약 줄과 줄에는 다시 쓰지 않는다', (tester) async {
    final (app, _) = await _open(tester);
    expect(
      find.textContaining(RegExp(r'^예상 수행 시간 .+ / 남는 시간 ')),
      findsOneWidget,
    );
    expect(find.textContaining('빈 시간 약'), findsNothing);
    expect(find.text('이번 주 1시간 · 필수'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('필수를 밀어 빼면 한 번 더 묻고, 빼면 되돌릴 수 있다', (tester) async {
    final (app, ids) = await _open(tester);
    await _swipe(tester, '과제 A');
    expect(find.text(weekRemoveRequiredText), findsOneWidget);
    await tapText(tester, '빼기');
    expect(await _pins(app), {ids.a: false});
    expect(find.text('과제 A를 이번 주 할 일에서 뺐어요'), findsOneWidget);

    await tapText(tester, '되돌리기');
    expect(await _pins(app), isEmpty);
    await app.dispose(tester);
  });

  testWidgets('취소하면 빼지 않는다', (tester) async {
    final (app, _) = await _open(tester);
    await _swipe(tester, '과제 A');
    await tapText(tester, '취소');
    expect(await _pins(app), isEmpty);
    await app.dispose(tester);
  });

  testWidgets('전체 할 일에서 주간에 없는 할 일을 밀어 넣으면 밀리는 것을 보이고 넣는다', (tester) async {
    final (app, ids) = await _open(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^전체 할 일')));
    await tester.pumpAndSettle();
    await _swipe(tester, '책 정리');
    expect(find.textContaining('넣'), findsWidgets);
    await tapText(tester, '넣기');
    expect(await _pins(app), {ids.book: true});
    expect(find.text('책 정리를 이번 주 할 일에 넣었어요'), findsOneWidget);
    await app.dispose(tester);
  });
}

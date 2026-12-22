// 할 일 시트 [빈 시간에 놓기] 테스트(노션 명세 할 일 상세의 '배치 버튼'). docs/screens.md '할 일 시트'.
//
// 2026-11-16(월) 10:00, 하루 창 09:00–18:00, 점심 0분, 화요일 수업. '과제 A'는 수요일 마감이고 예상 1시간, '토론 B'는
// 예상 시간이 없어 놓을 길이를 모른다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 11, 16, 10);

Future<int> _seed(AppDatabase db) async {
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
  await db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: '토론 B',
          kind: TaskKind.discussion,
          dueAt: Value(DateTime(2026, 11, 18, 23, 59)),
          dueTimeUnknown: false,
          status: TaskStatus.todo,
        ),
      );
  return db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: '과제 A',
          kind: TaskKind.assignment,
          dueAt: Value(DateTime(2026, 11, 18, 23, 59)),
          dueTimeUnknown: false,
          status: TaskStatus.todo,
          estimateMin: const Value(60),
        ),
      );
}

Future<(TestApp, int)> _open(WidgetTester tester) async {
  final app = await pumpTestApp(tester, now: _now);
  final id = await _seed(app.db);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tapTab(tester, AppStrings.tabTasks);
  return (app, id);
}

void main() {
  testWidgets('[빈 시간에 놓기]로 고른 자리에 직접 정한 확정 블록을 놓고 되돌릴 수 있다', (tester) async {
    final (app, id) = await _open(tester);
    await tapText(tester, '과제 A');
    await tapText(tester, '빈 시간에 놓기');
    expect(find.text('어디에 놓을까요?'), findsOneWidget);
    expect(find.textContaining('과제 A · 1시간 · '), findsOneWidget);

    await tester.tap(find.textContaining(RegExp(r'^\d\d:\d\d에 놓기$')));
    await tester.pumpAndSettle();
    final placed =
        await (app.db.select(app.db.planBlocks)..where(
              (b) =>
                  b.taskId.equals(id) &
                  b.status.equalsValue(PlanBlockStatus.confirmed) &
                  b.source.equalsValue(BlockSource.manual),
            ))
            .get();
    expect(placed, hasLength(1));
    expect(placed.single.endAt.difference(placed.single.startAt).inMinutes, 60);
    expect(find.textContaining(RegExp('^과제 A를 .+에 놓았어요')), findsOneWidget);

    await tapText(tester, '되돌리기');
    final after =
        await (app.db.select(app.db.planBlocks)..where(
              (b) =>
                  b.taskId.equals(id) &
                  b.source.equalsValue(BlockSource.manual),
            ))
            .get();
    expect(after, isEmpty);
    await app.dispose(tester);
  });

  testWidgets('놓을 길이를 모르는 할 일에는 [빈 시간에 놓기]가 없다', (tester) async {
    final (app, _) = await _open(tester);
    // 놓을 수 없어 주간 리스트에 없으므로 전체 할 일에서 연다.
    await tester.tap(find.bySemanticsLabel(RegExp('^전체 할 일')));
    await tester.pumpAndSettle();
    await tapText(tester, '토론 B');
    expect(find.text('끝내기'), findsOneWidget);
    expect(find.text('빈 시간에 놓기'), findsNothing);
    await app.dispose(tester);
  });
}

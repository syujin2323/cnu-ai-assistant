// 02 홈 긴급 과업 재배치안 카드 테스트. docs/screens.md '02 홈'의 긴급 과업 재배치안.
//
// 2026-11-16(월) 10:55, 하루 창 09:00–18:00, 점심 0분, 화요일 수업. '과제 A'(목요일 마감)의 엔진 자리 확정 블록이 오늘
// 11:00–18:00을 채우고 있을 때 오늘 17:00 마감인 '급한 과제'(1시간)를 넣는다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/urgent_replan.dart';
import 'package:cnu_ai_assistant/domain/urgent_card.dart';
import 'package:cnu_ai_assistant/features/today/urgent_actions.dart';
import 'package:cnu_ai_assistant/features/today/urgent_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/urgent_card.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 11, 16, 10, 55);

DateTime _at(int day, int hour, [int minute = 0]) =>
    DateTime(2026, 11, day, hour, minute);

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
  Future<int> task(String title, DateTime due, int minutes) => db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: title,
          kind: TaskKind.assignment,
          dueAt: Value(due),
          dueTimeUnknown: false,
          status: TaskStatus.todo,
          estimateMin: Value(minutes),
        ),
      );
  final a = await task('과제 A', _at(19, 23, 59), 420);
  for (var hour = 11; hour < 18; hour++) {
    await db
        .into(db.planBlocks)
        .insert(
          PlanBlocksCompanion.insert(
            taskId: a,
            startAt: _at(16, hour),
            endAt: _at(16, hour + 1),
            status: PlanBlockStatus.confirmed,
            source: BlockSource.auto,
          ),
        );
  }
  return task('급한 과제', _at(16, 17), 60);
}

/// 늘 같은 재배치안을 보이는 컨트롤러.
class _Fixed extends UrgentController {
  _Fixed(this.card);

  final UrgentCard card;

  @override
  UrgentState? build() =>
      UrgentState(taskId: 1, plan: const NoMovable(60), card: card);
}

void main() {
  testWidgets('급한 할 일을 넣으면 02 홈 맨 위에 재배치안을 띄우고, [반영]은 옮기고 되돌릴 수 있다', (
    tester,
  ) async {
    final app = await pumpTestApp(tester, now: _now);
    final urgent = await _seed(app.db);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    final checked = await app.container
        .read(urgentProvider.notifier)
        .check(urgent);
    expect(checked, isA<Ok<bool>>().having((r) => r.value, 'value', isTrue));
    await tester.pumpAndSettle();
    expect(find.byType(UrgentCardView), findsOneWidget);
    expect(find.textContaining('급한 과제를 넣으려면'), findsOneWidget);
    expect(find.textContaining('과제 A · '), findsWidgets);

    final before = await app.db.select(app.db.planBlocks).get();
    await tapText(tester, '반영');
    expect(find.byType(UrgentCardView), findsNothing);
    expect(find.text(urgentAppliedToast), findsOneWidget);
    final placed = await (app.db.select(
      app.db.planBlocks,
    )..where((b) => b.taskId.equals(urgent))).get();
    expect(placed, isNotEmpty);

    await tapText(tester, '되돌리기');
    final after = await app.db.select(app.db.planBlocks).get();
    expect(
      after.where(
        (b) => b.taskId == urgent && b.status != PlanBlockStatus.suggested,
      ),
      isEmpty,
    );
    expect(
      after.where((b) => b.status == PlanBlockStatus.confirmed).length,
      before.where((b) => b.status == PlanBlockStatus.confirmed).length,
    );
    await app.dispose(tester);
  });

  testWidgets('[취소]면 카드를 거두고 블록은 그대로다', (tester) async {
    final app = await pumpTestApp(tester, now: _now);
    final urgent = await _seed(app.db);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await app.container.read(urgentProvider.notifier).check(urgent);
    await tester.pumpAndSettle();
    final before = await app.db.select(app.db.planBlocks).get();
    await tapText(tester, '취소');
    expect(find.byType(UrgentCardView), findsNothing);
    final after = await app.db.select(app.db.planBlocks).get();
    expect(
      after
          .where((b) => b.status == PlanBlockStatus.confirmed)
          .map((b) => b.id),
      before
          .where((b) => b.status == PlanBlockStatus.confirmed)
          .map((b) => b.id),
    );
    await app.dispose(tester);
  });

  testWidgets('옮길 블록이 없으면 모자라는 시간과 [확인]만 보인다', (tester) async {
    final app = await pumpTestApp(
      tester,
      now: _now,
      overrides: [
        urgentProvider.overrideWith(
          () => _Fixed(
            const UrgentCard(
              title: '옮길 수 있는 블록이 없어요. 빈 시간에만 넣어 둘게요',
              lines: [],
              canApply: false,
              missing: '1시간 모자라요',
            ),
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('1시간 모자라요'), findsOneWidget);
    expect(find.text('반영'), findsNothing);
    await tapText(tester, '확인');
    expect(find.byType(UrgentCardView), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('마감을 넘기는 줄도 보인다', (tester) async {
    final app = await pumpTestApp(
      tester,
      now: _now,
      overrides: [
        urgentProvider.overrideWith(
          () => _Fixed(
            const UrgentCard(
              title: '급한 과제를 넣으려면 1개를 옮겨야 해요',
              lines: [
                UrgentMoveLine(text: '과제 A · 오늘 11:00 → 마감 넘김', overdue: true),
              ],
              canApply: true,
            ),
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('과제 A · 오늘 11:00 → 마감 넘김'), findsOneWidget);
    expect(find.text('반영'), findsOneWidget);
    expect(find.text('취소'), findsOneWidget);
    await app.dispose(tester);
  });
}

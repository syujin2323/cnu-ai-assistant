// 02 홈 조기 완료 추천 카드 테스트. docs/screens.md '02 홈'의 조기 완료 추천.
//
// 2026-11-16(월) 11:02, 하루 창 09:00–18:00, 점심 0분. 끝까지 흐름은 03 할 일에서 하는 중인 블록(10:30–12:00)의 할 일을 일찍
// 끝내고 02 홈에서 카드를 본다. 카드 순서는 추천을 바꿔 끼워 본다.

import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/recommend.dart';
import 'package:cnu_ai_assistant/features/today/recommend_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/notice_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/recommend_card.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/finders.dart';
import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 11, 16, 11, 2);

DateTime _at(int hour, [int minute = 0]) =>
    DateTime(2026, 11, 16, hour, minute);

/// 하루 창·점심 규칙, 화요일 수업, 할 일 '과제 A'(하는 중인 확정 블록 10:30–12:00)와 '과제 B'(예상 1시간, 블록 없음).
Future<void> _seed(AppDatabase db) async {
  final made = DateTime(2026, 11, 1);
  for (final (kind, params) in [
    (RuleKind.workWindow, const RuleParams(startMin: 540, endMin: 1080)),
    // 점심 보호를 0분으로 둔다(기본 점심이 지금 뒤 빈 시간을 자르지 않게).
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
  // 시간표가 없으면 배치 엔진이 놓지 않는다. 오늘(월)과 겹치지 않는 화요일 수업 하나를 둔다.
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
  Future<int> task(String title) => db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: title,
          kind: TaskKind.assignment,
          dueAt: Value(DateTime(2026, 11, 18, 23, 59)),
          dueTimeUnknown: false,
          status: TaskStatus.todo,
          estimateMin: const Value(60),
          source: const Value(EntrySource.manual),
        ),
      );
  final a = await task('과제 A');
  await task('과제 B');
  await db
      .into(db.planBlocks)
      .insert(
        PlanBlocksCompanion.insert(
          taskId: a,
          startAt: _at(10, 30),
          endAt: _at(12),
          status: PlanBlockStatus.confirmed,
          source: BlockSource.manual,
        ),
      );
}

/// 늘 같은 추천을 내는 컨트롤러.
class _Fixed extends RecommendController {
  @override
  Recommendation? build() => Recommendation(
    taskId: 2,
    span: TimeSpan(_at(11, 5), _at(12, 5)),
    title: '다음 일정까지 6시간 남았어요. 과제 B 1시간 할까요?',
    benefit: '마감 여유가 1시간 늘어요',
  );
}

void main() {
  testWidgets('03에서 하는 중인 블록의 할 일을 일찍 끝내면 02 홈에 추천을 띄우고, [지금 하기]는 지금부터 놓는다', (
    tester,
  ) async {
    final app = await pumpTestApp(tester, now: _now);
    await _seed(app.db);
    // 표가 바뀌고 300ms 뒤 재계산이 돌아 '과제 B'의 제안을 놓는다(추천 후보는 배치 결과에서 고른다).
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tapTab(tester, AppStrings.tabTasks);
    await tester.tap(find.bySemanticsLabel('과제 A 완료로 표시'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tapText(tester, '건너뛰기');

    app.router.go(Routes.today);
    await tester.pumpAndSettle();
    expect(find.byType(RecommendCardView), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('과제 B')), findsWidgets);

    await tapText(tester, '지금 하기');
    expect(find.byType(RecommendCardView), findsNothing);
    final placed = await (app.db.select(
      app.db.planBlocks,
    )..where((b) => b.taskId.equals(2))).get();
    expect(
      placed.where(
        (b) => b.status == PlanBlockStatus.confirmed && b.startAt == _at(11, 5),
      ),
      hasLength(1),
    );
    expect(find.text('되돌리기'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('[괜찮아요]면 카드를 거둔다', (tester) async {
    final app = await pumpTestApp(
      tester,
      now: _now,
      overrides: [recommendProvider.overrideWith(_Fixed.new)],
    );
    await _seed(app.db);
    await tester.pumpAndSettle();
    expect(findKeepAllText('다음 일정까지 6시간 남았어요. 과제 B 1시간 할까요?'), findsOneWidget);
    expect(findKeepAllText('마감 여유가 1시간 늘어요'), findsOneWidget);
    await tapText(tester, '괜찮아요');
    expect(find.byType(RecommendCardView), findsNothing);
    await app.dispose(tester);
  });

  for (final (kind, shown) in [
    (HomeNoticeKind.askDone, false),
    (HomeNoticeKind.eventOverlap, false),
    (HomeNoticeKind.submitted, true),
    (HomeNoticeKind.missedThrice, true),
  ]) {
    testWidgets('${kind.name} 알림이 있으면 추천을 ${shown ? '먼저' : '뒤에'} 보인다', (
      tester,
    ) async {
      final app = await pumpTestApp(
        tester,
        now: _now,
        overrides: [recommendProvider.overrideWith(_Fixed.new)],
      );
      await _seed(app.db);
      await app.db
          .into(app.db.homeNotices)
          .insert(
            HomeNoticesCompanion.insert(
              key: 'k',
              kind: kind,
              taskId: 1,
              title: const Value('동아리 회의'),
              createdAt: _now,
            ),
          );
      await tester.pumpAndSettle();
      expect(
        find.byType(RecommendCardView),
        shown ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(NoticeCardView),
        shown ? findsNothing : findsOneWidget,
      );
      await app.dispose(tester);
    });
  }
}

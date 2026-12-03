// 조기 완료 추천 카드의 상태와 동작. docs/screens.md '02 홈', `domain/recommend.dart`.
//
// 화면은 아직 없다(docs/decisions.md 2026-12-03 '06 밖의 화면은 화면 담당이 만들고 …'). 할 일을 끝내는 흐름(03의
// 동그라미, 02 홈 [끝냈어요] 뒤 '다 끝났어요?')이 [RecommendController.offer]를 부르면 카드가 생기고, 화면은
// [recommendProvider]를 그려 [지금 하기]면 [RecommendController.accept], [괜찮아요]면 [RecommendController.decline]을
// 부른다. 오늘 띄운 수와 [괜찮아요]를 누른 빈 시간은 앱이 켜져 있는 동안만 기억한다(하루가 바뀌면 비움).

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/recommend.dart';
import 'package:cnu_ai_assistant/features/today/today_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 지금 보일 추천 카드(없으면 null).
final recommendProvider =
    NotifierProvider<RecommendController, Recommendation?>(
      RecommendController.new,
    );

/// 추천 카드의 상태.
class RecommendController extends Notifier<Recommendation?> {
  DateTime? _day;
  int _shown = 0;
  final List<TimeSpan> _declined = [];

  @override
  Recommendation? build() => null;

  /// 할 일 [taskId]를 끝냈다. 그 블록이 [blockEnd]에 끝날 예정이었으면(없으면 null) 일찍 끝냈는지 보고, 그렇다면
  /// 권할 일을 찾아 카드를 띄운다. 띄웠으면 true다.
  bool offer(int taskId, {DateTime? blockEnd}) {
    final home = ref.read(todayHomeProvider).value;
    final tasks = ref.read(taskEntriesProvider).value;
    final config = ref.read(plannerConfigProvider);
    if (home == null || tasks == null || config == null) return false;
    final now = ref.read(clockProvider).now();
    if (blockEnd == null || !finishedEarly(blockEnd, now)) return false;
    final today = logicalDate(now, dayBoundaryMin: home.dayBoundaryMin);
    if (_day != today) {
      _day = today;
      _shown = 0;
      _declined.clear();
    }
    final plan = ref.read(planControllerProvider);
    final found = recommendNow(
      now: now,
      free: home.free,
      // 오늘의 확정 블록과, 앞으로의 제안(배치 결과)에서 줄일 블록을 고른다.
      blocks: [
        ...home.blocks.map((item) => item.block),
        for (final draft in plan?.blocks ?? const <BlockDraft>[])
          PlanBlock(
            id: -1,
            taskId: draft.taskId,
            startAt: draft.startAt,
            endAt: draft.endAt,
            status: PlanBlockStatus.suggested,
            source: draft.source,
          ),
      ],
      plan: plan,
      tasks: tasks,
      config: config,
      finishedTaskId: taskId,
      dayBoundaryMin: home.dayBoundaryMin,
      shownToday: _shown,
      declined: _declined,
    );
    if (found == null) return false;
    _shown++;
    state = found;
    return true;
  }

  /// [지금 하기]. 저장했으면 카드를 거둔다.
  Future<Result<int?>> accept() async {
    final card = state;
    if (card == null) return const Ok(null);
    final result = await ref
        .read(planBlockRepositoryProvider)
        .takeRecommendation(
          taskId: card.taskId,
          start: card.span.start,
          end: card.span.end,
          reduceBlockId: card.reduceBlockId,
          restStart: card.rest?.start,
          restEnd: card.rest?.end,
          now: ref.read(clockProvider).now(),
        );
    if (result is Ok) state = null;
    return result;
  }

  /// [괜찮아요]. 그 빈 시간에는 다시 띄우지 않는다.
  void decline() {
    final card = state;
    if (card == null) return;
    _declined.add(card.span);
    state = null;
  }
}

// 긴급 과업 재배치안의 상태와 동작. docs/screens.md '02 홈', `domain/planner/urgent_replan.dart`, `domain/urgent_card.dart`.
//
// 할 일을 넣은 곳(직접 추가 폼은 저장 직후, LMS는 동기화 뒤, 06 AI 비서는 저장 뒤)이 [UrgentController.check]를 부르면
// 재배치안을 계산해 카드를 띄운다. [반영]은 [UrgentController.apply], [취소]는 [UrgentController.cancel]이다. 취소하면
// 할 일은 그대로이고 배치 엔진이 남은 빈 자리에만 제안으로 놓는다(모자라면 시간 부족 카드). 02 홈은
// `widgets/urgent_card.dart`로 그린다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/planner/urgent_replan.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/urgent_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 보이는 재배치안.
final class UrgentState {
  const UrgentState({
    required this.taskId,
    required this.plan,
    required this.card,
  });

  final int taskId;
  final UrgentPlan plan;
  final UrgentCard card;
}

/// 지금 보일 재배치안(없으면 null).
final urgentProvider = NotifierProvider<UrgentController, UrgentState?>(
  UrgentController.new,
);

/// 재배치안의 상태.
class UrgentController extends Notifier<UrgentState?> {
  @override
  UrgentState? build() => null;

  /// 할 일 [taskId]가 긴급인지 보고 재배치안을 띄운다. [saidUrgent]면 그 할 일을 급한 할 일로 저장한다. 띄웠으면
  /// true다. 폰 DB를 읽지 못하면 [Err]다.
  Future<Result<bool>> check(int taskId, {bool saidUrgent = false}) async {
    final clock = ref.read(clockProvider);
    final now = clock.now();
    final tasks = ref.read(taskRepositoryProvider);
    if (saidUrgent) {
      if (await tasks.setUrgent(taskId, true, now: now) case Err(
        :final error,
      )) {
        return Err(error);
      }
    }
    final settings = await ref.read(settingsRepositoryProvider).read();
    final boundary = switch (settings) {
      Ok(:final value) => value.dayBoundaryMin,
      Err() => Defaults.dayBoundaryMin,
    };
    final today = logicalDate(now, dayBoundaryMin: boundary);
    final last = DateTime(
      today.year,
      today.month,
      today.day + Defaults.planHorizonDays,
    );
    final schedule = await ref
        .read(scheduleRepositoryProvider)
        .read(
          start: logicalDayStart(today, dayBoundaryMin: boundary),
          end: logicalDayStart(last, dayBoundaryMin: boundary),
        );
    final entries = await tasks.read();
    final rules = await ref.read(rulesRepositoryProvider).read();
    switch ((schedule, entries, rules)) {
      case (Ok(value: final s), Ok(value: final list), Ok(value: final r)):
        final entry = list.where((e) => e.task.id == taskId).firstOrNull;
        if (entry == null) return const Ok(false);
        final plan = urgentPlan(
          entry: entry,
          saidUrgent: saidUrgent || entry.task.urgent,
          schedule: s,
          tasks: list,
          config: PlannerConfig.from(r),
          now: now,
          dayBoundaryMin: boundary,
        );
        final card = urgentCard(
          plan,
          entry,
          tasks: list,
          now: now,
          dayBoundaryMin: boundary,
        );
        if (card == null) return const Ok(false);
        state = UrgentState(taskId: taskId, plan: plan, card: card);
        return const Ok(true);
      case (Err(:final error), _, _) ||
          (_, Err(:final error), _) ||
          (_, _, Err(:final error)):
        return Err(error);
    }
  }

  /// [반영]. 반영했으면 카드를 거둔다(10초 되돌리기).
  Future<Result<bool>> apply() async {
    final current = state;
    if (current == null) return const Ok(false);
    final plan = current.plan;
    if (plan is! Rearrangement) {
      state = null;
      return const Ok(false);
    }
    final result = await ref
        .read(planBlockRepositoryProvider)
        .applyRearrangement(
          taskId: current.taskId,
          urgent: [for (final span in plan.urgent) (span.start, span.end)],
          moves: {
            for (final move in plan.moves)
              move.block.id: move.to == null
                  ? null
                  : (move.to!.start, move.to!.end),
          },
          now: ref.read(clockProvider).now(),
        );
    if (result is Ok) state = null;
    return result;
  }

  /// [취소]·[확인]. 할 일은 그대로이고 엔진이 남은 빈 자리에 제안으로 놓는다.
  void cancel() => state = null;
}

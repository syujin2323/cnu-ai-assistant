// 02 홈 '시간이 부족해요' 카드의 내용과 선택. docs/screens.md '시간 부족', `domain/shortage.dart`.
//
// 카드와 선택지 시트의 화면은 아직 없다(docs/decisions.md 2026-12-03 '06 밖의 화면은 화면 담당이 만들고 …'). 화면은
// [shortageCardProvider]를 그리고, 고르면 [applyShortageChoice]를 부른 뒤 결과로 토스트(10초 되돌리기)를 띄운다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/shortage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 지금 보일 시간 부족 카드. 배치 결과·할 일·설정·오늘 일정을 아직 읽지 못했거나 보일 것이 없으면 null이다.
///
/// 오늘 답하지 않은 끝난 블록이 있는 할 일은 건너뛴다(피드백 카드가 먼저 묻는다). 다른 일 미루기의 후보는 엔진의
/// 제안과 오늘의 확정 블록에서 찾는다.
final shortageCardProvider = Provider<ShortageCard?>((ref) {
  final plan = ref.watch(planControllerProvider);
  final tasks = ref.watch(taskEntriesProvider).value;
  final config = ref.watch(plannerConfigProvider);
  final settings = ref.watch(settingsProvider).value;
  final now = ref.watch(minuteClockProvider);
  if (plan == null || tasks == null || config == null || settings == null) {
    return null;
  }
  final boundary = settings.dayBoundaryMin;
  final today = logicalDate(now, dayBoundaryMin: boundary);
  final schedule = ref.watch(dayScheduleProvider(today)).value;
  if (schedule == null) return null;
  final blocks = schedule.planBlocks;
  return shortageCard(
    shortages: plan.shortages,
    ranked: plan.ranked,
    suggestions: plan.blocks,
    confirmed: [
      for (final block in blocks)
        if (block.status == PlanBlockStatus.confirmed) block,
    ],
    tasks: tasks,
    config: config,
    asking: {
      for (final block in blocks)
        if ((block.status == PlanBlockStatus.confirmed ||
                block.status == PlanBlockStatus.missed) &&
            block.answeredAt == null &&
            !block.endAt.isAfter(now))
          block.taskId,
    },
    now: now,
    dayBoundaryMin: boundary,
  );
});

/// [card]에서 [choice]를 고른다. 저장하면 다음 재계산이 다시 놓는다. 그사이 할 일이 없어졌거나 이미 골랐거나 그
/// 선택지가 카드에 없으면 false다.
Future<Result<bool>> applyShortageChoice(
  TaskRepository repository,
  ShortageCard card,
  ShortageChoice choice, {
  required DateTime now,
}) async {
  if (!card.options.any((option) => option.choice == choice)) {
    return const Ok(false);
  }
  return switch (choice) {
    ShortageChoice.night => repository.useNightWindow(
      card.taskId,
      fromDate: card.nightFrom,
      now: now,
    ),
    ShortageChoice.defer => repository.deferTask(
      card.deferTaskId!,
      untilDate: card.deferUntil!,
      now: now,
    ),
    ShortageChoice.partial => repository.setPartialGoal(
      card.taskId,
      card.partialGoalMin!,
      now: now,
    ),
  };
}

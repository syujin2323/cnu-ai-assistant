// 02 홈 알림 카드의 버튼과 칩. docs/screens.md '02 홈'의 알림 카드 표, `domain/home_notice_card.dart`.
//
// 버튼([NoticeAction])과 칩에 맞는 저장소를 부르고, 실제로 바뀌었으면 `HomeNoticeRepository.resolve`로 카드를 닫는다.
// 시트를 여는 버튼([옮기기]·[줄이기])은 시트에서 옮기거나 예상 시간을 바꿨을 때만 닫고, 그냥 닫으면 카드를 둔다.
// - [옮기기]: 마감 앞당김은 그 블록의 옮기기 시트, 일정 겹침(블록을 이미 뺐음)은 재계산이 다시 놓은 첫 제안 블록의
//   옮기기 시트이고, 제안이 없으면 오늘 남은 가장 가까운 빈 시간의 빈 시간에 놓기 시트(그 할 일을 놓았을 때 닫음).
// - [네, 끝났어요]: 끝낸 뒤 '얼마나 걸렸어요?'를 거친다.
// - 칩: '아직이에요'는 남은 시간을 더하고(`addExtraMin`), 제출 확인은 걸린 시간을 적고(`setActualMin`), 세 번 못 함의
//   [부분 목표]는 고른 만큼만 놓는다(`setPartialGoal`). 모두 10초 되돌리기다(카드는 닫힌 채로 둔다).
// 토스트 문구는 디자인 전 임시 문구다.
//
// 저장을 기다린 뒤에 쓸 것은 `ref`에서 먼저 읽어 둔다. 기다리는 사이 카드가 있던 화면이 닫히면 그 `ref`는 더 쓸 수
// 없기 때문이다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/home_notice_card.dart';
import 'package:cnu_ai_assistant/domain/models/home_notice.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/task_took.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/tasks/task_actions.dart';
import 'package:cnu_ai_assistant/features/today/block_actions.dart';
import 'package:cnu_ai_assistant/features/today/free_slot_actions.dart';
import 'package:cnu_ai_assistant/features/today/today_controller.dart';
import 'package:cnu_ai_assistant/features/today/recommend_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 칩이 무엇을 적는지.
enum NoticeMinutes {
  /// '아직이에요' 뒤의 남은 시간.
  extra,

  /// 제출 확인의 걸린 시간.
  took,

  /// 세 번 못 함의 부분 목표.
  partial,
}

/// 세 번 못 함 [부분 목표]의 칩(분, 임시): 30분·1시간·2시간 가운데 남은 작업 시간보다 짧은 것. 남은 시간을 모르면
/// 셋 다다.
List<int> partialGoalChoices(TaskEntry entry, PlannerConfig config) {
  final left = remainingWorkMin(entry, config);
  return [
    for (final minutes in const [30, 60, 120])
      if (left == null || minutes < left) minutes,
  ];
}

/// 칩을 골랐을 때의 토스트.
String noticeMinutesToast(String title, NoticeMinutes kind, int minutes) =>
    switch (kind) {
      NoticeMinutes.extra => '$title · ${durationText(minutes)} 더 놓을게요',
      NoticeMinutes.took => '$title · ${tookText(minutes)} 걸렸다고 기록했어요',
      NoticeMinutes.partial =>
        '$title · ${durationText(minutes)}만 놓고 부분으로 표시했어요',
    };

/// [card]의 버튼 [action]을 한다. 칩을 펴는 버튼('아직이에요', '부분 목표')은 화면이 칩을 펴고 이 함수를 부르지 않는다.
Future<void> runNoticeAction(
  BuildContext context,
  WidgetRef ref,
  NoticeCard card,
  NoticeAction action,
) async {
  final notice = card.notice;
  final resolve = _resolver(ref, notice);
  switch (action) {
    case NoticeAction.dismiss || NoticeAction.skip:
      await resolve();
    case NoticeAction.move:
      if (await _move(context, ref, notice)) await resolve();
    case NoticeAction.done:
      await _done(context, ref, notice, resolve);
    case NoticeAction.shrink:
      final before = _entry(ref, notice.taskId)?.task.estimateMin;
      await openTaskSheet(context, ref, notice.taskId);
      // 시트를 닫은 뒤의 예상 시간을 읽어야 하므로 화면이 남아 있을 때만 본다.
      if (!context.mounted) return;
      final after = _entry(ref, notice.taskId)?.task.estimateMin;
      if (after != before) await resolve();
    case NoticeAction.notYet || NoticeAction.partial:
      break;
  }
}

/// [card]의 칩이나 직접 입력으로 [minutes]를 골랐을 때.
Future<void> answerNoticeMinutes(
  WidgetRef ref,
  NoticeCard card,
  NoticeMinutes kind,
  int minutes,
) async {
  final notice = card.notice;
  final tasks = ref.read(taskRepositoryProvider);
  final toast = ref.read(toastControllerProvider.notifier);
  final now = ref.read(clockProvider).now();
  final resolve = _resolver(ref, notice);
  final title = _entry(ref, notice.taskId)?.task.title ?? '';
  final result = switch (kind) {
    NoticeMinutes.extra => await tasks.addExtraMin(
      notice.taskId,
      minutes,
      now: now,
    ),
    NoticeMinutes.took => await tasks.setActualMin(
      notice.taskId,
      minutes,
      now: now,
    ),
    NoticeMinutes.partial => await tasks.setPartialGoal(
      notice.taskId,
      minutes,
      now: now,
    ),
  };
  switch (result) {
    case Ok(value: true):
      await resolve();
      toast.show(noticeMinutesToast(title, kind, minutes), undoable: true);
    case Ok():
      // 할 일이 없어졌거나 이미 정했다. 카드만 닫는다.
      await resolve();
    case Err(:final error):
      appLog('notice_minutes_failed', area: 'today', data: errorLogData(error));
      toast.show(AppStrings.saveFailed);
  }
}

TaskEntry? _entry(WidgetRef ref, int taskId) => ref
    .read(taskEntriesProvider)
    .value
    ?.where((entry) => entry.task.id == taskId)
    .firstOrNull;

/// 카드 [notice]를 닫는 함수. 쓸 것을 지금 읽어 두므로 앞의 저장을 기다린 뒤에 불러도 된다.
Future<void> Function() _resolver(WidgetRef ref, HomeNotice notice) {
  final notices = ref.read(homeNoticeRepositoryProvider);
  final toast = ref.read(toastControllerProvider.notifier);
  final clock = ref.read(clockProvider);
  return () async {
    final result = await notices.resolve(notice.id, now: clock.now());
    if (result case Err(:final error)) {
      appLog('notice_resolve_failed', area: 'today', data: errorLogData(error));
      toast.show(AppStrings.saveFailed);
    }
  };
}

/// [네, 끝났어요]: 끝내고 '얼마나 걸렸어요?'를 거친 뒤 카드를 닫는다. 이미 끝낸 일이면 카드만 닫는다.
Future<void> _done(
  BuildContext context,
  WidgetRef ref,
  HomeNotice notice,
  Future<void> Function() resolve,
) async {
  final entry = _entry(ref, notice.taskId);
  if (entry == null) return resolve();
  final completedAt = ref.read(clockProvider).now();
  final blockEnd = runningBlockEnd(ref, notice.taskId);
  final toast = ref.read(toastControllerProvider.notifier);
  switch (await ref
      .read(taskRepositoryProvider)
      .complete(notice.taskId, now: completedAt)) {
    case Ok(value: true):
      await resolve();
      unawaited(offerRecommendation(ref, notice.taskId, blockEnd));
      if (context.mounted) {
        await afterTaskCompleted(context, ref, entry, completedAt: completedAt);
      }
    case Ok():
      await resolve();
    case Err(:final error):
      appLog('task_complete_failed', area: 'today', data: errorLogData(error));
      toast.show(AppStrings.saveFailed);
  }
}

/// [옮기기]. 옮기거나 놓았으면 true다.
Future<bool> _move(
  BuildContext context,
  WidgetRef ref,
  HomeNotice notice,
) async {
  final block = await _blockToMove(ref, notice);
  if (!context.mounted) return false;
  if (block != null) return openMoveSheet(context, ref, block);
  // 옮길 블록이 없으면(제안도 아직 없음) 오늘 남은 가장 가까운 빈 시간에 놓는다.
  final home = ref.read(todayHomeProvider).value;
  final now = ref.read(clockProvider).now();
  final gap = home?.free.where((span) => span.end.isAfter(now)).firstOrNull;
  if (gap == null) {
    ref.read(toastControllerProvider.notifier).show('오늘은 남은 빈 시간이 없어요');
    return false;
  }
  final placed = await openFreeSlotSheet(context, ref, gap);
  return placed == notice.taskId;
}

/// 옮길 블록: 마감 앞당김은 카드의 블록(아직 있으면), 일정 겹침은 그 할 일의 첫 앞으로의 제안 블록이다. 둘 다 없으면
/// 카드의 블록이 남아 있는 앞으로의 확정 블록일 때 그 블록이다.
Future<PlanBlock?> _blockToMove(WidgetRef ref, HomeNotice notice) async {
  final now = ref.read(clockProvider).now();
  final boundary =
      ref.read(settingsProvider).value?.dayBoundaryMin ??
      Defaults.dayBoundaryMin;
  final today = logicalDate(now, dayBoundaryMin: boundary);
  final last = DateTime(
    today.year,
    today.month,
    today.day + Defaults.planHorizonDays - 1,
  );
  final read = await ref
      .read(scheduleRepositoryProvider)
      .read(
        start: logicalDayStart(today, dayBoundaryMin: boundary),
        end: logicalDayEnd(last, dayBoundaryMin: boundary),
      );
  final blocks = switch (read) {
    Ok(:final value) => value.planBlocks,
    Err(:final error) => () {
      appLog(
        'notice_move_read_failed',
        area: 'today',
        data: errorLogData(error),
      );
      return const <PlanBlock>[];
    }(),
  };
  final ahead = [
    for (final block in blocks)
      if (block.taskId == notice.taskId && block.startAt.isAfter(now)) block,
  ]..sort((a, b) => a.startAt.compareTo(b.startAt));
  final own = ahead
      .where(
        (block) =>
            block.id == notice.blockId &&
            block.status == PlanBlockStatus.confirmed,
      )
      .firstOrNull;
  if (notice.kind == HomeNoticeKind.dueEarlier && own != null) return own;
  return ahead
          .where((block) => block.status == PlanBlockStatus.suggested)
          .firstOrNull ??
      own;
}

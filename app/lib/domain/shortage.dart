// 02 홈의 '시간이 부족해요' 카드와 선택지 시트에 보일 것. docs/screens.md '시간 부족', docs/architecture.md
// '도메인 기본값과 배치 엔진' 6번, docs/decisions.md 2026-12-03 '우선도와 실행 가능 검사를 두고 …'.
//
// 엔진이 다 놓지 못한 할 일([Shortage], 급한 순서) 가운데 가장 급한 하나만 보이고, 그 할 일에 답하지 않은 끝난
// 블록이 있으면 그 할 일은 건너뛴다. 선택지는 할 수 있는 것만 낸다.
// - 밤 시간 쓰기: 오늘부터 마감일까지 하루 창 끝을 01:00으로 늘린다(이미 골랐으면 없음).
// - 다른 일 미루기: 이 마감 전에 놓인 할 일 가운데 마감이 더 늦은 일에서, 중요도가 낮은 것, 그다음 덜 급한(엔진
//   순서가 뒤인) 것 하나를 이번 계획에서 뺀다(그 마감 다음 날부터 다시 놓음). 그런 일이 없으면 없음.
// - 부분 목표: 지금 들어가는 만큼만 놓고 '부분'으로 표시한다(이미 골랐거나 들어가는 것이 없으면 없음).
// 화면은 이 결과를 그리기만 하고, 고르면 `TaskRepository`의 `useNightWindow`·`deferTask`·`setPartialGoal`을
// 부른다(10초 되돌리기). 화면은 아직 없다(화면 담당). 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 시간 부족의 선택지.
enum ShortageChoice { night, defer, partial }

/// 선택지 하나.
final class ShortageOption {
  const ShortageOption({
    required this.choice,
    required this.label,
    required this.detail,
  });

  final ShortageChoice choice;

  /// '밤 시간 쓰기'·'다른 일 미루기'·'부분 목표'.
  final String label;

  /// 고르면 무엇이 바뀌는지 한 줄.
  final String detail;
}

/// '시간이 부족해요' 카드와 선택지 시트에 보일 것.
final class ShortageCard {
  const ShortageCard({
    required this.taskId,
    required this.title,
    required this.body,
    required this.options,
    required this.nightFrom,
    this.deferTaskId,
    this.deferUntil,
    this.partialGoalMin,
  });

  /// 시간이 모자란 할 일.
  final int taskId;

  /// '시간이 부족해요'.
  final String title;

  /// '{제목} · 마감 전 빈 시간이 {N} 모자라요'.
  final String body;

  /// 할 수 있는 선택지(밤 시간 쓰기 → 다른 일 미루기 → 부분 목표 순서).
  final List<ShortageOption> options;

  /// 밤 시간 쓰기를 고르면 적을 날(`YYYY-MM-DD`, 오늘).
  final String nightFrom;

  /// 다른 일 미루기로 뺄 할 일과 다시 놓기 시작하는 날(`YYYY-MM-DD`).
  final int? deferTaskId;
  final String? deferUntil;

  /// 부분 목표로 적을 분(지금 들어가는 만큼).
  final int? partialGoalMin;
}

/// 지금 보일 시간 부족 카드. 없으면 null이다.
///
/// [shortages]·[ranked]·[suggestions]는 배치 엔진의 마지막 결과(`planControllerProvider`)이고, [confirmed]는 앞으로의
/// 확정 블록, [asking]은 답하지 않은 끝난 블록이 있는 할 일 id다.
ShortageCard? shortageCard({
  required List<Shortage> shortages,
  required List<int> ranked,
  required List<BlockDraft> suggestions,
  required List<PlanBlock> confirmed,
  required List<TaskEntry> tasks,
  required PlannerConfig config,
  required Set<int> asking,
  required DateTime now,
  required int dayBoundaryMin,
}) {
  final byId = {for (final entry in tasks) entry.task.id: entry};
  for (final shortage in shortages) {
    final entry = byId[shortage.taskId];
    if (entry == null || !entry.isRemaining) continue;
    if (asking.contains(shortage.taskId)) continue;
    final task = entry.task;
    final options = <ShortageOption>[];
    final nightFrom = isoDate(logicalDate(now, dayBoundaryMin: dayBoundaryMin));
    if (task.nightWindowFrom == null) {
      options.add(
        const ShortageOption(
          choice: ShortageChoice.night,
          label: '밤 시간 쓰기',
          detail: '마감일까지 밤 1시까지도 놓아요',
        ),
      );
    }
    final victim = _deferCandidate(
      shortage,
      ranked: ranked,
      suggestions: suggestions,
      confirmed: confirmed,
      byId: byId,
      now: now,
    );
    final dueDay = logicalDate(shortage.dueAt, dayBoundaryMin: dayBoundaryMin);
    final deferUntil = isoDate(
      DateTime(dueDay.year, dueDay.month, dueDay.day + 1),
    );
    if (victim != null) {
      options.add(
        ShortageOption(
          choice: ShortageChoice.defer,
          label: '다른 일 미루기',
          detail: '${withJosa(victim.task.title, Josa.eulReul)} 이번 계획에서 빼요',
        ),
      );
    }
    final remaining = remainingWorkMin(entry, config);
    final fits = remaining == null ? 0 : remaining - shortage.missingMin;
    final canPartial = task.partialGoalMin == null && fits > 0;
    if (canPartial) {
      options.add(
        ShortageOption(
          choice: ShortageChoice.partial,
          label: '부분 목표',
          detail: '${durationText(fits)}만 놓고 부분으로 표시해요',
        ),
      );
    }
    return ShortageCard(
      taskId: task.id,
      title: '시간이 부족해요',
      body:
          '${task.title} · 마감 전 빈 시간이 '
          '${durationText(shortage.missingMin)} 모자라요',
      options: List.unmodifiable(options),
      nightFrom: nightFrom,
      deferTaskId: victim?.task.id,
      deferUntil: victim == null ? null : deferUntil,
      partialGoalMin: canPartial ? fits : null,
    );
  }
  return null;
}

/// 다른 일 미루기로 뺄 할 일: [shortage]의 마감 전에 지금 뒤 블록(제안·확정)이 놓인 할 일 가운데 마감이 더 늦은
/// 남은 일에서, 중요도가 낮은 것 → 엔진 순서가 뒤인 것 → 마감이 늦은 것.
TaskEntry? _deferCandidate(
  Shortage shortage, {
  required List<int> ranked,
  required List<BlockDraft> suggestions,
  required List<PlanBlock> confirmed,
  required Map<int, TaskEntry> byId,
  required DateTime now,
}) {
  final placed = <int>{
    for (final block in suggestions)
      if (block.startAt.isBefore(shortage.dueAt) && block.endAt.isAfter(now))
        block.taskId,
    for (final block in confirmed)
      if (block.status == PlanBlockStatus.confirmed &&
          block.startAt.isBefore(shortage.dueAt) &&
          block.startAt.isAfter(now))
        block.taskId,
  };
  final candidates = [
    for (final id in placed)
      if (byId[id] case final entry?
          when entry.isRemaining &&
              entry.task.deferredUntil == null &&
              (entry.task.dueAt?.isAfter(shortage.dueAt) ?? false))
        entry,
  ];
  if (candidates.isEmpty) return null;
  int order(int id) {
    final index = ranked.indexOf(id);
    return index < 0 ? ranked.length : index;
  }

  candidates.sort((a, b) {
    final byImportance = taskLevelsOf(a).importance.index
        .compareTo(taskLevelsOf(b).importance.index);
    if (byImportance != 0) return byImportance;
    final byOrder = order(b.task.id).compareTo(order(a.task.id));
    if (byOrder != 0) return byOrder;
    return b.task.dueAt!.compareTo(a.task.dueAt!);
  });
  return candidates.first;
}

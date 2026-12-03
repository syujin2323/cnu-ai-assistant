// 긴급 과업의 재배치안. docs/decisions.md 2026-12-03 '조기 완료 추천 카드와 긴급 과업 재배치안을 둔다', '기획 답변에
// 없어 구현 전에 정한 것'.
//
// 긴급: 마감이 48시간 안이고(사용자가 급하다고 했으면 이 조건은 보지 않음), 확정 블록을 옮기지 않으면 마감 직전 15분
// 전까지 남은 시간을 다 놓을 수 없는 할 일이다. 빈 자리만으로 들어가면 재배치안을 내지 않는다(배치 엔진의 긴급 완화
// 규칙이 제안으로 놓음).
// 재배치안(목표: 마감을 넘기는 할 일 수를 가장 적게, 그다음 옮기는 확정 블록 수를 가장 적게):
// 1. 긴급 과업을 마감 전 빈 자리(제안 블록 자리 포함)에 먼저 놓는다.
// 2. 모자라면 마감 전의 확정 블록 가운데 마감이 가장 늦은 할 일의 블록부터 하나씩 비운다. 사용자가 손으로 옮기거나
//    직접 놓은 블록(`source` manual)과 하는 중인 블록은 비우지 않는다. 다 들어가면 필요 없어진 비움은 되돌린다.
// 3. 비운 블록은 통째로 그 할 일 마감 전(되도록 마감 12시간 전)의 가장 이른 다른 빈 자리로 옮긴다. 자리가 없으면 마감
//    넘김(`to` null)이고 [반영]하면 지운다(그 할 일은 시간 부족으로 드러남).
// 블록 사이 15분, 한 번에 최대 120분, 최소 조각(25분, 영상·퀴즈 10분)을 지킨다. 긴급 과업의 조각에는 하루 2조각
// 한도와 여유분 20%를 적용하지 않는다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/free_slots.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/placement.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';

/// 옮길 확정 블록 하나.
final class BlockMove {
  const BlockMove({required this.block, required this.to});

  final PlanBlock block;

  /// 옮길 자리. null이면 그 할 일 마감 전에 옮길 자리가 없다(마감 넘김).
  final TimeSpan? to;
}

/// 긴급 판정과 재배치안.
sealed class UrgentPlan {
  const UrgentPlan();
}

/// 긴급이 아니다(마감이 멀거나, 빈 자리만으로 들어가거나, 남은 시간이 없음).
final class NotUrgent extends UrgentPlan {
  const NotUrgent();
}

/// 긴급인데 옮길 수 있는 확정 블록이 없다. 빈 자리에만 놓고 [missingMin]이 모자란다.
final class NoMovable extends UrgentPlan {
  const NoMovable(this.missingMin);

  final int missingMin;
}

/// 재배치안.
final class Rearrangement extends UrgentPlan {
  Rearrangement({
    required List<TimeSpan> urgent,
    required List<BlockMove> moves,
    required this.missingMin,
  }) : urgent = List.unmodifiable(urgent),
       moves = List.unmodifiable(moves);

  /// 긴급 과업을 놓을 자리(시작 순서).
  final List<TimeSpan> urgent;

  /// 옮길 확정 블록(비운 순서).
  final List<BlockMove> moves;

  /// 옮겨도 모자라는 시간(분). 0이면 다 들어간다.
  final int missingMin;
}

/// [entry]의 긴급 판정과 재배치안. [saidUrgent]면 마감 48시간 조건을 보지 않는다. [schedule]은 오늘부터 배치 지평까지의
/// 일정(옮길 블록의 새 자리를 찾을 날 포함), [tasks]는 할 일 목록이다.
UrgentPlan urgentPlan({
  required TaskEntry entry,
  required bool saidUrgent,
  required Schedule schedule,
  required List<TaskEntry> tasks,
  required PlannerConfig config,
  required DateTime now,
  required int dayBoundaryMin,
}) {
  final task = entry.task;
  final dueAt = task.dueAt;
  if (dueAt == null || !entry.isRemaining) return const NotUrgent();
  final start = roundUpToFive(now);
  if (!saidUrgent &&
      dueAt.isAfter(
        start.add(const Duration(hours: Defaults.urgentWindowHours)),
      )) {
    return const NotUrgent();
  }
  final work = remainingWorkMin(entry, config);
  if (work == null) return const NotUrgent();
  final confirmedMine = schedule.planBlocks
      .where(
        (b) =>
            b.taskId == task.id &&
            b.status == PlanBlockStatus.confirmed &&
            b.endAt.isAfter(start),
      )
      .fold<int>(
        0,
        (sum, b) =>
            sum + b.endAt.difference(_later(b.startAt, start)).inMinutes,
      );
  final need = work - confirmedMine;
  if (need <= 0) return const NotUrgent();
  final hardEnd = dueAt.subtract(
    const Duration(minutes: Defaults.urgentDueGapMin),
  );
  if (!hardEnd.isAfter(start)) return NoMovable(need);
  final minChunk = minChunkMinFor(task.kind);

  final days = _days(
    start,
    _lastDay(schedule, hardEnd, dayBoundaryMin),
    dayBoundaryMin,
  );
  final free = <TimeSpan>[];
  for (final day in days) {
    free.addAll(
      dayAvailability(
        day,
        schedule: schedule,
        config: config,
        dayBoundaryMin: dayBoundaryMin,
      ).free,
    );
  }
  final study = [
    for (final b in schedule.planBlocks)
      if (b.status == PlanBlockStatus.confirmed ||
          b.status == PlanBlockStatus.done)
        b,
  ];
  final window = TimeSpan(start, hardEnd);

  List<TimeSpan> fit(Set<int> removed) {
    final open = mergeSpans([
      for (final span in free) ?span.intersection(window),
      for (final b in study)
        if (removed.contains(b.id))
          ?TimeSpan(b.startAt, b.endAt).intersection(window),
    ]);
    final blocked = withBlockGap([
      for (final b in study)
        if (!removed.contains(b.id)) TimeSpan(b.startAt, b.endAt),
    ]);
    return _greedy(open, blocked, need, minChunk, config.maxBlockMin);
  }

  int total(List<TimeSpan> spans) =>
      spans.fold(0, (sum, span) => sum + span.minutes);

  final direct = fit(const {});
  if (total(direct) >= need) return const NotUrgent();

  DateTime dueOf(int taskId) =>
      tasks.where((e) => e.task.id == taskId).firstOrNull?.task.dueAt ??
      DateTime(9999);
  final movable =
      [
        for (final b in schedule.planBlocks)
          if (b.status == PlanBlockStatus.confirmed &&
              b.source == BlockSource.auto &&
              b.taskId != task.id &&
              b.startAt.isAfter(now) &&
              b.startAt.isBefore(hardEnd))
            b,
      ]..sort((a, b) {
        final byDue = dueOf(b.taskId).compareTo(dueOf(a.taskId));
        return byDue != 0 ? byDue : b.startAt.compareTo(a.startAt);
      });
  if (movable.isEmpty) return NoMovable(need - total(direct));

  final removed = <int>{};
  var placed = direct;
  for (final b in movable) {
    removed.add(b.id);
    placed = fit(removed);
    if (total(placed) >= need) break;
  }
  // 필요 없어진 비움은 되돌린다(먼저 비운 것부터).
  final best = total(placed);
  for (final b in movable.where((b) => removed.contains(b.id)).toList()) {
    final without = {...removed}..remove(b.id);
    final tried = fit(without);
    if (total(tried) >= best) {
      removed.remove(b.id);
      placed = tried;
    }
  }
  if (removed.isEmpty) return const NotUrgent();

  // 비운 블록마다 그 할 일 마감 전의 가장 이른 다른 자리를 찾는다.
  final taken = [...placed];
  final moves = <BlockMove>[];
  for (final b in movable.where((b) => removed.contains(b.id))) {
    final length = b.endAt.difference(b.startAt).inMinutes;
    final ownerDue = dueOf(b.taskId);
    final soft = ownerDue.subtract(
      const Duration(minutes: Defaults.deadlineSlackMin),
    );
    final limit = soft.isAfter(start.add(Duration(minutes: length)))
        ? soft
        : ownerDue;
    final ownerDays = _days(
      start,
      _lastDay(schedule, limit, dayBoundaryMin),
      dayBoundaryMin,
    );
    final ownerFree = <TimeSpan>[
      for (final day in ownerDays)
        ...dayAvailability(
          day,
          schedule: schedule,
          config: config,
          dayBoundaryMin: dayBoundaryMin,
        ).free,
    ];
    final blocked = withBlockGap([
      for (final s in study)
        if (!removed.contains(s.id)) TimeSpan(s.startAt, s.endAt),
      ...taken,
    ]);
    TimeSpan? to;
    for (final span in mergeSpans([
      for (final f in ownerFree) ?f.intersection(TimeSpan(start, limit)),
    ])) {
      for (final segment in subtractSpans(span, blocked)) {
        final from = roundUpToFive(segment.start);
        if (segment.end.difference(from).inMinutes >= length) {
          to = TimeSpan(from, from.add(Duration(minutes: length)));
          break;
        }
      }
      if (to != null) break;
    }
    if (to != null) taken.add(to);
    moves.add(BlockMove(block: b, to: to));
  }
  return Rearrangement(
    urgent: placed,
    moves: moves,
    missingMin: math.max(0, need - total(placed)),
  );
}

/// [open] 빈 구간에 [need]분을 앞에서부터 놓는다(블록 사이 15분, 조각은 [minChunk]–[maxBlock]분).
List<TimeSpan> _greedy(
  List<TimeSpan> open,
  List<TimeSpan> blocked,
  int need,
  int minChunk,
  int maxBlock,
) {
  final placed = <TimeSpan>[];
  var left = need;
  for (final span in open) {
    for (final segment in subtractSpans(span, blocked)) {
      var from = roundUpToFive(segment.start);
      if (placed.isNotEmpty) {
        final gapEnd = placed.last.end.add(
          const Duration(minutes: Defaults.blockGapMin),
        );
        if (from.isBefore(gapEnd)) from = roundUpToFive(gapEnd);
      }
      while (left > 0) {
        final room = segment.end.difference(from).inMinutes;
        final chunk = math.min(left, math.min(room, maxBlock));
        if (chunk <= 0 || (chunk < minChunk && chunk != left)) break;
        final piece = TimeSpan(from, from.add(Duration(minutes: chunk)));
        placed.add(piece);
        left -= chunk;
        from = roundUpToFive(
          piece.end.add(const Duration(minutes: Defaults.blockGapMin)),
        );
      }
      if (left <= 0) return placed;
    }
  }
  return placed;
}

/// [start]의 논리적 하루부터 [last]까지의 날짜.
List<DateTime> _days(DateTime start, DateTime last, int dayBoundaryMin) {
  final first = logicalDate(start, dayBoundaryMin: dayBoundaryMin);
  return [
    for (
      var day = first;
      !day.isAfter(last);
      day = DateTime(day.year, day.month, day.day + 1)
    )
      day,
  ];
}

/// [until]이 든 논리적 하루(일정을 읽은 범위 안으로 자르지는 않음).
DateTime _lastDay(Schedule schedule, DateTime until, int dayBoundaryMin) =>
    logicalDate(until, dayBoundaryMin: dayBoundaryMin);

DateTime _later(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

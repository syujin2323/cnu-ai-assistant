// 조기 완료 추천 카드. docs/decisions.md 2026-12-03 '조기 완료 추천 카드와 긴급 과업 재배치안을 둔다'.
//
// 할 일을 블록 끝보다 20분 이상 일찍 끝내면([finishedEarly]) 02 홈 맨 위(피드백 카드 자리)에 다음 일을 권한다.
// - 쓸 시간: 지금(5분 단위로 올림)부터 다음 일정·확정 블록이 시작하기 15분 전(또는 공부 가능한 시간대 끝)까지.
//   25분 이상일 때 띄우고, 권할 일이 영상·퀴즈뿐이면 10분부터다.
// - 후보: 주간 리스트(그 순서) → 마감이 있는 다른 할 일(엔진 순서) → 마감 없는 할 일. 남은 시간보다 긴 일은 그만큼만
//   권한다. 권할 일이 없으면 띄우지 않는다.
// - [지금 하기]: 지금부터 확정 블록을 만들고 같은 할 일의 가장 늦은 미래 블록을 같은 길이만큼 줄이거나 지우며, 비운
//   구간을 그날 끝까지 쉬는 시간으로 둔다(`PlanBlockRepository.takeRecommendation`).
// - 이점(위에서부터 맞는 하나): 줄어드는 블록이 토·일·공휴일이면 '{요일} 블록 {N}분이 비어요', 마감이 72시간
//   안이면 '마감 여유가 {N}분 늘어요', 줄어드는 블록이 있는 날이 그날 한도를 넘고 있었으면 '{요일} 계획이 {N}분
//   줄어요'.
// - 하루 세 번까지, [괜찮아요]를 누른 빈 시간에는 다시 띄우지 않는다(부르는 쪽이 센다).
// 화면은 아직 없다(화면 담당). 문구는 디자인 전 임시 문구다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/holidays.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/placement.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 일찍 끝냈다고 보는, 블록 끝까지 남은 시간(분).
const int earlyFinishMin = 20;

/// 다음 일정 앞에 비우는 시간(분).
const int recommendGapMin = 15;

/// 하루에 띄우는 최대 횟수.
const int recommendPerDay = 3;

/// 마감 여유를 이점으로 보이는 마감 범위(시간).
const int recommendDueHours = 72;

/// 블록 끝([blockEnd])보다 20분 이상 일찍([now]) 끝냈는지.
bool finishedEarly(DateTime blockEnd, DateTime now) =>
    blockEnd.difference(now).inMinutes >= earlyFinishMin;

/// 추천 카드.
final class Recommendation {
  const Recommendation({
    required this.taskId,
    required this.span,
    required this.title,
    this.benefit,
    this.reduceBlockId,
    this.rest,
  });

  /// 권하는 할 일.
  final int taskId;

  /// [지금 하기]를 누르면 놓을 자리(지금부터).
  final TimeSpan span;

  /// 첫 줄('다음 일정까지 50분 남았어요. 데과 레포트 40분 할까요?').
  final String title;

  /// 둘째 줄(이점, 없으면 null).
  final String? benefit;

  /// 줄이거나 지울 같은 할 일의 가장 늦은 미래 확정 블록(`plan_blocks.id`). 제안 블록뿐이면 null이고, 다음 재계산이
  /// 남은 시간에 맞춰 다시 놓는다.
  final int? reduceBlockId;

  /// 비운 구간(그날 끝까지 쉬는 시간으로 둠). 줄일 블록이 없으면 null이다.
  final TimeSpan? rest;
}

/// 지금 권할 카드. 없으면 null이다.
///
/// [free]는 오늘의 빈 구간(`DayAvailability.free`), [blocks]는 앞으로의 블록(확정·제안), [plan]은 배치 엔진의 마지막
/// 결과, [finishedTaskId]는 방금 끝낸 할 일, [shownToday]는 오늘 띄운 수, [declined]는 [괜찮아요]를 누른 빈 시간,
/// [overloadedDays]는 그날 한도를 넘고 있는 날(논리적 하루의 날짜)이다.
Recommendation? recommendNow({
  required DateTime now,
  required List<TimeSpan> free,
  required List<PlanBlock> blocks,
  required PlanResult? plan,
  required List<TaskEntry> tasks,
  required PlannerConfig config,
  required int finishedTaskId,
  required int dayBoundaryMin,
  int shownToday = 0,
  List<TimeSpan> declined = const [],
  Set<DateTime> overloadedDays = const {},
}) {
  if (shownToday >= recommendPerDay) return null;
  final start = roundUpToFive(now);
  final window = free
      .where((span) => !span.start.isAfter(start) && span.end.isAfter(start))
      .firstOrNull;
  if (window == null) return null;
  final end = window.end.subtract(const Duration(minutes: recommendGapMin));
  final length = end.difference(start).inMinutes;
  if (length < Defaults.minLightChunkMin) return null;
  if (declined.any((span) => span.contains(start))) return null;

  final byId = {for (final entry in tasks) entry.task.id: entry};
  final weekIds = [
    for (final entry in plan?.week?.entries ?? const []) entry.taskId,
  ];
  final ranked = plan?.ranked ?? const <int>[];
  final order = <int>[
    ...weekIds,
    ...ranked.where((id) => !weekIds.contains(id)),
    for (final entry in tasks)
      if (entry.task.dueAt == null) entry.task.id,
  ];
  for (final id in order) {
    if (id == finishedTaskId) continue;
    final entry = byId[id];
    if (entry == null || !entry.isRemaining) continue;
    final work = remainingWorkMin(entry, config);
    if (work == null || work <= 0) continue;
    final light =
        entry.task.kind == TaskKind.video || entry.task.kind == TaskKind.quiz;
    final need = light ? Defaults.minLightChunkMin : Defaults.minChunkMin;
    if (length < need) continue;
    final minutes = math.min(length, work);
    if (minutes < need && minutes != work) continue;
    final span = TimeSpan(start, start.add(Duration(minutes: minutes)));

    // 같은 할 일의 가장 늦은 미래 블록(확정 먼저, 없으면 제안)을 줄인다.
    final future = [
      for (final block in blocks)
        if (block.taskId == id &&
            block.startAt.isAfter(span.end) &&
            (block.status == PlanBlockStatus.confirmed ||
                block.status == PlanBlockStatus.suggested))
          block,
    ]..sort((a, b) => b.startAt.compareTo(a.startAt));
    final latestConfirmed = future
        .where((b) => b.status == PlanBlockStatus.confirmed)
        .firstOrNull;
    final reduced = latestConfirmed ?? future.firstOrNull;
    TimeSpan? rest;
    if (reduced != null) {
      final cut = math.min(
        minutes,
        reduced.endAt.difference(reduced.startAt).inMinutes,
      );
      rest = TimeSpan(
        reduced.endAt.subtract(Duration(minutes: cut)),
        reduced.endAt,
      );
    }
    return Recommendation(
      taskId: id,
      span: span,
      title:
          '다음 일정까지 ${durationText(length)} 남았어요. '
          '${entry.task.title} ${durationText(minutes)} 할까요?',
      benefit: _benefit(
        entry,
        rest,
        now: now,
        dayBoundaryMin: dayBoundaryMin,
        overloadedDays: overloadedDays,
      ),
      reduceBlockId: latestConfirmed?.id,
      rest: rest,
    );
  }
  return null;
}

String? _benefit(
  TaskEntry entry,
  TimeSpan? rest, {
  required DateTime now,
  required int dayBoundaryMin,
  required Set<DateTime> overloadedDays,
}) {
  if (rest != null) {
    final day = logicalDate(rest.start, dayBoundaryMin: dayBoundaryMin);
    final weekend =
        day.weekday == DateTime.saturday ||
        day.weekday == DateTime.sunday ||
        holidayName(day) != null;
    if (weekend) {
      return '${weekdayText(day.weekday)}요일 블록 '
          '${durationText(rest.minutes)}이 비어요';
    }
  }
  final dueAt = entry.task.dueAt;
  final minutes = rest?.minutes;
  if (dueAt != null &&
      minutes != null &&
      !dueAt.isAfter(now.add(const Duration(hours: recommendDueHours)))) {
    return '마감 여유가 ${durationText(minutes)} 늘어요';
  }
  if (rest != null) {
    final day = logicalDate(rest.start, dayBoundaryMin: dayBoundaryMin);
    if (overloadedDays.contains(day)) {
      return '${weekdayText(day.weekday)}요일 계획이 '
          '${durationText(rest.minutes)} 줄어요';
    }
  }
  return null;
}

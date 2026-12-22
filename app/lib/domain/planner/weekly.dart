// 주간 리스트의 계산. docs/decisions.md 2026-12-03 '주간 리스트는 앱을 열 때와 데이터가 바뀔 때 놓아 보고 뽑는다',
// '기획 답변에 없어 구현 전에 정한 것'.
//
// 주는 월요일의 하루 경계(기본 04:00)에 시작한다. 할 일마다 이번 주 분량을 정하고, 배치 엔진(`plan_range.dart`)이
// 고정 → 필수 → 우선도 순서로 이번 주에 놓아 본다. 들어간 할 일과 분량이 주간 리스트다(따로 저장하지 않음).
// - 필수: 마감이 이번 주이거나, 이번 주에 해야 하는 양 R > 0. R = 남은 시간 − 0.5 × (다음 주 시작부터 마감 12시간
//   전까지의 가용 시간).
// - 이번 주 분량 = max(R, 남은 시간 ÷ 마감까지 남은 주 수)를 30분 단위로 올린 값(남은 시간을 넘지 않음). 마감이 이번
//   주면 남은 시간 전부다. 다음 주로 남는 양이 최소 조각보다 짧으면 전부 이번 주로 넣는다.
// - 남은 시간은 주 시작 기준이다(지금 남은 시간 + 이번 주에 한 시간). 주중에 다시 뽑아도 분량이 불어나지 않는다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';

/// 이번 주 분량을 올리는 단위(분).
const int weekQuotaStepMin = 30;

/// 다음 주 뒤의 가용 시간을 셀 때 보는 최대 주 수.
const int weekFutureMaxWeeks = 8;

/// [now]가 속한 주의 월요일(논리적 하루의 날짜).
DateTime weekMonday(DateTime now, {required int dayBoundaryMin}) {
  final today = logicalDate(now, dayBoundaryMin: dayBoundaryMin);
  return DateTime(today.year, today.month, today.day - (today.weekday - 1));
}

/// 할 일 하나의 이번 주 분량.
final class WeekQuota {
  const WeekQuota({required this.quotaMin, required this.required});

  /// 이번 주 분량(분, 이번 주에 이미 한 시간 포함).
  final int quotaMin;

  /// 필수인지(마감이 이번 주이거나 R > 0).
  final bool required;

  @override
  bool operator ==(Object other) =>
      other is WeekQuota &&
      other.quotaMin == quotaMin &&
      other.required == required;

  @override
  int get hashCode => Object.hash(quotaMin, required);

  @override
  String toString() => 'WeekQuota($quotaMin, required: $required)';
}

/// 이번 주 분량. [remainingMin]은 주 시작 기준 남은 시간(분), [dueInWeek]는 마감이 이번 주(다음 월요일 하루 경계
/// 전)인지, [weeksLeft]는 이번 주를 포함해 마감까지 남은 주 수(1 이상), [futureAvailableMin]은 다음 주 시작부터
/// 마감 12시간 전까지의 가용 시간(분)이다.
WeekQuota weekQuota({
  required int remainingMin,
  required bool dueInWeek,
  required int weeksLeft,
  required int futureAvailableMin,
}) {
  if (remainingMin <= 0) return const WeekQuota(quotaMin: 0, required: false);
  if (dueInWeek) return WeekQuota(quotaMin: remainingMin, required: true);
  final needed = remainingMin - futureAvailableMin ~/ 2;
  final even = (remainingMin / math.max(1, weeksLeft)).ceil();
  var quota = math.max(needed, even);
  quota = (quota / weekQuotaStepMin).ceil() * weekQuotaStepMin;
  quota = math.min(quota, remainingMin);
  if (remainingMin - quota < Defaults.minChunkMin) quota = remainingMin;
  return WeekQuota(quotaMin: quota, required: needed > 0);
}

/// 이번 주를 포함해 [dueDate](마감이 든 논리적 하루)까지 남은 주 수. [monday]는 이번 주 월요일이다.
int weeksLeftUntil(DateTime dueDate, {required DateTime monday}) {
  final days = DateTime.utc(
    dueDate.year,
    dueDate.month,
    dueDate.day,
  ).difference(DateTime.utc(monday.year, monday.month, monday.day)).inDays;
  return math.max(1, days ~/ 7 + 1);
}

/// 주간 리스트의 할 일 하나.
final class WeekEntry {
  const WeekEntry({
    required this.taskId,
    required this.quotaMin,
    required this.doneMin,
    required this.plannedMin,
    required this.required,
    required this.pinned,
  });

  final int taskId;

  /// 이번 주 분량(분, 이번 주에 이미 한 시간 포함).
  final int quotaMin;

  /// 이번 주에 한 시간(분, 완료 블록).
  final int doneMin;

  /// 이번 주에 놓인 시간(분, 제안과 아직 끝나지 않은 확정 블록).
  final int plannedMin;

  /// 필수(마감이 이번 주이거나 이번 주에 해야 하는 양이 있음).
  final bool required;

  /// 사용자가 이번 주에 넣은 할 일(고정).
  final bool pinned;
}

/// 이번 주 주간 리스트.
final class WeekPlan {
  WeekPlan({
    required this.monday,
    required List<WeekEntry> entries,
    required this.availableMin,
    required this.overloadMin,
  }) : entries = List.unmodifiable(entries);

  /// 이번 주 월요일(논리적 하루의 날짜).
  final DateTime monday;

  /// 고정 → 필수 → 우선도 순서.
  final List<WeekEntry> entries;

  /// 오늘(지금 뒤)부터 일요일까지 보통 할 일에 쓸 수 있는 시간(분, 날마다 빈 시간 × 0.8).
  final int availableMin;

  /// 필수 할 일이 이번 주에 다 들어가지 못하는 시간(분, 과부하). 0이면 과부하가 아니다.
  final int overloadMin;

  /// 이번 주 분량의 합(분).
  int get quotaMin => entries.fold(0, (sum, entry) => sum + entry.quotaMin);

  /// 이번 주에 한 시간의 합(분, 할 일마다 분량까지만).
  int get doneMin => entries.fold(
    0,
    (sum, entry) => sum + math.min(entry.doneMin, entry.quotaMin),
  );
}

/// 이번 주에 넣기 전([before])과 넣은 뒤([after])의 주간 리스트를 견줘, 이번 주에 놓이는 시간이 줄어든 할 일과 줄어든
/// 분(줄어든 것이 큰 것부터). 넣은 할 일([addedTaskId])은 뺀다. 넣기 확인 카드의 '{새 할 일}을 넣으면 {할 일}
/// 1시간이 다음 주로 밀려요'에 쓴다(docs/decisions.md 2026-12-03 '주간 리스트는 …').
List<({int taskId, int minutes})> pushedByPin(
  WeekPlan before,
  WeekPlan after, {
  required int addedTaskId,
}) {
  final now = {for (final e in after.entries) e.taskId: e.plannedMin};
  final pushed = [
    for (final e in before.entries)
      if (e.taskId != addedTaskId && e.plannedMin > (now[e.taskId] ?? 0))
        (taskId: e.taskId, minutes: e.plannedMin - (now[e.taskId] ?? 0)),
  ]..sort((a, b) => b.minutes.compareTo(a.minutes));
  return pushed;
}

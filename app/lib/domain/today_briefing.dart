// '오늘의 브리핑' 시트의 네 줄. docs/screens.md '오늘의 브리핑', docs/decisions.md 2026-12-03 '상단 바 브리핑
// 버튼은 '오늘의 브리핑' 시트를 열고 01 계획은 유지한다'.
//
// AI 없이 오늘(논리적 하루)의 시간표 항목·빈 시간·할 일로 계산한다. 남은 일정 수는 02 홈의 `eventsLeft`와, 다음
// 일정은 02 홈 이번 주 카드([pickNextItem])와, 빈 시간은 02 홈의 빈 시간과 같은 값을 써서 화면끼리 숫자가 어긋나지
// 않게 한다.

import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';

/// 가장 급한 할 일: 제목과 마감까지 남은 날(`dueDayOffset`, 0이면 오늘).
typedef UrgentTask = ({String title, int days});

/// '오늘의 브리핑' 시트가 보이는 것.
final class TodayBriefing {
  const TodayBriefing({
    required this.eventsLeft,
    required this.urgent,
    required this.next,
    required this.freeLeftMin,
  });

  /// 남은 일정 수: 지금 하거나 지금 뒤에 있는 수업(휴강 제외)·일정·고정 일정.
  final int eventsLeft;

  /// 가장 급한 할 일. 없으면 null이다.
  final UrgentTask? urgent;

  /// 다음 일정. 없으면 null이다.
  final NextItem? next;

  /// 오늘 지금 뒤에 남은 빈 시간(분).
  final int freeLeftMin;
}

/// 오늘의 브리핑을 계산한다. [items]·[free]·[courseNames]는 02 홈과 같은 오늘의 값이고, [eventsLeft]는 02 홈이
/// 센 남은 일정 수를 그대로 받는다.
TodayBriefing todayBriefing({
  required DateTime now,
  required int dayBoundaryMin,
  required int eventsLeft,
  required List<DayItem> items,
  required List<TimeSpan> free,
  required Map<int, String> courseNames,
  required List<TaskEntry> tasks,
}) {
  return TodayBriefing(
    eventsLeft: eventsLeft,
    urgent: pickUrgentTask(tasks, now: now, dayBoundaryMin: dayBoundaryMin),
    next: pickNextItem(items, now: now, courseNames: courseNames),
    freeLeftMin: freeMinutesAfter(free, now),
  );
}

/// 남은 할 일(`isRemaining`) 가운데 마감이 [now] 뒤이고 가장 이른 것. 마감이 같으면 id가 작은 것이다. 마감이
/// 지난 할 일과 마감이 없는 할 일은 고르지 않는다.
UrgentTask? pickUrgentTask(
  List<TaskEntry> tasks, {
  required DateTime now,
  required int dayBoundaryMin,
}) {
  TaskEntry? best;
  for (final entry in tasks) {
    final due = entry.task.dueAt;
    if (!entry.isRemaining || due == null || !due.isAfter(now)) continue;
    final bestDue = best?.task.dueAt;
    if (best == null ||
        due.isBefore(bestDue!) ||
        (due == bestDue && entry.task.id < best.task.id)) {
      best = entry;
    }
  }
  if (best == null) return null;
  return (
    title: best.task.title,
    days: dueDayOffset(
      best.task.dueAt!,
      now: now,
      dayBoundaryMin: dayBoundaryMin,
    ),
  );
}

/// [free] 가운데 [now] 뒤에 남은 분의 합. 지금 걸쳐 있는 구간은 지금부터 끝까지만 센다.
int freeMinutesAfter(List<TimeSpan> free, DateTime now) {
  var total = 0;
  for (final span in free) {
    if (!span.end.isAfter(now)) continue;
    final start = span.start.isAfter(now) ? span.start : now;
    total += span.end.difference(start).inMinutes;
  }
  return total;
}

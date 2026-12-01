// 02 홈 이번 주 카드와 '이번 주 돌아보기'의 숫자와 문구. '이번 주 마감'([isDueInWeek], 월–일)은 03 할 일·10 나의
// '주간 할 일'(오늘부터 7일)과 다른 집합이다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 마감 날짜(`dueDateOf`)가 [monday]부터 7일 안인 할 일(숨김·사라짐 제외). 논리적 하루로 옮기지 않고 견준다.
bool isDueInWeek(TaskEntry entry, DateTime monday) {
  final dueAt = entry.task.dueAt;
  if (dueAt == null || entry.task.status == TaskStatus.hidden || entry.isGone) {
    return false;
  }
  final due = dueDateOf(dueAt);
  final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
  return !due.isBefore(monday) && due.isBefore(nextMonday);
}

typedef WeekTally = ({int kept, int total});

/// [monday]의 주까지 [weeks]주의 마감과 지킨 마감. 오래된 주가 앞이다.
List<WeekTally> countWeekTallies(
  List<TaskEntry> tasks, {
  required DateTime monday,
  int weeks = 5,
}) => List.generate(weeks, (index) {
  final weekMonday = DateTime(
    monday.year,
    monday.month,
    monday.day - 7 * (weeks - 1 - index),
  );
  final due = tasks.where((entry) => isDueInWeek(entry, weekMonday));
  return (kept: due.where((entry) => entry.isDone).length, total: due.length);
});

int? computeKeptPercent(WeekTally tally) =>
    tally.total == 0 ? null : (tally.kept * 100 / tally.total).round();

String weekChangeText({required int? thisWeek, required int? lastWeek}) {
  if (thisWeek == null) return '이번 주 마감인 할 일이 없어요';
  if (lastWeek == null) return '이번 주 $thisWeek% 해냈어요';
  final gap = thisWeek - lastWeek;
  if (gap > 0) return '지난주보다 $gap%p 더 해냈어요';
  if (gap == 0) return '지난주와 같은 속도예요';
  return '지난주 달성률까지 ${-gap}%p 남았어요';
}

/// 할 일마다 [now] 뒤에 남은 확정 블록의 분. 하고 있는 블록은 남은 만큼만 센다.
Map<int, int> sumConfirmedMinByTask(
  Iterable<PlanBlock> blocks,
  DateTime now,
) => blocks
    .where(
      (block) =>
          block.status == PlanBlockStatus.confirmed && block.endAt.isAfter(now),
    )
    .fold({}, (sums, block) {
      final start = block.startAt.isAfter(now) ? block.startAt : now;
      final minutes = block.endAt.difference(start).inMinutes;
      return sums
        ..update(block.taskId, (sum) => sum + minutes, ifAbsent: () => minutes);
    });

/// 이번 주 마감이면서 [now] 뒤 마감인 남은 일의 아직 놓지 않은 작업 시간(분). 배치 엔진의 '놓을 시간'
/// (`plan_range.dart`)과 같은 규칙이고, 예상 시간을 모르는 일은 0이다.
int countUnplacedMin(
  List<TaskEntry> tasks, {
  required DateTime monday,
  required DateTime now,
  required Map<int, int> confirmedMinByTask,
  required PlannerConfig config,
}) => tasks
    .where(
      (entry) =>
          isDueInWeek(entry, monday) &&
          entry.isRemaining &&
          entry.task.dueAt!.isAfter(now),
    )
    .map(
      (entry) => math.max(
        0,
        (remainingWorkMin(entry, config) ?? 0) -
            (confirmedMinByTask[entry.task.id] ?? 0),
      ),
    )
    .fold(0, (sum, minutes) => sum + minutes);

/// 빈 구간의 분 합계. [after]가 있으면 그 뒤만 센다(오늘), 없으면 모두 센다(다음 날들).
int sumFreeMinFrom(List<TimeSpan> free, {DateTime? after}) =>
    (after == null ? free : spansFrom(free, after)).fold(
      0,
      (sum, span) => sum + span.minutes,
    );

/// 오늘부터 금요일까지의 [days]에서 빈 시간을 차례로 채워 [unplacedMin]이 다 들어가는 첫날의 요일(1–5). 금요일까지
/// 다 들어가지 않거나 [days]가 비었으면(주말) null이다.
int? findTargetWeekday({
  required int unplacedMin,
  required List<({DateTime date, int freeMin})> days,
}) {
  final filled = days.fold<List<int>>(
    [],
    (sums, day) => [...sums, (sums.isEmpty ? 0 : sums.last) + day.freeMin],
  );
  final index = filled.indexWhere((sum) => sum >= unplacedMin);
  return index < 0 ? null : days[index].date.weekday;
}

typedef WeekendCopy = ({
  String fact,
  String meaning,
  String onTimeLabel,
  int ifPostponedMin,
});

/// '주말 여유 시간'의 두 줄과 막대. [shortMin]은 금요일까지 다 들어가지 않을 때 모자란 빈 시간(분)이다.
WeekendCopy weekendCopy({
  required int unplacedMin,
  required int? targetWeekday,
  required int todayWeekday,
  required int shortMin,
}) {
  const base = Defaults.weekendBaseMin;
  if (unplacedMin == 0) {
    return (
      fact: '이번 주 몫을 다 해 뒀어요',
      meaning: '주말은 통째로 쉬어요',
      onTimeLabel: '이번 주',
      ifPostponedMin: base,
    );
  }
  final fact = unplacedMin >= base
      ? '미루면 주말을 다 써도 모자라요'
      : '미루면 주말이 ${durationText(unplacedMin)} 줄어요';
  final ifPostponedMin = math.max(0, base - unplacedMin);
  if (todayWeekday >= DateTime.saturday) {
    return (
      fact: fact,
      meaning: '오늘 끝내면 그만큼 주말이 남아요',
      onTimeLabel: '오늘 끝내면',
      ifPostponedMin: ifPostponedMin,
    );
  }
  if (targetWeekday == null) {
    return (
      fact: fact,
      meaning: '금요일까지 빈 시간이 ${durationText(shortMin)} 모자라요',
      onTimeLabel: '미루지 않으면',
      ifPostponedMin: ifPostponedMin,
    );
  }
  final today = targetWeekday == todayWeekday;
  final day = today ? '오늘' : '${weekdayText(targetWeekday)}요일';
  return (
    fact: fact,
    meaning: '${today ? day : '$day까지'} 끝내면 토요일은 통째로 쉬어요',
    onTimeLabel: '$day까지',
    ifPostponedMin: ifPostponedMin,
  );
}

typedef WeekReviewDay = ({
  DateTime date,
  List<TimeSpan> free,
  List<PlanBlock> blocks,
});

/// 오늘부터 일요일까지의 [days](첫날이 오늘)로 주말 여유 문구와 막대를 정한다.
WeekendCopy summarizeWeekend(
  List<TaskEntry> tasks, {
  required List<WeekReviewDay> days,
  required DateTime monday,
  required DateTime now,
  required PlannerConfig config,
}) {
  final today = days.first.date;
  final unplacedMin = countUnplacedMin(
    tasks,
    monday: monday,
    now: now,
    // 하루 경계를 넘는 블록은 두 날에 모두 들어 있으므로 한 번만 센다.
    confirmedMinByTask: sumConfirmedMinByTask(
      {for (final block in days.expand((day) => day.blocks)) block.id: block}
          .values,
      now,
    ),
    config: config,
  );
  final weekdays = [
    for (final day in days.where((d) => d.date.weekday <= DateTime.friday))
      (
        date: day.date,
        freeMin: sumFreeMinFrom(
          day.free,
          after: day.date == today ? now : null,
        ),
      ),
  ];
  final freeMin = weekdays.fold(0, (sum, day) => sum + day.freeMin);
  return weekendCopy(
    unplacedMin: unplacedMin,
    targetWeekday: unplacedMin == 0
        ? null
        : findTargetWeekday(unplacedMin: unplacedMin, days: weekdays),
    todayWeekday: today.weekday,
    shortMin: math.max(0, unplacedMin - freeMin),
  );
}

typedef NextItem = ({DateTime start, String title, int startsInMin});

/// 지금 뒤에 시작하는 첫 일정: 휴강하지 않은 수업, 일정, 고정 일정, 확정 블록. [items]는 `dayItems`의 순서(시작
/// 시각, 같으면 종류·id 순)이고, 그 순서의 첫 항목을 고른다.
NextItem? pickNextItem(
  List<DayItem> items, {
  required DateTime now,
  required Map<int, String> courseNames,
}) {
  final next = items
      .where((item) => item.span.start.isAfter(now))
      .map(
        (item) => switch (item) {
          ClassItem(:final slot, :final cancelled) when !cancelled => (
            item,
            courseNames[slot.courseId] ?? '수업',
          ),
          EventItem(:final event) => (item, event.title),
          FixedItem(:final block) => (item, block.name),
          BlockItem(:final block, :final entry)
              when block.status == PlanBlockStatus.confirmed =>
            (item, entry?.task.title ?? '할 일'),
          _ => null,
        },
      )
      .nonNulls
      .firstOrNull;
  if (next == null) return null;
  final (item, title) = next;
  return (
    start: item.span.start,
    title: title,
    startsInMin: item.span.start.difference(now).inMinutes,
  );
}

typedef TodayProgress = ({int done, int total});

/// 오늘 확정·완료·놓친 블록이 있는 할 일과 오늘 끝낸 할 일의 진행. 끝내면 남은 블록이 지워지므로 할 일로 센다.
/// [blocks]는 오늘의 블록만 넘긴다([todayStart]·[todayEnd]는 끝낸 시각만 가른다).
TodayProgress countTodayProgress(
  List<BlockItem> blocks,
  List<TaskEntry> tasks, {
  required DateTime todayStart,
  required DateTime todayEnd,
}) {
  const counted = {
    PlanBlockStatus.confirmed,
    PlanBlockStatus.done,
    PlanBlockStatus.missed,
  };
  final blockTaskIds = blocks
      .where((item) => counted.contains(item.block.status))
      .map((item) => item.block.taskId)
      .toSet();
  final today = tasks.where((entry) {
    final completedAt = entry.task.completedAt;
    return blockTaskIds.contains(entry.task.id) ||
        (completedAt != null &&
            !completedAt.isBefore(todayStart) &&
            completedAt.isBefore(todayEnd));
  });
  return (
    done: today.where((entry) => entry.isDone).length,
    total: today.length,
  );
}

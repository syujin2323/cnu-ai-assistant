// 02 홈 이번 주 카드와 '이번 주 돌아보기'의 숫자와 문구. '이번 주 마감'([isDueInWeek], 월–일)은 03 할 일·10 나의
// '주간 할 일'(오늘부터 7일)과 다른 집합이다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/clock.dart';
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
  return '지난주까지 ${-gap}%p 남았어요';
}

/// 이번 주 돌아보기 첫 영역의 둘째 줄. 내 지난주 지킨 비율 [mine]을 지난주 이용자 평균 [average]와 견준다(이번
/// 주는 주 중간이라 주 전체의 평균과 견주면 늘 낮게 나옴, decisions.md 2026-12-09 '이번 주 돌아보기를 기획 명세
/// 2판대로 넓힌다'). 지난주 마감이 없었거나(`mine`이 null) 평균이 없으면 null이고, 화면은 그 줄을 두지 않는다.
String? averageChangeText({required int? mine, required int? average}) {
  if (mine == null || average == null) return null;
  final gap = mine - average;
  if (gap > 0) return '이용자 평균보다 $gap%p 앞서요';
  if (gap == 0) return '이용자 평균과 나란히 가요';
  return '이용자 평균까지 ${-gap}%p 남았어요';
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
      (entry) => unplacedMinOf(
        entry,
        confirmedMinByTask: confirmedMinByTask,
        config: config,
      ),
    )
    .fold(0, (sum, minutes) => sum + minutes);

/// 할 일 하나의 아직 놓지 않은 작업 시간(분): 남은 작업 시간에서 [now] 뒤에 남은 확정 블록
/// ([sumConfirmedMinByTask])을 뺀다. 예상 시간을 모르는 일은 0이다.
int unplacedMinOf(
  TaskEntry entry, {
  required Map<int, int> confirmedMinByTask,
  required PlannerConfig config,
}) => math.max(
  0,
  (remainingWorkMin(entry, config) ?? 0) -
      (confirmedMinByTask[entry.task.id] ?? 0),
);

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
  int unplacedMin,
  int postponeMin,
  int gainMin,
  int satMin,
  int sunMin,
});

/// '주말 여유 시간'의 두 줄과 그래프(decisions.md 2026-12-09의 주말 여유). [shortMin]은 금요일까지 다 들어가지
/// 않을 때 모자란 빈 시간(분)이다.
///
/// [WeekendCopy.unplacedMin]은 이번 주에 아직 놓지 않은 시간 그대로다(슬라이드 순서의 잃는 양). 미루면 놓지 않은
/// 시간이 주말로 넘어와 주말 기준([Defaults.weekendBaseMin])에서 빠지고([WeekendCopy.postponeMin]),
/// 미루지 않으면 그만큼 더 쉰다([WeekendCopy.gainMin], 주말 기준을 넘지 않음). 넘어온 시간은 토요일부터 하루
/// 기준(주말 기준의 절반)씩 채운다([WeekendCopy.satMin]·[WeekendCopy.sunMin]).
WeekendCopy weekendCopy({
  required int unplacedMin,
  required int? targetWeekday,
  required int todayWeekday,
  required int shortMin,
}) {
  const base = Defaults.weekendBaseMin;
  const dayBase = base ~/ 2;
  final gainMin = math.min(unplacedMin, base);
  final (:fact, :meaning, :onTimeLabel) = _weekendLines(
    unplacedMin: unplacedMin,
    targetWeekday: targetWeekday,
    todayWeekday: todayWeekday,
    shortMin: shortMin,
  );
  return (
    fact: fact,
    meaning: meaning,
    onTimeLabel: onTimeLabel,
    unplacedMin: unplacedMin,
    postponeMin: base - gainMin,
    gainMin: gainMin,
    satMin: math.min(gainMin, dayBase),
    sunMin: math.max(0, gainMin - dayBase),
  );
}

/// [weekendCopy]의 두 줄과 끝낼 때 막대의 이름.
({String fact, String meaning, String onTimeLabel}) _weekendLines({
  required int unplacedMin,
  required int? targetWeekday,
  required int todayWeekday,
  required int shortMin,
}) {
  if (unplacedMin == 0) {
    return (
      fact: '이번 주 몫을 다 해 뒀어요',
      meaning: '주말은 통째로 쉬어요',
      onTimeLabel: '이번 주',
    );
  }
  final fact = unplacedMin >= Defaults.weekendBaseMin
      ? '미루면 주말을 다 써도 모자라요'
      : '미루면 주말이 ${durationText(unplacedMin)} 줄어요';
  if (todayWeekday >= DateTime.saturday) {
    return (fact: fact, meaning: '오늘 끝내면 그만큼 주말이 남아요', onTimeLabel: '오늘 끝내면');
  }
  if (targetWeekday == null) {
    return (
      fact: fact,
      meaning: '금요일까지 빈 시간이 ${durationText(shortMin)} 모자라요',
      onTimeLabel: '미루지 않으면',
    );
  }
  final today = targetWeekday == todayWeekday;
  final day = today ? '오늘' : '${weekdayText(targetWeekday)}요일';
  return (
    fact: fact,
    meaning: '${today ? day : '$day까지'} 끝내면 토요일은 통째로 쉬어요',
    onTimeLabel: '$day까지',
  );
}

/// 주말 칸 하나의 글: 그 요일([weekday])에 넘어온 시간([minutes])을 0.1시간 단위로 반올림해 '토 8.5시간',
/// 정수면 '토 10시간', 넘어온 시간이 없으면 '토 휴일'이다(임시). 반올림해 0이 되는 짧은 시간은 0.1시간으로 쓴다.
String weekendCellText(int weekday, int minutes) {
  final day = weekdayText(weekday);
  if (minutes <= 0) return '$day 휴일';
  final tenths = math.max(1, (minutes / 6).round());
  final hours = tenths % 10 == 0
      ? '${tenths ~/ 10}'
      : '${tenths ~/ 10}.${tenths % 10}';
  return '$day $hours시간';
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

/// 하루의 진행: 그날 센 할 일 [total]개 가운데 끝낸 일 [done]개.
typedef DayProgress = ({int done, int total});

/// 끝낸 날과 하루 진행에서 세는 블록인지. 제안·지운 블록은 그날 할 일로 보지 않는다.
bool isCountedBlock(PlanBlock block) => switch (block.status) {
  PlanBlockStatus.confirmed ||
  PlanBlockStatus.done ||
  PlanBlockStatus.missed => true,
  PlanBlockStatus.suggested || PlanBlockStatus.dismissed => false,
};

/// [start]부터 [end] 전까지 시작하는 센 블록([isCountedBlock])을 할 일 id로 묶는다. 블록은 시작 시각의 논리적
/// 하루에 속한다(decisions.md 2026-12-09의 날짜).
Map<int, List<PlanBlock>> groupDayBlocksByTask(
  Iterable<PlanBlock> blocks, {
  required DateTime start,
  required DateTime end,
}) => blocks
    .where(
      (block) =>
          isCountedBlock(block) &&
          !block.startAt.isBefore(start) &&
          block.startAt.isBefore(end),
    )
    .fold(
      {},
      (byTask, block) => byTask
        ..update(
          block.taskId,
          (list) => list..add(block),
          ifAbsent: () => [block],
        ),
    );

/// [entry]를 [dayEnd]로 끝나는 논리적 하루에 끝낸 것으로 보는지(decisions.md 2026-12-09 '이번 주 돌아보기를 기획
/// 명세 2판대로 넓힌다'의 끝낸 날). [dayBlocks]는 그날 시작하는 이 할 일의 블록이다.
///
/// 그날 끝보다 먼저 끝냈거나(`completedAt`), 그날 센 블록이 하나 이상 있고 모두 완료이면 끝낸 것이다. 할 일을
/// 끝내면 남은 블록이 지워지므로 블록만으로는 셀 수 없다. [today]면 LMS가 제출·출석 인정을 알려 준 일처럼
/// 끝낸 시각이 없는 일도 [TaskEntry.isDone]으로 끝낸 것으로 본다(지난 날은 그 시각을 몰라 블록으로만 셈).
bool isFinishedOn(
  TaskEntry entry,
  Iterable<PlanBlock> dayBlocks, {
  required DateTime dayEnd,
  required bool today,
}) {
  final completedAt = entry.task.completedAt;
  if (completedAt != null && completedAt.isBefore(dayEnd)) return true;
  final counted = dayBlocks.where(isCountedBlock);
  if (counted.isNotEmpty &&
      counted.every((block) => block.status == PlanBlockStatus.done)) {
    return true;
  }
  return today && entry.isDone;
}

/// 논리적 하루 [dayStart]–[dayEnd]의 진행. 그날 시작하는 센 블록([groupDayBlocksByTask])이 있는 할 일과 그날
/// 끝낸 할 일을 세고, 끝냈는지는 [isFinishedOn]으로 본다(끝내면 남은 블록이 지워지므로 블록 수가 아니라 할 일
/// 수로 셈). [tasks]에 없는 할 일(숨긴 일)의 블록은 세지 않는다. 02 홈 카드와 연속 달성이 같은 규칙을 쓴다.
DayProgress countDayProgress(
  Iterable<PlanBlock> blocks,
  List<TaskEntry> tasks, {
  required DateTime dayStart,
  required DateTime dayEnd,
  required bool today,
}) {
  final blocksByTask = groupDayBlocksByTask(
    blocks,
    start: dayStart,
    end: dayEnd,
  );
  final counted = tasks.where(
    (entry) =>
        blocksByTask.containsKey(entry.task.id) ||
        _completedIn(entry, dayStart, dayEnd),
  );
  return (
    done: counted
        .where(
          (entry) => isFinishedOn(
            entry,
            blocksByTask[entry.task.id] ?? const [],
            dayEnd: dayEnd,
            today: today,
          ),
        )
        .length,
    total: counted.length,
  );
}

/// 02 홈 카드의 오늘 진행([countDayProgress]). [blocks]는 오늘 일정의 블록이고, 어제(논리적 하루)에 시작해
/// 오늘로 넘어온 블록은 세지 않는다.
DayProgress countTodayProgress(
  List<BlockItem> blocks,
  List<TaskEntry> tasks, {
  required DateTime todayStart,
  required DateTime todayEnd,
}) => countDayProgress(
  blocks.map((item) => item.block),
  tasks,
  dayStart: todayStart,
  dayEnd: todayEnd,
  today: true,
);

/// 이번 주 돌아보기의 할 일 체크 한 줄. [dueDayOffset]은 마감까지 남은 날(같은 이름의 함수 값)이다.
final class WeekChecklistRow {
  const WeekChecklistRow({required this.entry, required this.dueDayOffset});

  final TaskEntry entry;
  final int dueDayOffset;

  /// LMS가 제출·출석 인정을 알려 준 일은 앱에서 되돌릴 수 없어 체크를 풀지 못한다.
  bool get canToggle =>
      entry.lmsItem?.submitted != true && entry.lmsItem?.officiallyDone != true;
}

/// 이번 주 마감([isDueInWeek]) 가운데 남은 일과 오늘 끝낸 일. 남은 일을 먼저, 그 안에서 마감 순(같으면 id 순)으로
/// 두므로 체크한 줄은 끝낸 일 묶음으로 내려간다. 끝낸 줄을 다시 누르면 남은 일로 돌린다(끝내며 지운 확정 블록은
/// 되살리지 않고, 토스트의 [되돌리기]만 되살림).
List<WeekChecklistRow> listWeekChecklist(
  List<TaskEntry> tasks, {
  required DateTime monday,
  required DateTime now,
  required int dayBoundaryMin,
}) {
  final today = logicalDate(now, dayBoundaryMin: dayBoundaryMin);
  final todayStart = logicalDayStart(today, dayBoundaryMin: dayBoundaryMin);
  final todayEnd = logicalDayEnd(today, dayBoundaryMin: dayBoundaryMin);
  final entries =
      tasks
          .where(
            (entry) =>
                isDueInWeek(entry, monday) &&
                (entry.isRemaining ||
                    (entry.task.status == TaskStatus.done &&
                        _completedIn(entry, todayStart, todayEnd))),
          )
          .toList()
        ..sort((a, b) {
          if (a.isRemaining != b.isRemaining) return a.isRemaining ? -1 : 1;
          final byDue = a.task.dueAt!.compareTo(b.task.dueAt!);
          return byDue != 0 ? byDue : a.task.id.compareTo(b.task.id);
        });
  return [
    for (final entry in entries)
      WeekChecklistRow(
        entry: entry,
        dueDayOffset: dueDayOffset(
          entry.task.dueAt!,
          now: now,
          dayBoundaryMin: dayBoundaryMin,
        ),
      ),
  ];
}

/// 할 일 체크의 제목. 남은 일이 없으면 다 끝냈다고 쓴다(오늘 전에 끝낸 일은 줄에 없어도 끝낸 것).
String weekChecklistTitleText(List<WeekChecklistRow> rows) {
  final left = rows.where((row) => !row.entry.isDone).length;
  return left == 0 ? '이번 주 할 일을 모두 끝냈어요' : '이번 주 남은 할 일 $left개';
}

/// [entry]를 [start]부터 [end] 전 사이에 끝냈는지(`completedAt`).
bool _completedIn(TaskEntry entry, DateTime start, DateTime end) {
  final completedAt = entry.task.completedAt;
  return completedAt != null &&
      !completedAt.isBefore(start) &&
      completedAt.isBefore(end);
}

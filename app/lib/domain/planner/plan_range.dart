// 배치 엔진: 앞으로 며칠의 제안 블록(`planRange`). docs/architecture.md '도메인 기본값과 배치 엔진' 2–4·6단계,
// docs/decisions.md 2026-11-15 '배치 기본값과 간격(E1–E7)', 2026-12-03 '우선도와 실행 가능 검사를 두고 여유분과 마감
// 12시간 전은 자동 배치가 넘지 않는다'.
//
// 같은 입력이면 늘 같은 계획을 낸다(순수 함수이고 순서를 모두 정해 둠). 빈 시간은 `free_slots.dart`의
// [dayAvailability]로 구하므로 확정·완료 블록은 이미 바쁜 시간이다. 입력의 제안 블록은 보지 않는다(다시 계산해
// 새로 놓고, 부르는 쪽이 결과로 바꿔 끼움). 지운 블록은 그날 그 할 일에 같은 자리를 다시 내지 않으려고만 본다.
//
// 1. 놓을 할 일과 시간([remainingWorkMin]): 끝냈거나 LMS가 제출·출석 인정을 알려 준 일, LMS에서 사라진 일,
//    마감이 없거나 지났거나 지평 밖인 일, 예상 시간을 모르는 토론·시험은 놓지 않는다. 여기서 아직 끝나지 않은
//    확정 블록의 남은 길이를 뺀 것이 놓을 시간이다. 마감이 48시간 안이거나 사용자가 급하다고 한 할 일은 긴급 완화
//    대상이다.
// 2. 순서: 오늘 마감인 할 일은 마감 시각 순서로 맨 앞이고, 그다음은 우선도([priorityOf]) 순서다. 같으면 마감이
//    이른 것, 놓을 시간이 짧은 것, 할 일 id 순서다. 우선도의 여유 시간은 보통 규칙(마감 12시간 전, 하루 한도)으로
//    잰 가용 시간에서 마감이 같거나 이른 할 일들의 놓을 시간을 뺀 것이다([_Ledger]). 이 순번이 근거의 `rank`다.
// 3. 하루 목표(고르게 펼치기): 할 일마다 놓을 시간을 그 할 일이 놓일 수 있는 날들(마감 12시간 전까지)의 빈 시간에
//    비례해 나눠 날마다 더한다.
// 4. 놓기: 순서대로 조각을 하나씩 놓는다. 다 놓지 못하면 단계를 풀어 다시 본다.
//    - 1단계: 마감 12시간 전까지, 이른 날부터. 아직 아무것도 놓지 않은 날이거나, 조각을 더해도 그날 새로 놓은
//      양이 하루 목표 × (1 + [Defaults.planTargetOverRatio])에 가까워지는(조각의 절반까지만 넘는) 날이다. 하루
//      한도([_Day.limitMin], 빈 시간의 80%)를 넘는 조각은 줄이지 않고 다른 날을 본다(잘게 쪼개지 않게).
//    - 2단계: 하루 목표를 넘겨도 된다(마감 12시간 전까지). 빈 시간에 견줘 덜 찬 날부터 놓는다. 보통 할 일은 하루
//      한도까지만 조각을 줄여 놓고, 긴급 완화 대상은 남길 몫(20%)에도 놓는다.
//    - 3단계: 긴급 완화 대상만, 마감 직전 15분 전까지(마감 12시간 여유에도) 놓는다(2단계처럼 덜 찬 날부터).
//    늘 지키는 것: 빈 시간 안, 지금 뒤(5분 단위로 올림), 영상 공개 뒤, 마감 전, 하루 최대 공부량(`daily_cap`,
//    그날의 확정·완료 블록 포함), 조각 길이(최소 [Defaults.minChunkMin], 영상·퀴즈 [Defaults.minLightChunkMin],
//    최대 `max_block`), 블록 사이 [Defaults.blockGapMin](새로 놓는 블록끼리와 확정·완료 블록과도), 같은 날 같은
//    할 일은 [Defaults.maxChunksPerTaskDay]조각까지(긴급 완화 대상은 제외), 그날 지운 자리(그 할 일만), 미룬 할
//    일은 미룬 날부터, '밤 시간 쓰기'를 고른 할 일은 그날부터 마감일까지 하루 창 끝을 늘린 빈 시간, 그리고
//    실행 가능 검사(그 자리에 놓아도 마감이 더 이른 할 일의 여유 시간이 0 아래로 내려가지 않음, [_Ledger.allows]).
//    그날 안에서는 자리마다 점수([scoreSlot]: 쪼개지 않음·길이 맞음·관련 수업과 가까움·선호 시간대(난이도가 높으면
//    두 배), 짧게 남는 빈 조각은 깎음)를 매겨 실행 가능 검사를 통과하는 가장 높은 자리, 같으면 이른 자리에 놓는다.
//    근거의 `factor`는 그 자리의 가장 구체적인 이유다(관련 수업과 가까움 → 선호 시간대(조각의 절반 이상) → 쪼개지
//    않음 → 길이 맞음 순서).
// 5. 다 놓지 못한 할 일은 모자란 시간과 함께 [PlanResult.shortages]에 담는다(6단계 시간 부족).
// 수업 칸이 하나도 없으면(시간표를 아직 받지 못함) 아무것도 놓지 않는다.
//
// 점수·조각 길이·블록 간격·5분 단위는 옮기기 시트와 [다시 놓기]의 자리 추천(`suggest_slots.dart`)과 함께 쓰려고
// `placement.dart`에 둔다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/estimate.dart';
import 'package:cnu_ai_assistant/domain/free_slots.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/day_availability.dart';
import 'package:cnu_ai_assistant/domain/planner/placement.dart';
import 'package:cnu_ai_assistant/domain/planner/priority.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';

/// 시간이 모자란 할 일.
final class Shortage {
  const Shortage({
    required this.taskId,
    required this.missingMin,
    required this.dueAt,
  });

  /// `tasks.id`.
  final int taskId;

  /// 마감 전 빈 시간에 다 놓지 못한 시간(분).
  final int missingMin;

  final DateTime dueAt;

  @override
  bool operator ==(Object other) =>
      other is Shortage &&
      other.taskId == taskId &&
      other.missingMin == missingMin &&
      other.dueAt == dueAt;

  @override
  int get hashCode => Object.hash(taskId, missingMin, dueAt);

  @override
  String toString() => 'Shortage($taskId, $missingMin, $dueAt)';
}

/// 하루의 배치량과 한도(기획 답변 W-5·M-5). [PlanResult.days].
final class DayLoad {
  const DayLoad({
    required this.date,
    required this.plannedMin,
    required this.limitMin,
  });

  /// 논리적 하루의 날짜.
  final DateTime date;

  /// 그날 놓인 시간(분): 그날 시작하는 확정·완료 블록과 새 제안 블록의 합.
  final int plannedMin;

  /// 그날 한도(분): 보통 할 일의 하루 한도(빈 시간의 80%)와 하루 최대 공부량(`daily_cap`) 가운데 작은 것.
  final int limitMin;

  /// 과부하(그날 놓인 시간이 그날 한도를 넘음, M-5).
  bool get overloaded => plannedMin > limitMin;

  @override
  bool operator ==(Object other) =>
      other is DayLoad &&
      other.date == date &&
      other.plannedMin == plannedMin &&
      other.limitMin == limitMin;

  @override
  int get hashCode => Object.hash(date, plannedMin, limitMin);

  @override
  String toString() => 'DayLoad($date, $plannedMin/$limitMin)';
}

/// [planRange]의 결과. 목록은 바꿀 수 없다.
final class PlanResult {
  PlanResult({
    required List<BlockDraft> blocks,
    required List<Shortage> shortages,
    required List<int> ranked,
    this.week,
    List<DayLoad> days = const [],
  }) : blocks = List.unmodifiable(blocks),
       shortages = List.unmodifiable(shortages),
       ranked = List.unmodifiable(ranked),
       days = List.unmodifiable(days);

  static final empty = PlanResult(blocks: [], shortages: [], ranked: []);

  /// 이번 주 주간 리스트(docs/decisions.md 2026-12-03 '주간 리스트는 …'). 수업 칸이 없어 계산하지 않았으면 null이다.
  final WeekPlan? week;

  /// 새 제안 블록(시작 순서, 같으면 할 일 id 순서). 모두 `source` auto이고 근거가 있다.
  final List<BlockDraft> blocks;

  /// 시간이 모자란 할 일(급한 순서).
  final List<Shortage> shortages;

  /// 놓을 시간이 있는 할 일의 id를 급한 순서(근거의 `rank` 순서)로. 01 계획의 '급한 순'에 쓴다.
  final List<int> ranked;

  /// 오늘부터 배치 지평 끝까지 날마다의 배치량과 한도(날짜 순서). 미루면 과부하(기획 답변 M-6)와 추천 카드의 과부하
  /// 해소 이점(Y-6)이 쓴다. 보통 할 일은 하루 한도를 넘겨 놓지 않으므로, 과부하인 날은 확정·완료 블록이나 긴급 완화
  /// 대상이 한도를 넘긴 날이다.
  final List<DayLoad> days;

  /// 과부하인 날(논리적 하루의 날짜).
  Set<DateTime> get overloadedDays => {
    for (final day in days)
      if (day.overloaded) day.date,
  };
}

/// [entry]의 남은 작업 시간(분, 아직 끝나지 않은 확정 블록은 빼지 않음). 자동으로 놓지 않는 할 일(예상 시간을
/// 모르는 토론·시험, LMS 자료)이면 null이다. 예상 시간의 순서는 `domain/estimate.dart`([estimateOf])이고, 거기에
/// '남은 시간' 조정분을 더하고 한 만큼(`spentMin`)을 뺀다. '부분 목표'를 골랐으면 그만큼까지만이다.
int? remainingWorkMin(TaskEntry entry, PlannerConfig config) =>
    remainingFromEstimate(entry, config);

/// 논리적 하루 [from]부터 [days]일 동안의 제안 블록을 계산한다. [now]는 지금(한국 시각)이고 지난 시간에는
/// 놓지 않는다. [schedule]은 그 기간의 일정이다(`ScheduleRepository.read`). [tasks]는 할 일 목록이다
/// (`TaskRepository.read`, 숨긴 할 일은 빠져 있음). [days]가 1보다 작으면 [ArgumentError]다.
PlanResult planRange({
  required DateTime now,
  required DateTime from,
  int? days,
  required Schedule schedule,
  required List<TaskEntry> tasks,
  required PlannerConfig config,
  required int dayBoundaryMin,
  Map<int, bool> weekPins = const {},
  List<TimeSpan> rests = const [],
}) {
  final monday = weekMonday(now, dayBoundaryMin: dayBoundaryMin);
  final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
  final afterNext = DateTime(monday.year, monday.month, monday.day + 14);
  final horizonDays =
      days ??
      DateTime.utc(
        afterNext.year,
        afterNext.month,
        afterNext.day,
      ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
  if (horizonDays < 1) throw ArgumentError.value(days, 'days');
  if (schedule.classSlots.isEmpty) return PlanResult.empty;
  final start = roundUpToFive(now);
  final planDays = <_Day>[
    for (var i = 0; i < horizonDays; i++)
      _Day(
        DateTime(from.year, from.month, from.day + i),
        schedule: schedule,
        config: config,
        dayBoundaryMin: dayBoundaryMin,
        start: start,
        rests: rests,
      ),
  ].where((day) => day.logical.end.isAfter(start)).toList();
  if (planDays.isEmpty) return PlanResult.empty;
  final weekEnd = logicalDayStart(nextMonday, dayBoundaryMin: dayBoundaryMin);

  final jobs = <_Job>[
    for (final entry in tasks)
      ?_Job.of(
        entry,
        schedule: schedule,
        config: config,
        dayBoundaryMin: dayBoundaryMin,
        start: start,
        // 마감이 없는 할 일을 이번 주에 넣었으면 이번 주 안에 다 놓는다.
        pinnedDue: weekPins[entry.task.id] == true
            ? weekEnd.add(const Duration(minutes: Defaults.deadlineSlackMin))
            : null,
      ),
  ];
  final ledger = _Ledger(jobs, planDays);
  for (final job in jobs) {
    job.beyondAvail = _beyondAvail(job, planDays, dayBoundaryMin);
    job.slack = ledger.prioritySlack(job);
    job.priority = priorityOf(slackMin: job.slack, levels: job.levels);
  }
  final today = logicalDate(now, dayBoundaryMin: dayBoundaryMin);
  jobs.sort((a, b) {
    final aToday = a.dueDate == today;
    final bToday = b.dueDate == today;
    if (aToday != bToday) return aToday ? -1 : 1;
    for (final order in [
      if (aToday) a.dueAt.compareTo(b.dueAt),
      b.priority.compareTo(a.priority),
      a.dueAt.compareTo(b.dueAt),
      a.toPlace.compareTo(b.toPlace),
      a.taskId.compareTo(b.taskId),
    ]) {
      if (order != 0) return order;
    }
    return 0;
  });

  final week = _planWeeks(
    jobs,
    planDays,
    ledger,
    schedule: schedule,
    tasks: tasks,
    config: config,
    weekPins: weekPins,
    monday: monday,
    nextMonday: nextMonday,
    afterNext: afterNext,
    start: start,
    dayBoundaryMin: dayBoundaryMin,
  );

  final blocks = [for (final day in planDays) ...day.drafts]
    ..sort((a, b) {
      final byStart = a.startAt.compareTo(b.startAt);
      return byStart != 0 ? byStart : a.taskId.compareTo(b.taskId);
    });
  final horizonEnd = planDays.last.logical.end;
  return PlanResult(
    blocks: blocks,
    shortages: [
      for (final job in week.order)
        if (_missing(job, horizonEnd) case final missing when missing > 0)
          Shortage(taskId: job.taskId, missingMin: missing, dueAt: job.dueAt),
    ],
    ranked: [for (final job in week.order) job.taskId],
    week: week.plan,
    days: [
      for (final day in planDays)
        DayLoad(
          date: day.date,
          plannedMin: day.load,
          limitMin: day.dayCapacity,
        ),
    ],
  );
}

/// [job]이 마감 전에 다 놓지 못한 시간(분). 마감이 배치 지평 안이면 남은 시간 전부를, 그 밖에는 이번 주 필수 분량을
/// 본다. 이번 주에서 뺀 할 일은 모자라다고 하지 않는다.
int _missing(_Job job, DateTime horizonEnd) {
  if (job.pin == false) return 0;
  final placed = job.placedThisWeek + job.placedNextWeek;
  if (!job.dueAt.isAfter(horizonEnd)) return job.toPlace - placed;
  if (job.quota.required) return job.requested - job.placedThisWeek;
  return 0;
}

/// 배치 지평 뒤 [job]의 마감 12시간 전까지 가용 시간 추정(분): 지평의 마지막 주 같은 요일의 하루 한도(하루 최대 공부량
/// 포함)를 되풀이해 [weekFutureMaxWeeks]주까지 센다. 마감 12시간 전이 든 날은 세지 않는다.
int _beyondAvail(_Job job, List<_Day> days, int dayBoundaryMin) {
  final last = days.last.date;
  final pattern = <int, int>{
    for (final day in days.reversed.take(7)) day.date.weekday: day.dayCapacity,
  };
  final endDate = logicalDate(job.softEnd, dayBoundaryMin: dayBoundaryMin);
  var total = 0;
  for (var i = 1; i <= weekFutureMaxWeeks * 7; i++) {
    final date = DateTime(last.year, last.month, last.day + i);
    if (!date.isBefore(endDate)) break;
    if (!job.allowedOn(date)) continue;
    total += pattern[date.weekday] ?? 0;
  }
  return total;
}

/// 주간 선정과 배치(docs/decisions.md 2026-12-03 '주간 리스트는 …', `weekly.dart`). 이번 주를 고정 → 필수 → 우선도
/// 순서로 이번 주 분량만큼 놓고, 다음 주를 그 결과를 뺀 다음 주 분량만큼 놓는다.
({List<_Job> order, WeekPlan plan}) _planWeeks(
  List<_Job> jobs,
  List<_Day> days,
  _Ledger ledger, {
  required Schedule schedule,
  required List<TaskEntry> tasks,
  required PlannerConfig config,
  required Map<int, bool> weekPins,
  required DateTime monday,
  required DateTime nextMonday,
  required DateTime afterNext,
  required DateTime start,
  required int dayBoundaryMin,
}) {
  final weekStart = logicalDayStart(monday, dayBoundaryMin: dayBoundaryMin);
  final weekEnd = logicalDayStart(nextMonday, dayBoundaryMin: dayBoundaryMin);
  final nextWeekEnd = logicalDayStart(
    afterNext,
    dayBoundaryMin: dayBoundaryMin,
  );
  final thisWeek = [
    for (final day in days)
      if (day.date.isBefore(nextMonday)) day,
  ];

  // 이번 주에 이미 한 시간·놓인 확정 블록.
  final done = <int, int>{};
  final confirmedWeek = <int, int>{};
  final confirmedNext = <int, int>{};
  for (final block in schedule.planBlocks) {
    final minutes = block.endAt.difference(block.startAt).inMinutes;
    if (block.status == PlanBlockStatus.done &&
        !block.startAt.isBefore(weekStart) &&
        block.startAt.isBefore(weekEnd)) {
      done.update(block.taskId, (m) => m + minutes, ifAbsent: () => minutes);
    } else if (block.status == PlanBlockStatus.confirmed &&
        block.endAt.isAfter(start)) {
      final left = block.endAt
          .difference(block.startAt.isAfter(start) ? block.startAt : start)
          .inMinutes;
      final target = block.startAt.isBefore(weekEnd)
          ? confirmedWeek
          : block.startAt.isBefore(nextWeekEnd)
          ? confirmedNext
          : null;
      target?.update(block.taskId, (m) => m + left, ifAbsent: () => left);
    }
  }

  int futureFrom(_Job job, DateTime from) {
    var total = 0;
    for (final day in days) {
      if (day.logical.start.isBefore(from)) continue;
      total += day.availFor(job, own: false);
    }
    return total + job.beyondAvail;
  }

  for (final job in jobs) {
    job.doneWeek = done[job.taskId] ?? 0;
    job.confirmedWeek = confirmedWeek[job.taskId] ?? 0;
    job.confirmedNextWeek = confirmedNext[job.taskId] ?? 0;
    job.pin = weekPins[job.taskId];
    job.quota = job.pin == false
        ? const WeekQuota(quotaMin: 0, required: false)
        : weekQuota(
            remainingMin: job.work + job.doneWeek,
            dueInWeek: job.dueAt.isBefore(weekEnd),
            weeksLeft: weeksLeftUntil(job.dueDate, monday: monday),
            futureAvailableMin: futureFrom(job, weekEnd),
          );
    job.requested = math.min(
      job.toPlace,
      math.max(0, job.quota.quotaMin - job.doneWeek - job.confirmedWeek),
    );
  }

  // 이번 주: 고정 → 필수 → 우선도(빼기로 고정한 할 일은 놓지 않음).
  final order = [
    for (final job in jobs)
      if (job.pin == true) job,
    for (final job in jobs)
      if (job.pin == null && job.quota.required) job,
    for (final job in jobs)
      if (job.pin == null && !job.quota.required) job,
    for (final job in jobs)
      if (job.pin == false) job,
  ];
  for (var i = 0; i < order.length; i++) {
    order[i].rank = i + 1;
  }

  // 과부하: 필수 할 일마다 (창 끝이 같거나 이른 필수 분량의 합 − 그 창 끝까지의 이번 주 가용 시간)의 가장 큰 값.
  final required = [
    for (final job in order)
      if (job.pin != false && (job.quota.required || job.pin == true)) job,
  ];
  var overload = 0;
  for (final job in required) {
    final end = job.softEnd.isBefore(weekEnd) ? job.softEnd : weekEnd;
    final need = required
        .where((other) {
          final otherEnd = other.softEnd.isBefore(weekEnd)
              ? other.softEnd
              : weekEnd;
          return !otherEnd.isAfter(end);
        })
        .fold<int>(0, (sum, other) => sum + other.requested);
    final avail = thisWeek.fold<int>(
      0,
      (sum, day) => sum + day.availUntil(job, end),
    );
    overload = math.max(overload, need - avail);
  }
  final available = thisWeek.fold<int>(
    0,
    (sum, day) => sum + day.allowance(relaxedRules: false),
  );

  for (final job in jobs) {
    job.remaining = job.requested;
  }
  ledger.committed();
  _runPass(order, days, ledger, config: config, from: null, until: nextMonday);
  for (final job in jobs) {
    job.placedThisWeek = job.requested - job.remaining;
  }

  // 다음 주: 이번 주에 놓은 만큼을 뺀 나머지로 다음 주 분량을 정한다.
  for (final job in jobs) {
    final left = job.toPlace - job.placedThisWeek;
    final next = weekQuota(
      remainingMin: left + job.confirmedNextWeek,
      dueInWeek: job.dueAt.isBefore(nextWeekEnd),
      weeksLeft: weeksLeftUntil(job.dueDate, monday: nextMonday),
      futureAvailableMin: futureFrom(job, nextWeekEnd),
    );
    job.remaining = math.min(
      left,
      math.max(0, next.quotaMin - job.confirmedNextWeek),
    );
    job.requested2 = job.remaining;
  }
  ledger.committed();
  final nextOrder = [
    for (final job in order)
      if (job.requested2 > 0) job,
  ];
  _runPass(
    nextOrder,
    days,
    ledger,
    config: config,
    from: nextMonday,
    until: null,
  );
  for (final job in jobs) {
    job.placedNextWeek = job.requested2 - job.remaining;
  }

  final listed = [
    for (final job in order)
      if (job.pin != false &&
          (job.quota.required ||
              job.pin == true ||
              job.placedThisWeek + job.confirmedWeek + job.doneWeek > 0))
        WeekEntry(
          taskId: job.taskId,
          quotaMin: job.quota.quotaMin,
          doneMin: job.doneWeek,
          plannedMin: job.placedThisWeek + job.confirmedWeek,
          required: job.quota.required,
          pinned: job.pin == true,
        ),
  ];
  // 남은 작업이 모두 확정 블록으로 놓인 할 일도 이번 주에 놓였으면 리스트에 든다.
  final listedIds = {for (final job in jobs) job.taskId};
  for (final entry in tasks) {
    final id = entry.task.id;
    if (listedIds.contains(id) || !entry.isRemaining) continue;
    if (weekPins[id] == false) continue;
    final planned = (confirmedWeek[id] ?? 0) + (done[id] ?? 0);
    if (planned == 0) continue;
    final dueAt = entry.task.dueAt;
    listed.add(
      WeekEntry(
        taskId: id,
        quotaMin: planned,
        doneMin: done[id] ?? 0,
        plannedMin: confirmedWeek[id] ?? 0,
        required: dueAt != null && dueAt.isBefore(weekEnd),
        pinned: weekPins[id] == true,
      ),
    );
  }
  return (
    order: order,
    plan: WeekPlan(
      monday: monday,
      entries: listed,
      availableMin: available,
      overloadMin: math.max(0, overload),
    ),
  );
}

/// [order] 순서로 남은 분량([_Job.remaining])을 [from]–[until] 주의 날에 놓는다(null이면 막지 않음).
void _runPass(
  List<_Job> order,
  List<_Day> days,
  _Ledger ledger, {
  required PlannerConfig config,
  required DateTime? from,
  required DateTime? until,
}) {
  for (final job in order) {
    job
      ..passFrom = from
      ..passUntil = until;
  }
  // 하루 목표: 할 일마다 놓을 시간을 그 주에서 놓일 수 있는 날들의 빈 시간에 비례해 나눈다.
  for (final day in days) {
    day.target = 0;
  }
  for (final job in order) {
    final shares = [
      for (final day in days) day.freeMinutesFor(job, until: job.softEnd),
    ];
    final total = shares.fold<int>(0, (sum, minutes) => sum + minutes);
    if (total == 0) continue;
    for (var i = 0; i < days.length; i++) {
      days[i].target += job.remaining * shares[i] / total;
    }
  }
  for (final job in order) {
    for (final tier in _Tier.values) {
      if (tier == _Tier.slack && !job.relaxed) continue;
      while (job.remaining > 0) {
        BlockDraft? placed;
        for (final day in _dayOrder(days, tier)) {
          placed = day.placeOne(job, tier, config: config, ledger: ledger);
          if (placed != null) break;
        }
        if (placed == null) break;
      }
      if (job.remaining <= 0) break;
    }
  }
}

/// [tier] 단계에서 날을 보는 순서. 1단계는 이른 날부터, 2·3단계는 빈 시간에 견줘 새로 놓은 양이 적은 날부터(같으면
/// 이른 날)다.
List<_Day> _dayOrder(List<_Day> days, _Tier tier) {
  if (tier == _Tier.spread) return days;
  double fill(_Day day) => day.freeMin == 0 ? 1 : day.newLoad / day.freeMin;
  return [...days]..sort((a, b) {
    final byFill = fill(a).compareTo(fill(b));
    return byFill != 0 ? byFill : a.date.compareTo(b.date);
  });
}

/// 놓기 단계. 앞 단계에서 다 놓지 못한 할 일만 다음 단계로 간다.
enum _Tier {
  /// 마감 12시간 전까지, 하루 목표와 하루 한도(남길 몫) 안.
  spread,

  /// 마감 12시간 전까지, 하루 목표를 넘겨도 됨. 보통 할 일은 하루 한도 안이고, 긴급 완화 대상은 남길 몫에도 놓는다.
  crowd,

  /// 마감 직전 15분 전까지(마감 12시간 여유에도). 긴급 완화 대상만 돈다.
  slack,
}

/// 놓을 할 일 하나.
final class _Job {
  _Job._({
    required this.entry,
    required this.work,
    required this.dueAt,
    required this.dueDate,
    required this.earliest,
    required this.toPlace,
    required this.minChunk,
    required this.courseId,
    required this.nightFrom,
    required this.deferredUntil,
    required this.dismissed,
    required this.relaxed,
    required this.levels,
  }) : remaining = toPlace,
       softEnd = dueAt.subtract(
         const Duration(minutes: Defaults.deadlineSlackMin),
       ),
       hardEnd = dueAt.subtract(
         const Duration(minutes: Defaults.urgentDueGapMin),
       );

  /// 놓을 할 일이면 만들고, 아니면 null이다(이 파일 머리말 1번).
  static _Job? of(
    TaskEntry entry, {
    required Schedule schedule,
    required PlannerConfig config,
    required int dayBoundaryMin,
    required DateTime start,
    DateTime? pinnedDue,
  }) {
    final task = entry.task;
    final dueAt = task.dueAt ?? pinnedDue;
    if (!entry.isRemaining || dueAt == null) return null;
    if (!dueAt.isAfter(start)) return null;
    final work = remainingWorkMin(entry, config);
    if (work == null) return null;
    final confirmed = schedule.planBlocks
        .where(
          (block) =>
              block.taskId == task.id &&
              block.status == PlanBlockStatus.confirmed &&
              block.endAt.isAfter(start),
        )
        .fold<int>(
          0,
          (sum, block) =>
              sum +
              block.endAt
                  .difference(
                    block.startAt.isAfter(start) ? block.startAt : start,
                  )
                  .inMinutes,
        );
    final toPlace = work - confirmed;
    if (toPlace <= 0) return null;
    final openAt = entry.lmsItem?.openAt;
    final earliest = openAt != null && openAt.isAfter(start)
        ? roundUpToFive(openAt)
        : start;
    if (!earliest.isBefore(dueAt)) return null;
    return _Job._(
      entry: entry,
      work: work,
      dueAt: dueAt,
      dueDate: logicalDate(dueAt, dayBoundaryMin: dayBoundaryMin),
      earliest: earliest,
      toPlace: toPlace,
      minChunk: minChunkMinFor(task.kind),
      courseId: task.courseIdWith(entry.lmsItem),
      nightFrom: task.nightWindowFrom,
      deferredUntil: task.deferredUntil,
      dismissed: [
        for (final block in schedule.planBlocks)
          if (block.taskId == task.id &&
              block.status == PlanBlockStatus.dismissed)
            TimeSpan(block.startAt, block.endAt),
      ],
      relaxed:
          task.urgent ||
          !dueAt.isAfter(
            start.add(const Duration(hours: Defaults.urgentWindowHours)),
          ),
      levels: taskLevelsOf(entry),
    );
  }

  final TaskEntry entry;

  /// 남은 작업 시간([remainingWorkMin], 아직 끝나지 않은 확정 블록을 빼기 전).
  final int work;
  final DateTime dueAt;

  /// 마감이 든 논리적 하루의 날짜.
  final DateTime dueDate;

  /// 가장 이르게 놓을 수 있는 때(지금, 영상은 공개 시각).
  final DateTime earliest;

  /// 마감 12시간 여유를 뺀 때. 1·2단계는 블록이 이때까지 끝나게 놓는다.
  final DateTime softEnd;

  /// 마감 직전 15분을 뺀 때. 긴급 완화 대상의 3단계는 이때까지 놓는다.
  final DateTime hardEnd;

  /// 마감이 48시간 안이거나 사용자가 급하다고 한 할 일. 보통 규칙으로 다 놓지 못하면 남길 몫과 마감 12시간 여유에도
  /// 놓고, 하루 2조각 한도를 받지 않는다.
  final bool relaxed;

  final TaskLevels levels;

  final int toPlace;
  final int minChunk;
  final int? courseId;

  /// '밤 시간 쓰기'를 고른 날(`YYYY-MM-DD`).
  final String? nightFrom;

  /// '다른 일 미루기'로 다시 놓는 날(`YYYY-MM-DD`).
  final String? deferredUntil;

  /// 이 할 일의 지운 블록 자리.
  final List<TimeSpan> dismissed;

  int remaining;

  /// 우선도의 여유 시간(분, [_Ledger.prioritySlack]).
  int slack = 0;
  double priority = 0;
  int rank = 0;

  int get taskId => entry.task.id;

  /// 지금 도는 주의 날 범위([passFrom] 이상 [passUntil] 미만, 논리적 하루의 날짜). null이면 막지 않는다.
  DateTime? passFrom;
  DateTime? passUntil;

  /// 주간 리스트에서 쓰는 값(이 파일의 `_planWeeks`).
  int doneWeek = 0;
  int confirmedWeek = 0;
  int confirmedNextWeek = 0;
  WeekQuota quota = const WeekQuota(quotaMin: 0, required: false);
  bool? pin;
  int requested = 0;
  int requested2 = 0;
  int placedThisWeek = 0;
  int placedNextWeek = 0;

  /// 배치 지평 뒤(마감 12시간 전까지)의 가용 시간 추정(분). 우선도의 여유 시간에 더한다.
  int beyondAvail = 0;

  /// [date]에 놓아도 되는지(미룬 할 일은 미룬 날부터, 지금 도는 주 안).
  bool allowedOn(DateTime date) =>
      (deferredUntil == null || isoDate(date).compareTo(deferredUntil!) >= 0) &&
      (passFrom == null || !date.isBefore(passFrom!)) &&
      (passUntil == null || date.isBefore(passUntil!));

  /// [date]에 하루 창 끝을 늘린 빈 시간을 쓰는지('밤 시간 쓰기'를 고른 날부터 마감일까지).
  bool usesNightOn(DateTime date) =>
      usesNightWindowOn(date, nightFrom: nightFrom, dueDate: dueDate);
}

/// 논리적 하루 하나와 그날 놓은 것.
final class _Day {
  _Day(
    this.date, {
    required this.schedule,
    required this.config,
    required this.dayBoundaryMin,
    required this.start,
    List<TimeSpan> rests = const [],
  }) : logical = TimeSpan(
         logicalDayStart(date, dayBoundaryMin: dayBoundaryMin),
         logicalDayEnd(date, dayBoundaryMin: dayBoundaryMin),
       ),
       normal = dayAvailability(
         date,
         schedule: schedule,
         config: config,
         dayBoundaryMin: dayBoundaryMin,
       ) {
    rules = config.forWeekday(date.weekday);
    this.rests = [for (final rest in rests) ?rest.intersection(logical)];
    preferred = preferredSpans(
      date,
      config: config,
      dayBoundaryMin: dayBoundaryMin,
    );
    for (final block in schedule.planBlocks) {
      if (block.status != PlanBlockStatus.confirmed &&
          block.status != PlanBlockStatus.done) {
        continue;
      }
      final span = TimeSpan(block.startAt, block.endAt);
      if (span.intersection(logical) == null) continue;
      study.add(span);
      if (logical.contains(block.startAt)) {
        existingLoad += span.minutes;
        chunks.update(block.taskId, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final after = _after(normal.free, start);
    freeMin = _sum(after);
    limitMin =
        ((_sum(after.where((span) => span.minutes >= Defaults.minChunkMin)) +
                    existingLoad) *
                (1 - Defaults.planReserveRatio))
            .floor();
    classes = classesByCourse(normal, schedule.classSlots);
  }

  /// 논리적 하루의 날짜.
  final DateTime date;
  final Schedule schedule;
  final PlannerConfig config;
  final int dayBoundaryMin;

  /// 지금(5분 단위로 올림). 이보다 이르게는 놓지 않는다.
  final DateTime start;

  /// 논리적 하루(하루 경계부터 다음 경계 전까지).
  final TimeSpan logical;

  /// 보통 빈 시간.
  final DayAvailability normal;

  /// 하루 창 끝을 늘린 빈 시간('밤 시간 쓰기'). 쓰는 할 일이 있을 때만 계산한다.
  late final DayAvailability night = dayAvailability(
    date,
    schedule: schedule,
    config: config,
    dayBoundaryMin: dayBoundaryMin,
    nightWindow: true,
  );

  late final DayPlanRules rules;
  late final List<TimeSpan> preferred;

  /// 그날의 확정·완료 블록. 새 블록은 이것과도 [Defaults.blockGapMin]을 띄운다.
  final List<TimeSpan> study = [];

  /// 조기 완료 추천으로 비운 쉬는 시간(`rest_marks`). 자동으로는 놓지 않는다(간격은 두지 않음).
  late final List<TimeSpan> rests;

  /// 과목 id → 그날 그 과목 수업.
  late final Map<int, List<TimeSpan>> classes;

  /// 그날 시작하는 확정·완료 블록의 분. 하루 최대 공부량에 넣는다.
  int existingLoad = 0;

  /// 지금 뒤의 보통 빈 시간(분).
  late final int freeMin;

  /// 보통 할 일의 하루 한도(분): (지금 뒤의 빈 시간(최소 조각보다 짧은 조각 뺌) + 그날의 확정·완료 블록) × 0.8.
  /// 남긴 20%는 긴급 과업·예상 초과·추천·직접 놓는 블록이 쓴다. 하루 최대 공부량은 따로 지킨다.
  late final int limitMin;

  /// 할 일 id → 그날 시작하는 그 할 일의 조각 수(확정·완료 블록과 새로 놓은 것).
  final Map<int, int> chunks = {};

  int get load => existingLoad + newLoad;

  /// 하루 목표(분). 새로 놓는 양을 고르게 펼치는 기준이다.
  double target = 0;

  /// 그날 새로 놓은 블록.
  final List<TimeSpan> placed = [];

  /// 그날 새로 놓은 제안 블록.
  final List<BlockDraft> drafts = [];

  /// 블록이 없는 날로 본 보통 할 일의 하루 한도(분, 하루 최대 공부량 포함). 지평 뒤 가용 시간을 셀 때 쓴다.
  int get dayCapacity {
    final cap = rules.dailyCapMin;
    final limit = limitMin;
    return cap == null ? limit : math.min(cap, limit);
  }

  /// 아무것도 새로 놓기 전, 이날 [job]의 [end]까지의 보통 규칙 가용 시간(분). 과부하 계산에 쓴다.
  int availUntil(_Job job, DateTime end) {
    if (!job.allowedOn(date)) return 0;
    final window = TimeSpan(_later(job.earliest, logical.start), end);
    if (!window.end.isAfter(window.start)) return 0;
    final free = _sum(
      _clip(job.usesNightOn(date) ? night.free : normal.free, window),
    );
    return math.max(0, math.min(free, allowance(relaxedRules: false)));
  }

  int get newLoad => _sum(placed);

  /// [job]이 이날 [until] 전까지 쓸 수 있는 빈 시간(분). 여유도와 하루 목표에 쓴다(블록 사이 간격은 보지 않음).
  int freeMinutesFor(_Job job, {required DateTime until}) {
    if (!job.allowedOn(date)) return 0;
    final window = TimeSpan(_later(job.earliest, logical.start), until);
    if (!window.end.isAfter(window.start)) return 0;
    return _sum(
      _clip(job.usesNightOn(date) ? night.free : normal.free, window),
    );
  }

  /// 이날 [job]에 더 놓아도 되는 분. [relaxedRules]면 하루 최대 공부량만 보고(남길 몫에도 놓음), 아니면 하루
  /// 한도([limitMin])도 본다.
  int allowance({required bool relaxedRules}) {
    final cap = rules.dailyCapMin;
    final capLeft = cap == null ? _unbounded : cap - load;
    if (relaxedRules) return math.max(0, capLeft);
    return math.max(0, math.min(capLeft, limitMin - load));
  }

  /// [job]의 창(긴급 완화 대상이고 [own]이면 마감 15분 전까지, 그 밖에는 마감 12시간 전까지) 안에서 이날 남은 빈
  /// 시간(새로 놓은 블록 뺌).
  TimeSpan? _window(_Job job, {required bool own}) {
    final end = own && job.relaxed ? job.hardEnd : job.softEnd;
    final window = TimeSpan(_later(job.earliest, logical.start), end);
    return window.end.isAfter(window.start) ? window : null;
  }

  int _windowFree(_Job job, {required bool own}) {
    if (!job.allowedOn(date)) return 0;
    final window = _window(job, own: own);
    if (window == null) return 0;
    var total = 0;
    for (final free in _clip(
      job.usesNightOn(date) ? night.free : normal.free,
      window,
    )) {
      total += _sum(subtractSpans(free, [...placed, ...rests]));
    }
    return total;
  }

  /// 이날 [job]의 가용 시간(분): 창 안의 남은 빈 시간과 더 놓아도 되는 분 가운데 작은 것. [own]이면 그 할 일이 실제로
  /// 놓을 수 있는 규칙(긴급 완화)으로, 아니면 보통 규칙으로 잰다(우선도의 여유 시간).
  int availFor(_Job job, {required bool own}) => math.max(
    0,
    math.min(
      _windowFree(job, own: own),
      allowance(relaxedRules: own && job.relaxed),
    ),
  );

  /// [slot]에 다른 할 일의 조각을 놓았다면 이날 [job]의 가용 시간([availFor], [own] 규칙).
  int availAfter(_Job job, TimeSpan slot) {
    final window = _window(job, own: true);
    if (window == null || !job.allowedOn(date)) return 0;
    final overlap = slot.intersection(window)?.minutes ?? 0;
    return math.max(
      0,
      math.min(
        _windowFree(job, own: true) - overlap,
        allowance(relaxedRules: job.relaxed) - slot.minutes,
      ),
    );
  }

  /// [job]의 조각 하나를 [tier] 단계의 조건으로 이날 가장 좋은 자리에 놓고 돌려준다. 마감이 더 이른 할 일의 마감을
  /// 놓치게 하는 자리([_Ledger.allows])는 건너뛴다. 놓을 자리가 없으면 null이다.
  BlockDraft? placeOne(
    _Job job,
    _Tier tier, {
    required PlannerConfig config,
    required _Ledger ledger,
  }) {
    if (!job.allowedOn(date)) return null;
    if (!job.relaxed &&
        (chunks[job.taskId] ?? 0) >= Defaults.maxChunksPerTaskDay) {
      return null;
    }
    // 1단계는 조각을 하루 한도에 맞춰 줄이지 않고(넘으면 다른 날을 봄), 2·3단계는 남은 한도만큼 줄여 놓는다.
    final room = allowance(relaxedRules: job.relaxed && tier != _Tier.spread);
    final maxLen = math.min(
      config.maxBlockMin,
      tier == _Tier.spread ? allowance(relaxedRules: true) : room,
    );
    if (maxLen < math.min(job.minChunk, job.remaining)) return null;

    final latest = tier == _Tier.slack ? job.dueAt : job.softEnd;
    final window = TimeSpan(_later(job.earliest, logical.start), latest);
    if (!window.end.isAfter(window.start)) return null;
    final blocked = [
      ...withBlockGap([...placed, ...study]),
      ...job.dismissed,
      ...rests,
    ];
    final candidates = <_Candidate>[];
    for (final free in _clip(
      job.usesNightOn(date) ? night.free : normal.free,
      window,
    )) {
      for (final segment in subtractSpans(free, blocked)) {
        final from = roundUpToFive(segment.start);
        final segmentMin = segment.end.difference(from).inMinutes;
        final chunk = _chunkLength(
          job.remaining,
          math.min(maxLen, segmentMin),
          job.minChunk,
        );
        if (chunk == null) continue;
        final duration = Duration(minutes: chunk);
        final starts = <DateTime>{
          from,
          roundDownToFive(segment.end.subtract(duration)),
          for (final span in preferred)
            if (span.end.isAfter(from) && span.start.isBefore(segment.end))
              _later(from, roundUpToFive(span.start)),
        };
        for (final at in starts) {
          if (at.isBefore(from) || at.add(duration).isAfter(segment.end)) {
            continue;
          }
          candidates.add(_score(job, segment, at, chunk));
        }
      }
    }
    candidates.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.start.compareTo(b.start);
    });
    final best = candidates
        .where(
          (c) => ledger.allows(
            job,
            this,
            TimeSpan(c.start, c.start.add(Duration(minutes: c.minutes))),
          ),
        )
        .firstOrNull;
    if (best == null) return null;
    if (tier == _Tier.spread) {
      // 아직 아무것도 놓지 않은 날은 첫 조각을 받는다(혼자인 일은 가장 이른 날에). 그 밖에는 하루 목표에
      // 가까워지는 조각만 받는다(조각의 절반까지만 넘음). 하루 한도(남길 몫)를 넘는 조각도 받지 않는다. 조각을
      // 줄여 맞추지 않고 다른 날을 본다.
      final goal = target * (1 + Defaults.planTargetOverRatio);
      if ((newLoad > 0 && newLoad + best.minutes / 2 > goal) ||
          best.minutes > room) {
        return null;
      }
    }
    final span = TimeSpan(
      best.start,
      best.start.add(Duration(minutes: best.minutes)),
    );
    placed.add(span);
    chunks.update(job.taskId, (n) => n + 1, ifAbsent: () => 1);
    job.remaining -= best.minutes;
    ledger.committed();
    final draft = BlockDraft(
      taskId: job.taskId,
      startAt: span.start,
      endAt: span.end,
      reason: BlockReason(
        slackMin: job.slack,
        dueAt: job.dueAt,
        gapMin: best.segmentMin,
        rank: job.rank,
        factor: best.factor,
      ),
    );
    drafts.add(draft);
    return draft;
  }

  _Candidate _score(_Job job, TimeSpan segment, DateTime at, int chunk) {
    final courseId = job.courseId;
    final scored = scoreSlot(
      segment: segment,
      slot: TimeSpan(at, at.add(Duration(minutes: chunk))),
      whole: chunk == job.remaining,
      lessons: courseId == null ? const [] : classes[courseId] ?? const [],
      preferred: preferred,
      preferredWeight: job.levels.difficulty == TaskLevel.high
          ? PlanWeights.preferred * 2
          : PlanWeights.preferred,
    );
    return _Candidate(
      start: at,
      minutes: chunk,
      segmentMin: segment.minutes,
      score: scored.score,
      factor: scored.factor,
    );
  }
}

/// 실행 가능 검사(docs/decisions.md 2026-12-03 '우선도와 실행 가능 검사를 두고 …'). 할 일마다 여유 시간 =
/// (창 안의 가용 시간 합) − (마감이 같거나 이른 할 일들의 아직 놓지 않은 양)이고, 조각을 놓을 때마다 마감이 더 이른
/// 할 일의 여유 시간이 0 아래로 내려가지 않는지 본다. 이미 0보다 작은 할 일은 가용 시간을 줄이는 자리만 막는다.
final class _Ledger {
  _Ledger(this.jobs, this.days);

  final List<_Job> jobs;
  final List<_Day> days;
  final Map<_Job, int> _slack = {};

  /// 마감이 [job]과 같거나 이른 할 일들의 아직 놓지 않은 양(자기 포함).
  int _demand(_Job job) => jobs
      .where((other) => !other.dueAt.isAfter(job.dueAt))
      .fold(0, (sum, other) => sum + math.max(0, other.remaining));

  /// 그 할 일이 실제로 놓는 규칙으로 잰 여유 시간(분). 놓을 때마다 다시 센다.
  int slackOf(_Job job) => _slack[job] ??=
      days.fold<int>(0, (sum, day) => sum + day.availFor(job, own: true)) -
      _demand(job);

  /// 보통 규칙(마감 12시간 전, 하루 한도)으로 잰 여유 시간(분). 우선도에 쓴다.
  int prioritySlack(_Job job) =>
      days.fold<int>(0, (sum, day) => sum + day.availFor(job, own: false)) +
      job.beyondAvail -
      _demand(job);

  /// [x]의 조각을 [day]의 [slot]에 놓아도 마감이 더 이른 할 일의 여유 시간이 0 아래로 내려가지 않는지.
  bool allows(_Job x, _Day day, TimeSpan slot) {
    for (final y in jobs) {
      if (identical(y, x) || y.remaining <= 0 || !y.dueAt.isBefore(x.dueAt)) {
        continue;
      }
      final before = day.availFor(y, own: true);
      if (before == 0) continue;
      final delta = before - day.availAfter(y, slot);
      if (delta > 0 && slackOf(y) - delta < 0) return false;
    }
    return true;
  }

  /// 조각을 놓았다. 여유 시간을 다시 센다.
  void committed() => _slack.clear();
}

/// 한도가 없음을 나타내는 큰 분.
const int _unbounded = 1 << 30;

/// 한 자리 후보.
final class _Candidate {
  const _Candidate({
    required this.start,
    required this.minutes,
    required this.segmentMin,
    required this.score,
    required this.factor,
  });

  final DateTime start;
  final int minutes;

  /// 그 자리가 든 빈 구간의 길이(분, 근거의 `gapMin`).
  final int segmentMin;
  final double score;
  final BlockFactor factor;
}

/// [remaining]에서 이번에 놓을 조각 길이. [maxLen]까지이고 [minChunk]보다 짧으면 안 된다(남은 것 전부라면
/// 짧아도 됨). 남는 것이 [minChunk]보다 짧아지지 않게 줄인다. 놓을 수 없으면 null이다.
int? _chunkLength(int remaining, int maxLen, int minChunk) {
  var chunk = math.min(remaining, maxLen);
  final rest = remaining - chunk;
  if (rest > 0 && rest < minChunk) chunk = remaining - minChunk;
  if (chunk <= 0) return null;
  if (chunk < minChunk && chunk != remaining) return null;
  return chunk;
}

/// [spans]를 [window] 안으로 자른다.
List<TimeSpan> _clip(Iterable<TimeSpan> spans, TimeSpan window) => [
  for (final span in spans) ?span.intersection(window),
];

/// [spans]에서 [at] 뒤의 부분만.
List<TimeSpan> _after(Iterable<TimeSpan> spans, DateTime at) => [
  for (final span in spans)
    if (span.end.isAfter(at)) TimeSpan(_later(span.start, at), span.end),
];

int _sum(Iterable<TimeSpan> spans) =>
    spans.fold<int>(0, (sum, span) => sum + span.minutes);

DateTime _later(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

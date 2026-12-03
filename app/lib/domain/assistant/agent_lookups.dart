// AI 비서 에이전트의 조회 도구 결과(docs/decisions.md 2026-12-03 'AI 비서를 도구를 쓰는 에이전트로 바꾼다').
//
// 서버의 `functions/src/ai/agent/tools.ts`의 조회 도구(get_schedule, get_tasks, find_free_time)를 폰 데이터로
// 답한다. 결과는 제공사로 가므로 AI 사용 동의에 적은 것만 담는다: 할 일의 제목·마감·과목·종류·계획한 시간, 일정의
// 제목·시각. 장소, 메모, 준비물, 걸린 시간 기록, 난이도·중요도, 내 규칙은 넣지 않는다. 시각은 한국 시각
// 벽시계 값이고 날짜는 `YYYY-MM-DD`, 시각은 `HH:mm`이다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/free_slots.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';

/// 조회 한 번에 읽는 날 수(서버 도구 설명의 '14일까지').
const int agentLookupMaxDays = 14;

/// get_tasks가 돌려주는 할 일 수. 넘으면 `more`에 남은 수를 적는다.
const int agentLookupMaxTasks = 30;

/// 조회 결과로 보내는 빈 시간 수.
const int agentLookupMaxFree = 40;

/// 도구 입력의 날짜(`YYYY-MM-DD`). 비었거나 꼴이 틀리면 null이다.
DateTime? lookupDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final parsed = DateTime.tryParse(value);
  if (parsed == null || value.length != 10) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}

/// [from]부터 [to]까지(그날 포함, [agentLookupMaxDays]일까지)의 날들. [to]가 [from]보다 앞이면 [from] 하루다.
List<DateTime> lookupDays(DateTime from, DateTime to) {
  final days = <DateTime>[];
  var day = DateTime(from.year, from.month, from.day);
  final last = DateTime(to.year, to.month, to.day);
  do {
    days.add(day);
    day = DateTime(day.year, day.month, day.day + 1);
  } while (!day.isAfter(last) && days.length < agentLookupMaxDays);
  return days;
}

/// get_schedule: 날마다 수업(휴강·보강·시험 표시), 일정, 고정 일정, 할 일 블록(제안·확정·완료). [schedule]은
/// 그 날들을 모두 담은 일정이고 [courseOfSlot]은 수업 칸 id → 과목 이름이다.
Map<String, Object?> scheduleLookup({
  required List<DateTime> days,
  required Schedule schedule,
  required PlannerConfig config,
  required List<TaskEntry> tasks,
  required int dayBoundaryMin,
  required Map<int, String> courseOfSlot,
}) => {
  'days': [
    for (final day in days)
      {
        'date': dateText(day),
        'weekday': _weekdays[day.weekday - 1],
        'items': [
          for (final event in schedule.events)
            if (event.allDay && _sameDate(event.startAt, day))
              {'kind': 'event', 'title': event.title, 'all_day': true},
          for (final item in dayItems(
            day,
            schedule: schedule,
            availability: dayAvailability(
              day,
              schedule: schedule,
              config: config,
              dayBoundaryMin: dayBoundaryMin,
            ),
            tasks: tasks,
            dayBoundaryMin: dayBoundaryMin,
            includeSuggested: true,
          ))
            ?_itemJson(item, courseOfSlot),
        ],
      },
  ],
};

Map<String, Object?>? _itemJson(DayItem item, Map<int, String> courseOfSlot) {
  final time = {
    'start': timeText(item.span.start),
    'end': timeText(item.span.end),
  };
  return switch (item) {
    ClassItem(:final slot, :final cancelled, :final exam, :final makeup) => {
      'kind': 'class',
      'title': '${courseOfSlot[slot.id] ?? '수업'} 수업',
      ...time,
      'note': cancelled
          ? '휴강'
          : exam
          ? '시험'
          : makeup
          ? '보강'
          : '',
    },
    EventItem(:final event) => {'kind': 'event', 'title': event.title, ...time},
    FixedItem(:final block) => {'kind': 'fixed', 'title': block.name, ...time},
    BlockItem(:final block, :final entry)
        when _shownStatus.containsKey(block.status) =>
      {
        'kind': 'block',
        'title': entry?.task.title ?? '할 일',
        'task_id': block.taskId,
        'status': _shownStatus[block.status],
        ...time,
      },
    _ => null,
  };
}

const _shownStatus = {
  PlanBlockStatus.suggested: 'suggested',
  PlanBlockStatus.confirmed: 'confirmed',
  PlanBlockStatus.done: 'done',
};

/// get_tasks: 할 일(숨긴 것은 빼고, [includeDone]이 아니면 끝낸 것도 뺌)을 마감 순서로. 마감 범위([from]–[to],
/// 그날 포함)나 과목 이름([course])을 주면 그것으로 거른다. 마감 범위를 주면 마감 없는 할 일은 뺀다.
/// [blocks]는 다음 블록(계획한 시간)을 찾는 데 쓰고 [week]는 이번 주 주간 리스트다.
Map<String, Object?> tasksLookup({
  required List<TaskEntry> tasks,
  required List<PlanBlock> blocks,
  required WeekPlan? week,
  required DateTime now,
  DateTime? from,
  DateTime? to,
  String? course,
  bool includeDone = false,
}) {
  final inWeek = {for (final entry in week?.entries ?? const []) entry.taskId};
  final wanted = course?.trim() ?? '';
  final picked = [
    for (final entry in tasks)
      if (entry.task.status != TaskStatus.hidden &&
          (includeDone || !entry.isDone) &&
          (wanted.isEmpty || entry.course?.name == wanted) &&
          _dueIn(entry.task.dueAt, from, to))
        entry,
  ]..sort(_byDue);
  final shown = picked.take(agentLookupMaxTasks);
  return {
    'tasks': [
      for (final entry in shown)
        {
          'id': entry.task.id,
          'title': entry.task.title,
          'kind': entry.task.kind.name,
          'course': entry.course?.name ?? '',
          'due': _dueText(entry.task),
          'done': entry.isDone,
          'lms': entry.task.lmsKey != null,
          'in_week_list': inWeek.contains(entry.task.id),
          'next_block': _nextBlock(entry.task.id, blocks, now),
        },
    ],
    if (picked.length > agentLookupMaxTasks)
      'more': picked.length - agentLookupMaxTasks,
  };
}

bool _dueIn(DateTime? due, DateTime? from, DateTime? to) {
  if (from == null && to == null) return true;
  if (due == null) return false;
  final date = DateTime(due.year, due.month, due.day);
  if (from != null && date.isBefore(from)) return false;
  if (to != null && date.isAfter(to)) return false;
  return true;
}

int _byDue(TaskEntry a, TaskEntry b) {
  final x = a.task.dueAt;
  final y = b.task.dueAt;
  if (x == null || y == null) {
    if (x == y) return a.task.id.compareTo(b.task.id);
    return x == null ? 1 : -1;
  }
  final byDue = x.compareTo(y);
  return byDue != 0 ? byDue : a.task.id.compareTo(b.task.id);
}

String _dueText(Task task) {
  final due = task.dueAt;
  if (due == null) return '';
  return task.dueTimeUnknown
      ? dateText(due)
      : '${dateText(due)} ${timeText(due)}';
}

String _nextBlock(int taskId, List<PlanBlock> blocks, DateTime now) {
  PlanBlock? next;
  for (final block in blocks) {
    if (block.taskId != taskId ||
        !block.endAt.isAfter(now) ||
        (block.status != PlanBlockStatus.suggested &&
            block.status != PlanBlockStatus.confirmed)) {
      continue;
    }
    if (next == null || block.startAt.isBefore(next.startAt)) next = block;
  }
  if (next == null) return '';
  return '${dateText(next.startAt)} ${timeText(next.startAt)}–${timeText(next.endAt)}';
}

/// find_free_time: 날마다 할 일을 놓을 수 있는 빈 시간(수업·일정·고정 일정·이동·식사를 뺀 하루 창에서 확정·완료
/// 블록과 지난 시간을 뺌) 가운데 [minMinutes]분 이상인 것.
Map<String, Object?> freeTimeLookup({
  required List<DateTime> days,
  required Schedule schedule,
  required PlannerConfig config,
  required int dayBoundaryMin,
  required DateTime now,
  int minMinutes = 0,
}) {
  final taken = [
    for (final block in schedule.planBlocks)
      if (block.status == PlanBlockStatus.confirmed ||
          block.status == PlanBlockStatus.done)
        TimeSpan(block.startAt, block.endAt),
  ];
  final free = <Map<String, Object?>>[];
  for (final day in days) {
    final spans = dayAvailability(
      day,
      schedule: schedule,
      config: config,
      dayBoundaryMin: dayBoundaryMin,
    ).free;
    for (final span in spans) {
      if (!span.end.isAfter(now)) continue;
      final window = span.start.isBefore(now) ? TimeSpan(now, span.end) : span;
      for (final piece in subtractSpans(window, taken)) {
        if (piece.minutes < minMinutes || piece.minutes <= 0) continue;
        free.add({
          'date': dateText(day),
          'start': timeText(piece.start),
          'end': timeText(piece.end),
          'minutes': piece.minutes,
        });
      }
    }
  }
  return {'free': free.take(agentLookupMaxFree).toList()};
}

/// 날짜 `YYYY-MM-DD`.
String dateText(DateTime at) =>
    '${at.year.toString().padLeft(4, '0')}-${_two(at.month)}-${_two(at.day)}';

/// 시각 `HH:mm`.
String timeText(DateTime at) => '${_two(at.hour)}:${_two(at.minute)}';

bool _sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _two(int value) => value.toString().padLeft(2, '0');

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// [day]의 논리적 하루가 시작하는 순간부터 [days]일 뒤 경계 전까지. 조회에 쓸 일정을 읽는 범위다.
TimeSpan lookupRange(DateTime day, int days, {required int dayBoundaryMin}) =>
    TimeSpan(
      logicalDayStart(day, dayBoundaryMin: dayBoundaryMin),
      logicalDayStart(
        DateTime(day.year, day.month, day.day + days),
        dayBoundaryMin: dayBoundaryMin,
      ),
    );

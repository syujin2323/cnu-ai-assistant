// 이번 주 돌아보기의 '지켜야 할 약속' 슬라이드 숫자(decisions.md 2026-12-09 '이번 주 돌아보기를 기획 명세
// 2판대로 넓힌다'의 약속). 놓지 않은 할 일을 마감 직전부터 거꾸로 채워 보면 여가 일정과 겹치는지, 겹치면 언제
// 끝내면 되는지를 정한다. 채워 보는 규칙은 이 장만의 짐작이고 배치 엔진의 규칙이 아니다(임시).

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/event_leisure.dart';
import 'package:cnu_ai_assistant/domain/models/event.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/day_availability.dart';
import 'package:cnu_ai_assistant/domain/planner/placement.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';

/// 약속 장이 보는 논리적 하루 하나: 날짜와 그날의 빈 시간 계산 결과(`dayAvailability`).
typedef PromiseDay = ({DateTime date, DayAvailability availability});

/// 약속 장의 숫자.
///
/// - `event`, `task`: 겹치는 여가 일정과 할 일. 고르는 규칙은 [summarizePromise]의 5.
/// - `eventDay`: 겹치는 날(논리적 날짜). 여러 날이면 첫날이다.
/// - `recommendDay`: 이날 끝내면 그 일정과 겹치지 않는 날(논리적 날짜).
/// - `overlaps`: 할 일이 일정과 겹치는 구간(시작 순서). 시각이 있는 일정이면 일정 안의 부분이고, 종일 일정이면
///   그날에 놓인 조각이다.
/// - `overlapMin`, `baseMin`: 장의 순서를 정하는 [slideWeight]의 잃는 시간과 기준(일정 길이, 종일 일정은 그날들의
///   하루 창 길이).
typedef PromiseNumbers = ({
  Event event,
  TaskEntry task,
  DateTime eventDay,
  DateTime recommendDay,
  List<TimeSpan> overlaps,
  int overlapMin,
  int baseMin,
});

/// 약속 장의 두 줄(문구는 기획 명세 2판).
typedef PromiseCopy = ({String fact, String meaning});

/// [numbers]의 두 줄. 날은 오늘·내일·모레, 그 밖에는 '{요일}요일'로 쓰고, 끝낼 날 뒤의 '에'는 요일에만 붙인다.
/// 종일 일정은 '시간에' 대신 '날에'(임시)다. [today]는 오늘의 논리적 날짜(`logicalDate`)다.
PromiseCopy promiseCopy(PromiseNumbers numbers, {required DateTime today}) {
  final title = numbers.event.title.trim();
  final eventDay = dayWordOn(numbers.eventDay, today: today);
  final recommend = dayWordOn(numbers.recommendDay, today: today);
  final task = withJosa(numbers.task.task.title, Josa.eulReul);
  return (
    fact:
        '미루면 $eventDay $title ${numbers.event.allDay ? '날에' : '시간에'} '
        '$task 해야 해요',
    meaning:
        '$recommend${recommend.endsWith('요일') ? '에' : ''} 끝내면 $title에 '
        '집중해요',
  );
}

/// 오늘부터 [Defaults.eveMaxDays]일 뒤까지의 [days](첫날이 오늘, 날짜 순서)에서 약속 장의 숫자를 정한다. 여가
/// 일정과 겹치지 않거나 끝낼 날이 없으면 null이다(이 장을 보이지 않음).
///
/// 1. 놓을 수 있는 시간: 날마다 빈 시간과, 시각이 있는 여가 일정([isLeisure])을 하루 창 안으로 자르고 그 밖의
///    바쁜 시간(수업, 고정 일정, 다른 일정, 확정 블록 등)을 뺀 시간의 합집합이다. [now] 뒤만 쓴다. 종일 여가
///    일정은 시간을 더하지 않는다.
/// 2. 마감이 0일부터 [Defaults.eveMaxDays]일 남은 남은 일 가운데 놓지 않은 시간([unplacedMinOf])이 있는 일을
///    마감 순서로 하나씩, 마감 직전 시간부터 거꾸로 채운다. 앞 일이 쓴 시간은 뒤 일이 쓰지 않는다.
/// 3. 놓인 조각이 시각 일정과 겹치거나 종일 일정의 날(조각이 시작하는 논리적 날짜)에 놓이면 그 일정과 겹친다.
///    겹친 시간이 그 할 일의 최소 조각([minChunkMinFor]. 놓지 않은 시간이 그보다 짧으면 그 시간)보다 짧으면
///    겹치지 않은 것으로 본다. 배치 엔진은 남은 것 전부가 아니면 그보다 짧은 조각을 놓지 않으므로, 몇 분 겹친다고
///    그 일정 시간에 할 일을 해야 하는 것은 아니다.
/// 4. 끝낼 날은 오늘부터 겹치는 날까지 가운데 종일 여가 일정이 없고, 그날 빈 시간(지금 뒤, 마감과 시각 일정의
///    시작 전)에 그 할 일의 놓지 않은 시간이 다 들어가는 가장 이른 날이다.
/// 5. 겹치는 (일정, 할 일)을 일정 시작·할 일 마감 순서로 보아 끝낼 날이 있는 것 가운데 가장 이른 것을 고른다.
///
/// [confirmedMinByTask]는 [sumConfirmedMinByTask]의 값이다.
PromiseNumbers? summarizePromise(
  List<TaskEntry> tasks, {
  required List<Event> events,
  required List<PromiseDay> days,
  required DateTime now,
  required int dayBoundaryMin,
  required Map<int, int> confirmedMinByTask,
  required PlannerConfig config,
}) {
  final leisure =
      events
          .where(
            (event) => isLeisure(event) && event.endAt.isAfter(event.startAt),
          )
          .toList()
        ..sort((a, b) {
          final byStart = a.startAt.compareTo(b.startAt);
          return byStart != 0 ? byStart : a.id.compareTo(b.id);
        });
  if (leisure.isEmpty || days.isEmpty) return null;

  // 마감 전날 부담 장과 같은 0–6일(임시) 안의 마감만 본다(decisions.md 2026-12-09의 약속).
  final queue =
      tasks
          .where(
            (entry) =>
                entry.task.dueAt != null &&
                entry.isRemaining &&
                entry.task.dueAt!.isAfter(now) &&
                dueDayOffset(
                      entry.task.dueAt!,
                      now: now,
                      dayBoundaryMin: dayBoundaryMin,
                    ) <=
                    Defaults.eveMaxDays,
          )
          .map(
            (entry) => (
              entry: entry,
              minutes: unplacedMinOf(
                entry,
                confirmedMinByTask: confirmedMinByTask,
                config: config,
              ),
            ),
          )
          .where((item) => item.minutes > 0)
          .toList()
        ..sort((a, b) {
          final byDue = a.entry.task.dueAt!.compareTo(b.entry.task.dueAt!);
          return byDue != 0
              ? byDue
              : a.entry.task.id.compareTo(b.entry.task.id);
        });
  final leisureIds = {for (final event in leisure) event.id};
  final placeable = spansFrom(
    mergeSpans([
      for (final day in days)
        ..._placeableOn(day.availability, leisure, leisureIds),
    ]),
    now,
  );
  final placed = _place(queue, placeable);

  final restDates = {
    for (final rest in leisure.where((rest) => rest.allDay)) ..._datesOf(rest),
  };
  return leisure
      .expand((event) => placed.map((item) => (event: event, item: item)))
      .map(
        (pair) => _promiseOf(
          pair.event,
          pair.item,
          days: days,
          restDates: restDates,
          now: now,
          dayBoundaryMin: dayBoundaryMin,
        ),
      )
      .nonNulls
      .firstOrNull;
}

/// [event]와 [item]이 최소 조각 이상 겹치고 끝낼 날이 있으면 그 숫자, 아니면 null이다([summarizePromise]의 3–4).
PromiseNumbers? _promiseOf(
  Event event,
  _Placed item, {
  required List<PromiseDay> days,
  required Set<DateTime> restDates,
  required DateTime now,
  required int dayBoundaryMin,
}) {
  final overlaps = _overlapsOf(event, item.pieces, dayBoundaryMin);
  final overlapMin = overlaps.fold(0, (sum, span) => sum + span.minutes);
  if (overlapMin <
      math.min(minChunkMinFor(item.entry.task.kind), item.minutes)) {
    return null;
  }
  final dueAt = item.entry.task.dueAt!;
  final eventDay = logicalDate(
    overlaps.first.start,
    dayBoundaryMin: dayBoundaryMin,
  );
  // 시각이 있는 일정이면 그 일정이 시작하기 전에 끝내야 겹치지 않는다.
  final cutoff = event.allDay || dueAt.isBefore(event.startAt)
      ? dueAt
      : event.startAt;
  final recommend = days
      .where(
        (day) =>
            !day.date.isAfter(eventDay) &&
            !restDates.contains(day.date) &&
            _freeMinBefore(day.availability.free, now: now, cutoff: cutoff) >=
                item.minutes,
      )
      .firstOrNull;
  if (recommend == null) return null;
  return (
    event: event,
    task: item.entry,
    eventDay: eventDay,
    recommendDay: recommend.date,
    overlaps: overlaps,
    overlapMin: overlapMin,
    // 종일 일정은 그날들의 하루 창 길이를 기준으로 한다.
    baseMin: event.allDay
        ? days
              .where((day) => _datesOf(event).contains(day.date))
              .expand((day) => day.availability.windows)
              .fold(0, (sum, span) => sum + span.minutes)
        : event.endAt.difference(event.startAt).inMinutes,
  );
}

/// [day]의 놓을 수 있는 시간: 빈 시간과, 시각이 있는 여가 일정을 하루 창 안으로 잘라 여가 일정이 아닌 바쁜
/// 시간을 뺀 것. 겹치는 여가 일정끼리는 서로 막지 않는다.
List<TimeSpan> _placeableOn(
  DayAvailability day,
  List<Event> leisure,
  Set<int> leisureIds,
) {
  final blocking = [
    for (final busy in day.busy)
      if (!(busy.kind == BusyKind.event && leisureIds.contains(busy.sourceId)))
        busy.span,
  ];
  return [
    ...day.free,
    for (final event in leisure.where((event) => !event.allDay))
      for (final window in day.windows)
        if (TimeSpan(event.startAt, event.endAt).intersection(window)
            case final inside?)
          ...subtractSpans(inside, blocking),
  ];
}

/// 놓인 할 일 하나: 놓지 않은 시간(분)과 그것을 채운 조각(시작 순서). 시간이 모자라면 조각이 그보다 짧다.
typedef _Placed = ({TaskEntry entry, int minutes, List<TimeSpan> pieces});

/// [queue]를 차례로 [placeable]의 마감 전 시간에 마감 직전부터 거꾸로 채운다. 앞 일이 쓴 시간은 뺀다.
List<_Placed> _place(
  List<({TaskEntry entry, int minutes})> queue,
  List<TimeSpan> placeable,
) => queue.fold<({List<TimeSpan> left, List<_Placed> placed})>(
  (left: placeable, placed: const []),
  (state, item) {
    final due = item.entry.task.dueAt!;
    final pieces = _takeLatest([
      for (final span in state.left)
        if (span.start.isBefore(due))
          TimeSpan(span.start, span.end.isAfter(due) ? due : span.end),
    ], item.minutes);
    return (
      left: pieces.fold(state.left, cutSpans),
      placed: [
        ...state.placed,
        (entry: item.entry, minutes: item.minutes, pieces: pieces),
      ],
    );
  },
).placed;

/// 시작 순서인 [spans]의 끝에서부터 [minutes]분을 잘라 시작 순서로 돌려준다. 모자라면 있는 만큼이다.
List<TimeSpan> _takeLatest(List<TimeSpan> spans, int minutes) =>
    spans.reversed.fold<({int need, List<TimeSpan> pieces})>(
      (need: minutes, pieces: const []),
      (state, span) {
        final take = math.min(state.need, span.minutes);
        if (take <= 0) return state;
        return (
          need: state.need - take,
          pieces: [
            TimeSpan(span.end.subtract(Duration(minutes: take)), span.end),
            ...state.pieces,
          ],
        );
      },
    ).pieces;

/// [pieces] 가운데 [event]와 겹치는 부분. 시각 일정은 일정 안의 부분, 종일 일정은 그날에 놓인 조각이다.
List<TimeSpan> _overlapsOf(
  Event event,
  List<TimeSpan> pieces,
  int dayBoundaryMin,
) {
  if (event.allDay) {
    final dates = _datesOf(event);
    return [
      for (final piece in pieces)
        if (dates.contains(
          logicalDate(piece.start, dayBoundaryMin: dayBoundaryMin),
        ))
          piece,
    ];
  }
  final span = TimeSpan(event.startAt, event.endAt);
  return [for (final piece in pieces) ?piece.intersection(span)];
}

/// 종일 일정이 걸친 날짜들(시작 날짜부터 끝 시각 전까지의 달력 날짜).
Set<DateTime> _datesOf(Event event) {
  final first = DateTime(
    event.startAt.year,
    event.startAt.month,
    event.startAt.day,
  );
  // 앱의 시각은 한국 벽시계 값이라 하루는 늘 1440분이다. 끝이 자정이 아니면 그날도 든다.
  final count = math.max(
    1,
    (event.endAt.difference(first).inMinutes / Duration.minutesPerDay).ceil(),
  );
  return {
    for (final offset in Iterable<int>.generate(count))
      DateTime(first.year, first.month, first.day + offset),
  };
}

/// [free]에서 [now] 뒤이고 [cutoff] 전인 시간의 분 합계.
int _freeMinBefore(
  List<TimeSpan> free, {
  required DateTime now,
  required DateTime cutoff,
}) => sumFreeMinFrom([
  for (final span in free)
    if (span.start.isBefore(cutoff))
      span.end.isAfter(cutoff) ? TimeSpan(span.start, cutoff) : span,
], after: now);

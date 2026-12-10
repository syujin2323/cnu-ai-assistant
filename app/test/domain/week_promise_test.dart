import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/planner/day_availability.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/week_promise.dart';
import 'package:flutter_test/flutter_test.dart';

/// 16일이 월요일이다. 지금은 수요일(18일) 10시다.
DateTime nov(int day, [int hour = 0, int minute = 0]) =>
    DateTime(2026, 11, day, hour, minute);

final now = nov(18, 10);

Event event(
  int id,
  String title,
  DateTime start,
  DateTime end, {
  bool allDay = false,
}) => Event(
  id: id,
  title: title,
  startAt: start,
  endAt: end,
  allDay: allDay,
  source: EventSource.manual,
);

TaskEntry task(int id, {required DateTime due, required int estimateMin}) =>
    TaskEntry(
      task: Task(
        id: id,
        title: '할 일 $id',
        kind: TaskKind.assignment,
        dueAt: due,
        dueTimeUnknown: false,
        status: TaskStatus.todo,
        estimateMin: estimateMin,
      ),
    );

/// 18일부터 7일. 하루 창은 09시부터 [endHour]시(24 이상이면 다음 날 새벽)까지이고, 수업은 날마다 09–19시
/// ([classes]에 있는 날은 그 시각), 시각이 있는 일정도 바쁜 시간이다.
List<PromiseDay> week(
  List<Event> events, {
  Map<int, (int, int)> classes = const {},
  int endHour = 22,
}) => [
  for (final day in List.generate(7, (i) => 18 + i))
    () {
      final window = TimeSpan(nov(day, 9), nov(day, endHour));
      final (from, until) = classes[day] ?? (9, 19);
      final busy = [
        BusySpan(TimeSpan(nov(day, from), nov(day, until)), BusyKind.classTime),
        for (final e in events.where((e) => !e.allDay))
          if (TimeSpan(e.startAt, e.endAt).intersection(window) case final s?)
            BusySpan(s, BusyKind.event, sourceId: e.id),
      ];
      return (
        date: nov(day),
        availability: DayAvailability(
          windows: [window],
          free: subtractSpans(window, [for (final b in busy) b.span]),
          busy: busy,
        ),
      );
    }(),
];

PromiseNumbers? summarize(
  List<TaskEntry> tasks,
  List<Event> events, {
  List<PromiseDay>? days,
  DateTime? at,
}) => summarizePromise(
  tasks,
  events: events,
  days: days ?? week(events),
  now: at ?? now,
  dayBoundaryMin: 240,
  confirmedMinByTask: const {},
  config: PlannerConfig.from(const []),
);

/// [numbers]의 두 줄이 [expected]이고 문구 규칙([copyProblems])을 지키는지 본다. 오늘은 18일이다.
void expectCopy(PromiseNumbers? numbers, PromiseCopy expected) {
  final copy = promiseCopy(numbers!, today: nov(18));
  expect(copy, expected);
  for (final text in [copy.fact, copy.meaning]) {
    expect(copyProblems(text), isEmpty, reason: text);
  }
}

void main() {
  // 목요일 19–21시 동아리 모임. 목요일 빈 시간은 21–22시뿐이다.
  final club = event(1, '동아리 모임', nov(19, 19), nov(19, 21));
  final dueFri = nov(20, 18);

  test('여가 일정이 없거나 빈 시간이 넉넉하면 장이 없다', () {
    expect(summarize([task(1, due: dueFri, estimateMin: 150)], []), isNull);
    expect(
      summarize([task(1, due: dueFri, estimateMin: 60)], [club]),
      isNull,
      reason: '마감 직전 빈 시간(목 21–22시)에 다 들어간다',
    );
  });

  test('마감 직전부터 채우면 여가 일정과 겹치고, 그 전에 끝낼 날을 고른다', () {
    final numbers = summarize([task(1, due: dueFri, estimateMin: 150)], [club]);
    // 목 19–22시(모임 + 빈 시간)의 끝에서 150분: 19:30–22:00, 모임과 90분 겹친다.
    expect(numbers!.overlaps, [TimeSpan(nov(19, 19, 30), nov(19, 21))]);
    expect((numbers.overlapMin, numbers.baseMin), (90, 120));
    expect((numbers.eventDay, numbers.recommendDay), (nov(19), nov(18)));
    expectCopy(numbers, (
      fact: '미루면 내일 동아리 모임 시간에 할 일 1을 해야 해요',
      meaning: '오늘 끝내면 동아리 모임에 집중해요',
    ));
  });

  test('최소 조각보다 짧게 겹치면 겹치지 않은 것으로 본다', () {
    // 목 21–22시 60분을 채우고 남은 시간이 모임과 겹친다. 과제의 최소 조각은 25분이다.
    expect(summarize([task(1, due: dueFri, estimateMin: 84)], [club]), isNull);
    expect(
      summarize([task(1, due: dueFri, estimateMin: 85)], [club])!.overlapMin,
      25,
    );
    // 놓지 않은 시간이 최소 조각보다 짧으면 그 시간이 다 겹칠 때 겹친 것이다.
    final short = summarize(
      [task(1, due: nov(19, 21), estimateMin: 20)],
      [club],
    );
    expect(short!.overlaps, [TimeSpan(nov(19, 20, 40), nov(19, 21))]);
    expect(short.recommendDay, nov(18));
  });

  test('사흘 뒤부터는 요일로 쓰고 끝낼 날 뒤에 에를 붙인다', () {
    final numbers = summarize([task(1, due: dueFri, estimateMin: 150)], [club]);
    final copy = promiseCopy((
      event: numbers!.event,
      task: numbers.task,
      eventDay: nov(22),
      recommendDay: nov(21),
      overlaps: numbers.overlaps,
      overlapMin: numbers.overlapMin,
      baseMin: numbers.baseMin,
    ), today: nov(18));
    expect(copy, (
      fact: '미루면 일요일 동아리 모임 시간에 할 일 1을 해야 해요',
      meaning: '토요일에 끝내면 동아리 모임에 집중해요',
    ));
  });

  test('수업과 겹치는 여가 일정은 수업 밖 부분만 쓴다', () {
    final long = event(1, '동아리 모임', nov(19, 17), nov(19, 21));
    final numbers = summarize([task(1, due: dueFri, estimateMin: 150)], [long]);
    expect(numbers!.overlaps, [TimeSpan(nov(19, 19, 30), nov(19, 21))]);
    expect((numbers.overlapMin, numbers.baseMin), (90, 240));
  });

  test('종일 여가 일정은 그날에 놓이면 겹치고, 그날은 끝낼 날이 아니다', () {
    final trip = event(1, '당일치기 여행', nov(21), nov(22), allDay: true);
    final numbers = summarize(
      [task(1, due: nov(22, 18), estimateMin: 60)],
      [trip],
    );
    expect(numbers!.overlaps, [TimeSpan(nov(21, 21), nov(21, 22))]);
    expect((numbers.overlapMin, numbers.baseMin), (60, 13 * 60));
    expectCopy(numbers, (
      fact: '미루면 토요일 당일치기 여행 날에 할 일 1을 해야 해요',
      meaning: '오늘 끝내면 당일치기 여행에 집중해요',
    ));
  });

  test('겹치는 여가 일정끼리는 서로 막지 않고, 먼저 시작하는 일정을 말한다', () {
    final party = event(2, '생일 파티', nov(19, 20), nov(19, 22));
    final numbers = summarize(
      [task(1, due: dueFri, estimateMin: 90)],
      [party, club],
    );
    // 목 19–22시가 모두 여가라 끝의 90분(20:30–22:00)을 쓰고, 모임과는 30분 겹친다.
    expect((numbers!.event.id, numbers.overlapMin), (1, 30));
  });

  test('하루 경계를 넘는 일정은 하루 창 안 부분만 쓰고 시작한 논리적 하루로 센다', () {
    final night = event(1, '동아리 MT', nov(19, 23), nov(20, 5));
    final numbers = summarize(
      [task(1, due: nov(20, 8), estimateMin: 120)],
      [night],
      days: week([night], endHour: 27),
    );
    // 목요일 하루 창은 금 03시까지라 모임의 23–03시만 쓴다. 끝의 120분은 금 01–03시다.
    expect(numbers!.overlaps, [TimeSpan(nov(20, 1), nov(20, 3))]);
    expect(numbers.eventDay, nov(19));
  });

  test('일정 전에 다 들어가는 날이 없으면 장이 없다', () {
    final date = event(1, '약속', nov(18, 19), nov(18, 21));
    expect(
      summarize([task(1, due: nov(19, 18), estimateMin: 200)], [date]),
      isNull,
      reason: '오늘 빈 시간(21–22시)은 약속 뒤다',
    );
  });

  test('밤 9시에 오늘 빈 시간이 아침에만 있었으면 오늘을 고르지 않는다', () {
    final numbers = summarize(
      [task(1, due: dueFri, estimateMin: 90)],
      [club],
      // 오늘은 09–11시만 비었고, 내일은 09–12시와 21–22시가 빈다.
      days: week([club], classes: {18: (11, 22), 19: (12, 19)}),
      at: nov(18, 21),
    );
    expect(numbers!.recommendDay, nov(19));
    expectCopy(numbers, (
      fact: '미루면 내일 동아리 모임 시간에 할 일 1을 해야 해요',
      meaning: '내일 끝내면 동아리 모임에 집중해요',
    ));
  });

  test('먼저 겹친 일에 끝낼 날이 없으면 그다음으로 겹친 일을 본다', () {
    // 지금(수 19:30)은 동아리 모임 중이라 오늘 마감인 할 일 1은 모임 전에 끝낼 수 없다.
    final meeting = event(1, '동아리 모임', nov(18, 19), nov(18, 21));
    final friend = event(2, '친구 약속', nov(20, 14), nov(20, 17));
    final numbers = summarize(
      [
        task(1, due: nov(18, 22), estimateMin: 120),
        task(2, due: nov(20, 17), estimateMin: 300),
      ],
      [meeting, friend],
      days: week([meeting, friend], classes: {19: (9, 10), 20: (9, 12)}),
      at: nov(18, 19, 30),
    );
    expect(
      (numbers!.event.id, numbers.task.task.id, numbers.recommendDay),
      (2, 2, nov(19)),
    );
  });
}

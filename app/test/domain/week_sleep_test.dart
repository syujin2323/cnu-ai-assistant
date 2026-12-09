import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/week_sleep.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-11-18(수)이 오늘이다. 하루 경계는 04:00, 평소 취침 23:30, 기상 08:00(임시값).
DateTime nov(int day, [int hour = 0, int minute = 0]) =>
    DateTime(2026, 11, day, hour, minute);

TaskEntry entry(int id, DateTime due, int estimateMin, {bool done = false}) =>
    TaskEntry(
      task: Task(
        id: id,
        title: '할 일 $id',
        kind: TaskKind.assignment,
        dueAt: due,
        dueTimeUnknown: false,
        status: done ? TaskStatus.done : TaskStatus.todo,
        estimateMin: estimateMin,
      ),
    );

SleepNumbers? sleepAt(
  DateTime now,
  List<TaskEntry> tasks, {
  Map<int, int> confirmed = const {},
  DateTime? tomorrowFirstAt,
}) => summarizeSleep(
  tasks,
  now: now,
  dayBoundaryMin: 240,
  confirmedMinByTask: confirmed,
  config: PlannerConfig.from(const []),
  tomorrowFirstAt: tomorrowFirstAt,
);

void main() {
  test('내일 마감인 남은 일이 없으면 장이 없다', () {
    expect(
      sleepAt(nov(18, 20), [
        entry(1, nov(20, 12), 60),
        entry(2, nov(19), 60),
        entry(3, nov(19, 12), 60, done: true),
      ]),
      isNull,
      reason: '모레 마감, 오늘 24:00 마감, 끝낸 일은 세지 않는다',
    );
  });

  test('평소 취침에 내일 마감 시간을 더한 때가 미루면 자는 시각이다', () {
    final sleep = sleepAt(nov(18, 20), [entry(1, nov(19, 12), 60)])!;
    expect(sleep.tomorrowMin, 60);
    expect(sleep.lateBedAt, nov(19, 0, 30));
    expect(sleep.nowBedAt, nov(18, 23, 30));
    expect(sleep.wakeAt, nov(19, 8));
    expect(
      (sleep.lateSleepMin, sleep.nowSleepMin, sleep.usualSleepMin),
      (450, 510, 510),
    );
    expect(sleepCopy(sleep), (
      fact: '미루면 오늘 밤 00:30에 자요',
      meaning: '지금 1시간만 하면 23:30에 잘 수 있어요',
    ));
  });

  test('확정 블록으로 이미 놓은 시간은 빼고, 다 놓았으면 장이 없다', () {
    final tasks = [entry(1, nov(19, 12), 60)];
    expect(sleepAt(nov(18, 20), tasks, confirmed: {1: 30})!.tomorrowMin, 30);
    expect(sleepAt(nov(18, 20), tasks, confirmed: {1: 60}), isNull);
  });

  test('늦게 보면 지금(5분 단위로 올림)부터 센다', () {
    final sleep = sleepAt(nov(18, 22, 30), [entry(1, nov(19, 12), 180)])!;
    expect(sleepCopy(sleep), (
      fact: '미루면 오늘 밤 02:30에 자요',
      meaning: '지금 3시간만 하면 01:30에 잘 수 있어요',
    ));
    expect(
      sleepAt(nov(18, 22, 31), [entry(1, nov(19, 12), 180)])!.nowBedAt,
      nov(19, 1, 35),
    );
  });

  test('평소 취침이 지났으면 지금 해도 더 일찍 자지 못하므로 장이 없다', () {
    expect(sleepAt(nov(18, 23, 40), [entry(1, nov(19, 12), 60)]), isNull);
  });

  test('일이 많아 미루면 기상을 넘기면 잠을 못 잔다', () {
    final sleep = sleepAt(nov(18, 10), [entry(1, nov(19, 12), 600)])!;
    expect(sleep.lateSleepMin, 0);
    expect(sleepCopy(sleep).fact, '미루면 오늘 밤 잠을 못 자요');
  });

  test('내일 첫 항목 1시간 전이 평소 기상보다 이르면 그때 일어난다', () {
    final early = sleepAt(nov(18, 20), [
      entry(1, nov(19, 12), 60),
    ], tomorrowFirstAt: nov(19, 8, 30))!;
    expect(early.wakeAt, nov(19, 7, 30));

    const slot = ClassSlot(
      id: 1,
      courseId: 1,
      weekday: DateTime.thursday,
      startMin: 420,
      endMin: 480,
      online: false,
      source: SlotSource.manual,
    );
    final event = Event(
      id: 1,
      title: '면담',
      startAt: nov(19, 9),
      endAt: nov(19, 10),
      allDay: false,
      source: EventSource.manual,
    );
    expect(
      firstFixedItemAt([
        ClassItem(
          TimeSpan(nov(19, 7), nov(19, 8)),
          slot: slot,
          cancelled: true,
        ),
        BlockItem(
          TimeSpan(nov(19, 8), nov(19, 9)),
          block: PlanBlock(
            id: 1,
            taskId: 1,
            startAt: nov(19, 8),
            endAt: nov(19, 9),
            status: PlanBlockStatus.confirmed,
            source: BlockSource.manual,
          ),
        ),
        EventItem(TimeSpan(nov(19, 9), nov(19, 10)), event: event),
      ]),
      nov(19, 9),
      reason: '휴강한 수업과 할 일 블록은 보지 않는다',
    );
    expect(firstFixedItemAt(const []), isNull);
  });

  test('문구는 문구 규칙을 지킨다', () {
    final sleep = sleepAt(nov(18, 20), [entry(1, nov(19, 12), 90)])!;
    final copy = sleepCopy(sleep);
    for (final text in [copy.fact, copy.meaning, '미루면 오늘 밤 잠을 못 자요']) {
      expect(copyProblems(text), isEmpty, reason: text);
    }
  });
}

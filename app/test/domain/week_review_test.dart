import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:flutter_test/flutter_test.dart';

/// 16일이 월요일이다.
DateTime nov(int day, [int hour = 0]) => DateTime(2026, 11, day, hour);

final monday = nov(16);
final now = nov(18, 10);

TaskEntry entry(
  int id, {
  DateTime? due,
  TaskStatus status = TaskStatus.todo,
  TaskKind kind = TaskKind.assignment,
  int? estimateMin,
  DateTime? completedAt,
  bool gone = false,
  bool submitted = false,
}) => TaskEntry(
  task: Task(
    id: id,
    title: '할 일 $id',
    kind: kind,
    dueAt: due,
    dueTimeUnknown: false,
    status: status,
    estimateMin: estimateMin,
    completedAt: completedAt,
  ),
  lmsItem: gone || submitted
      ? LmsItem(
          id: id,
          remoteKey: 'k$id',
          courseId: 1,
          courseName: '과목',
          title: '할 일 $id',
          kind: LmsItemKind.assignment,
          dueAt: due,
          dueTimeUnknown: false,
          firstSeenAt: now,
          lastSeenAt: now,
          missCount: gone ? Defaults.lmsGoneMissCount : 0,
          submitted: submitted,
          contentHash: 'h',
        )
      : null,
);

BlockItem blockItem(int task, int day, int from, int to, PlanBlockStatus s) =>
    BlockItem(
      TimeSpan(nov(day, from), nov(day, to)),
      block: block(task, day, from, to, s),
    );

PlanBlock block(int task, int day, int from, int to, PlanBlockStatus s) =>
    PlanBlock(
      id: task * 100 + from,
      taskId: task,
      startAt: nov(day, from),
      endAt: nov(day, to),
      status: s,
      source: BlockSource.manual,
    );

void main() {
  test('이번 주 마감은 마감 날짜를 그대로 월–일로 가르고, 마감 없음·숨김·사라짐은 빼낸다', () {
    bool inWeek(TaskEntry e) => isDueInWeek(e, monday);
    expect(inWeek(entry(1, due: nov(16, 10))), isTrue);
    expect(inWeek(entry(1, due: nov(16, 3))), isTrue);
    expect(inWeek(entry(1, due: nov(23))), isTrue, reason: '일요일 24:00');
    expect(inWeek(entry(1, due: nov(13, 18))), isFalse);
    expect(inWeek(entry(1, due: nov(23, 9))), isFalse);
    expect(inWeek(entry(1)), isFalse);
    expect(inWeek(entry(1, due: nov(17), status: TaskStatus.hidden)), isFalse);
    expect(inWeek(entry(1, due: nov(17), gone: true)), isFalse);
  });

  test('주마다 마감과 지킨 마감을 세고, 지난주 화요일 마감은 지난주에 든다', () {
    final tallies = countWeekTallies([
      entry(1, due: nov(17, 9), status: TaskStatus.done),
      entry(2, due: nov(19, 9)),
      entry(3, due: nov(10, 9), status: TaskStatus.done),
      entry(4, due: DateTime(2026, 10, 20, 9)),
    ], monday: monday);

    expect(tallies, [
      (kept: 0, total: 1),
      (kept: 0, total: 0),
      (kept: 0, total: 0),
      (kept: 1, total: 1),
      (kept: 1, total: 2),
    ]);
    expect(computeKeptPercent((kept: 2, total: 3)), 67);
    expect(computeKeptPercent(tallies[1]), isNull);
  });

  test('지난주와 견주는 문구', () {
    expect(weekChangeText(thisWeek: 62, lastWeek: 58), '지난주보다 4%p 더 해냈어요');
    expect(weekChangeText(thisWeek: 50, lastWeek: 50), '지난주와 같은 속도예요');
    expect(weekChangeText(thisWeek: 40, lastWeek: 55), '지난주까지 15%p 남았어요');
    expect(weekChangeText(thisWeek: null, lastWeek: 55), '이번 주 마감인 할 일이 없어요');
    expect(weekChangeText(thisWeek: 40, lastWeek: null), '이번 주 40% 해냈어요');
  });

  test('이용자 평균과 견주는 문구', () {
    expect(averageChangeText(mine: 62, average: 57), '이용자 평균보다 5%p 앞서요');
    expect(averageChangeText(mine: 57, average: 57), '이용자 평균과 나란히 가요');
    expect(averageChangeText(mine: 40, average: 57), '이용자 평균까지 17%p 남았어요');
    expect(
      averageChangeText(mine: null, average: 57),
      isNull,
      reason: '지난주 마감 없음',
    );
    expect(averageChangeText(mine: 40, average: null), isNull, reason: '평균 없음');
  });

  test('고정 문구는 문구 규칙(motivation.dart의 copyProblems)을 지킨다', () {
    final weekends = [
      for (final (unplaced, target, today) in [
        (0, null, DateTime.wednesday),
        (210, DateTime.thursday, DateTime.wednesday),
        (60, DateTime.wednesday, DateTime.wednesday),
        (1500, null, DateTime.wednesday),
        (60, null, DateTime.saturday),
      ])
        weekendCopy(
          unplacedMin: unplaced,
          targetWeekday: target,
          todayWeekday: today,
          shortMin: 90,
        ),
    ];
    final texts = [
      for (final (thisWeek, lastWeek) in [
        (62, 58),
        (50, 50),
        (40, 55),
        (null, 55),
        (40, null),
      ])
        weekChangeText(thisWeek: thisWeek, lastWeek: lastWeek),
      for (final (mine, average) in [(62, 57), (57, 57), (40, 57)])
        averageChangeText(mine: mine, average: average)!,
      for (final copy in weekends) ...[
        copy.fact,
        copy.meaning,
        copy.onTimeLabel,
      ],
      weekChecklistTitleText(const []),
      weekChecklistTitleText([
        WeekChecklistRow(entry: entry(1, due: nov(20)), dueDayOffset: 2),
      ]),
    ];
    for (final text in texts) {
      expect(copyProblems(text), isEmpty, reason: text);
    }
  });

  test('놓지 않은 시간: 지금 뒤 마감인 남은 일의 작업 시간에서 남은 확정 블록을 뺀다', () {
    final confirmed = sumConfirmedMinByTask([
      block(1, 18, 9, 11, PlanBlockStatus.confirmed),
      block(1, 19, 9, 10, PlanBlockStatus.confirmed),
      block(2, 19, 9, 10, PlanBlockStatus.suggested),
    ], now);
    expect(confirmed, {1: 120}, reason: '하고 있는 블록은 남은 60분만');

    final unplaced = countUnplacedMin(
      [
        entry(1, due: nov(20, 9), estimateMin: 150),
        entry(2, due: nov(21, 9), estimateMin: 60),
        entry(3, due: nov(18, 9), estimateMin: 60),
        entry(4, due: nov(20, 9), kind: TaskKind.exam),
        entry(5, due: nov(25, 9), estimateMin: 60),
      ],
      monday: monday,
      now: now,
      confirmedMinByTask: confirmed,
      config: PlannerConfig.from(const []),
    );
    expect(unplaced, 90);
  });

  test('빈 시간을 차례로 채워 다 들어가는 첫 요일을 찾는다', () {
    final free = [
      TimeSpan(nov(18, 8), nov(18, 12)),
      TimeSpan(nov(18, 14), nov(18, 15)),
    ];
    expect(sumFreeMinFrom(free, after: now), 180);
    expect(sumFreeMinFrom(free), 300);

    final days = [
      (date: nov(18), freeMin: 60),
      (date: nov(19), freeMin: 120),
      (date: nov(20), freeMin: 60),
    ];
    expect(findTargetWeekday(unplacedMin: 60, days: days), DateTime.wednesday);
    expect(findTargetWeekday(unplacedMin: 150, days: days), DateTime.thursday);
    expect(findTargetWeekday(unplacedMin: 300, days: days), isNull);
    expect(findTargetWeekday(unplacedMin: 30, days: const []), isNull);
    expect(findTargetWeekday(unplacedMin: 0, days: days), DateTime.wednesday);
  });

  test('주말 여유 문구와 막대', () {
    WeekendCopy copy(
      int unplaced,
      int? target, {
      int today = 3,
      int short = 0,
    }) => weekendCopy(
      unplacedMin: unplaced,
      targetWeekday: target,
      todayWeekday: today,
      shortMin: short,
    );
    expect(copy(0, null), (
      fact: '이번 주 몫을 다 해 뒀어요',
      meaning: '주말은 통째로 쉬어요',
      onTimeLabel: '이번 주',
      unplacedMin: 0,
      postponeMin: Defaults.weekendBaseMin,
      gainMin: 0,
      satMin: 0,
      sunMin: 0,
    ));
    expect(copy(210, DateTime.thursday), (
      fact: '미루면 주말이 3시간 30분 줄어요',
      meaning: '목요일까지 끝내면 토요일은 통째로 쉬어요',
      onTimeLabel: '목요일까지',
      unplacedMin: 210,
      postponeMin: 990,
      gainMin: 210,
      satMin: 210,
      sunMin: 0,
    ));
    expect(copy(60, DateTime.wednesday).meaning, '오늘 끝내면 토요일은 통째로 쉬어요');
    expect(copy(60, DateTime.wednesday).onTimeLabel, '오늘까지');
    final over = copy(1500, null, short: 90);
    expect(over.fact, '미루면 주말을 다 써도 모자라요');
    expect(over.meaning, '금요일까지 빈 시간이 1시간 30분 모자라요');
    expect((over.unplacedMin, over.postponeMin), (1500, 0));
    expect((over.gainMin, over.satMin, over.sunMin), (1200, 600, 600));
    final long = copy(700, null);
    expect((long.gainMin, long.satMin, long.sunMin), (700, 600, 100));
    expect(
      copy(60, null, today: DateTime.saturday).meaning,
      '오늘 끝내면 그만큼 주말이 남아요',
    );
  });

  test('주말 칸은 0.1시간 단위로 쓰고, 넘어온 시간이 없으면 휴일이다', () {
    String cell(int minutes) => weekendCellText(DateTime.saturday, minutes);
    expect(cell(0), '토 휴일');
    expect(cell(510), '토 8.5시간');
    expect(cell(599), '토 10시간');
    expect(cell(600), '토 10시간');
    expect(weekendCellText(DateTime.sunday, 1), '일 0.1시간');
    expect(cell(2), '토 0.1시간');
    expect(weekendCellText(DateTime.sunday, 100), '일 1.7시간');
  });

  test('다음 일정은 아직 시작하지 않은 첫 일정이고, 휴강은 빼며 수업은 과목 이름이다', () {
    const slot = ClassSlot(
      id: 1,
      courseId: 7,
      weekday: DateTime.wednesday,
      startMin: 660,
      endMin: 720,
      online: false,
      source: SlotSource.manual,
    );
    ClassItem lesson(int from, {bool cancelled = false}) => ClassItem(
      TimeSpan(nov(18, from), nov(18, from + 1)),
      slot: slot,
      cancelled: cancelled,
    );
    final items = <DayItem>[
      blockItem(1, 18, 9, 11, PlanBlockStatus.confirmed),
      lesson(11, cancelled: true),
      blockItem(2, 18, 12, 13, PlanBlockStatus.suggested),
      lesson(13),
    ];

    expect(pickNextItem(items, now: now, courseNames: {7: '자료구조'}), (
      start: nov(18, 13),
      title: '자료구조',
      startsInMin: 180,
    ));
    expect(pickNextItem(items, now: nov(18, 15), courseNames: {}), isNull);
  });

  group('오늘 진행', () {
    DayProgress progress(List<BlockItem> blocks, List<TaskEntry> tasks) =>
        countTodayProgress(
          blocks,
          tasks,
          todayStart: nov(18, 4),
          todayEnd: nov(19, 4),
        );

    test('오늘 블록이 있는 할 일과 오늘 끝낸 할 일로 센다', () {
      final tasks = [
        entry(1, status: TaskStatus.done),
        entry(2),
        entry(3, status: TaskStatus.done, completedAt: nov(18, 8)),
        entry(4, status: TaskStatus.done, completedAt: nov(17, 8)),
      ];
      expect(
        progress([
          blockItem(1, 18, 9, 10, PlanBlockStatus.done),
          blockItem(2, 18, 16, 17, PlanBlockStatus.confirmed),
        ], tasks),
        (done: 2, total: 3),
      );
      expect(progress(const [], const []), (done: 0, total: 0));
    });

    test('오늘 블록을 다 한 남은 일은 끝낸 일로 센다', () {
      expect(
        progress([blockItem(1, 18, 11, 12, PlanBlockStatus.done)], [entry(1)]),
        (done: 1, total: 1),
      );
    });

    test('LMS가 제출을 알려 준 일은 놓친 블록이 있어도 끝낸 일이다', () {
      expect(
        progress(
          [blockItem(1, 18, 13, 14, PlanBlockStatus.missed)],
          [entry(1, submitted: true)],
        ),
        (done: 1, total: 1),
      );
    });

    test('어제 시작한 블록과 제안 블록은 세지 않는다', () {
      expect(
        progress(
          [
            blockItem(1, 18, 3, 5, PlanBlockStatus.confirmed),
            blockItem(2, 18, 18, 19, PlanBlockStatus.suggested),
          ],
          [entry(1), entry(2)],
        ),
        (done: 0, total: 0),
      );
    });
  });

  test('그날 시작하는 센 블록만 할 일로 묶는다', () {
    final grouped = groupDayBlocksByTask(
      [
        block(1, 18, 3, 5, PlanBlockStatus.done),
        block(1, 18, 4, 5, PlanBlockStatus.done),
        block(1, 18, 9, 10, PlanBlockStatus.missed),
        block(2, 18, 12, 13, PlanBlockStatus.suggested),
        block(2, 18, 14, 15, PlanBlockStatus.confirmed),
        block(3, 19, 4, 5, PlanBlockStatus.confirmed),
      ],
      start: nov(18, 4),
      end: nov(19, 4),
    );
    expect(
      {
        for (final MapEntry(:key, :value) in grouped.entries)
          key: [for (final block in value) block.startAt.hour],
      },
      {
        1: [4, 9],
        2: [14],
      },
    );
  });

  group('끝낸 날', () {
    final dayEnd = nov(18, 4);
    bool finished(
      TaskEntry task,
      List<PlanBlock> blocks, {
      bool today = false,
    }) => isFinishedOn(task, blocks, dayEnd: dayEnd, today: today);

    test('그날 끝보다 먼저 끝냈으면 끝낸 날이다', () {
      expect(finished(entry(1, completedAt: nov(17, 20)), const []), isTrue);
      expect(finished(entry(1, completedAt: nov(18, 5)), const []), isFalse);
    });

    test('그날 센 블록이 모두 완료면 끝낸 날이고, 제안 블록은 보지 않는다', () {
      expect(
        finished(entry(1), [
          block(1, 17, 9, 10, PlanBlockStatus.done),
          block(1, 17, 13, 14, PlanBlockStatus.suggested),
        ]),
        isTrue,
      );
    });

    test('놓친 블록이 있거나 블록이 없으면 끝낸 날이 아니다', () {
      expect(
        finished(entry(1), [
          block(1, 17, 9, 10, PlanBlockStatus.done),
          block(1, 17, 13, 14, PlanBlockStatus.missed),
        ]),
        isFalse,
      );
      expect(finished(entry(1), const []), isFalse);
    });

    test('LMS 제출은 오늘만 끝낸 날로 보고, 지난 날은 블록으로만 센다', () {
      final lms = entry(1, submitted: true);
      final missed = [block(1, 17, 9, 10, PlanBlockStatus.missed)];
      expect(finished(lms, missed, today: true), isTrue);
      expect(finished(lms, missed), isFalse);
    });
  });

  test('주말 여유는 오늘의 지금 뒤 빈 시간부터 채워 목표 요일을 정한다', () {
    final copy = summarizeWeekend(
      [entry(1, due: nov(21, 9), estimateMin: 240)],
      days: [
        (date: nov(18), free: [TimeSpan(nov(18, 8), nov(18, 12))], blocks: []),
        (
          date: nov(19),
          free: [TimeSpan(nov(19, 9), nov(19, 12))],
          blocks: [block(1, 19, 13, 14, PlanBlockStatus.confirmed)],
        ),
      ],
      monday: monday,
      now: now,
      config: PlannerConfig.from(const []),
    );

    expect(copy.fact, '미루면 주말이 3시간 줄어요');
    expect(copy.meaning, '목요일까지 끝내면 토요일은 통째로 쉬어요');
  });

  test('할 일 체크는 이번 주 마감의 남은 일을 먼저, 그 뒤에 오늘 끝낸 일을 마감 순으로 둔다', () {
    final rows = listWeekChecklist(
      [
        entry(1, due: nov(20, 9)),
        entry(2, due: nov(18, 9), status: TaskStatus.done, completedAt: now),
        entry(
          3,
          due: nov(17, 9),
          status: TaskStatus.done,
          completedAt: nov(17),
        ),
        entry(4, due: nov(24, 9)),
        entry(
          5,
          due: nov(17, 9),
          status: TaskStatus.done,
          completedAt: nov(18, 8),
          submitted: true,
        ),
      ],
      monday: monday,
      now: now,
      dayBoundaryMin: Defaults.dayBoundaryMin,
    );

    expect([for (final row in rows) row.entry.task.id], [1, 5, 2]);
    expect([for (final row in rows) row.dueDayOffset], [2, -1, 0]);
    expect([for (final row in rows) row.canToggle], [true, false, true]);
    expect(weekChecklistTitleText(rows), '이번 주 남은 할 일 1개');
    expect(weekChecklistTitleText(rows.sublist(1)), '이번 주 할 일을 모두 끝냈어요');
  });
}

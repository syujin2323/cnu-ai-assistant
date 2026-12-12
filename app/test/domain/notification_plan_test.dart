// 알림 계획 기준 테스트. docs/architecture.md '알림', docs/screens.md '18 알림'.

import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/notification_plan.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026년 12월 [day]일 [hour]:[minute]. 14일이 월요일이다.
DateTime dec(int day, int hour, [int minute = 0]) =>
    DateTime(2026, 12, day, hour, minute);

TaskEntry task(
  int id, {
  DateTime? due,
  bool dueTimeUnknown = false,
  TaskStatus status = TaskStatus.todo,
}) => TaskEntry(
  task: Task(
    id: id,
    title: '과제 $id',
    kind: TaskKind.assignment,
    dueAt: due,
    dueTimeUnknown: dueTimeUnknown,
    status: status,
  ),
);

PlanBlock block(
  int id,
  int taskId,
  DateTime start,
  int minutes, {
  PlanBlockStatus status = PlanBlockStatus.confirmed,
}) => PlanBlock(
  id: id,
  taskId: taskId,
  startAt: start,
  endAt: start.add(Duration(minutes: minutes)),
  status: status,
  source: BlockSource.manual,
);

/// 과목 1(자료구조)의 [weekday] 수업.
ClassSlot lecture(int id, int weekday, int startMin, {bool recorded = false}) =>
    ClassSlot(
      id: id,
      courseId: 1,
      weekday: weekday,
      startMin: startMin,
      endMin: startMin + 75,
      online: recorded,
      source: SlotSource.manual,
      recorded: recorded,
    );

/// 화요일 10:00 수업. 화요일 아침 브리핑이 있게 한다.
final tuesdayLecture = lecture(9, DateTime.tuesday, 600);

ClassException cancelledOn(String date, int slotId) => ClassException(
  id: 1,
  date: date,
  classSlotId: slotId,
  kind: ClassExceptionKind.cancelled,
  source: EntrySource.manual,
);

Event event(DateTime start, DateTime end) => Event(
  id: 1,
  title: '동아리',
  startAt: start,
  endAt: end,
  allDay: false,
  source: EventSource.manual,
);

/// 아침 브리핑을 끈 설정. 할 일 알림만 보는 테스트가 쓴다.
const noBriefing = NotificationSettings(briefing: false);

NotificationPlan planOf({
  DateTime? now,
  int dayBoundaryMin = 240,
  NotificationSettings settings = noBriefing,
  List<ClassSlot> slots = const [],
  List<ClassException> exceptions = const [],
  List<FixedBlock> fixedBlocks = const [],
  List<Event> events = const [],
  List<PlanBlock> blocks = const [],
  List<TaskEntry> tasks = const [],
}) => planNotifications(
  now: now ?? dec(14, 7),
  dayBoundaryMin: dayBoundaryMin,
  settings: settings,
  schedule: Schedule(
    classSlots: slots,
    classExceptions: exceptions,
    fixedBlocks: fixedBlocks,
    events: events,
    planBlocks: blocks,
  ),
  tasks: tasks,
  courseNames: const {1: '자료구조'},
  todayRoute: '/today',
  taskRoute: (id) => '/tasks?task=$id',
);

List<PlannedNotification> plan({
  DateTime? now,
  NotificationSettings settings = noBriefing,
  List<ClassSlot> slots = const [],
  List<ClassException> exceptions = const [],
  List<FixedBlock> fixedBlocks = const [],
  List<Event> events = const [],
  List<PlanBlock> blocks = const [],
  List<TaskEntry> tasks = const [],
}) => planOf(
  now: now,
  settings: settings,
  slots: slots,
  exceptions: exceptions,
  fixedBlocks: fixedBlocks,
  events: events,
  blocks: blocks,
  tasks: tasks,
).upcoming;

/// 시각·종류·문구만 본다.
List<(DateTime, NotificationKind, String)> brief(
  List<PlannedNotification> list,
) => [for (final n in list) (n.at, n.kind, n.body)];

void main() {
  test('알림 id는 열쇠의 FNV-1a 해시를 31비트로 줄인 값이다', () {
    expect(notificationId(''), 0x011c9dc5);
    expect(notificationId('a'), 0x640c292c);
    expect(notificationId('due3:7'), notificationId('due3:7'));
    expect(notificationId('due3:7'), isNot(notificationId('due24:7')));
  });

  test('할 일 시작과 마감 임박의 시각·문구·경로·id', () {
    final result = planOf(
      blocks: [block(1, 1, dec(14, 13), 90)],
      tasks: [
        task(1),
        task(2, due: dec(15, 18)),
      ],
    );
    final list = result.upcoming;
    expect(brief(list), [
      (
        dec(14, 12, 55),
        NotificationKind.taskStart,
        '5분 뒤 과제 1을 시작해요. 1시간 30분 잡아 뒀어요.',
      ),
      (
        dec(14, 18),
        NotificationKind.due24h,
        '과제 2 마감이 내일 18:00이에요. 아직 시간을 안 잡았어요.',
      ),
      (dec(15, 15), NotificationKind.due3h, '과제 2 마감까지 3시간 남았어요.'),
    ]);
    expect(
      [for (final n in list) n.route],
      ['/today', '/tasks?task=2', '/tasks?task=2'],
    );
    for (final n in list) {
      expect(copyProblems(n.body, maxLength: 60), isEmpty, reason: n.body);
    }
    expect(
      [for (final n in list) n.id],
      [
        notificationId('task_start:1'),
        notificationId('due24:2'),
        notificationId('due3:2'),
      ],
    );
    expect(result.todayIds, {list[0].id, list[1].id});
  });

  test('알림 전체를 끄면 비우고, 할 일 시작은 따로 끈다', () {
    final blocks = [block(1, 1, dec(14, 13), 60)];
    final tasks = [task(1, due: dec(14, 20))];
    final off = planOf(
      settings: const NotificationSettings(enabled: false),
      blocks: blocks,
      tasks: tasks,
    );
    expect(off.upcoming, isEmpty);
    expect(off.todayIds, isEmpty);
    expect(
      plan(
        settings: const NotificationSettings(briefing: false, taskStart: false),
        blocks: blocks,
        tasks: tasks,
      ).map((n) => n.kind),
      [NotificationKind.due3h],
    );
  });

  test('제안 블록과 끝낸 할 일에는 할 일 시작을 보내지 않는다', () {
    final list = plan(
      blocks: [
        block(1, 1, dec(14, 13), 60, status: PlanBlockStatus.suggested),
        block(2, 2, dec(14, 15), 60),
      ],
      tasks: [
        task(1),
        task(2, status: TaskStatus.done),
      ],
    );
    expect(list, isEmpty);
  });

  test('24시간 전은 마감 전에 시작하는 확정·완료·놓친 블록이 없을 때만, 3시간 전은 늘', () {
    for (final (blocks, has24h) in [
      (<PlanBlock>[], true),
      ([block(1, 1, dec(13, 10), 30, status: PlanBlockStatus.missed)], false),
      ([block(1, 1, dec(13, 10), 30, status: PlanBlockStatus.done)], false),
      ([block(1, 1, dec(16, 9), 30)], false),
      ([block(1, 1, dec(16, 9), 30, status: PlanBlockStatus.suggested)], true),
      ([block(1, 1, dec(16, 20), 30)], true),
    ]) {
      final kinds = plan(
        settings: const NotificationSettings(briefing: false, taskStart: false),
        blocks: blocks,
        tasks: [task(1, due: dec(16, 18))],
      ).map((n) => n.kind);
      expect(kinds, [
        if (has24h) NotificationKind.due24h,
        NotificationKind.due3h,
      ], reason: '$blocks');
    }
  });

  test('시각을 모르는 마감에는 보내지 않고, 00:00 마감은 전날 24:00으로 쓴다', () {
    // 24시간 전(화요일 00:00)은 방해 금지에 걸려 화요일 기상 시각에 보내므로 '오늘'이다.
    expect(
      plan(tasks: [task(1, due: dec(16, 23, 59), dueTimeUnknown: true)]),
      isEmpty,
    );
    expect(brief(plan(tasks: [task(1, due: dec(16, 0))])), [
      (
        dec(15, 8),
        NotificationKind.due24h,
        '과제 1 마감이 오늘 24:00이에요. 아직 시간을 안 잡았어요.',
      ),
      (dec(15, 21), NotificationKind.due3h, '과제 1 마감까지 3시간 남았어요.'),
    ]);
  });

  test('5분 안의 후보는 첫 시각에 묶고 우선순위가 높은 것이 첫 줄과 경로를 정한다', () {
    final list = plan(
      blocks: [block(1, 1, dec(14, 14), 30)],
      tasks: [
        task(1),
        task(2, due: dec(14, 16, 59)),
      ],
    );
    expect(list, hasLength(1));
    expect(list.single.at, dec(14, 13, 55));
    expect(list.single.kind, NotificationKind.due3h);
    expect(list.single.route, '/tasks?task=2');
    expect(list.single.id, notificationId('due3:2'));
    expect(list.single.body.split('\n'), [
      '과제 2 마감까지 3시간 4분 남았어요.',
      '5분 뒤 과제 1을 시작해요. 30분 잡아 뒀어요.',
    ]);
  });

  test('지금과 그 전의 알림은 빼고 가까운 순으로 64개까지 예약하고, 오늘 id는 지난 것까지 모은다', () {
    final result = planOf(
      now: dec(14, 8, 55),
      settings: const NotificationSettings(briefing: false, dailyCap: 100),
      blocks: [
        for (var i = 0; i < 70; i++)
          block(i, i, dec(14, 9).add(Duration(minutes: 6 * i)), 5),
      ],
      tasks: [for (var i = 0; i < 70; i++) task(i)],
    );
    expect(result.upcoming, hasLength(64));
    expect(result.upcoming.first.at, dec(14, 9, 1));
    expect(
      result.upcoming.last.at,
      dec(14, 9, 1).add(const Duration(minutes: 6 * 63)),
    );
    expect(result.todayIds, hasLength(70));
    expect(result.todayIds, contains(notificationId('task_start:0')));
  });

  group('아침 브리핑', () {
    test('오늘 수업·일정·할 일 수와 첫 일정을 쓰고 누르면 앱을 열 때와 같다', () {
      final briefing = plan(
        settings: const NotificationSettings(),
        slots: [lecture(1, DateTime.monday, 540)],
        events: [event(dec(14, 19), dec(14, 20))],
        blocks: [block(1, 1, dec(14, 13), 90)],
        tasks: [task(1)],
      ).first;
      expect(briefing.at, dec(14, 8));
      expect(briefing.kind, NotificationKind.briefing);
      expect(briefing.body, '오늘 수업 1개, 일정 1개, 할 일 1개예요. 첫 일정은 09:00 자료구조예요.');
      expect(copyProblems(briefing.body, maxLength: 60), isEmpty);
      expect(briefing.route, isNull);
      expect(briefing.id, notificationId('briefing:2026-12-14'));
    });

    test('기상 15분 뒤, 첫 일정이 그 1시간 안이면 1시간 전이되 기상 시각보다 이르지 않다', () {
      for (final (startMin, expected) in [
        (600, dec(14, 8, 15)),
        (555, dec(14, 8, 15)),
        (540, dec(14, 8)),
        (510, dec(14, 8)),
      ]) {
        expect(
          plan(
            settings: const NotificationSettings(),
            slots: [lecture(1, DateTime.monday, startMin)],
          ).first.at,
          expected,
          reason: '$startMin',
        );
      }
    });

    test('휴강·녹화 강의만 있거나 블록의 할 일이 끝났으면 보내지 않는다', () {
      final list = plan(
        settings: const NotificationSettings(),
        slots: [
          lecture(1, DateTime.monday, 600),
          lecture(2, DateTime.monday, 720, recorded: true),
        ],
        exceptions: [cancelledOn('2026-12-14', 1)],
        blocks: [block(1, 1, dec(14, 13), 30)],
        tasks: [task(1, status: TaskStatus.done)],
      );
      expect(list, isEmpty);
    });

    test('옮겨져 방해 금지에 걸린 브리핑은 버리고, 합칠 후보는 기상 시각에 보낸다', () {
      final list = plan(
        now: dec(13, 12),
        settings: const NotificationSettings(),
        events: [event(dec(14, 8), dec(14, 23, 45))],
        tasks: [task(1, due: dec(14, 9))],
      );
      expect(brief(list), [
        (dec(14, 8), NotificationKind.due3h, '과제 1 마감까지 1시간 남았어요.'),
      ]);
    });
  });

  group('수업·일정 중 보류', () {
    final slots = [lecture(1, DateTime.monday, 720)]; // 12:00–13:15

    test('끝난 뒤로 옮기고, 마감 3시간 전·휴강·고정 일정은 옮기지 않는다', () {
      final blocks = [block(1, 1, dec(14, 13, 15), 60)];
      final tasks = [task(1), task(2, due: dec(14, 16))];
      const work = FixedBlock(
        id: 1,
        name: '알바',
        weekdays: [1],
        startMin: 600,
        endMin: 900,
        bufferMin: 0,
        kind: FixedBlockKind.work,
        source: EntrySource.manual,
      );
      expect(
        brief(
          plan(
            slots: slots,
            fixedBlocks: const [work],
            blocks: blocks,
            tasks: tasks,
          ),
        ),
        [
          (dec(14, 13), NotificationKind.due3h, '과제 2 마감까지 3시간 남았어요.'),
          (
            dec(14, 13, 15),
            NotificationKind.taskStart,
            '지금 과제 1을 시작해요. 1시간 잡아 뒀어요.',
          ),
        ],
      );
      final cancelled = plan(
        slots: slots,
        exceptions: [cancelledOn('2026-12-14', 1)],
        blocks: blocks,
        tasks: tasks,
      );
      expect(cancelled.last.at, dec(14, 13, 10));
    });

    test('옮겨 블록이 끝난 뒤가 된 할 일 시작은 버린다', () {
      expect(
        plan(
          slots: slots,
          blocks: [block(1, 1, dec(14, 12, 30), 30)],
          tasks: [task(1)],
        ),
        isEmpty,
      );
    });

    test('기상 시각으로 옮긴 후보도 수업 중이면 끝난 뒤로 옮긴다', () {
      final list = plan(
        slots: [lecture(1, DateTime.tuesday, 480)],
        tasks: [task(1, due: dec(16, 2))],
      );
      expect(brief(list).first, (
        dec(15, 9, 15),
        NotificationKind.due24h,
        '과제 1 마감이 내일 02:00이에요. 아직 시간을 안 잡았어요.',
      ));
    });

    test('기상 시각에서 다시 옮겨 방해 금지에 걸리면 버린다', () {
      // 마감 24시간 전(화요일 06:00)은 기상 시각 08:00으로 옮겨진 뒤 일정이 끝나는 23:50으로 밀린다.
      final list = plan(
        events: [event(dec(15, 7), dec(15, 23, 50))],
        tasks: [task(1, due: dec(16, 6))],
      );
      expect(list, isEmpty);
    });
  });

  group('방해 금지', () {
    // 08:15 전에 끝나는 블록, 하루 경계 전(월요일)에 걸리는 마감 24시간 전, 화요일 06:00의 마감 3시간 전.
    final blocks = [block(1, 1, dec(14, 23, 40), 60)];
    final tasks = [task(1), task(2, due: dec(16, 2)), task(3, due: dec(15, 9))];

    test('걸린 후보는 다음 날 아침 브리핑 아래 줄에 합치고 뜻이 없어진 것은 버린다', () {
      final list = plan(
        settings: const NotificationSettings(),
        slots: [tuesdayLecture],
        blocks: blocks,
        tasks: tasks,
      );
      final tuesday = list.firstWhere((n) => n.at.day == 15);
      expect(tuesday.at, dec(15, 8, 15));
      expect(tuesday.kind, NotificationKind.briefing);
      expect(tuesday.route, isNull);
      expect(tuesday.id, notificationId('briefing:2026-12-15'));
      expect(tuesday.body.split('\n'), [
        '오늘 수업 1개예요. 첫 일정은 10:00 자료구조예요.',
        '과제 3 마감까지 45분 남았어요.',
        '과제 2 마감이 내일 02:00이에요. 아직 시간을 안 잡았어요.',
      ]);
    });

    test('그날 브리핑이 없으면 기상 시각에 보내고, 그 기상 시각의 하루 상한에 센다', () {
      // 화요일 01:55(논리적 월요일)의 할 일 시작은 화요일 상한에 들어 월요일의 마감 24시간 전을 밀어내지 않는다.
      final list = plan(
        settings: const NotificationSettings(briefing: false, dailyCap: 1),
        blocks: [...blocks, block(2, 5, dec(15, 2), 7 * 60)],
        tasks: [...tasks, task(5)],
      );
      expect(brief(list), [
        (
          dec(14, 9),
          NotificationKind.due24h,
          '과제 3 마감이 내일 09:00이에요. 아직 시간을 안 잡았어요.',
        ),
        (dec(15, 8), NotificationKind.due3h, '과제 3 마감까지 1시간 남았어요.'),
      ]);
    });

    test('취침 시각이 자정 뒤여도 그 시각부터 기상 시각까지다', () {
      final list = plan(
        now: dec(14, 12),
        settings: const NotificationSettings(briefing: false, bedMin: 60),
        tasks: [
          task(1, due: dec(15, 3, 30)),
          task(2, due: dec(15, 4, 30)),
          task(3, due: dec(16, 1, 30)),
        ],
      );
      expect(brief(list), [
        (dec(15, 0, 30), NotificationKind.due3h, '과제 1 마감까지 3시간 남았어요.'),
        (
          dec(15, 8),
          NotificationKind.due24h,
          '과제 3 마감이 내일 01:30이에요. 아직 시간을 안 잡았어요.',
        ),
        (dec(15, 22, 30), NotificationKind.due3h, '과제 3 마감까지 3시간 남았어요.'),
      ]);
    });

    test('기상 시각이 하루 경계보다 이르면 그날 브리핑은 하루가 시작하기 전에 그날을 알린다', () {
      const settings = NotificationSettings(wakeMin: 330);
      NotificationPlan at(DateTime now) => planOf(
        now: now,
        dayBoundaryMin: 360,
        settings: settings,
        slots: [tuesdayLecture],
        tasks: [task(1, due: dec(15, 8))],
      );
      final briefing = at(dec(14, 12)).upcoming.first;
      expect(briefing.at, dec(15, 5, 45));
      expect(briefing.id, notificationId('briefing:2026-12-15'));
      expect(briefing.body.split('\n'), [
        '오늘 수업 1개예요. 첫 일정은 10:00 자료구조예요.',
        '과제 1 마감까지 2시간 15분 남았어요.',
      ]);
      // 하루 경계 전에 보냈어도 그날이 끝날 때까지 오늘 id에 든다. 보내기 전에는 다음 날의 것이라 들지 않는다.
      expect(at(dec(15, 5, 50)).todayIds, contains(briefing.id));
      expect(at(dec(15, 7)).todayIds, contains(briefing.id));
      expect(at(dec(15, 5, 40)).todayIds, isNot(contains(briefing.id)));
    });
  });

  test('다시 계산해도 남은 알림의 id·시각·문구가 같다(하루 경계를 넘어도)', () {
    final cut = dec(15, 7, 30);
    List<(int, DateTime, String)> after(DateTime now) => [
      for (final n in plan(
        now: now,
        settings: const NotificationSettings(),
        slots: [lecture(1, DateTime.monday, 540), tuesdayLecture],
        blocks: [
          block(1, 1, dec(14, 23, 40), 60),
          block(2, 2, dec(15, 13), 60),
        ],
        tasks: [
          task(1),
          task(2, due: dec(15, 17)),
          task(3, due: dec(16, 2)),
          task(4, due: dec(15, 9)),
        ],
      ))
        // 처음 계산한 7일 안만 견준다(날이 바뀌면 뒤에 하루가 더 들어온다).
        if (n.at.isAfter(cut) && n.at.isBefore(dec(21, 4)))
          (n.id, n.at, n.body),
    ];
    final expected = after(dec(14, 7));
    expect(expected, hasLength(greaterThan(3)));
    for (final now in [dec(14, 12), dec(15, 2), dec(15, 5), cut]) {
      expect(after(now), expected, reason: '$now');
    }
  });

  test('같은 할 일의 후보가 60분 안이면 우선순위가 높은 것만 남긴다', () {
    final list = plan(
      blocks: [block(1, 1, dec(14, 13, 50), 60)],
      tasks: [task(1, due: dec(14, 16))],
    );
    expect(list.map((n) => n.kind), [NotificationKind.due3h]);
  });

  test('하루 상한은 지난 후보까지 우선순위 순으로 세고 브리핑은 세지 않는다', () {
    List<(DateTime, NotificationKind)> at(DateTime now) => [
      for (final n in plan(
        now: now,
        settings: const NotificationSettings(dailyCap: 3),
        blocks: [
          for (var i = 1; i <= 4; i++) block(i, i, dec(14, 9 + 2 * i), 30),
        ],
        tasks: [
          for (var i = 1; i <= 4; i++) task(i),
          task(5, due: dec(14, 21)),
        ],
      ))
        (n.at, n.kind),
    ];
    // 브리핑 밖의 상한 3개: 18:00 마감 3시간 전, 10:55·12:55 할 일 시작.
    expect(at(dec(14, 8)), [
      (dec(14, 8, 15), NotificationKind.briefing),
      (dec(14, 10, 55), NotificationKind.taskStart),
      (dec(14, 12, 55), NotificationKind.taskStart),
      (dec(14, 18), NotificationKind.due3h),
    ]);
    expect(at(dec(14, 11, 30)), [
      (dec(14, 12, 55), NotificationKind.taskStart),
      (dec(14, 18), NotificationKind.due3h),
    ]);
  });
}

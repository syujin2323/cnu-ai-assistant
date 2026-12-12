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

NotificationPlan planOf({
  DateTime? now,
  NotificationSettings settings = const NotificationSettings(),
  List<PlanBlock> blocks = const [],
  List<TaskEntry> tasks = const [],
}) => planNotifications(
  now: now ?? dec(14, 7),
  dayBoundaryMin: 240,
  settings: settings,
  schedule: Schedule(planBlocks: blocks),
  tasks: tasks,
  todayRoute: '/today',
  taskRoute: (id) => '/tasks?task=$id',
);

List<PlannedNotification> plan({
  DateTime? now,
  NotificationSettings settings = const NotificationSettings(),
  List<PlanBlock> blocks = const [],
  List<TaskEntry> tasks = const [],
}) =>
    planOf(now: now, settings: settings, blocks: blocks, tasks: tasks).upcoming;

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
        settings: const NotificationSettings(taskStart: false),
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
        settings: const NotificationSettings(taskStart: false),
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
    expect(
      plan(tasks: [task(1, due: dec(16, 23, 59), dueTimeUnknown: true)]),
      isEmpty,
    );
    expect(brief(plan(tasks: [task(1, due: dec(16, 0))])), [
      (
        dec(15, 0),
        NotificationKind.due24h,
        '과제 1 마감이 내일 24:00이에요. 아직 시간을 안 잡았어요.',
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
}

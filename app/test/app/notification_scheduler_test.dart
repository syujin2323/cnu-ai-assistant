// 알림 예약 맞추기 테스트. docs/architecture.md '알림'.
//
// 플러그인 대신 예약을 메모리에 두는 가짜로, 계획과 예약을 견줘 맞추는지(지우기·새로 예약·떠 있는 알림 거두기),
// 예약하지 않는 때(알림 꺼짐, 권한 없음, 데모 모드, 로그아웃)에 모두 지우는지 본다. 알림 설정은 기본으로 꺼져 있어
// 켠 설정으로 덮어쓴다.

import 'package:cnu_ai_assistant/app/notification_scheduler.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/notification_plan.dart';
import 'package:cnu_ai_assistant/platform/notifications.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_notification_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  // 2026-12-14(월) 10:00. 할 일은 오늘 20:00 마감이고 15:00–16:00에 확정 블록이 있다.
  final now = DateTime(2026, 12, 14, 10);
  final taskStartId = notificationId('task_start:1');
  final due3Id = notificationId('due3:1');
  final briefingId = notificationId('briefing:2026-12-14');

  Future<(ProviderContainer, AppDatabase, FakeNotificationClient)> start({
    bool demo = false,
    bool allowed = true,
    bool enabled = true,
  }) async {
    SharedPreferences.setMockInitialValues({if (demo) 'app_mode': 'demo'});
    final preferences = await SharedPreferences.getInstance();
    final db = AppDatabase.memory();
    addTearDown(db.close);
    await SettingsRepository(db).writeAll({
      SettingKeys.lmsSessionState: LmsSessionState.active,
      SettingKeys.notifyEnabled: enabled,
    });
    final task = await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            title: '보고서',
            kind: TaskKind.assignment,
            dueAt: Value(DateTime(2026, 12, 14, 20)),
            dueTimeUnknown: false,
            status: TaskStatus.todo,
          ),
        );
    await db
        .into(db.planBlocks)
        .insert(
          PlanBlocksCompanion.insert(
            taskId: task,
            startAt: DateTime(2026, 12, 14, 15),
            endAt: DateTime(2026, 12, 14, 16),
            status: PlanBlockStatus.confirmed,
            source: BlockSource.manual,
          ),
        );
    final client = FakeNotificationClient(allowed: allowed);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(now)),
        appNotificationsProvider.overrideWithValue(AppNotifications(client)),
      ],
    );
    addTearDown(container.dispose);
    return (container, db, client);
  }

  test('계획대로 예약하고 계획에서 빠진 예약과 오늘 계획에 없는 떠 있는 알림을 지운다', () async {
    final (container, db, client) = await start();
    final scheduler = container.read(notificationSchedulerProvider);
    client.pending[999] = PlannedNotification(
      id: 999,
      kind: NotificationKind.taskStart,
      at: DateTime(2026, 12, 15, 9),
      body: '지운 블록',
    );
    client.active.addAll({briefingId, 777});

    expect(await scheduler.sync(), DateTime(2026, 12, 15, 4));
    expect(client.pending.keys, unorderedEquals([taskStartId, due3Id]));
    expect(client.pending[taskStartId]!.at, DateTime(2026, 12, 14, 14, 55));
    expect(client.pending[due3Id]!.route, '/tasks?task=1');
    // 오늘 아침 브리핑은 오늘 계획에 들어 남는다.
    expect(client.cancelled, unorderedEquals([999, 777]));
    expect(client.active, {briefingId});

    // 바뀐 것이 없으면 다시 예약하지 않는다.
    client.scheduled.clear();
    await scheduler.sync();
    expect(client.scheduled, isEmpty);

    // 블록을 지우면 그 시작 알림을 지우고, 오늘 알릴 일정이 없어져 떠 있던 아침 브리핑도 거둔다.
    await db.delete(db.planBlocks).go();
    await scheduler.sync();
    expect(client.pending.keys, [due3Id]);
    expect(client.cancelled, containsAll([taskStartId, briefingId]));
    expect(client.active, isEmpty);
  });

  test('떠 있는 알림의 id가 다음 날 알림으로 바뀌면 거둔 뒤 새로 예약한다', () async {
    final (container, db, client) = await start();
    final scheduler = container.read(notificationSchedulerProvider);
    await scheduler.sync();
    // 블록을 내일로 옮기면 할 일 시작 알림의 id는 그대로이고 오늘 계획에서 빠진다.
    client.active.add(taskStartId);
    await db
        .update(db.planBlocks)
        .write(
          PlanBlocksCompanion(
            startAt: Value(DateTime(2026, 12, 15, 15)),
            endAt: Value(DateTime(2026, 12, 15, 16)),
          ),
        );

    await scheduler.sync();
    expect(client.active, isNot(contains(taskStartId)));
    expect(client.pending[taskStartId]!.at, DateTime(2026, 12, 15, 14, 55));
  });

  test('알림 설정의 할 일 시작 알림을 끄면 그 알림만 예약하지 않는다', () async {
    final (container, db, client) = await start();
    await SettingsRepository(db).write(SettingKeys.notifyTaskStart, false);

    await container.read(notificationSchedulerProvider).sync();
    expect(client.pending.keys, [due3Id]);
  });

  test("'알림 전체'를 끄면 예약하지 않고 남은 예약을 지운다", () async {
    final (container, _, client) = await start(enabled: false);
    client.pending[999] = PlannedNotification(
      id: 999,
      kind: NotificationKind.due3h,
      at: DateTime(2026, 12, 15, 9),
      body: '전에 예약한 알림',
    );

    expect(await container.read(notificationSchedulerProvider).sync(), isNull);
    expect(client.scheduled, isEmpty);
    expect(client.pending, isEmpty);
  });

  test('OS 알림 권한이 없으면 예약하지 않고 남은 예약을 지운다', () async {
    final (container, _, client) = await start(allowed: false);
    client.pending[999] = PlannedNotification(
      id: 999,
      kind: NotificationKind.due3h,
      at: DateTime(2026, 12, 15, 9),
      body: '전에 예약한 알림',
    );

    expect(await container.read(notificationSchedulerProvider).sync(), isNull);
    expect(client.scheduled, isEmpty);
    expect(client.pending, isEmpty);
  });

  test('데모 모드면 예약하지 않고 예약과 떠 있는 알림을 모두 지운다', () async {
    final (container, _, client) = await start(demo: true);
    client.pending[999] = PlannedNotification(
      id: 999,
      kind: NotificationKind.due3h,
      at: DateTime(2026, 12, 15, 9),
      body: '실제 모드의 알림',
    );
    client.active.add(777);

    await container.read(notificationSchedulerProvider).sync();
    expect(client.scheduled, isEmpty);
    expect(client.pending, isEmpty);
    expect(client.active, isEmpty);
  });

  test('계기는 켤 때 맞추고, 로그아웃으로 로그인 전이 되면 곧바로 모두 지운다', () async {
    final (container, db, client) = await start();
    listenNotificationSchedule(container);
    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 100 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(done(), isTrue);
    }

    await until(() => client.pending.length == 2);
    await SettingsRepository(db)
        .write(SettingKeys.lmsSessionState, LmsSessionState.disconnected);
    await until(() => client.pending.isEmpty);
  });
}

// 알림 예약 맞추기와 그 계기. docs/architecture.md '알림'.
//
// [NotificationScheduler]는 지금 모드의 폰 DB(맞출 때마다 한 번 골라 그 DB만 읽음)에서 설정·할 일·일정(남은 할
// 일의 지난 블록 포함)·과목명을 읽어 알림 계획(`domain/notification_plan.dart`)을 세우고, OS에 예약된 목록과 견줘
// 맞춘다. 계획에 없는 예약은 지우고 새로 생기거나 바뀐 것만 예약하며, 알림 센터에 떠 있는 알림 가운데 오늘 계획에
// 없는 것은 거둔다. 데모 모드, 로그인 전, 알림 설정을 껐을 때([notificationSettingsOfProvider]), OS 알림 권한이
// 없을 때는 계획을 비우므로 예약과 떠 있는 알림이 모두 지워진다. 한 번에 하나씩 차례로 돌고 던지지 않는다(실패하면
// 기록만 남김). 백그라운드 동기화(`platform/background.dart`)도 같은 서비스를 부른다.
//
// [NotificationScheduleController]는 앱이 켜진 동안의 계기를 모은다. 앱을 켤 때, 앱으로 돌아올 때, 계획에 쓰는 표가
// 바뀐 뒤(모아서 한 번), 논리적 하루가 바뀔 때, 데모에 들고 날 때, 로그인 전이 되거나 벗어날 때(로그아웃·데이터
// 삭제) 맞춘다. `main.dart`가 앱을 띄운 뒤 [listenNotificationSchedule]로 건다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/data/repositories/class_slot_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/schedule_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/app_settings.dart';
import 'package:cnu_ai_assistant/domain/models/class_slot_entry.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/notification_plan.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/platform/notifications.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 앱 설정에서 알림 설정을 고르는 함수. 테스트는 덮어쓴다.
final notificationSettingsOfProvider =
    Provider<NotificationSettings Function(AppSettings settings)>(
      // 알림 설정 키(`notify*`)를 읽게 되면 그 값으로 바꾼다. 그전까지는 꺼 두어 아무것도 예약하지 않는다.
      (ref) =>
          (settings) => const NotificationSettings(enabled: false),
    );

/// 알림 예약을 지금 계획에 맞추는 서비스.
final notificationSchedulerProvider = Provider<NotificationScheduler>(
  NotificationScheduler.new,
);

/// 알림 예약을 지금 계획에 맞춘다. 부를 때마다 차례로 처리한다.
class NotificationScheduler {
  NotificationScheduler(this._ref);

  final Ref _ref;

  Future<Object?> _queue = Future<void>.value();

  /// 마지막으로 예약한 알림(id별). 같은 알림이 이미 예약돼 있으면 다시 예약하지 않으려고 견준다. 메모리에만 두므로
  /// 앱을 켠 뒤 처음 맞출 때는 모두 다시 예약한다(같은 id면 덮어씀).
  final Map<int, PlannedNotification> _scheduled = {};

  /// 지금 상태로 계획해 예약을 맞추고, 다음에 다시 맞출 때(다음 논리적 하루의 시작)를 돌려준다. 계획을 세우지
  /// 않았거나(데모 모드, 로그인 전, 알림 꺼짐, 권한 없음) 실패하면 null이다. 던지지 않는다.
  Future<DateTime?> sync() {
    final run = _queue.then((_) => _sync());
    _queue = run;
    return run;
  }

  Future<DateTime?> _sync() async {
    try {
      final client = _ref.read(appNotificationsProvider).client;
      final planned = await _plan(client);
      if (planned == null) return null;
      await _apply(client, planned.plan);
      return planned.next;
    } catch (error) {
      appLog(
        'notifications_sync_failed',
        area: 'notifications',
        data: {'error': errorKind(error)},
      );
      return null;
    }
  }

  /// 지금 세울 계획과 다음에 다시 맞출 때. 예약하지 않는 때면 빈 계획이다. 설정을 읽지 못하면 예약을 그대로 두고
  /// null이다.
  Future<({NotificationPlan plan, DateTime? next})?> _plan(
    NotificationClient client,
  ) async {
    const none = (plan: NotificationPlan.empty, next: null);
    if (_ref.read(appModeProvider) == AppMode.demo) return none;
    // 맞추는 동안 모드가 바뀌어도 한 DB만 읽게 여기서 한 번 고른다.
    final db = _ref.read(databaseProvider);
    final clock = _ref.read(clockProvider);
    final AppSettings settings;
    switch (await SettingsRepository(db).read()) {
      case Ok(:final value):
        settings = value;
      case Err(:final error):
        _logReadFailed(error);
        return null;
    }
    if (settings.lmsSessionState.beforeLogin) return none;
    final notify = _ref.read(notificationSettingsOfProvider)(settings);
    if (!notify.enabled || !await client.permitted()) return none;

    final now = clock.now();
    final boundary = settings.dayBoundaryMin;
    final today = logicalDate(now, dayBoundaryMin: boundary);
    DateTime dayAt(int offset) =>
        DateTime(today.year, today.month, today.day + offset);
    final List<TaskEntry> tasks;
    switch (await TaskRepository(db, clock: clock).read()) {
      case Ok(:final value):
        tasks = value;
      case Err(:final error):
        _logReadFailed(error);
        return null;
    }
    // 계획은 어제(논리적 하루)부터 [Defaults.notifyHorizonDays]일 뒤까지 하루마다 일정을 본다. 마감 24시간 전은
    // 남은 할 일의 지난 블록까지 보므로 그 블록은 범위 밖 것도 읽는다.
    final Schedule schedule;
    switch (await ScheduleRepository(db).read(
      start: logicalDayStart(dayAt(-1), dayBoundaryMin: boundary),
      end: logicalDayEnd(
        dayAt(Defaults.notifyHorizonDays),
        dayBoundaryMin: boundary,
      ),
      blocksOf: {
        for (final entry in tasks)
          if (entry.isRemaining) entry.task.id,
      },
    )) {
      case Ok(:final value):
        schedule = value;
      case Err(:final error):
        _logReadFailed(error);
        return null;
    }
    final List<ClassSlotEntry> slots;
    switch (await ClassSlotRepository(db).read()) {
      case Ok(:final value):
        slots = value;
      case Err(:final error):
        _logReadFailed(error);
        return null;
    }
    return (
      plan: planNotifications(
        now: now,
        dayBoundaryMin: boundary,
        settings: notify,
        schedule: schedule,
        tasks: tasks,
        courseNames: {
          for (final slot in slots) slot.course.id: slot.course.name,
        },
        todayRoute: Routes.today,
        taskRoute: notificationTaskRoute,
      ),
      next: logicalDayStart(dayAt(1), dayBoundaryMin: boundary),
    );
  }

  /// OS의 예약과 떠 있는 알림을 [plan]에 맞춘다.
  Future<void> _apply(NotificationClient client, NotificationPlan plan) async {
    final pending = await client.pendingIds();
    final active = await client.activeIds();
    final upcoming = {for (final n in plan.upcoming) n.id: n};
    var cancelled = 0;
    // 떠 있는 알림 가운데 오늘 계획에 없는 것을 먼저 거둔다. 그 id가 앞으로의 알림으로 바뀌었으면(마감이 늦춰짐,
    // 블록을 옮김) 지운 예약을 아래에서 새로 예약한다. 예약한 뒤에 거두면 방금 한 예약까지 지운다.
    for (final id in active) {
      if (plan.todayIds.contains(id)) continue;
      await client.cancel(id);
      pending.remove(id);
      _scheduled.remove(id);
      cancelled++;
    }
    // 오늘 계획에 든 지난 알림은 남긴다. Android는 OS가 알림을 몇 분 늦출 수 있어, 시각이 지났는데 아직 뜨지 않은
    // 예약을 지우면 그 알림이 오지 않는다.
    for (final id in pending) {
      if (upcoming.containsKey(id) || plan.todayIds.contains(id)) continue;
      await client.cancel(id);
      _scheduled.remove(id);
      cancelled++;
    }
    var scheduled = 0;
    for (final notification in plan.upcoming) {
      final last = _scheduled[notification.id];
      if (pending.contains(notification.id) &&
          last != null &&
          _same(last, notification)) {
        continue;
      }
      try {
        await client.schedule(notification);
        _scheduled[notification.id] = notification;
        scheduled++;
      } on ArgumentError {
        // 계획한 뒤 그 시각이 지났다. 다음에 맞출 때 계획에서 빠진다.
        appLog('notification_schedule_late', area: 'notifications');
      }
    }
    appLog(
      'notifications_synced',
      area: 'notifications',
      data: {
        'upcoming': plan.upcoming.length,
        'scheduled': scheduled,
        'cancelled': cancelled,
      },
    );
  }

  static bool _same(PlannedNotification a, PlannedNotification b) =>
      a.kind == b.kind &&
      a.at == b.at &&
      a.body == b.body &&
      a.route == b.route;

  static void _logReadFailed(AppError error) => appLog(
    'notifications_read_failed',
    area: 'notifications',
    data: errorLogData(error),
  );
}

/// 앱이 켜진 동안 알림 예약을 맞추는 계기. [listenNotificationSchedule]이 앱 수명 동안 듣는다.
final notificationScheduleProvider =
    NotifierProvider<NotificationScheduleController, void>(
      NotificationScheduleController.new,
    );

/// 알림 예약을 언제 맞출지 정한다.
///
/// 처음 만들 때(앱을 켤 때)와, 앱 모드나 로그인 전인지가 바뀌어 다시 만들 때(데모에 들고 남, 로그인, 로그아웃·데이터
/// 삭제) 곧바로 맞춘다. 앱으로 돌아올 때(OS 알림 권한을 바꾸고 왔을 수 있음)와 논리적 하루가 바뀔 때도 맞추고, 계획에
/// 쓰는 표가 바뀌면 [debounce]만큼 모았다가 맞춘다(재계산이 쓰는 블록 변경까지 한 번에).
class NotificationScheduleController extends Notifier<void> {
  /// 표가 바뀐 뒤 맞추기까지 기다리는 시간. 그사이 다시 바뀌면 다시 기다린다.
  static const debounce = Duration(seconds: 2);

  Timer? _debounce;
  Timer? _nextDay;

  @override
  void build() {
    final db = ref.watch(databaseProvider);
    ref.watch(appModeProvider);
    ref.watch(
      settingsProvider.select(
        (settings) => settings.value?.lmsSessionState.beforeLogin,
      ),
    );
    final updates = db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            db.planBlocks,
            db.tasks,
            db.lmsItems,
            db.events,
            db.fixedBlocks,
            db.classSlots,
            db.classExceptions,
            db.settings,
          ]),
        )
        .listen((_) => _schedule());
    final lifecycle = AppLifecycleListener(onResume: _syncNow);
    ref.onDispose(() {
      _debounce?.cancel();
      _nextDay?.cancel();
      unawaited(updates.cancel());
      lifecycle.dispose();
    });
    scheduleMicrotask(_syncNow);
  }

  void _schedule() {
    if (!ref.mounted) return;
    _debounce?.cancel();
    _debounce = Timer(debounce, _syncNow);
  }

  Future<void> _syncNow() async {
    if (!ref.mounted) return;
    _debounce?.cancel();
    final next = await ref.read(notificationSchedulerProvider).sync();
    if (!ref.mounted) return;
    _nextDay?.cancel();
    if (next == null) return;
    final wait = next.difference(ref.read(clockProvider).now());
    _nextDay = Timer(
      wait < const Duration(seconds: 1) ? const Duration(seconds: 1) : wait,
      _syncNow,
    );
  }
}

/// 앱을 띄운 뒤 한 번 부른다. 알림 예약의 계기를 앱 수명 동안 건다.
void listenNotificationSchedule(ProviderContainer container) =>
    container.listen(notificationScheduleProvider, (_, _) {});

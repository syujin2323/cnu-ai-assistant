// 예약 알림. docs/architecture.md '알림', docs/screens.md '18 알림'.
//
// `flutter_local_notifications`를 부르는 곳은 이 파일 하나다. 초기화(`timezone`의 Asia/Seoul), OS 알림 권한 확인과
// 요청, 이 앱의 OS 알림 설정 열기, `zonedSchedule`, 예약된 목록과 떠 있는 목록 읽기, 지우기, 누른 알림의 경로 받기를
// 둔다. Android는 정확한 알람(`AndroidScheduleMode.exactAllowWhileIdle`)으로 예약하고, 쓸 수 없는 기기에서만 OS가 늦출
// 수 있는 예약(`inexactAllowWhileIdle`)을 쓴다. iOS는 초기화할 때 권한을 묻지 않고
// [NotificationClient.requestPermission]에서만 묻는다.
//
// 알림의 payload는 누르면 열 go_router 경로이고, [notificationRoute]가 정해 둔 꼴만 받는다. bootstrap이 앱을 켤 때
// [AppNotifications.initialize]를 부르고, 앱을 켠 알림의 경로를 `launchPayloadProvider`로 라우터에 넘긴다. 앱이 켜져
// 있는 동안 누른 알림의 경로는 [AppNotifications.taps]로 낸다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/domain/notification_plan.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// 할 일 [id]의 할 일 시트를 여는 03 할 일 경로(마감 임박 알림의 payload).
String notificationTaskRoute(int id) {
  assert(id > 0, '할 일 id는 1부터다');
  return Routes.tasksTaskSheet(id);
}

const _taskRoutePrefix = '${Routes.tasks}?${Routes.taskSheetParam}=';
final _taskId = RegExp(r'^[1-9][0-9]*$');

/// 알림 payload가 정해 둔 경로면 다시 만든 경로를, 아니면 null을 돌려준다. 받는 꼴은 02 홈(`/today`)과 03 할 일
/// (`/tasks`, 할 일 시트를 열 때는 `/tasks?task=<양의 정수>`)을 글자 그대로 쓴 것뿐이고, 인코딩·점 경로·다른 쿼리가
/// 섞인 꼴은 버린다.
/// Android의 MainActivity는 다른 앱도 열 수 있어 알림 intent의 payload를 아무나 보낼 수 있으므로 여기서 거른다.
String? notificationRoute(String? payload) {
  if (payload == Routes.today || payload == Routes.tasks) return payload;
  if (payload == null || !payload.startsWith(_taskRoutePrefix)) return null;
  final raw = payload.substring(_taskRoutePrefix.length);
  if (!_taskId.hasMatch(raw)) return null;
  final id = int.tryParse(raw);
  return id == null ? null : notificationTaskRoute(id);
}

/// 알림 플러그인 호출. 테스트는 가짜로 바꾼다.
abstract interface class NotificationClient {
  /// 플러그인과 시간대를 준비한다. 앱이 켜져 있는 동안 알림을 누르면 [onTap]에 payload를 넘긴다.
  Future<void> initialize({required void Function(String? payload) onTap});

  /// 앱을 켠 알림의 payload. 알림으로 켜지지 않았으면 null이다.
  Future<String?> launchPayload();

  /// OS 알림 권한이 있는지.
  Future<bool> permitted();

  /// OS 권한 창을 띄우고 허용했는지 돌려준다. 이미 정했으면 창 없이 지금 값을 돌려준다.
  Future<bool> requestPermission();

  /// 이 앱의 OS 알림 설정 화면을 열고 열었는지 돌려준다.
  Future<bool> openSettings();

  /// [notification]을 예약한다. 같은 id가 있으면 덮어쓴다. 지난 시각이면 [ArgumentError]다.
  Future<void> schedule(PlannedNotification notification);

  /// 예약해 두고 아직 뜨지 않은 알림의 id.
  Future<Set<int>> pendingIds();

  /// 알림 센터에 떠 있는 이 앱 알림의 id.
  Future<Set<int>> activeIds();

  /// [id]의 예약과 떠 있는 알림을 지운다.
  Future<void> cancel(int id);

  /// 이 앱의 예약과 떠 있는 알림을 모두 지운다.
  Future<void> cancelAll();
}

/// [FlutterLocalNotificationsPlugin]을 쓰는 [NotificationClient].
class PluginNotificationClient implements NotificationClient {
  PluginNotificationClient([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  // 알림의 작은 아이콘(res/drawable/ic_notification.xml). 이름으로만 부르므로 res/raw/keep.xml이 release 빌드의
  // 리소스 줄이기에서 지킨다.
  static const _androidIcon = 'ic_notification';

  static const _seoul = 'Asia/Seoul';

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
  }) async {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(_seoul));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_androidIcon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
  }

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }

  @override
  Future<bool> permitted() async {
    final android = _android;
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final options = await _ios?.checkPermissions();
    return options?.isEnabled ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _android;
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<bool> openSettings() async =>
      await (_android?.openAppNotificationSettings() ??
          _ios?.openAppNotificationSettings()) ??
      false;

  @override
  Future<void> schedule(PlannedNotification notification) async {
    final at = notification.at;
    await _plugin.zonedSchedule(
      id: notification.id,
      scheduledDate: tz.TZDateTime(
        tz.getLocation(_seoul),
        at.year,
        at.month,
        at.day,
        at.hour,
        at.minute,
        at.second,
      ),
      notificationDetails: _details(notification),
      androidScheduleMode: await _scheduleMode(),
      body: notification.body,
      payload: notification.route,
    );
  }

  /// 정확한 알람을 쓸 수 없는데(Android 12에서 사용자가 끔) 그대로 예약하면 플러그인이 던지므로, 그때는 OS가 늦출 수
  /// 있는 예약으로 둔다.
  Future<AndroidScheduleMode> _scheduleMode() async =>
      await _android?.canScheduleExactNotifications() ?? false
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  @override
  Future<Set<int>> pendingIds() async => {
    for (final request in await _plugin.pendingNotificationRequests())
      request.id,
  };

  @override
  Future<Set<int>> activeIds() async => {
    for (final active in await _plugin.getActiveNotifications()) ?active.id,
  };

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  /// 종류의 Android 채널(OS 설정에 보이는 이름)과 여러 줄 문구를 담는다. iOS는 초기화의 기본값대로 앱을 쓰는
  /// 중에도 띄운다.
  static NotificationDetails _details(PlannedNotification notification) {
    final (id, name, description, importance) = switch (notification.kind) {
      NotificationKind.briefing => (
        'briefing',
        '아침 브리핑',
        '기상 시각 뒤에 오늘 수업·일정과 할 일 수를 알려요.',
        Importance.defaultImportance,
      ),
      NotificationKind.taskStart => (
        'task_start',
        '할 일 시작',
        '확정한 할 일이 시작하기 전에 알려요.',
        Importance.high,
      ),
      NotificationKind.due24h || NotificationKind.due3h => (
        'due_soon',
        '마감 임박',
        '할 일의 마감이 다가오면 알려요.',
        Importance.high,
      ),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        name,
        channelDescription: description,
        importance: importance,
        priority: importance == Importance.high
            ? Priority.high
            : Priority.defaultPriority,
        styleInformation: BigTextStyleInformation(notification.body),
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }
}

/// 앱이 켜져 있는 동안 누른 알림.
final class NotificationTap {
  const NotificationTap(this.route, {required this.routed});

  /// 옮길 경로([notificationRoute]를 지난 것). 경로를 싣지 않는 아침 브리핑은 02 홈 경로다.
  final String route;

  /// 알림이 경로를 실었는지(할 일 시작·마감 임박). 아침 브리핑이면 false다.
  final bool routed;
}

/// 앱의 예약 알림. 시작과 누른 알림의 경로를 맡고, 예약·지우기는 [client]를 그대로 쓴다.
class AppNotifications {
  AppNotifications(this.client);

  final NotificationClient client;

  late final _taps = StreamController<NotificationTap>.broadcast(
    onListen: _flush,
  );

  /// 듣는 쪽이 없을 때 누른 알림. 처음 듣는 쪽이 생기면 낸다(마지막 하나만 둠).
  NotificationTap? _pendingTap;

  /// 앱이 켜져 있는 동안 누른 알림. 경로는 [notificationRoute]를 지난 것만 내고, 경로가 없는 알림(아침 브리핑)은
  /// 02 홈 경로에 [NotificationTap.routed] false로 낸다. 듣는 쪽(라우터)이 생기기 전에 누른 알림은 마지막 하나를
  /// 두었다가 처음 듣는 쪽에 낸다. 라우터가 첫 화면에 도착하기 전에 받은 알림은 라우터가 다시 두었다가 도착한 뒤
  /// 옮긴다(`app/router.dart`).
  Stream<NotificationTap> get taps => _taps.stream;

  /// 플러그인을 준비하고 앱을 켠 알림의 경로를 돌려준다. 알림으로 켜지지 않았거나 경로가 정해 둔 꼴이 아니면
  /// null이다. 실패하면 기록만 남기고 null이다(던지지 않음).
  Future<String?> initialize() async {
    // 시간대 준비가 부른 곳(bootstrap)의 다음 준비보다 먼저 동기로 돌지 않게 한 번 넘긴다.
    await Future<void>.value();
    try {
      await client.initialize(onTap: _onTap);
      return notificationRoute(await client.launchPayload());
    } catch (error) {
      appLog(
        'notifications_init_failed',
        area: 'notifications',
        data: {'error': errorKind(error)},
      );
      return null;
    }
  }

  void _onTap(String? payload) {
    // 경로를 싣지 않는 알림은 아침 브리핑뿐이다. 플러그인은 Android에서 빈 문자열, iOS에서 null을 넘긴다.
    final NotificationTap tap;
    if (payload == null || payload.isEmpty) {
      tap = const NotificationTap(Routes.today, routed: false);
    } else if (notificationRoute(payload) case final route?) {
      tap = NotificationTap(route, routed: true);
    } else {
      return;
    }
    if (_taps.hasListener) {
      _taps.add(tap);
    } else {
      _pendingTap = tap;
    }
  }

  void _flush() {
    final tap = _pendingTap;
    _pendingTap = null;
    if (tap != null) _taps.add(tap);
  }
}

/// 앱의 예약 알림. bootstrap이 앱을 켤 때 초기화한 것으로 덮어쓴다.
final appNotificationsProvider = Provider<AppNotifications>(
  (ref) => AppNotifications(PluginNotificationClient()),
);

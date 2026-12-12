// 예약 알림 플러그인 대신 쓰는 가짜(`platform/notifications.dart`의 `NotificationClient`).

import 'package:cnu_ai_assistant/domain/notification_plan.dart';
import 'package:cnu_ai_assistant/platform/notifications.dart';

/// 예약과 떠 있는 알림을 메모리에 두고, 부른 일을 적는 가짜.
class FakeNotificationClient implements NotificationClient {
  FakeNotificationClient({
    this.allowed = true,
    this.launch,
    this.grantOnRequest = false,
    this.settingsOpen = true,
  });

  /// OS 알림 권한이 있는지.
  bool allowed;

  /// 권한 창에서 허용하는지. 이미 허용돼 있으면 보지 않는다.
  bool grantOnRequest;

  /// OS 알림 설정 화면을 열 수 있는지.
  bool settingsOpen;

  /// 권한 창을 띄운 수.
  int requests = 0;

  /// OS 알림 설정 화면을 연 수.
  int settingsOpened = 0;

  /// 앱을 켠 알림의 payload.
  String? launch;

  /// 예약해 둔 알림(id별).
  final Map<int, PlannedNotification> pending = {};

  /// 알림 센터에 떠 있는 알림의 id.
  final Set<int> active = {};

  /// 예약한 알림(부른 차례).
  final List<PlannedNotification> scheduled = [];

  /// 지운 id(부른 차례).
  final List<int> cancelled = [];

  /// 초기화에서 받은 누름 처리기.
  void Function(String? payload)? onTap;

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
  }) async => this.onTap = onTap;

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> permitted() async => allowed;

  @override
  Future<bool> requestPermission() async {
    requests++;
    if (grantOnRequest) allowed = true;
    return allowed;
  }

  @override
  Future<bool> openSettings() async {
    if (settingsOpen) settingsOpened++;
    return settingsOpen;
  }

  @override
  Future<void> schedule(PlannedNotification notification) async {
    scheduled.add(notification);
    pending[notification.id] = notification;
  }

  @override
  Future<Set<int>> pendingIds() async => {...pending.keys};

  @override
  Future<Set<int>> activeIds() async => {...active};

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    pending.remove(id);
    active.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelled.addAll({...pending.keys, ...active});
    pending.clear();
    active.clear();
  }
}

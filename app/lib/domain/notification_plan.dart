// 예약 알림 한 건의 값. docs/architecture.md '알림', docs/screens.md '18 알림'.
//
// 알림 계획이 만들고 `platform/notifications.dart`가 예약한다. 알림은 제목 줄 없이 [PlannedNotification.body]
// 하나로 보인다.

/// 알림 종류. OS 설정에 보이는 알림 채널을 고른다(마감 24시간 전·3시간 전은 '마감 임박' 채널 하나).
enum NotificationKind {
  /// 아침 브리핑.
  briefing,

  /// 확정 블록의 할 일 시작.
  taskStart,

  /// 마감 24시간 전.
  due24h,

  /// 마감 3시간 전.
  due3h,
}

/// 예약할 알림 한 건.
final class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.kind,
    required this.at,
    required this.body,
    this.route,
  });

  /// 알림 id. 같은 id로 다시 예약하면 앞의 예약을 덮어쓴다.
  final int id;

  final NotificationKind kind;

  /// 보내는 시각. 앱의 다른 시각처럼 한국 시각의 벽시계 값이다(`domain/clock.dart`).
  final DateTime at;

  /// 문구. 묶은 알림은 줄바꿈으로 잇는다.
  final String body;

  /// 누르면 열 go_router 경로. null이면 누르면 앱을 열 때와 같다(아침 브리핑).
  final String? route;
}

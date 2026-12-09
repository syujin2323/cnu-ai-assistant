/// 일정을 누가 넣었는지. [notification]은 07 알림 감지(스토어 공개 뒤)로 넣은 일정이다.
enum EventSource { manual, ai, notification }

/// 한 번뿐인 개인 일정. `events` 표의 한 행.
///
/// 반복 규칙은 두지 않는다. 반복 일정은 `FixedBlock`이다.
class Event {
  const Event({
    required this.id,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.allDay,
    this.place,
    this.prep,
    this.reminderMinutes,
    required this.source,
    this.leisure,
  });

  final int id;

  final String title;

  final DateTime startAt;

  final DateTime endAt;

  final bool allDay;

  final String? place;

  /// 준비물.
  final String? prep;

  /// 직접 추가 폼 '알림' 칸의 값(시작 몇 분 전). 알림은 재설계 예정이라 값만 저장하고
  /// 아직 쓰지 않는다(docs/architecture.md '알림').
  final int? reminderMinutes;

  final EventSource source;

  /// 사용자가 고른 여가 표시. null이면 고르지 않았고, 제목 낱말로 짐작한다(docs/decisions.md 2026-12-09
  /// '이번 주 돌아보기를 기획 명세 2판대로 넓힌다'의 약속).
  final bool? leisure;
}

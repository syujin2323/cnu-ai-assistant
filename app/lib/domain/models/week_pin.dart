/// 주간 리스트에 사용자가 넣거나 뺀 할 일. `week_pins` 표의 한 행.
///
/// AI 비서나 03 할 일에서 이번 주에 넣거나 뺀 할 일은 그 주가 끝날 때(다음 월요일 하루 경계)까지 자동 선정이 바꾸지
/// 않는다(docs/decisions.md 2026-12-03 '주간 리스트는 앱을 열 때와 데이터가 바뀔 때 놓아 보고 뽑는다'). 지난 주의 행은
/// 쓰지 않고, 앱 시작 때 보관 기간이 지난 행을 지운다.
class WeekPin {
  const WeekPin({
    required this.id,
    required this.weekStart,
    required this.taskId,
    required this.include,
    required this.createdAt,
  });

  final int id;

  /// 그 주 월요일(`YYYY-MM-DD`, 논리적 하루).
  final String weekStart;

  /// `tasks.id`. 할 일을 지워도 행은 남고 쓰이지 않는다(외래 키를 두지 않음).
  final int taskId;

  /// true면 넣음, false면 뺌.
  final bool include;

  final DateTime createdAt;
}

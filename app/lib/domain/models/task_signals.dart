import 'package:cnu_ai_assistant/domain/models/task_level_default.dart';

/// 할 일 하나가 아니라 이 사용자의 할 일 전체에서 오는 값. 할 일 저장소가 한 번 읽어 목록의 모든
/// [TaskEntry](`task_entry.dart`)에 같은 인스턴스로 실어 준다.
///
/// 지금은 과목·종류 짝의 중요도·난이도 수정값이다(docs/decisions.md 2026-12-03 '난이도·중요도는 종류와 제목
/// 낱말 표로 정한다').
final class TaskSignals {
  const TaskSignals({this.levelDefaults = const []});

  /// 아무 값도 없는 신호. 테스트와 저장소 밖에서 만든 할 일이 쓴다.
  static const none = TaskSignals();

  /// 과목·종류 짝의 중요도·난이도 수정값(`task_level_defaults`).
  final List<TaskLevelDefault> levelDefaults;
}

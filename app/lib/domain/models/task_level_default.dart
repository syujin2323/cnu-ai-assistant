import 'package:cnu_ai_assistant/domain/models/task.dart';

/// 과목·종류 짝의 중요도·난이도 수정값. `task_level_defaults` 표의 한 행.
///
/// 사용자가 과목이 있는 할 일의 중요도나 난이도를 고치면 그 (과목, 종류) 짝으로 저장하고, 같은 과목·같은
/// 종류로 그 뒤에 생긴 할 일(id가 [sinceTaskId]보다 큰 것)에 제목 낱말 표보다 먼저 쓴다(docs/decisions.md
/// 2026-12-03 '난이도·중요도는 종류와 제목 낱말 표로 정한다', '기획 답변에 없어 구현 전에 정한 것').
class TaskLevelDefault {
  const TaskLevelDefault({
    required this.id,
    required this.courseId,
    required this.kind,
    this.importance,
    this.difficulty,
    required this.sinceTaskId,
    required this.updatedAt,
  });

  final int id;

  /// `courses.id`.
  final int courseId;

  final TaskKind kind;

  /// 고친 중요도. null이면 이 짝에서 중요도는 고치지 않았다.
  final TaskLevel? importance;

  /// 고친 난이도. null이면 이 짝에서 난이도는 고치지 않았다.
  final TaskLevel? difficulty;

  /// 이 값을 고친 할 일의 id. 이 id보다 큰(그 뒤에 생긴) 할 일에만 쓴다.
  final int sinceTaskId;

  final DateTime updatedAt;
}

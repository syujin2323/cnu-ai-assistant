import 'package:cnu_ai_assistant/domain/models/task.dart';

/// 과목. `courses` 표의 한 행.
///
/// LMS 과목 목록에서 받거나 사용자가 직접 만든다. 동기화는 학기 값이 가장 최근인
/// 과목과 [name]이 같고 [remoteId]가 null인 행이 있으면 그 행에 [remoteId]와
/// [semester]를 채워 합친다(docs/architecture.md '폰 DB').
class Course {
  const Course({
    required this.id,
    this.remoteId,
    this.semester,
    required this.name,
    this.color,
    this.lastSeenAt,
    this.importance,
  });

  final int id;

  /// LMS 과목 ID. 직접 만든 과목은 null.
  final String? remoteId;

  /// LMS 과목 목록 응답의 학기 값 그대로. 직접 만든 과목은 null.
  final String? semester;

  final String name;

  /// 과목 색(ARGB 32비트 정수). 쓰는 방식은 아직 정하지 않았다.
  final int? color;

  /// 동기화에서 마지막으로 본 시각.
  final DateTime? lastSeenAt;

  /// '이 과목 중요도'. null이면 보통이다. 높음이면 이 과목 할 일의 중요도를 한 단계 올리고 낮음이면 내린다
  /// (docs/decisions.md 2026-12-03 '난이도·중요도는 종류와 제목 낱말 표로 정한다').
  final TaskLevel? importance;
}

import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_level_default.dart';

/// 할 일 하나가 아니라 이 사용자의 할 일 전체에서 오는 값. 할 일 저장소가 한 번 읽어 목록의 모든
/// [TaskEntry](`task_entry.dart`)에 같은 인스턴스로 실어 준다.
///
/// 과목·종류 짝의 중요도·난이도 수정값(docs/decisions.md 2026-12-03 '난이도·중요도는 종류와 제목 낱말 표로
/// 정한다')과, 걸린 시간 기록에서 얻은 보정 계수·과목·종류별 가운데 값(같은 날 '예상 시간은 말한 값, 내 규칙, 걸린
/// 시간 기록, 기본표 순서로 정한다')이다. 기록에서 계산하는 것은 `domain/estimate.dart`의 [buildTaskSignals]다.
final class TaskSignals {
  const TaskSignals({
    this.levelDefaults = const [],
    this.factorTenths = 10,
    this.factorRecords = 0,
    this.history = const {},
  });

  /// 아무 값도 없는 신호. 테스트와 저장소 밖에서 만든 할 일이 쓴다.
  static const none = TaskSignals();

  /// 과목·종류 짝의 중요도·난이도 수정값(`task_level_defaults`).
  final List<TaskLevelDefault> levelDefaults;

  /// 보정 계수 × 10(10이면 1.0, 13이면 1.3). 기록이 3건보다 적으면 10이다.
  final int factorTenths;

  /// 보정 계수에 쓴 기록 수(최근 10건까지).
  final int factorRecords;

  /// (과목 id, 종류)별 걸린 시간의 가운데 값. 기록이 2건 이상 남은 짝만 있다.
  final Map<(int, TaskKind), PairHistory> history;
}

/// 같은 과목·종류의 걸린 시간 기록에서 얻은 가운데 값.
final class PairHistory {
  const PairHistory({required this.minutes, required this.count});

  /// 가운데 값(분).
  final int minutes;

  /// 가운데 값에 쓴 기록 수.
  final int count;

  @override
  bool operator ==(Object other) =>
      other is PairHistory && other.minutes == minutes && other.count == count;

  @override
  int get hashCode => Object.hash(minutes, count);

  @override
  String toString() => 'PairHistory($minutes, $count)';
}

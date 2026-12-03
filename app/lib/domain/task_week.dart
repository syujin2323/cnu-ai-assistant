// 03 할 일 '주간 할 일'의 기준. docs/screens.md '03 할 일'. 10 나의 학기 카드('이번 주 할 일 N개')도 같은 기준으로
// 센다.

import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 마감이 지난 직접 만든 할 일을 주간 할 일 맨 위에 두는 시간.
const int pastDueTopHours = 48;

/// 주간 할 일에 드는지: 남은 할 일 가운데 주간 리스트([week], docs/decisions.md 2026-12-03 '주간 리스트는 …')에 든
/// 일과, 마감이 48시간 안으로 지난 직접 만든 일(맨 위)이다. '지난 할 일'([isPastTask])은 들지 않는다. 배치 엔진이
/// 아직 돌지 않아 [week]가 없으면 오늘부터 7일 뒤까지 마감인 일이다(마감 날짜는 마감 문구와 같은 규칙,
/// [dueDayOffset]). 마감이 없는 일은 주간 리스트에 넣지 않았으면 들지 않는다.
bool inWeeklyTasks(
  TaskEntry entry, {
  required DateTime now,
  required int dayBoundaryMin,
  WeekPlan? week,
}) {
  if (!entry.isRemaining || isPastTask(entry, now: now)) return false;
  final dueAt = entry.task.dueAt;
  if (week != null) {
    return week.entries.any((e) => e.taskId == entry.task.id) ||
        (dueAt?.isBefore(now) ?? false);
  }
  if (dueAt == null) return false;
  return dueDayOffset(dueAt, now: now, dayBoundaryMin: dayBoundaryMin) <= 7;
}

/// '지난 할 일'인지: 마감이 지난 LMS 할 일(늦은 제출이 열려 있는지 알 수 없음)과 마감이 [pastDueTopHours]시간 넘게
/// 지난 직접 만든 할 일이다. 자동으로 놓지 않고 [다시 놓기]로만 놓는다(docs/decisions.md 2026-12-03 '우선도와 실행
/// 가능 검사를 두고 …').
bool isPastTask(TaskEntry entry, {required DateTime now}) {
  final dueAt = entry.task.dueAt;
  if (dueAt == null || dueAt.isAfter(now)) return false;
  if (entry.task.lmsKey != null) return true;
  return now.difference(dueAt) >= const Duration(hours: pastDueTopHours);
}

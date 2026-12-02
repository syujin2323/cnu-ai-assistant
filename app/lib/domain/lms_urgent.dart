// LMS에서 새로 받은 할 일 가운데 긴급 재배치안을 볼 것(docs/screens.md '긴급 과업 재배치안', 기획 답변 U-2).
//
// 동기화는 백그라운드에서도 돌아 거기서 카드를 띄울 수 없으므로, 앱이 화면에 있을 때 할 일 목록이 바뀌면
// 마지막으로 본 때([since]) 뒤에 처음 보인 LMS 할 일만 고른다. 실제로 긴급인지(빈 자리만으로 마감 전에 다 놓을 수
// 없는지)는 재배치안 계산이 정한다.

import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';

/// [since] 뒤에 처음 보인 LMS 할 일 가운데 남은 일이고 마감이 지금부터 48시간 안인 것의 id(마감 순서).
List<int> newUrgentLmsTaskIds(
  List<TaskEntry> entries, {
  required DateTime since,
  required DateTime now,
}) {
  final window = now.add(const Duration(hours: Defaults.urgentWindowHours));
  final picked = [
    for (final entry in entries)
      if (entry.lmsItem case final item?
          when item.firstSeenAt.isAfter(since) &&
              entry.task.status == TaskStatus.todo &&
              entry.isRemaining &&
              entry.task.dueAt != null &&
              entry.task.dueAt!.isAfter(now) &&
              !entry.task.dueAt!.isAfter(window))
        entry,
  ]..sort((a, b) => a.task.dueAt!.compareTo(b.task.dueAt!));
  return [for (final entry in picked) entry.task.id];
}

/// [entries]의 LMS 항목 가운데 가장 늦게 처음 보인 때. 없으면 null이다.
DateTime? latestLmsSeen(List<TaskEntry> entries) {
  DateTime? latest;
  for (final entry in entries) {
    final seen = entry.lmsItem?.firstSeenAt;
    if (seen != null && (latest == null || seen.isAfter(latest))) {
      latest = seen;
    }
  }
  return latest;
}

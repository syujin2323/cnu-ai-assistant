// 03 할 일 주간 탭 위의 비교 문구(기획 답변 M-1·M-8·M-14, domain/motivation.dart). 03 할 일(`task_list_screen.dart`)이
// 주간 할 일 탭에서 그린다(docs/screens.md '03 할 일').
//
// 10 나의 '기록 비교 문구 보기'가 꺼져 있거나, 기록이 모자라거나, 좋아지지 않았으면 null이다. 문구는 그 주 동안
// 같은 값이라(기록과 놓친 마감은 지난 주들의 것) 그 주 처음 열 때 뜨고 그 주가 끝나면 사라진다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 비교 문구. 읽는 중이거나 보이지 않을 때는 null이다.
final recordComparisonProvider = Provider.autoDispose<String?>((ref) {
  final settings = ref.watch(settingsProvider).value;
  final tasks = ref.watch(taskEntriesProvider).value;
  if (settings == null || tasks == null || !settings.showRecordComparison) {
    return null;
  }
  final now = ref.watch(clockProvider).now();
  final monday = weekMonday(now, dayBoundaryMin: settings.dayBoundaryMin);
  final recentFrom = monday.subtract(const Duration(days: 7 * comparedWeeks));
  final beforeFrom = monday.subtract(
    const Duration(days: 7 * comparedWeeks * 2),
  );
  return comparisonText(
    records: settings.weekRecords,
    thisMonday: monday,
    missedRecent: missedDeadlines(
      tasks,
      from: recentFrom,
      until: monday,
      now: now,
    ),
    missedBefore: missedDeadlines(
      tasks,
      from: beforeFrom,
      until: recentFrom,
      now: now,
    ),
  );
});

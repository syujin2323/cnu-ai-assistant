import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/features/today/today_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final class WeekReviewCardContent {
  const WeekReviewCardContent({
    required this.changeText,
    required this.next,
    required this.progress,
  });

  final String changeText;
  final NextItem? next;
  final TodayProgress progress;
}

/// 4주 전부터 이번 주까지의 마감과 지킨 마감. 할 일만 읽으므로 카드가 다른 데이터를 기다리지 않는다.
final weekTalliesProvider = Provider<AsyncValue<List<WeekTally>>>((ref) {
  final now = ref.watch(minuteClockProvider);
  final boundary =
      ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
      Defaults.dayBoundaryMin;
  final monday = logicalWeekStart(now, dayBoundaryMin: boundary);
  return ref
      .watch(taskEntriesProvider)
      .whenData((tasks) => countWeekTallies(tasks, monday: monday));
});

String weekChangeTextOf(List<WeekTally> tallies) => weekChangeText(
  thisWeek: computeKeptPercent(tallies.last),
  lastWeek: computeKeptPercent(tallies[tallies.length - 2]),
);

/// 02 홈의 이번 주 카드.
final weekReviewCardProvider = Provider<AsyncValue<WeekReviewCardContent>>((
  ref,
) {
  final home = ref.watch(todayHomeProvider);
  final tallies = ref.watch(weekTalliesProvider);
  final tasks = ref.watch(taskEntriesProvider).value ?? const <TaskEntry>[];
  return switch ((home, tallies)) {
    (AsyncData(value: final home), AsyncData(value: final tallies)) =>
      AsyncData(
        WeekReviewCardContent(
          changeText: weekChangeTextOf(tallies),
          next: pickNextItem(
            home.items,
            now: home.now,
            courseNames: home.courseNames,
          ),
          progress: countTodayProgress(
            home.blocks,
            tasks,
            todayStart: logicalDayStart(
              home.date,
              dayBoundaryMin: home.dayBoundaryMin,
            ),
            todayEnd: logicalDayEnd(
              home.date,
              dayBoundaryMin: home.dayBoundaryMin,
            ),
          ),
        ),
      ),
    (AsyncError(:final error, :final stackTrace), _) ||
    (
      _,
      AsyncError(:final error, :final stackTrace),
    ) => AsyncError(error, stackTrace),
    _ => const AsyncLoading(),
  };
});

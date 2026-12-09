import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/free_slots.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/week_eve.dart';
import 'package:cnu_ai_assistant/domain/week_promise.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/domain/week_sleep.dart';
import 'package:cnu_ai_assistant/domain/week_slides.dart';
import 'package:cnu_ai_assistant/domain/week_streak.dart';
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
  final DayProgress progress;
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

/// [monday] 주(그 주 월요일)의 이용자 평균(0–100, `GET /v1/week-rate`). 서버가 평균을 주지 않거나(보고가 정한
/// 수보다 적음) 받지 못하면(데모 모드, 연결 실패 등) null이다. 받지 못한 것을 오류로 던지지 않는 것은, 화면에서는
/// 평균이 없을 때와 같고(점선·범례·둘째 줄을 두지 않음) 던지면 Riverpod이 스스로 다시 시도해 서버를 거듭 부르기
/// 때문이다.
///
/// 평균을 받았을 때만 화면을 닫아도 값을 남겨, 앱이 켜져 있는 동안 다시 묻지 않는다. null은 남기지 않아 다음에
/// 화면을 열 때 다시 묻는다(그사이 보고가 정한 수를 넘을 수 있음). 클라이언트를 보므로 모드가 바뀌면 다시 읽는다.
final weekAverageProvider = FutureProvider.autoDispose.family<int?, DateTime>((
  ref,
  monday,
) async {
  final result = await ref.watch(weekRateClientProvider).fetchAverage(monday);
  switch (result) {
    case Ok(value: final average?):
      if (ref.mounted) ref.keepAlive();
      return average;
    case Ok():
      return null;
    case Err(error: ApiError(code: 'demo')):
      return null;
    case Err(:final error):
      appLog(
        'week_average_failed',
        area: 'week_rate',
        data: errorLogData(error),
      );
      return null;
  }
});

/// 지난주(지금 논리적 주의 월요일 7일 전) 이용자 평균([weekAverageProvider]). 이번 주 돌아보기 첫 영역의 점선과
/// 둘째 줄이 쓴다. 지난주 비율을 보낼 때와 같은 주다.
final lastWeekAverageProvider = Provider.autoDispose<AsyncValue<int?>>((ref) {
  final now = ref.watch(minuteClockProvider);
  final boundary =
      ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
      Defaults.dayBoundaryMin;
  final monday = logicalWeekStart(now, dayBoundaryMin: boundary);
  return ref.watch(
    weekAverageProvider(DateTime(monday.year, monday.month, monday.day - 7)),
  );
});

/// 이번 주 돌아보기의 주말 여유. 오늘부터 일요일까지의 하루([dayHomeProvider])와 할 일·규칙을 읽는다.
final weekendCopyProvider = Provider<AsyncValue<WeekendCopy>>((ref) {
  final now = ref.watch(minuteClockProvider);
  final boundary =
      ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
      Defaults.dayBoundaryMin;
  final today = logicalDate(now, dayBoundaryMin: boundary);
  final homes = List.generate(
    DateTime.sunday + 1 - today.weekday,
    (i) => ref.watch(
      dayHomeProvider(DateTime(today.year, today.month, today.day + i)),
    ),
  );
  final tasks = ref.watch(taskEntriesProvider);
  final config = ref.watch(plannerConfigProvider);
  final failed = [tasks, ...homes].where((value) => value.hasError);
  if (failed.isNotEmpty) {
    return AsyncError(failed.first.error!, failed.first.stackTrace!);
  }
  final entries = tasks.value;
  if (entries == null || config == null || homes.any((h) => h.value == null)) {
    return const AsyncLoading();
  }
  return AsyncData(
    summarizeWeekend(
      entries,
      days: [
        for (final home in homes.map((h) => h.value!))
          (
            date: home.date,
            free: home.free,
            blocks: [for (final item in home.blocks) item.block],
          ),
      ],
      monday: logicalWeekStart(now, dayBoundaryMin: boundary),
      now: now,
      config: config,
    ),
  );
});

/// 이번 주 돌아보기의 수면 장 숫자([summarizeSleep]). 오늘과 내일의 하루([dayHomeProvider])와 할 일·규칙을
/// 읽는다. 장을 보일 까닭이 없으면 null이다.
final sleepNumbersProvider = Provider.autoDispose<AsyncValue<SleepNumbers?>>((
  ref,
) {
  final now = ref.watch(minuteClockProvider);
  final boundary =
      ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
      Defaults.dayBoundaryMin;
  final today = logicalDate(now, dayBoundaryMin: boundary);
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  final homes = [
    for (final day in [today, tomorrow]) ref.watch(dayHomeProvider(day)),
  ];
  final tasks = ref.watch(taskEntriesProvider);
  final config = ref.watch(plannerConfigProvider);
  final failed = [tasks, ...homes].where((value) => value.hasError);
  if (failed.isNotEmpty) {
    return AsyncError(failed.first.error!, failed.first.stackTrace!);
  }
  final entries = tasks.value;
  if (entries == null || config == null || homes.any((h) => !h.hasValue)) {
    return const AsyncLoading();
  }
  final days = [for (final home in homes) home.requireValue];
  return AsyncData(
    summarizeSleep(
      entries,
      now: now,
      dayBoundaryMin: boundary,
      // 하루 경계를 넘는 블록은 두 날에 모두 들어 있으므로 한 번만 센다.
      confirmedMinByTask: sumConfirmedMinByTask(
        {
          for (final item in days.expand((day) => day.blocks))
            item.block.id: item.block,
        }.values,
        now,
      ),
      config: config,
      tomorrowFirstAt: firstFixedItemAt(days.last.items),
    ),
  );
});

/// 마감 전날 부담 장의 숫자([summarizeEve])와 날 이름을 붙일 오늘(논리적 날짜).
typedef EveNumbers = ({EveLoad load, DateTime today});

/// 오늘부터 이 장이 보는 가장 먼 마감일([Defaults.eveMaxDays]일 뒤)까지의 일정. 그 사이의 확정 블록을 놓은
/// 시간으로 센다. 한 번에 읽으므로 하루 경계를 넘는 블록도 한 번만 들어 있다.
final _eveScheduleProvider = StreamProvider.autoDispose
    .family<Schedule, ({DateTime today, int dayBoundaryMin})>((ref, key) {
      final (:today, :dayBoundaryMin) = key;
      return ref
          .watch(scheduleRepositoryProvider)
          .watch(
            start: logicalDayStart(today, dayBoundaryMin: dayBoundaryMin),
            end: logicalDayEnd(
              DateTime(
                today.year,
                today.month,
                today.day + Defaults.eveMaxDays,
              ),
              dayBoundaryMin: dayBoundaryMin,
            ),
          );
    });

/// 이번 주 돌아보기의 마감 전날 부담 장 숫자. 할 일·규칙과 마감일까지의 일정을 읽는다. 장을 보일 까닭이 없으면
/// null이다.
final eveNumbersProvider = Provider.autoDispose<AsyncValue<EveNumbers?>>((ref) {
  final now = ref.watch(minuteClockProvider);
  final boundary =
      ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
      Defaults.dayBoundaryMin;
  final today = logicalDate(now, dayBoundaryMin: boundary);
  final schedule = ref.watch(
    _eveScheduleProvider((today: today, dayBoundaryMin: boundary)),
  );
  final tasks = ref.watch(taskEntriesProvider);
  final config = ref.watch(plannerConfigProvider);
  final failed = <AsyncValue<Object>>[
    tasks,
    schedule,
  ].where((value) => value.hasError);
  if (failed.isNotEmpty) {
    return AsyncError(failed.first.error!, failed.first.stackTrace!);
  }
  final entries = tasks.value;
  if (entries == null || config == null || !schedule.hasValue) {
    return const AsyncLoading();
  }
  final load = summarizeEve(
    entries,
    now: now,
    dayBoundaryMin: boundary,
    confirmedMinByTask: sumConfirmedMinByTask(
      schedule.requireValue.planBlocks,
      now,
    ),
    config: config,
  );
  return AsyncData(load == null ? null : (load: load, today: today));
});

/// 지켜야 할 약속 장의 숫자([summarizePromise])와, 그래프가 날 이름과 날 축에 쓰는 오늘(논리적 날짜)·하루 경계.
typedef PromiseView = ({
  PromiseNumbers promise,
  DateTime today,
  int dayBoundaryMin,
});

/// 이번 주 돌아보기의 약속 장 숫자. 오늘부터 [Defaults.eveMaxDays]일 뒤까지 날마다의 일정
/// ([dayScheduleProvider], 시간표와 같은 빈 시간 계산)과 할 일·규칙을 읽는다. 장을 보일 까닭이 없으면 null이다.
final promiseNumbersProvider = Provider.autoDispose<AsyncValue<PromiseView?>>((
  ref,
) {
  final now = ref.watch(minuteClockProvider);
  final boundary =
      ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
      Defaults.dayBoundaryMin;
  final today = logicalDate(now, dayBoundaryMin: boundary);
  final dates = List.generate(
    Defaults.eveMaxDays + 1,
    (i) => DateTime(today.year, today.month, today.day + i),
  );
  final schedules = [
    for (final date in dates) ref.watch(dayScheduleProvider(date)),
  ];
  final tasks = ref.watch(taskEntriesProvider);
  final config = ref.watch(plannerConfigProvider);
  final failed = <AsyncValue<Object>>[
    tasks,
    ...schedules,
  ].where((value) => value.hasError);
  if (failed.isNotEmpty) {
    return AsyncError(failed.first.error!, failed.first.stackTrace!);
  }
  final entries = tasks.value;
  if (entries == null ||
      config == null ||
      schedules.any((schedule) => !schedule.hasValue)) {
    return const AsyncLoading();
  }
  final days = [for (final schedule in schedules) schedule.requireValue];
  // 여러 날에 걸친 일정과 하루 경계를 넘는 블록은 여러 날에 들어 있으므로 한 번만 센다.
  final promise = summarizePromise(
    entries,
    events: {
      for (final event in days.expand((day) => day.events)) event.id: event,
    }.values.toList(),
    days: [
      for (final (i, schedule) in days.indexed)
        (
          date: dates[i],
          availability: dayAvailability(
            dates[i],
            schedule: schedule,
            config: config,
            dayBoundaryMin: boundary,
          ),
        ),
    ],
    now: now,
    dayBoundaryMin: boundary,
    confirmedMinByTask: sumConfirmedMinByTask(
      {
        for (final block in days.expand((day) => day.planBlocks))
          block.id: block,
      }.values,
      now,
    ),
    config: config,
  );
  return AsyncData(
    promise == null
        ? null
        : (promise: promise, today: today, dayBoundaryMin: boundary),
  );
});

/// 이번 주 돌아보기의 미루기 방지 슬라이드에 둘 장과 순서(decisions.md 2026-12-09의 슬라이드). 주말 여유 장은
/// 늘 있으므로 그 장을 계산하지 못하면 오류가 되고, 화면은 슬라이드 영역을 두지 않는다. 다른 장은 계산하지
/// 못하면 그 장만 빠진다. 모든 장의 계산이 끝날 때까지는 기다린다(늦게 끝난 장이 앞에 끼어들지 않게).
final weekSlidesProvider =
    Provider.autoDispose<AsyncValue<List<WeekSlideKind>>>((ref) {
      final weekend = ref.watch(weekendCopyProvider);
      final sleep = ref.watch(sleepNumbersProvider);
      final eve = ref.watch(eveNumbersProvider);
      final promise = ref.watch(promiseNumbersProvider);
      final others = <AsyncValue<Object?>>[sleep, eve, promise];
      if (others.any((slide) => slide.isLoading && !slide.hasValue)) {
        return const AsyncLoading();
      }
      return weekend.whenData(
        (weekend) => orderSlides([
          (
            kind: WeekSlideKind.weekend,
            weight: slideWeight(
              lostMin: weekend.unplacedMin,
              baseMin: Defaults.weekendBaseMin,
            ),
          ),
          if (sleep case AsyncData(value: final sleep?))
            (
              kind: WeekSlideKind.sleep,
              weight: slideWeight(
                lostMin: sleep.lostSleepMin,
                baseMin: sleep.usualSleepMin,
              ),
            ),
          if (eve case AsyncData(value: final eve?))
            (
              kind: WeekSlideKind.eve,
              weight: slideWeight(
                lostMin: eve.load.pileMin - eve.load.shareMin,
                baseMin: Defaults.eveLineMin,
              ),
            ),
          if (promise case AsyncData(value: final promise?))
            (
              kind: WeekSlideKind.promise,
              weight: slideWeight(
                lostMin: promise.promise.overlapMin,
                baseMin: promise.promise.baseMin,
              ),
            ),
        ]),
      );
    });

/// 사용자가 마지막으로 넘겨 본 장. 이번 주 돌아보기를 닫았다 열면 이 장을 보인다(목록에 없으면 첫 장). 앱이 켜져
/// 있는 동안만 기억하고, 숫자가 바뀌어 화면이 장을 바꿀 때는 쓰지 않는다(사용자가 넘겼을 때만 씀).
final shownWeekSlideProvider = NotifierProvider<ShownWeekSlide, WeekSlideKind?>(
  ShownWeekSlide.new,
);

/// [shownWeekSlideProvider]의 노티파이어.
class ShownWeekSlide extends Notifier<WeekSlideKind?> {
  @override
  WeekSlideKind? build() => null;

  /// 사용자가 [kind] 장으로 넘겼다.
  void show(WeekSlideKind kind) => state = kind;
}

/// 이번 주 돌아보기의 할 일 체크.
final weekChecklistProvider = Provider<AsyncValue<List<WeekChecklistRow>>>((
  ref,
) {
  final now = ref.watch(minuteClockProvider);
  final boundary =
      ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
      Defaults.dayBoundaryMin;
  return ref
      .watch(taskEntriesProvider)
      .whenData(
        (tasks) => listWeekChecklist(
          tasks,
          monday: logicalWeekStart(now, dayBoundaryMin: boundary),
          now: now,
          dayBoundaryMin: boundary,
        ),
      );
});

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

/// 연속 달성이 보는 날들의 일정. 키는 오늘의 논리적 날짜와 하루 경계라, 1분마다 바뀌는 시각이 아니라 날이 바뀔
/// 때만 다시 읽는다.
final _streakScheduleProvider = StreamProvider.autoDispose
    .family<Schedule, ({DateTime today, int dayBoundaryMin})>((ref, key) {
      final (:today, :dayBoundaryMin) = key;
      return ref
          .watch(scheduleRepositoryProvider)
          .watch(
            start: logicalDayStart(
              DateTime(
                today.year,
                today.month,
                today.day - Defaults.streakLookbackDays,
              ),
              dayBoundaryMin: dayBoundaryMin,
            ),
            end: logicalDayEnd(today, dayBoundaryMin: dayBoundaryMin),
          );
    });

/// 이번 주 돌아보기의 연속 달성(decisions.md 2026-12-09의 연속 달성). 할 일과 지난 [Defaults.streakLookbackDays]일의
/// 블록을 읽는다. 할 일을 체크하면 두 스트림이 바뀌어 바로 다시 센다.
final weekStreakProvider = Provider.autoDispose<AsyncValue<WeekStreak>>((ref) {
  final boundary =
      ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
      Defaults.dayBoundaryMin;
  final today = ref.watch(
    minuteClockProvider.select(
      (now) => logicalDate(now, dayBoundaryMin: boundary),
    ),
  );
  final schedule = ref.watch(
    _streakScheduleProvider((today: today, dayBoundaryMin: boundary)),
  );
  final tasks = ref.watch(taskEntriesProvider);
  return switch ((schedule, tasks)) {
    (AsyncData(value: final schedule), AsyncData(value: final tasks)) =>
      AsyncData(
        summarizeStreak(
          schedule.planBlocks,
          tasks,
          today: today,
          dayBoundaryMin: boundary,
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

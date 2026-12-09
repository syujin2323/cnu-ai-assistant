import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/data/repositories/schedule_repository.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/domain/week_slides.dart';
import 'package:cnu_ai_assistant/features/today/today_controller.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-11-18(수) 21:00이 지금이다. 하루 경계 04:00, 평소 취침 23:30, 기상 08:00(임시값).
DateTime nov(int day, [int hour = 0, int minute = 0]) =>
    DateTime(2026, 11, day, hour, minute);

final now = nov(18, 21);

/// 내일 정오 마감, 예상 3시간인 할 일.
final task = TaskEntry(
  task: Task(
    id: 1,
    title: '할 일 1',
    kind: TaskKind.assignment,
    dueAt: nov(19, 12),
    dueTimeUnknown: false,
    status: TaskStatus.todo,
    estimateMin: 180,
  ),
);

/// 그 할 일의 확정 블록 1시간. 하루 경계(04:00)를 걸쳐 오늘과 내일에 모두 들어 있다.
final block = PlanBlock(
  id: 1,
  taskId: 1,
  startAt: nov(19, 3, 30),
  endAt: nov(19, 4, 30),
  status: PlanBlockStatus.confirmed,
  source: BlockSource.manual,
);

/// 내일 첫 수업(08:30).
const slot = ClassSlot(
  id: 1,
  courseId: 1,
  weekday: DateTime.thursday,
  startMin: 510,
  endMin: 585,
  online: false,
  source: SlotSource.manual,
);

TodayHome home(DateTime date, List<DayItem> items) => TodayHome(
  date: date,
  now: now,
  dayBoundaryMin: 240,
  items: items,
  free: const [],
  windowEndMin: 0,
  courseNames: const {},
);

final today = home(nov(18), [
  BlockItem(TimeSpan(nov(19, 3, 30), nov(19, 4)), block: block, entry: task),
]);

final tomorrow = home(nov(19), [
  BlockItem(TimeSpan(nov(19, 4), nov(19, 4, 30)), block: block, entry: task),
  ClassItem(TimeSpan(nov(19, 8, 30), nov(19, 9, 45)), slot: slot),
]);

/// 위 오늘·내일과 할 일로 수면 장을 계산하는 컨테이너. 주말 여유 장은 놓지 않은 시간 [weekendMin]분으로 덮는다.
ProviderContainer containerFor({
  AsyncValue<TodayHome>? tomorrowHome,
  int weekendMin = 0,
  AsyncValue<EveNumbers?> eve = const AsyncData(null),
  AsyncValue<PromiseView?> promise = const AsyncData(null),
}) {
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(FixedClock(now)),
      settingsProvider.overrideWith((ref) => const Stream.empty()),
      taskEntriesProvider.overrideWithValue(AsyncData([task])),
      plannerConfigProvider.overrideWithValue(PlannerConfig.from(const [])),
      dayHomeProvider(nov(18)).overrideWithValue(AsyncData(today)),
      dayHomeProvider(nov(19))
          .overrideWithValue(tomorrowHome ?? AsyncData(tomorrow)),
      weekendCopyProvider.overrideWithValue(
        AsyncData(
          weekendCopy(
            unplacedMin: weekendMin,
            targetWeekday: null,
            todayWeekday: DateTime.wednesday,
            shortMin: 0,
          ),
        ),
      ),
      eveNumbersProvider.overrideWithValue(eve),
      promiseNumbersProvider.overrideWithValue(promise),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// 확정 블록 [blocks]와 일정 [events]만 있는 일정을 어느 구간이든 그대로 돌려주는 저장소. 마지막으로 읽은
/// 구간을 [range]에 남긴다.
class _Schedules implements ScheduleRepository {
  _Schedules(this.blocks, {this.events = const []});

  final List<PlanBlock> blocks;
  final List<Event> events;
  ({DateTime start, DateTime end})? range;

  @override
  Stream<Schedule> watch({required DateTime start, required DateTime end}) {
    range = (start: start, end: end);
    return Stream.value(Schedule(planBlocks: blocks, events: events));
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('경계를 걸친 블록은 한 번만 빼고, 내일 첫 수업 1시간 전에 일어난다', () {
    final sleep = containerFor().read(sleepNumbersProvider).requireValue!;
    expect(
      sleep.tomorrowMin,
      120,
      reason: '3시간에서 블록 1시간만 뺀다(두 날에 있다고 두 번 빼지 않음)',
    );
    expect(sleep.wakeAt, nov(19, 7, 30));
    expect(
      (sleep.nowBedAt, sleep.lateBedAt),
      (nov(18, 23, 30), nov(19, 1, 30)),
    );
  });

  test('잃는 잠이 주말 여유보다 무거우면 수면 장이 앞이다', () {
    // 수면 장의 무게: 평소 8시간 중 2시간을 잃는다(0.25).
    expect(
      containerFor(weekendMin: 120).read(weekSlidesProvider).requireValue,
      [WeekSlideKind.sleep, WeekSlideKind.weekend],
    );
    expect(
      containerFor(weekendMin: 1500).read(weekSlidesProvider).requireValue,
      [WeekSlideKind.weekend, WeekSlideKind.sleep],
      reason: '주말 여유의 무게는 1을 넘을 수 있다',
    );
  });

  test('수면 장을 계산하지 못하면 그 장만 빠진다', () {
    final container = containerFor(
      tomorrowHome: AsyncError(StateError('합성 오류'), StackTrace.empty),
      weekendMin: 120,
    );
    expect(container.read(sleepNumbersProvider).hasError, isTrue);
    expect(container.read(weekSlidesProvider).requireValue, [
      WeekSlideKind.weekend,
    ]);
  });

  test('마감 전날 장은 마감일까지 읽은 확정 블록을 빼고 센다', () async {
    // 토요일(21일) 18시 마감, 예상 4시간 중 금요일에 1시간을 확정했다. 내일 마감인 할 일 1은 이 장이 아니다.
    final report = TaskEntry(
      task: Task(
        id: 2,
        title: '할 일 2',
        kind: TaskKind.assignment,
        dueAt: nov(21, 18),
        dueTimeUnknown: false,
        status: TaskStatus.todo,
        estimateMin: 240,
      ),
    );
    final schedules = _Schedules([
      PlanBlock(
        id: 2,
        taskId: 2,
        startAt: nov(20, 10),
        endAt: nov(20, 11),
        status: PlanBlockStatus.confirmed,
        source: BlockSource.manual,
      ),
    ]);
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(FixedClock(now)),
        settingsProvider.overrideWith((ref) => const Stream.empty()),
        taskEntriesProvider.overrideWithValue(AsyncData([task, report])),
        plannerConfigProvider.overrideWithValue(PlannerConfig.from(const [])),
        scheduleRepositoryProvider.overrideWithValue(schedules),
      ],
    );
    addTearDown(container.dispose);
    container.listen(eveNumbersProvider, (_, _) {});
    expect(container.read(eveNumbersProvider).isLoading, isTrue);
    await pumpEventQueue();

    expect(container.read(eveNumbersProvider).requireValue, (
      load: (days: 3, pileMin: 180, shareMin: 60, overflowMin: 0),
      today: nov(18),
    ));
    expect(schedules.range, (
      start: nov(18, 4),
      end: nov(25, 4),
    ), reason: '이 장이 보는 가장 먼 마감일(6일 뒤)까지 읽는다');
  });

  test('마감 전날 장도 무게 순서로 두고, 계산하지 못하면 그 장만 빠진다', () {
    // 마감 전날 장의 무게: 몰리는 2시간 − 하루 1시간을 하루 3시간으로 나눈다(0.33). 수면 장은 0.25다.
    final eve = AsyncData<EveNumbers?>((
      load: (days: 2, pileMin: 120, shareMin: 60, overflowMin: 0),
      today: nov(18),
    ));
    expect(
      containerFor(
        weekendMin: 120,
        eve: eve,
      ).read(weekSlidesProvider).requireValue,
      [WeekSlideKind.eve, WeekSlideKind.sleep, WeekSlideKind.weekend],
    );
    expect(
      containerFor(
        weekendMin: 120,
        eve: AsyncError(StateError('합성 오류'), StackTrace.empty),
      ).read(weekSlidesProvider).requireValue,
      [WeekSlideKind.sleep, WeekSlideKind.weekend],
    );
    expect(
      containerFor(
        weekendMin: 120,
        eve: const AsyncLoading(),
      ).read(weekSlidesProvider).isLoading,
      isTrue,
      reason: '늦게 끝난 장이 앞에 끼어들지 않게 기다린다',
    );
  });

  test('약속 장은 날마다의 빈 시간으로 채워 보고, 여러 날에 든 블록은 한 번만 뺀다', () async {
    // 금요일 18시 마감, 예상 4시간 중 목요일에 1시간을 확정했다. 금요일 14–17시는 친구 약속이다.
    final report = TaskEntry(
      task: Task(
        id: 2,
        title: '할 일 2',
        kind: TaskKind.assignment,
        dueAt: nov(20, 18),
        dueTimeUnknown: false,
        status: TaskStatus.todo,
        estimateMin: 240,
      ),
    );
    final friend = Event(
      id: 1,
      title: '친구 약속',
      startAt: nov(20, 14),
      endAt: nov(20, 17),
      allDay: false,
      source: EventSource.manual,
    );
    // 저장소는 어느 날을 읽든 이 블록과 일정을 준다(날마다 든 것처럼).
    final schedules = _Schedules(
      [
        PlanBlock(
          id: 2,
          taskId: 2,
          startAt: nov(19, 10),
          endAt: nov(19, 11),
          status: PlanBlockStatus.confirmed,
          source: BlockSource.manual,
        ),
      ],
      events: [friend],
    );
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(FixedClock(now)),
        // 날마다의 일정은 하루 경계 설정을 읽은 뒤에 읽는다.
        settingsProvider.overrideWith(
          (ref) => Stream.value(AppSettings.defaults),
        ),
        taskEntriesProvider.overrideWithValue(AsyncData([report])),
        plannerConfigProvider.overrideWithValue(PlannerConfig.from(const [])),
        scheduleRepositoryProvider.overrideWithValue(schedules),
      ],
    );
    addTearDown(container.dispose);
    container.listen(promiseNumbersProvider, (_, _) {});
    expect(container.read(promiseNumbersProvider).isLoading, isTrue);
    await pumpEventQueue();

    final view = container.read(promiseNumbersProvider).requireValue!;
    // 남은 3시간을 마감 직전부터 채우면 17–18시와 약속 안 15–17시다. 오늘은 21–23시만 비어 내일 끝낸다.
    expect(view.promise.overlaps, [TimeSpan(nov(20, 15), nov(20, 17))]);
    expect(
      (view.promise.event.id, view.promise.recommendDay, view.today),
      (1, nov(19), nov(18)),
    );
  });

  test('약속 장도 무게 순서로 두고, 계산하지 못하면 그 장만 빠진다', () {
    // 약속 장의 무게: 2시간 일정 가운데 1시간 30분이 겹친다(0.75). 수면 장은 0.25다.
    final club = Event(
      id: 1,
      title: '동아리 모임',
      startAt: nov(19, 19),
      endAt: nov(19, 21),
      allDay: false,
      source: EventSource.manual,
    );
    final promise = AsyncData<PromiseView?>((
      promise: (
        event: club,
        task: task,
        eventDay: nov(19),
        recommendDay: nov(18),
        overlaps: [TimeSpan(nov(19, 19, 30), nov(19, 21))],
        overlapMin: 90,
        baseMin: 120,
      ),
      today: nov(18),
      dayBoundaryMin: 240,
    ));
    expect(
      containerFor(
        weekendMin: 120,
        promise: promise,
      ).read(weekSlidesProvider).requireValue,
      [WeekSlideKind.promise, WeekSlideKind.sleep, WeekSlideKind.weekend],
    );
    expect(
      containerFor(
        weekendMin: 120,
        promise: AsyncError(StateError('합성 오류'), StackTrace.empty),
      ).read(weekSlidesProvider).requireValue,
      [WeekSlideKind.sleep, WeekSlideKind.weekend],
    );
  });
}

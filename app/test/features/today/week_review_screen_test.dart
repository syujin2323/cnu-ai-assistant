import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/domain/week_sleep.dart';
import 'package:cnu_ai_assistant/domain/week_slides.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:cnu_ai_assistant/features/today/week_review_screen.dart';
import 'package:cnu_ai_assistant/features/today/widgets/slide_carousel.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/finders.dart';

/// 슬라이드 목록을 테스트가 바꾸는 가짜 계산.
class _FakeSlides extends Notifier<AsyncValue<List<WeekSlideKind>>> {
  @override
  AsyncValue<List<WeekSlideKind>> build() => const AsyncData([
    WeekSlideKind.weekend,
    WeekSlideKind.sleep,
    WeekSlideKind.eve,
  ]);

  void set(AsyncValue<List<WeekSlideKind>> slides) => state = slides;
}

final _fakeSlidesProvider =
    NotifierProvider<_FakeSlides, AsyncValue<List<WeekSlideKind>>>(
      _FakeSlides.new,
    );

/// 지난주 이용자 평균을 테스트가 바꾸는 가짜 계산. 처음에는 받는 중이다.
class _FakeAverage extends Notifier<AsyncValue<int?>> {
  @override
  AsyncValue<int?> build() => const AsyncLoading();

  void set(int? average) => state = AsyncData(average);
}

final _fakeAverageProvider = NotifierProvider<_FakeAverage, AsyncValue<int?>>(
  _FakeAverage.new,
);

/// 슬라이드 영역만 보이게 다른 영역은 계산 중으로 두고 이번 주 돌아보기를 띄운다. 수면·마감 전날·약속 장의
/// 숫자는 [sleep]·[eve]·[promise]다. [tallies]를 주면 지킨 마감 영역도 보인다. 글자 배율은 [textScale]이다.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  ProviderContainer? container,
  SleepNumbers? sleep,
  EveNumbers? eve,
  PromiseView? promise,
  List<WeekTally>? tallies,
  double textScale = 1,
}) async {
  final scope =
      container ??
      ProviderContainer(
        overrides: [
          weekSlidesProvider.overrideWith(
            (ref) => ref.watch(_fakeSlidesProvider),
          ),
          weekendCopyProvider.overrideWithValue(
            AsyncData(
              weekendCopy(
                unplacedMin: 600,
                targetWeekday: null,
                todayWeekday: DateTime.monday,
                shortMin: 0,
              ),
            ),
          ),
          weekTalliesProvider.overrideWithValue(
            tallies == null ? const AsyncLoading() : AsyncData(tallies),
          ),
          lastWeekAverageProvider.overrideWith(
            (ref) => ref.watch(_fakeAverageProvider),
          ),
          weekStreakProvider.overrideWithValue(const AsyncLoading()),
          weekChecklistProvider.overrideWithValue(const AsyncLoading()),
          sleepNumbersProvider.overrideWithValue(AsyncData(sleep)),
          eveNumbersProvider.overrideWithValue(AsyncData(eve)),
          promiseNumbersProvider.overrideWithValue(AsyncData(promise)),
        ],
      );
  if (container == null) addTearDown(scope.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: scope,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const WeekReviewScreen(),
      ),
    ),
  );
  return scope;
}

int _shownIndex(WidgetTester tester) =>
    tester.widget<SlideCarousel>(find.byType(SlideCarousel)).index;

void main() {
  testWidgets('이용자 평균은 처음 그릴 때 받아 둔 것만 보이고, 늦게 받으면 다음에 열 때 보인다', (
    tester,
  ) async {
    const tallies = <WeekTally>[
      (kept: 0, total: 0),
      (kept: 0, total: 0),
      (kept: 0, total: 0),
      (kept: 3, total: 5),
      (kept: 1, total: 2),
    ];
    final container = await _pump(tester, tallies: tallies);
    container.read(_fakeAverageProvider.notifier).set(57);
    await tester.pump();
    expect(find.text('이용자 평균 57%'), findsNothing, reason: '그래프가 밀리지 않음');
    expect(findKeepAllText('이용자 평균보다 3%p 앞서요'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, container: container);
    expect(find.text('이용자 평균 57%'), findsOneWidget);
    expect(findKeepAllText('이용자 평균보다 3%p 앞서요'), findsOneWidget);
  });

  testWidgets('주말 여유를 계산하지 못하면 슬라이드 영역을 두지 않는다', (tester) async {
    final container = await _pump(tester);
    expect(find.byType(SlideCarousel), findsOneWidget);

    container
        .read(_fakeSlidesProvider.notifier)
        .set(AsyncError(StateError('계산 실패'), StackTrace.empty));
    await tester.pump();
    expect(find.byType(SlideCarousel), findsNothing);
  });

  testWidgets('보던 장이 빠지면 같은 순번의 장을 보이고, 다시 생겨도 옮기지 않는다', (tester) async {
    final container = await _pump(tester);
    final slides = container.read(_fakeSlidesProvider.notifier);
    tester.semantics.tap(find.semantics.byLabel('다음 슬라이드'));
    await tester.pumpAndSettle();
    expect(_shownIndex(tester), 1);

    slides.set(const AsyncData([WeekSlideKind.weekend, WeekSlideKind.eve]));
    await tester.pump();
    expect(_shownIndex(tester), 1, reason: '수면이 빠져 같은 순번의 마감 전날');

    slides.set(const AsyncData([WeekSlideKind.weekend, WeekSlideKind.eve]));
    await tester.pump();
    expect(_shownIndex(tester), 1);

    slides.set(
      const AsyncData([
        WeekSlideKind.weekend,
        WeekSlideKind.sleep,
        WeekSlideKind.eve,
      ]),
    );
    await tester.pump();
    expect(_shownIndex(tester), 2, reason: '마감 전날을 그대로 봄');
  });

  testWidgets('닫았다 열면 마지막으로 넘겨 본 장을 보인다', (tester) async {
    final container = await _pump(tester);
    tester.semantics.tap(find.semantics.byLabel('다음 슬라이드'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());

    await _pump(tester, container: container);
    expect(_shownIndex(tester), 1);
  });

  testWidgets('앞에 장이 끼어들어도 주말 여유 막대는 다시 늘어나지 않는다', (tester) async {
    final container = await _pump(tester);
    final slides = container.read(_fakeSlidesProvider.notifier);
    slides.set(const AsyncData([WeekSlideKind.weekend]));
    await tester.pumpAndSettle();
    final tail = find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == AppColors.dark.accent,
    );
    final grown = tester.getSize(tail).width;

    slides.set(const AsyncData([WeekSlideKind.sleep, WeekSlideKind.weekend]));
    await tester.pump();
    expect(_shownIndex(tester), 1);
    expect(tester.getSize(tail).width, grown);
  });

  testWidgets('수면 장은 두 줄과 그래프를 보이고, 미루면 아침을 넘기면 잠을 못 잔다고 쓴다', (tester) async {
    final container = await _pump(
      tester,
      sleep: SleepNumbers(
        tomorrowMin: 600,
        usualBedAt: DateTime(2026, 11, 18, 23, 30),
        lateBedAt: DateTime(2026, 11, 19, 9, 30),
        nowBedAt: DateTime(2026, 11, 18, 23, 30),
        wakeAt: DateTime(2026, 11, 19, 8),
      ),
    );
    container
        .read(_fakeSlidesProvider.notifier)
        .set(const AsyncData([WeekSlideKind.sleep]));
    await tester.pumpAndSettle();

    expect(findKeepAllText('미루면 오늘 밤 잠을 못 자요'), findsOneWidget);
    expect(findKeepAllText('지금 10시간만 하면 23:30에 잘 수 있어요'), findsOneWidget);
    expect(find.text('목표 수면 7시간'), findsOneWidget);
  });

  testWidgets('마감 전날 장은 두 줄과 그래프를 보인다', (tester) async {
    final container = await _pump(
      tester,
      eve: (
        load: (days: 4, pileMin: 410, shareMin: 110, overflowMin: 230),
        today: DateTime(2026, 11, 16),
      ),
    );
    container
        .read(_fakeSlidesProvider.notifier)
        .set(const AsyncData([WeekSlideKind.eve]));
    await tester.pumpAndSettle();

    expect(findKeepAllText('미루면 목요일에 6시간 50분을 몰아서 해요'), findsOneWidget);
    expect(findKeepAllText('나눠 하면 하루 1시간 50분이면 끝나요'), findsOneWidget);
    expect(find.text('하루 기준 3시간'), findsOneWidget);
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('320pt 폭, 글자 배율 $textScale: 슬라이드 문장은 어절 사이에서만 줄을 바꾼다', (
      tester,
    ) async {
      tester.view.physicalSize =
          const Size(320, 640) * tester.view.devicePixelRatio;
      addTearDown(tester.view.resetPhysicalSize);
      final container = await _pump(
        tester,
        eve: (
          load: (days: 2, pileMin: 120, shareMin: 60, overflowMin: 0),
          today: DateTime(2026, 11, 16),
        ),
        textScale: textScale,
      );
      container
          .read(_fakeSlidesProvider.notifier)
          .set(const AsyncData([WeekSlideKind.eve]));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      for (final sentence in ['미루면 내일 2시간을 몰아서 해요', '나눠 하면 하루 1시간이면 끝나요']) {
        final text = find.descendant(
          of: findKeepAllText(sentence),
          matching: find.byType(RichText),
        );
        final rendered = tester.widget<RichText>(text).text.toPlainText();
        expect(rendered, contains('\n'), reason: '한 줄에 다 들어가지 않음');
        expect(
          rendered.replaceAll('\n', ' '),
          sentence,
          reason: '공백만 줄바꿈으로 바뀜',
        );
        // 어절이 둘 이상인 줄은 그릴 때 다시 끊기지 않는다(한 줄보다 긴 어절만 글자 단위로 끊긴다).
        final paragraph = tester.renderObject<RenderParagraph>(text);
        var start = 0;
        for (final line in rendered.split('\n')) {
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + line.length),
          );
          if (line.contains(' ')) {
            expect(
              boxes.map((box) => box.top).toSet(),
              hasLength(1),
              reason: line,
            );
          }
          start += line.length + 1;
        }
      }
    });
  }

  testWidgets('약속 장은 두 줄과 그래프를 보인다', (tester) async {
    DateTime nov(int day, [int hour = 0]) => DateTime(2026, 11, day, hour);
    final container = await _pump(
      tester,
      promise: (
        promise: (
          event: Event(
            id: 1,
            title: '동아리 모임',
            startAt: nov(19, 19),
            endAt: nov(19, 21),
            allDay: false,
            source: EventSource.manual,
          ),
          task: TaskEntry(
            task: Task(
              id: 1,
              title: '연결 리스트 구현',
              kind: TaskKind.assignment,
              dueAt: nov(20, 18),
              dueTimeUnknown: false,
              status: TaskStatus.todo,
              estimateMin: 150,
            ),
          ),
          eventDay: nov(19),
          recommendDay: nov(18),
          overlaps: [TimeSpan(nov(19, 20), nov(19, 21))],
          overlapMin: 60,
          baseMin: 120,
        ),
        today: nov(18),
        dayBoundaryMin: 240,
      ),
    );
    container
        .read(_fakeSlidesProvider.notifier)
        .set(const AsyncData([WeekSlideKind.promise]));
    await tester.pumpAndSettle();

    expect(
      findKeepAllText('미루면 내일 동아리 모임 시간에 연결 리스트 구현을 해야 해요'),
      findsOneWidget,
    );
    expect(findKeepAllText('오늘 끝내면 동아리 모임에 집중해요'), findsOneWidget);
    expect(find.text('겹침 1시간'), findsOneWidget);
  });
}

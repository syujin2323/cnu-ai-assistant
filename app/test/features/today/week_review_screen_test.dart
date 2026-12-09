import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/domain/week_slides.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:cnu_ai_assistant/features/today/week_review_screen.dart';
import 'package:cnu_ai_assistant/features/today/widgets/slide_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

/// 슬라이드 영역만 보이게 다른 영역은 계산 중으로 두고 이번 주 돌아보기를 띄운다.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  ProviderContainer? container,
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
                unplacedMin: 0,
                targetWeekday: null,
                todayWeekday: DateTime.monday,
                shortMin: 0,
              ),
            ),
          ),
          weekTalliesProvider.overrideWithValue(const AsyncLoading()),
          weekStreakProvider.overrideWithValue(const AsyncLoading()),
          weekChecklistProvider.overrideWithValue(const AsyncLoading()),
        ],
      );
  if (container == null) addTearDown(scope.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: scope,
      child: const MaterialApp(home: WeekReviewScreen()),
    ),
  );
  return scope;
}

int _shownIndex(WidgetTester tester) =>
    tester.widget<SlideCarousel>(find.byType(SlideCarousel)).index;

void main() {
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
}

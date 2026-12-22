import 'package:cnu_ai_assistant/app/theme.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/week_eve.dart';
import 'package:cnu_ai_assistant/domain/week_promise.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/domain/week_sleep.dart';
import 'package:cnu_ai_assistant/domain/week_slides.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/eve_slide.dart';
import 'package:cnu_ai_assistant/features/today/widgets/promise_slide.dart';
import 'package:cnu_ai_assistant/features/today/widgets/sleep_slide.dart';
import 'package:cnu_ai_assistant/features/today/widgets/slide_carousel.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_checklist.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_rate_chart.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_streak_circles.dart';
import 'package:cnu_ai_assistant/features/today/widgets/weekend_slide.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 이번 주 카드와 이번 주 돌아보기를 앱 테마와 관계없이 다크로 그린다(글자색도 다크 토큰).
class WeekReviewTheme extends StatelessWidget {
  const WeekReviewTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: buildAppTheme(brightness: Brightness.dark),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: AppColors.dark.ink),
      child: child,
    ),
  );
}

/// 이번 주 돌아보기. 02 홈의 이번 주 카드가 제자리에서 펼쳐 연다.
class WeekReviewScreen extends ConsumerStatefulWidget {
  const WeekReviewScreen({super.key});

  @override
  ConsumerState<WeekReviewScreen> createState() => _WeekReviewScreenState();
}

class _WeekReviewScreenState extends ConsumerState<WeekReviewScreen> {
  /// 지난번에 그린 장의 목록과 그때 보인 장. 숫자가 바뀌어 목록이 바뀌면 이 둘로 보일 장을 정한다
  /// ([resolveSlide]). 처음에는 닫기 전에 사용자가 보던 장에서 시작한다.
  List<WeekSlideKind> _renderedSlides = const [];
  WeekSlideKind? _renderedSlide;

  /// 첫 영역에 그릴 이용자 평균. 지킨 마감을 처음 그리는 때 정하고(그때 받아 둔 평균이 없으면 null) 이 화면이
  /// 열린 동안에는 바꾸지 않는다. 늦게 받은 평균이 점선과 둘째 줄을 끼워 넣어 그래프가 밀리지 않게 하려는 것이고,
  /// 받은 평균은 남으므로([weekAverageProvider]) 다음에 열 때 보인다.
  ({int? value})? _average;

  @override
  void initState() {
    super.initState();
    _renderedSlide = ref.read(shownWeekSlideProvider);
  }

  /// [slides]에서 보일 장. 보던 장이 남아 있으면 그대로, 빠졌으면 같은 순번의 장이다.
  WeekSlideKind _resolveSlide(List<WeekSlideKind> slides) {
    final slide = resolveSlide(
      before: _renderedSlides,
      after: slides,
      current: _renderedSlide,
    );
    _renderedSlides = slides;
    _renderedSlide = slide;
    return slide;
  }

  void _showSlide(WeekSlideKind slide) {
    setState(() => _renderedSlide = slide);
    ref.read(shownWeekSlideProvider.notifier).show(slide);
  }

  /// [kind] 장의 쪽. 목록에 수면·마감 전날·약속 장이 있으면 그 숫자도 있다(같은 계산에서 나옴).
  static Widget _pageOf(
    WeekSlideKind kind, {
    required WeekendCopy weekend,
    required SleepNumbers? sleep,
    required EveNumbers? eve,
    required PromiseView? promise,
  }) {
    switch (kind) {
      case WeekSlideKind.weekend:
        return _SlidePage(
          fact: weekend.fact,
          meaning: weekend.meaning,
          chart: WeekendSlide(copy: weekend),
        );
      case WeekSlideKind.sleep when sleep != null:
        final copy = sleepCopy(sleep);
        return _SlidePage(
          fact: copy.fact,
          meaning: copy.meaning,
          chart: SleepSlide(sleep: sleep),
        );
      case WeekSlideKind.eve when eve != null:
        final copy = eveCopy(eve.load, today: eve.today);
        return _SlidePage(
          fact: copy.fact,
          meaning: copy.meaning,
          chart: EveSlide(load: eve.load, today: eve.today),
        );
      case WeekSlideKind.promise when promise != null:
        final copy = promiseCopy(promise.promise, today: promise.today);
        return _SlidePage(
          fact: copy.fact,
          meaning: copy.meaning,
          chart: PromiseSlide(
            promise: promise.promise,
            today: promise.today,
            dayBoundaryMin: promise.dayBoundaryMin,
          ),
        );
      case WeekSlideKind.sleep || WeekSlideKind.eve || WeekSlideKind.promise:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tallies = ref.watch(weekTalliesProvider).value;
    final latestAverage = ref.watch(lastWeekAverageProvider).value;
    if (tallies != null) _average ??= (value: latestAverage);
    final average = _average?.value;
    final averageLine = tallies == null
        ? null
        : averageChangeText(
            mine: computeKeptPercent(tallies[tallies.length - 2]),
            average: average,
          );
    final streak = ref.watch(weekStreakProvider).value;
    final slides = ref.watch(weekSlidesProvider).value;
    final weekend = ref.watch(weekendCopyProvider).value;
    final sleep = ref.watch(sleepNumbersProvider).value;
    final eve = ref.watch(eveNumbersProvider).value;
    final promise = ref.watch(promiseNumbersProvider).value;
    final checklist = ref.watch(weekChecklistProvider).value;
    return WeekReviewTheme(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.dark.bg,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.s4,
                AppSpace.screen,
                AppSpace.s32,
              ),
              children: [
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BackButton(),
                ),
                const SizedBox(height: AppSpace.s16),
                if (tallies != null) ...[
                  KeepAllText(
                    weekChangeTextOf(tallies),
                    style: AppText.heading,
                  ),
                  if (averageLine != null)
                    KeepAllText(
                      averageLine,
                      style: AppText.heading.copyWith(
                        color: AppColors.dark.accent,
                      ),
                    ),
                  const SizedBox(height: AppSpace.s16),
                  _ChartCard(
                    child: WeekRateChart(tallies: tallies, average: average),
                  ),
                ],
                if (streak != null) ...[
                  const SizedBox(height: AppSpace.s16),
                  _ChartCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeepAllText(streak.copy.fact, style: AppText.title),
                        KeepAllText(
                          streak.copy.meaning,
                          style: AppText.title.copyWith(
                            color: AppColors.dark.accent,
                          ),
                        ),
                        const SizedBox(height: AppSpace.s16),
                        WeekStreakCircles(circles: streak.circles),
                      ],
                    ),
                  ),
                ],
                if (slides != null && slides.isNotEmpty && weekend != null) ...[
                  const SizedBox(height: AppSpace.s32),
                  SlideCarousel(
                    count: slides.length,
                    index: slides.indexOf(_resolveSlide(slides)),
                    // 장의 상태(그래프가 늘어나는 애니메이션)는 순번이 아니라 장을 따라간다.
                    idOf: (i) => slides[i],
                    itemBuilder: (context, i) => _pageOf(
                      slides[i],
                      weekend: weekend,
                      sleep: sleep,
                      eve: eve,
                      promise: promise,
                    ),
                    onSelect: (i) => _showSlide(slides[i]),
                  ),
                ],
                // 이번 주 마감이 없으면 영역 1의 문구가 이미 말하므로 두지 않는다.
                if (checklist != null && (tallies?.last.total ?? 0) > 0) ...[
                  const SizedBox(height: AppSpace.s32),
                  KeepAllText(
                    weekChecklistTitleText(checklist),
                    style: AppText.heading,
                  ),
                  if (checklist.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s16),
                    _ChartCard(child: WeekChecklist(rows: checklist)),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 슬라이드 한 쪽: 사실 한 줄과 강조색 의미 한 줄, 그 아래 그래프 카드.
class _SlidePage extends StatelessWidget {
  const _SlidePage({
    required this.fact,
    required this.meaning,
    required this.chart,
  });

  final String fact;
  final String meaning;
  final Widget chart;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      KeepAllText(fact, style: AppText.heading),
      KeepAllText(
        meaning,
        style: AppText.heading.copyWith(color: AppColors.dark.accent),
      ),
      const SizedBox(height: AppSpace.s16),
      _ChartCard(child: chart),
    ],
  );
}

/// 그래프를 담는 한 단계 밝은 카드.
class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.dark.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Padding(padding: const EdgeInsets.all(AppSpace.s20), child: child),
  );
}

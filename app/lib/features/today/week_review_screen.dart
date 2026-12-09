import 'package:cnu_ai_assistant/app/theme.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/week_eve.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/domain/week_sleep.dart';
import 'package:cnu_ai_assistant/domain/week_slides.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/eve_slide.dart';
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

  @override
  Widget build(BuildContext context) {
    final tallies = ref.watch(weekTalliesProvider).value;
    final streak = ref.watch(weekStreakProvider).value;
    final slides = ref.watch(weekSlidesProvider).value;
    final weekend = ref.watch(weekendCopyProvider).value;
    final sleep = ref.watch(sleepNumbersProvider).value;
    final eve = ref.watch(eveNumbersProvider).value;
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
                  Text(weekChangeTextOf(tallies), style: AppText.heading),
                  const SizedBox(height: AppSpace.s16),
                  _ChartCard(child: WeekRateChart(tallies: tallies)),
                ],
                if (streak != null) ...[
                  const SizedBox(height: AppSpace.s16),
                  _ChartCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(streak.copy.fact, style: AppText.title),
                        Text(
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
                    itemBuilder: (context, i) => switch (slides[i]) {
                      WeekSlideKind.weekend => _WeekendSlide(copy: weekend),
                      // 목록에 수면·마감 전날 장이 있으면 그 숫자도 있다(같은 계산에서 나옴).
                      WeekSlideKind.sleep =>
                        sleep == null
                            ? const SizedBox.shrink()
                            : _SleepSlide(sleep: sleep),
                      WeekSlideKind.eve =>
                        eve == null
                            ? const SizedBox.shrink()
                            : _EveSlide(eve: eve),
                    },
                    onSelect: (i) => _showSlide(slides[i]),
                  ),
                ],
                // 이번 주 마감이 없으면 영역 1의 문구가 이미 말하므로 두지 않는다.
                if (checklist != null && (tallies?.last.total ?? 0) > 0) ...[
                  const SizedBox(height: AppSpace.s32),
                  Text(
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

/// 주말 여유 장: 두 줄과 그 아래 그래프 카드([WeekendSlide]).
class _WeekendSlide extends StatelessWidget {
  const _WeekendSlide({required this.copy});

  final WeekendCopy copy;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(copy.fact, style: AppText.heading),
      Text(
        copy.meaning,
        style: AppText.heading.copyWith(color: AppColors.dark.accent),
      ),
      const SizedBox(height: AppSpace.s16),
      _ChartCard(child: WeekendSlide(copy: copy)),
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

/// 수면 장: 두 줄과 그 아래 그래프 카드([SleepSlide]).
class _SleepSlide extends StatelessWidget {
  const _SleepSlide({required this.sleep});

  final SleepNumbers sleep;

  @override
  Widget build(BuildContext context) {
    final copy = sleepCopy(sleep);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(copy.fact, style: AppText.heading),
        Text(
          copy.meaning,
          style: AppText.heading.copyWith(color: AppColors.dark.accent),
        ),
        const SizedBox(height: AppSpace.s16),
        _ChartCard(child: SleepSlide(sleep: sleep)),
      ],
    );
  }
}

/// 마감 전날 부담 장: 두 줄과 그 아래 그래프 카드([EveSlide]).
class _EveSlide extends StatelessWidget {
  const _EveSlide({required this.eve});

  final EveNumbers eve;

  @override
  Widget build(BuildContext context) {
    final copy = eveCopy(eve.load, today: eve.today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(copy.fact, style: AppText.heading),
        Text(
          copy.meaning,
          style: AppText.heading.copyWith(color: AppColors.dark.accent),
        ),
        const SizedBox(height: AppSpace.s16),
        _ChartCard(
          child: EveSlide(load: eve.load, today: eve.today),
        ),
      ],
    );
  }
}

import 'package:cnu_ai_assistant/app/theme.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_checklist.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_rate_chart.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_streak_circles.dart';
import 'package:cnu_ai_assistant/features/today/widgets/weekend_compare_bars.dart';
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
class WeekReviewScreen extends ConsumerWidget {
  const WeekReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tallies = ref.watch(weekTalliesProvider).value;
    final streak = ref.watch(weekStreakProvider).value;
    final weekend = ref.watch(weekendCopyProvider).value;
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
                if (weekend != null) ...[
                  const SizedBox(height: AppSpace.s32),
                  Text(weekend.fact, style: AppText.heading),
                  Text(
                    weekend.meaning,
                    style: AppText.heading.copyWith(
                      color: AppColors.dark.accent,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s16),
                  _ChartCard(child: WeekendCompareBars(copy: weekend)),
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

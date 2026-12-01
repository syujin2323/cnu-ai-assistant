import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:material_ui/material_ui.dart';

const _weekLabels = ['4주 전', '3주 전', '2주 전', '지난주', '이번 주'];

/// 최근 5주의 지킨 마감 비율. 세로축은 늘 0%에서 시작한다(잘라 그리면 차이가 커 보임). 마감이 없는 주는 막대 없이 '–'다.
class WeekRateChart extends StatelessWidget {
  const WeekRateChart({super.key, required this.tallies});

  final List<WeekTally> tallies;

  static const double _barMaxHeight = 140;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final percents = tallies.map(computeKeptPercent).toList();
    final summary = [
      for (final (i, percent) in percents.indexed)
        '${_weekLabels[i]} ${percent == null ? '마감 없음' : '$percent%'}',
    ].join(', ');
    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, percent) in percents.indexed)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        percent == null ? '–' : '$percent%',
                        style: AppText.small.copyWith(
                          fontWeight: AppText.semibold,
                          color: i == percents.length - 1
                              ? colors.ink
                              : colors.muted,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s4),
                      Container(
                        width: 28,
                        height: _barMaxHeight * (percent ?? 0) / 100,
                        decoration: BoxDecoration(
                          color: i == percents.length - 1
                              ? colors.strong
                              : colors.edge2,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Divider(height: 1, color: colors.edge),
          const SizedBox(height: AppSpace.s8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final label in _weekLabels)
                Expanded(
                  child: Text(
                    label,
                    style: AppText.caption.copyWith(color: colors.muted),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

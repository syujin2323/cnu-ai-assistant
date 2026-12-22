import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/features/today/widgets/guide_line.dart';
import 'package:material_ui/material_ui.dart';

const _weekLabels = ['4주 전', '3주 전', '2주 전', '지난주', '이번 주'];

/// 최근 5주의 지킨 마감 비율. 세로축은 늘 0%에서 시작한다(잘라 그리면 차이가 커 보임). 마감이 없는 주는 막대 없이 '–'다.
///
/// [average](지난주 이용자 평균)가 있으면 그 높이에 그래프를 가로지르는 기준 점선(`guide`)을 긋고 위에 범례를
/// 둔다. 이때 그래프 높이는 막대가 다 찼을 때(100%)로 고정해 막대가 낮아도 점선이 그래프 안에 있다. 막대 위 비율은
/// 점선보다 위에 그리고 카드 색을 깔아 점선이 글자를 지나지 않는다.
class WeekRateChart extends StatelessWidget {
  const WeekRateChart({super.key, required this.tallies, this.average});

  final List<WeekTally> tallies;
  final int? average;

  static const double _barMaxHeight = 140;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final percents = tallies.map(computeKeptPercent).toList();
    final average = this.average;
    final summary = [
      for (final (i, percent) in percents.indexed)
        '${_weekLabels[i]} ${percent == null ? '마감 없음' : '$percent%'}',
      if (average != null) '이용자 평균 $average%',
    ].join(', ');

    /// 막대 한 줄. 막대([bars])와 비율([labels])을 따로 켜고 끌 수 있어, 같은 자리에 겹쳐 그려도 칸이 어긋나지
    /// 않는다. 숨긴 쪽도 자리는 차지한다.
    Widget columns({
      required List<int?> values,
      bool bars = true,
      bool labels = true,
    }) => Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, percent) in values.indexed)
          Expanded(
            child: Column(
              children: [
                Opacity(
                  opacity: labels ? 1 : 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.input),
                    ),
                    child: Text(
                      percent == null ? '–' : '$percent%',
                      textAlign: TextAlign.center,
                      style: AppText.small.copyWith(
                        fontWeight: AppText.semibold,
                        color: i == values.length - 1
                            ? colors.ink
                            : colors.muted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.s4),
                Opacity(
                  opacity: bars ? 1 : 0,
                  child: Container(
                    width: 28,
                    height: _barMaxHeight * (percent ?? 0) / 100,
                    decoration: BoxDecoration(
                      color: i == values.length - 1
                          ? colors.strong
                          : colors.edge2,
                      borderRadius: BorderRadius.circular(AppRadius.input),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (average != null) ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: GuideLegend(label: '이용자 평균 $average%'),
            ),
            const SizedBox(height: AppSpace.s8),
          ],
          if (average == null)
            columns(values: percents)
          else
            Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // 다 찬 막대와 가장 긴 비율로 그래프 높이를 정한다(보이지 않음).
                columns(
                  values: List.filled(percents.length, 100),
                  bars: false,
                  labels: false,
                ),
                columns(values: percents, labels: false),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _AverageLinePainter(
                      percent: average,
                      barMaxHeight: _barMaxHeight,
                      color: colors.guide,
                    ),
                  ),
                ),
                columns(values: percents, bars: false),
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

/// 이용자 평균의 가로 점선. 막대 밑(그래프 아래 끝)에서 [percent]만큼 올린 높이이고, 그래프 안으로 맞춘다.
/// 0%면 가로축과 겹쳐 보이지 않으므로 1pt 위에 긋는다.
class _AverageLinePainter extends CustomPainter {
  const _AverageLinePainter({
    required this.percent,
    required this.barMaxHeight,
    required this.color,
  });

  final int percent;
  final double barMaxHeight;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final y = (size.height - barMaxHeight * percent / 100).clamp(
      0.0,
      size.height - 1,
    );
    drawGuideLine(
      canvas,
      from: Offset(0, y),
      to: Offset(size.width, y),
      color: color,
    );
  }

  @override
  bool shouldRepaint(_AverageLinePainter old) =>
      percent != old.percent ||
      barMaxHeight != old.barMaxHeight ||
      color != old.color;
}

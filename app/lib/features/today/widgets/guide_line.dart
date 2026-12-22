import 'dart:math' as math;

import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// [from]에서 [to]까지 곧은 기준 점선(`guide`). 점은 선 굵기의 3배, 틈은 2배다(`DashedBorderPainter`와 같음).
/// 이번 주 돌아보기 슬라이드의 목표·기준선이 함께 쓴다.
void drawGuideLine(
  Canvas canvas, {
  required Offset from,
  required Offset to,
  required Color color,
}) {
  const width = 1.5;
  const dash = width * 3;
  const period = dash + width * 2;
  final length = (to - from).distance;
  if (length == 0) return;
  final paint = Paint()
    ..color = color
    ..strokeWidth = width;
  final direction = (to - from) / length;
  final starts = Iterable.generate((length / period).ceil(), (i) => i * period);
  for (final at in starts) {
    final end = math.min(at + dash, length);
    canvas.drawLine(from + direction * at, from + direction * end, paint);
  }
}

/// 기준 점선의 범례 한 줄: 짧은 가로 점선과 [label]('목표 수면 7시간', '하루 기준 3시간'). 내용만큼만 넓어
/// 놓는 쪽이 정렬을 정한다.
class GuideLegend extends StatelessWidget {
  const GuideLegend({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(16, 12),
          painter: _LegendDashPainter(colors.guide),
        ),
        const SizedBox(width: AppSpace.s8),
        Flexible(
          child: Text(
            label,
            style: AppText.small.copyWith(color: colors.muted),
          ),
        ),
      ],
    );
  }
}

class _LegendDashPainter extends CustomPainter {
  const _LegendDashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => drawGuideLine(
    canvas,
    from: Offset(0, size.height / 2),
    to: Offset(size.width, size.height / 2),
    color: color,
  );

  @override
  bool shouldRepaint(_LegendDashPainter old) => color != old.color;
}

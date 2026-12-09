import 'dart:math' as math;

import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_eve.dart';
import 'package:cnu_ai_assistant/features/today/widgets/guide_line.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

/// 마감 전날 부담 장의 그래프(기획 명세 2판 '슬라이드 3'). 오늘부터 마감 전날까지 날마다 미룰 때(회색)와 나눠
/// 할 때(강조색) 막대를 나란히 세우고([eveDays]), 하루 기준선([Defaults.eveLineMin], 임시)에 가로 점선(`guide`)을
/// 긋는다. 미룰 때 막대가 선을 넘은 부분은 경고색이다.
///
/// 막대 위에는 두 경우의 시간을 글로 쓰고 그래프는 화면 읽기에서 뺀다(같은 것을 글로 읽음).
class EveSlide extends StatelessWidget {
  const EveSlide({super.key, required this.load, required this.today});

  final EveLoad load;

  /// 오늘의 논리적 날짜(`logicalDate`). 날 이름을 붙일 때 쓴다.
  final DateTime today;

  /// 막대 자리의 높이.
  static const double _plotHeight = 120;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final days = eveDays(load);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ValueRow(
          color: colors.icon,
          label: '미룰 때',
          value: '전날 ${durationText(load.pileMin)}',
        ),
        const SizedBox(height: AppSpace.s4),
        _ValueRow(
          color: colors.accent,
          label: '나눠 하면',
          value: '하루 ${durationText(load.shareMin)}',
        ),
        const SizedBox(height: AppSpace.s16),
        ExcludeSemantics(
          child: CustomPaint(
            size: const Size.fromHeight(_plotHeight),
            painter: _BarsPainter(
              days: days,
              // 맨 위는 몰리는 시간과 기준선 가운데 큰 쪽이라 둘 다 자리 안에 들어온다.
              topMin: math.max(load.pileMin, Defaults.eveLineMin),
              postpone: colors.icon,
              overflow: colors.alert,
              split: colors.accent,
              line: colors.guide,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        ExcludeSemantics(
          child: _DayLabels(count: days.length, today: today),
        ),
        const SizedBox(height: AppSpace.s12),
        GuideLegend(label: '하루 기준 ${durationText(Defaults.eveLineMin)}'),
      ],
    );
  }
}

/// 막대 색 점과 이름, 그 경우의 시간 한 줄.
class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: const SizedBox.square(dimension: 8),
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        Expanded(
          child: Text(
            label,
            style: AppText.small.copyWith(color: colors.muted),
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        // 좁은 폭·큰 글자에서는 두 줄로 내려간다('전날 3시간 / 20분').
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppText.body.copyWith(fontWeight: AppText.semibold),
          ),
        ),
      ],
    );
  }
}

/// 날마다 나란한 두 막대와 기준선. 날마다 같은 폭의 칸을 두고, 칸 안 왼쪽이 미룰 때, 오른쪽이 나눠 할 때다.
class _BarsPainter extends CustomPainter {
  const _BarsPainter({
    required this.days,
    required this.topMin,
    required this.postpone,
    required this.overflow,
    required this.split,
    required this.line,
  });

  final List<({int postponeMin, int splitMin})> days;

  /// 자리 맨 위가 나타내는 시간(분).
  final int topMin;
  final Color postpone;
  final Color overflow;
  final Color split;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final column = size.width / days.length;
    // 막대 하나는 칸의 3분의 1이되 너무 굵지 않게 하고, 두 막대 사이를 조금 띄운다.
    final bar = math.min(column / 3, 14.0);
    const gap = 2.0;
    double yOf(int minutes) => size.height * (1 - minutes / topMin);
    final lineY = yOf(Defaults.eveLineMin);
    for (final (index, day) in days.indexed) {
      final center = column * (index + 0.5);
      final left = center - gap / 2 - bar;
      final right = center + gap / 2;
      if (day.postponeMin > 0) {
        final top = yOf(day.postponeMin);
        _bar(
          canvas,
          Rect.fromLTRB(left, top, left + bar, size.height),
          postpone,
        );
        if (top < lineY) {
          // 기준선을 넘은 부분만 덧칠한다. 둥근 윗모서리는 그대로 둔다.
          _bar(canvas, Rect.fromLTRB(left, top, left + bar, lineY), overflow);
        }
      }
      if (day.splitMin > 0) {
        _bar(
          canvas,
          Rect.fromLTRB(right, yOf(day.splitMin), right + bar, size.height),
          split,
        );
      }
    }
    drawGuideLine(
      canvas,
      from: Offset(0, lineY),
      to: Offset(size.width, lineY),
      color: line,
    );
  }

  /// 윗모서리만 둥근 막대(바닥에 붙음).
  void _bar(Canvas canvas, Rect rect, Color color) {
    final radius = Radius.circular(math.min(4, rect.width / 2));
    canvas.drawRRect(
      RRect.fromRectAndCorners(rect, topLeft: radius, topRight: radius),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      !listEquals(days, old.days) ||
      topMin != old.topMin ||
      postpone != old.postpone ||
      overflow != old.overflow ||
      split != old.split ||
      line != old.line;
}

/// 막대 아래 날 이름. 오늘은 '오늘', 그 뒤는 요일 한 글자다. 칸이 좁으면 글자를 줄인다.
class _DayLabels extends StatelessWidget {
  const _DayLabels({required this.count, required this.today});

  final int count;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption.copyWith(color: AppColors.of(context).muted);
    return Row(
      children: List.generate(
        count,
        (day) => Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              day == 0
                  ? '오늘'
                  : weekdayText(
                      DateTime(
                        today.year,
                        today.month,
                        today.day + day,
                      ).weekday,
                    ),
              maxLines: 1,
              softWrap: false,
              style: style,
            ),
          ),
        ),
      ),
    );
  }
}

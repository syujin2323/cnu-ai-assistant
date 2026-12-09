import 'dart:math' as math;

import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_sleep.dart';
import 'package:material_ui/material_ui.dart';

/// 수면 장의 그래프(기획 명세 2판 '슬라이드 2'). 오늘 밤부터 내일 아침까지의 가로 시간축 위에 미룰 때와 지금
/// 하면 잠드는 때부터 일어날 때까지의 막대를 그리고, 목표 수면([Defaults.sleepTargetMin], 임시)만큼 자려면
/// 잠들어야 하는 때에 세로 점선(`guide`)을 긋는다. 잠은 재지 않고 일정으로만 짐작한다.
///
/// 시간축은 두 막대와 점선이 다 들어가도록 앞뒤를 정시로 맞춘다. 미루면 일어날 때를 넘겨 자게 되면 미룰 때 막대는
/// 없고(0분), 목표보다 짧은 미룰 때 막대는 경고색이다.
class SleepSlide extends StatelessWidget {
  const SleepSlide({super.key, required this.sleep});

  final SleepNumbers sleep;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final wake = sleep.wakeAt;
    final targetBedAt = wake.subtract(
      const Duration(minutes: Defaults.sleepTargetMin),
    );
    final axis = _Axis.around(
      from: sleep.nowBedAt.isBefore(targetBedAt) ? sleep.nowBedAt : targetBedAt,
      to: wake,
    );
    // 잠드는 때부터 일어날 때까지의 막대와 목표 수면 점선. 글로 같은 것을 읽으므로 화면 읽기에서 뺀다.
    Widget bar(DateTime bedAt, Color color) => ExcludeSemantics(
      child: CustomPaint(
        size: const Size.fromHeight(12),
        painter: _TrackPainter(
          start: axis.fractionOf(bedAt),
          end: axis.fractionOf(wake),
          guide: axis.fractionOf(targetBedAt),
          track: colors.tint2,
          bar: color,
          line: colors.guide,
        ),
      ),
    );
    final late = sleep.lateSleepMin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Row(
          label: '미룰 때',
          sleepMin: late,
          bar: bar(
            sleep.lateBedAt,
            late < Defaults.sleepTargetMin ? colors.alert : colors.icon,
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        _Row(
          label: '지금 하면',
          sleepMin: sleep.nowSleepMin,
          bar: bar(sleep.nowBedAt, colors.accent),
        ),
        const SizedBox(height: AppSpace.s4),
        ExcludeSemantics(child: _HourTicks(axis: axis)),
        const SizedBox(height: AppSpace.s12),
        Row(
          children: [
            CustomPaint(
              size: const Size(16, 12),
              painter: _LegendDashPainter(colors.guide),
            ),
            const SizedBox(width: AppSpace.s8),
            Flexible(
              child: Text(
                '목표 수면 ${durationText(Defaults.sleepTargetMin)}',
                style: AppText.small.copyWith(color: colors.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 그래프의 시간축. 앞뒤가 정시이고 적어도 한 시간이다.
final class _Axis {
  _Axis._(this.start, DateTime end)
    : end = end.isAfter(start) ? end : start.add(const Duration(hours: 1));

  /// [from]과 [to]가 다 들어가도록 앞은 정시로 내리고 뒤는 정시로 올린 축.
  factory _Axis.around({required DateTime from, required DateTime to}) {
    final floor = _floorHour(to);
    return _Axis._(
      _floorHour(from),
      floor == to ? to : floor.add(const Duration(hours: 1)),
    );
  }

  final DateTime start;
  final DateTime end;

  static DateTime _floorHour(DateTime at) =>
      DateTime(at.year, at.month, at.day, at.hour);

  int get hours => end.difference(start).inHours;

  /// [at]이 축에서 차지하는 자리(0은 왼쪽 끝, 1은 오른쪽 끝). 축 밖은 끝으로 붙인다.
  double fractionOf(DateTime at) =>
      (at.difference(start).inMinutes / end.difference(start).inMinutes).clamp(
        0.0,
        1.0,
      );
}

/// 막대 한 줄: 이름과 잠, 그 아래 막대.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.sleepMin, required this.bar});

  final String label;
  final int sleepMin;
  final Widget bar;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppText.small.copyWith(color: colors.muted),
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            // 좁은 폭·큰 글자에서는 두 줄로 내려간다('8시간 / 30분').
            Flexible(
              child: Text(
                durationText(sleepMin),
                textAlign: TextAlign.end,
                style: AppText.body.copyWith(fontWeight: AppText.semibold),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        bar,
      ],
    );
  }
}

/// 시간축 위의 막대 하나와 목표 수면 점선. 자리는 축에 견준 비율(0–1)이다. 점선은 막대 위아래로 조금 넘쳐 두
/// 막대의 점선이 한 줄로 읽힌다.
class _TrackPainter extends CustomPainter {
  const _TrackPainter({
    required this.start,
    required this.end,
    required this.guide,
    required this.track,
    required this.bar,
    required this.line,
  });

  final double start;
  final double end;
  final double guide;
  final Color track;
  final Color bar;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = track,
    );
    if (end > start) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(start * size.width, 0, end * size.width, size.height),
          radius,
        ),
        Paint()..color = bar,
      );
    }
    _drawDashes(
      canvas,
      from: Offset(guide * size.width, -AppSpace.s4),
      to: Offset(guide * size.width, size.height + AppSpace.s4),
      color: line,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      start != old.start ||
      end != old.end ||
      guide != old.guide ||
      track != old.track ||
      bar != old.bar ||
      line != old.line;
}

/// 범례의 짧은 가로 점선.
class _LegendDashPainter extends CustomPainter {
  const _LegendDashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => _drawDashes(
    canvas,
    from: Offset(0, size.height / 2),
    to: Offset(size.width, size.height / 2),
    color: color,
  );

  @override
  bool shouldRepaint(_LegendDashPainter old) => color != old.color;
}

/// [from]에서 [to]까지 곧은 점선. 점은 선 굵기의 3배, 틈은 2배다(`DashedBorderPainter`와 같음).
void _drawDashes(
  Canvas canvas, {
  required Offset from,
  required Offset to,
  required Color color,
}) {
  const width = 1.5;
  const dash = width * 3;
  const period = dash + width * 2;
  final paint = Paint()
    ..color = color
    ..strokeWidth = width;
  final length = (to - from).distance;
  final direction = (to - from) / length;
  final starts = Iterable.generate((length / period).ceil(), (i) => i * period);
  for (final at in starts) {
    final end = math.min(at + dash, length);
    canvas.drawLine(from + direction * at, from + direction * end, paint);
  }
}

/// 시간축 아래의 시각 눈금('23', '0', '1' …). 글자가 겹치지 않을 만큼 건너뛰어 쓰고, 글자 가운데를 그 시각
/// 자리에 두되 양 끝 글자는 축 안으로 붙인다. 건너뛰는 간격이 축 길이를 나누지 못하면 축 끝 시각은 쓰지 않는다.
class _HourTicks extends StatelessWidget {
  const _HourTicks({required this.axis});

  final _Axis axis;

  /// 눈금을 쓰는 간격으로 고를 수 있는 시간 수.
  static const _steps = [1, 2, 3, 4, 6, 12];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = AppText.caption.copyWith(color: colors.muted);
    final fontSize = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    // 글자 한 칸: 두 자리 숫자와 그 사이 틈이 들어갈 너비.
    final labelWidth = fontSize * 1.4 + AppSpace.s8;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // 양 끝 글자를 축 안으로 붙이면 옆 글자와의 틈이 반 칸 줄어 눈금 사이를 한 칸 반 이상 띄운다.
        final step = _steps.firstWhere(
          (step) => width * step / axis.hours >= labelWidth * 1.5,
          orElse: () => axis.hours,
        );
        final hours = List.generate(axis.hours ~/ step + 1, (i) => i * step);
        return SizedBox(
          height: fontSize * style.height!,
          child: Stack(
            children: [
              ...hours.map(
                (hour) => Positioned(
                  left: (hour / axis.hours * width - labelWidth / 2).clamp(
                    0.0,
                    math.max(0.0, width - labelWidth),
                  ),
                  width: labelWidth,
                  child: Text(
                    '${axis.start.add(Duration(hours: hour)).hour}',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: style,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

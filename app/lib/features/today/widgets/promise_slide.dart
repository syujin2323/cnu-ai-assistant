import 'dart:math' as math;

import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/event.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_promise.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

/// 지켜야 할 약속 장의 그래프(기획 명세 2판 '슬라이드 4'). 여가 일정이 있는 때의 타임라인 띠 두 줄을 그린다.
/// 미룰 때는 일정 블록 위에 할 일이 겹치는 부분(경고색)이 올라가고, 미리 하면 일정 블록만 남는다.
///
/// 한 논리적 하루 안의 시각 일정이면 일정 앞뒤로 한 시간씩 둔 시각 축이고 양 끝 시각을 쓴다. 종일 일정이나
/// 여러 날에 걸친 일정이면 날마다 한 칸인 날 축이고(이 장이 보는 오늘부터 [Defaults.eveMaxDays]일 뒤까지만)
/// 칸마다 날 이름을 쓴다. 띠와 축 글자는 화면 읽기에서 뺀다(겹치는 시간과 제목을 글로 읽음).
class PromiseSlide extends StatelessWidget {
  const PromiseSlide({
    super.key,
    required this.promise,
    required this.today,
    required this.dayBoundaryMin,
  });

  final PromiseNumbers promise;

  /// 오늘의 논리적 날짜(`logicalDate`). 날 축의 첫 칸이고 '오늘'로 쓴다.
  final DateTime today;

  final int dayBoundaryMin;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final event = promise.event;
    final axis = _Axis.of(event, today: today, dayBoundaryMin: dayBoundaryMin);
    Widget strip({required bool late}) => ExcludeSemantics(
      child: CustomPaint(
        size: const Size.fromHeight(16),
        painter: _StripPainter(
          // 종일 일정의 축은 그 일정의 날들이라 축 전체가 일정이다.
          event: event.allDay
              ? (0.0, 1.0)
              : axis.spanOf(event.startAt, event.endAt),
          pieces: late
              ? [
                  for (final span in promise.overlaps)
                    axis.spanOf(span.start, span.end),
                ]
              : const [],
          colors: colors,
        ),
      ),
    );
    // 범례 한 줄: 띠의 색 칸과 제목(한 줄, 넘치면 말줄임).
    Widget key(Color fill, String title, {Color? line}) => Row(
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              border: line == null ? null : Border.all(color: line, width: 1.5),
              borderRadius: BorderRadius.circular(2),
            ),
            child: const SizedBox.square(dimension: 10),
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.small.copyWith(color: colors.muted),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Row(
          label: '미룰 때',
          value: '겹침 ${durationText(promise.overlapMin)}',
          strip: strip(late: true),
        ),
        const SizedBox(height: AppSpace.s16),
        _Row(label: '미리 하면', value: '겹침 없음', strip: strip(late: false)),
        const SizedBox(height: AppSpace.s4),
        // 시각 축은 양 끝에, 날 축은 칸마다 가운데에 쓰고 자리보다 길면 줄인다.
        ExcludeSemantics(
          child: Row(
            children: [
              for (final (i, text) in axis.labels.indexed)
                Expanded(
                  child: Align(
                    alignment: !axis.hours
                        ? Alignment.center
                        : (i == 0
                              ? Alignment.centerLeft
                              : Alignment.centerRight),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        text,
                        maxLines: 1,
                        style: AppText.caption.copyWith(color: colors.muted),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        key(colors.personalTint, event.title, line: colors.personalInk),
        const SizedBox(height: AppSpace.s4),
        key(colors.alert, promise.task.task.title),
      ],
    );
  }
}

/// 띠의 축. [labels]는 시각 축이면 양 끝 시각 둘, 날 축이면 날마다 한 칸의 날 이름이다.
final class _Axis {
  const _Axis(this.start, this.end, this.labels, {required this.hours});

  /// [event]를 그리는 축.
  factory _Axis.of(
    Event event, {
    required DateTime today,
    required int dayBoundaryMin,
  }) {
    DateTime dateOf(DateTime at) => event.allDay
        ? DateTime(at.year, at.month, at.day)
        : logicalDate(at, dayBoundaryMin: dayBoundaryMin);
    final first = dateOf(event.startAt);
    final last = dateOf(event.endAt.subtract(const Duration(minutes: 1)));
    if (!event.allDay && first == last) {
      final from = _floorHour(event.startAt).subtract(const Duration(hours: 1));
      // 끝을 정시로 올리고 한 시간 더 둔다.
      final to = _floorHour(event.endAt.subtract(const Duration(minutes: 1)))
          .add(const Duration(hours: 2));
      return _Axis(
        from,
        to,
        // 자정에 끝나는 축은 '24:00'으로 쓴다.
        [
          hhmmText(from.hour * 60),
          hhmmText(to.hour == 0 ? 1440 : to.hour * 60),
        ],
        hours: true,
      );
    }
    final lastShown = DateTime(
      today.year,
      today.month,
      today.day + Defaults.eveMaxDays,
    );
    final from = first.isBefore(today) ? today : first;
    // 겹치는 날은 이 범위 안이라 비지 않지만, 어긋난 값에도 한 칸은 남긴다.
    final until = last.isAfter(lastShown)
        ? lastShown
        : (last.isBefore(from) ? from : last);
    final dates = [
      for (
        var date = from;
        !date.isAfter(until);
        date = DateTime(date.year, date.month, date.day + 1)
      )
        date,
    ];
    return _Axis(
      logicalDayStart(from, dayBoundaryMin: dayBoundaryMin),
      logicalDayEnd(until, dayBoundaryMin: dayBoundaryMin),
      [
        for (final date in dates)
          date == today ? '오늘' : weekdayText(date.weekday),
      ],
      hours: false,
    );
  }

  final DateTime start;
  final DateTime end;
  final List<String> labels;

  /// 시각 축이면 true(글자를 양 끝에 붙임), 날 축이면 false(칸 가운데).
  final bool hours;

  static DateTime _floorHour(DateTime at) =>
      DateTime(at.year, at.month, at.day, at.hour);

  /// [from]부터 [to]까지가 축에서 차지하는 자리(0은 왼쪽 끝, 1은 오른쪽 끝). 축 밖은 끝으로 붙인다.
  (double, double) spanOf(DateTime from, DateTime to) =>
      (_fractionOf(from), _fractionOf(to));

  double _fractionOf(DateTime at) =>
      (at.difference(start).inMinutes / end.difference(start).inMinutes).clamp(
        0.0,
        1.0,
      );
}

/// 띠 한 줄: 이름과 겹치는 시간, 그 아래 띠.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.strip});

  final String label;
  final String value;
  final Widget strip;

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
            // 좁은 폭·큰 글자에서는 두 줄로 내려간다('겹침 1시간 / 30분').
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppText.body.copyWith(fontWeight: AppText.semibold),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        strip,
      ],
    );
  }
}

/// 띠 하나: 축 전체의 바탕(`tint2`), 일정 블록(`personalTint`, 테두리 `personalInk`), 그 위에 할 일
/// 조각(`alert`). 자리는 축에 견준 비율(0–1)이고, 아주 짧은 조각도 3pt는 그린다.
class _StripPainter extends CustomPainter {
  const _StripPainter({
    required this.event,
    required this.pieces,
    required this.colors,
  });

  final (double, double) event;
  final List<(double, double)> pieces;
  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    const radius = Radius.circular(4);
    final block = RRect.fromRectAndRadius(
      Rect.fromLTRB(event.$1 * width, 0, event.$2 * width, size.height),
      radius,
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, radius),
        Paint()..color = colors.tint2,
      )
      ..drawRRect(block, Paint()..color = colors.personalTint)
      ..drawRRect(
        block.deflate(0.75),
        Paint()
          ..color = colors.personalInk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    for (final (from, to) in pieces) {
      final left = math.min(from * width, width - 3);
      canvas.drawRRect(
        RRect.fromLTRBR(
          left,
          0,
          math.max(to * width, left + 3),
          size.height,
          const Radius.circular(2),
        ),
        Paint()..color = colors.alert,
      );
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) =>
      event != old.event ||
      !listEquals(pieces, old.pieces) ||
      colors != old.colors;
}

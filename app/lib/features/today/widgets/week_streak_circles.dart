import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/dashed_border.dart';
import 'package:cnu_ai_assistant/domain/week_streak.dart';
import 'package:material_ui/material_ui.dart';

/// 연속 달성의 원 7개와 그 아래 요일(docs/screens.md '이번 주 돌아보기'의 연속 달성). 끝낸 날은 채우고, 못 끝낸
/// 날은 빈 원, 센 할 일이 없는 날은 점선 원이다. 오늘 원은 테두리만 강조색이다가 다 끝내면 채운다.
class WeekStreakCircles extends StatelessWidget {
  const WeekStreakCircles({super.key, required this.circles});

  /// 오래된 날부터 오늘까지. 마지막이 오늘이다.
  final List<StreakCircle> circles;

  static const double _size = 24;
  static const double _border = 1.5;

  @override
  Widget build(BuildContext context) {
    final today = circles.last.date;
    final done = circles.where((c) => c.day == StreakDay.done).length;
    return Semantics(
      label: '최근 ${circles.length}일 가운데 다 끝낸 날 $done일',
      excludeSemantics: true,
      child: Row(
        children: [
          for (final circle in circles)
            Expanded(
              child: Column(
                children: [
                  _circle(context, circle.day, isToday: circle == circles.last),
                  const SizedBox(height: AppSpace.s8),
                  // 글자 배율이 커도 일곱 칸에 들어가도록 줄인다.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      streakDayText(circle.date, today: today),
                      style: AppText.small.copyWith(
                        color: AppColors.of(context).muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _circle(BuildContext context, StreakDay day, {required bool isToday}) {
    final colors = AppColors.of(context);
    if (day == StreakDay.empty && !isToday) {
      return DashedBorder(
        color: colors.faint,
        radius: _size / 2,
        width: _border,
        child: const SizedBox.square(dimension: _size),
      );
    }
    final filled = day == StreakDay.done;
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? colors.accent : null,
        border: Border.all(
          color: isToday || filled ? colors.accent : colors.edge2,
          width: _border,
        ),
      ),
    );
  }
}

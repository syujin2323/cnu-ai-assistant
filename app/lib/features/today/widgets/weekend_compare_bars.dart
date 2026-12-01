import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:material_ui/material_ui.dart';

/// 미룰 때와 앞당겨 끝낼 때의 주말 여유 시간. 막대 길이는 주말 기준 시간에 견준다.
class WeekendCompareBars extends StatelessWidget {
  const WeekendCompareBars({super.key, required this.copy});

  final WeekendCopy copy;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      children: [
        _bar(context, '미룰 때', copy.ifPostponedMin, colors.icon),
        const SizedBox(height: AppSpace.s12),
        _bar(context, copy.onTimeLabel, Defaults.weekendBaseMin, colors.strong),
      ],
    );
  }

  Widget _bar(BuildContext context, String label, int minutes, Color color) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: AppText.small.copyWith(color: colors.muted),
          ),
        ),
        Expanded(
          flex: 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: minutes / Defaults.weekendBaseMin,
              minHeight: 12,
              color: color,
              backgroundColor: colors.tint2,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s12),
        Text(
          durationText(minutes),
          style: AppText.body.copyWith(fontWeight: AppText.semibold),
        ),
      ],
    );
  }
}

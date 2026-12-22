import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:material_ui/material_ui.dart';

/// 이번 주 돌아보기 슬라이드 그래프의 한 줄: 이름과 그 경우의 값, 그 아래 [child](막대·띠).
class SlideValueRow extends StatelessWidget {
  const SlideValueRow({
    super.key,
    required this.label,
    required this.value,
    required this.child,
  });

  final String label;
  final String value;
  final Widget child;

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
                value,
                textAlign: TextAlign.end,
                style: AppText.body.copyWith(fontWeight: AppText.semibold),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        child,
      ],
    );
  }
}

/// 그래프 아래 날 이름. [dates]마다 같은 폭의 칸을 두고, [today](논리적 날짜)는 '오늘', 그 밖에는 요일 한
/// 글자다. 칸이 좁으면 글자를 줄인다.
class SlideDayLabels extends StatelessWidget {
  const SlideDayLabels({super.key, required this.dates, required this.today});

  final List<DateTime> dates;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption.copyWith(color: AppColors.of(context).muted);
    return Row(
      children: [
        for (final date in dates)
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                date == today ? '오늘' : weekdayText(date.weekday),
                maxLines: 1,
                softWrap: false,
                style: style,
              ),
            ),
          ),
      ],
    );
  }
}

// 02 홈 조기 완료 추천 카드. docs/screens.md '02 홈'의 조기 완료 추천, `domain/recommend.dart`.
//
// 보일 것은 [Recommendation]이고, 모양은 피드백 카드(머리말 줄, 제목, 한 줄, 버튼 줄)를 따른다. 첫 줄은 권하는
// 말, 둘째 줄은 이점(없으면 두지 않음)이고 [지금 하기][괜찮아요]를 둔다. 머리말은 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/motion/rise.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/recommend.dart';
import 'package:material_ui/material_ui.dart';

/// 02 홈 조기 완료 추천 카드.
class RecommendCardView extends StatelessWidget {
  const RecommendCardView({
    super.key,
    required this.card,
    required this.onAccept,
    required this.onDecline,
  });

  final Recommendation card;

  /// [지금 하기].
  final VoidCallback onAccept;

  /// [괜찮아요].
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Rise(
      key: ValueKey('recommend-${card.taskId}-${card.span.start}'),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s16,
            AppSpace.s12,
            AppSpace.s16,
            AppSpace.s16,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: colors.edge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIcon(AppIconName.freeTime, size: 15, color: colors.accent),
                  const SizedBox(width: AppSpace.s4 + 2),
                  Expanded(
                    child: Text(
                      '시간이 생겼어요',
                      style: AppText.caption.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
              KeepAllText(card.title, style: AppText.title),
              if (card.benefit case final benefit?) ...[
                const SizedBox(height: 2),
                KeepAllText(
                  benefit,
                  style: AppText.small.copyWith(color: colors.ink2),
                ),
              ],
              const SizedBox(height: AppSpace.s12),
              Wrap(
                spacing: AppSpace.s8,
                runSpacing: AppSpace.s8,
                children: [
                  FilledButton(onPressed: onAccept, child: const Text('지금 하기')),
                  OutlinedButton(
                    onPressed: onDecline,
                    child: const Text('괜찮아요'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

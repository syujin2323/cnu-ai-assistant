// 02 홈 긴급 과업 재배치안 카드. docs/screens.md '02 홈'의 긴급 과업 재배치안, `domain/urgent_card.dart`.
//
// 보일 것은 [UrgentCard]이고, 모양은 피드백 카드(머리말 줄, 제목, 줄들, 버튼 줄)를 따른다. 바뀌는 블록마다 한 줄을
// 두고, 마감을 넘기는 줄은 경고색으로 칠한다. 옮길 블록이 있으면 [반영][취소], 없으면 [확인]이다. 머리말은 디자인 전
// 임시 문구다.

import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/motion/rise.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/urgent_card.dart';
import 'package:material_ui/material_ui.dart';

/// 02 홈 긴급 과업 재배치안 카드.
class UrgentCardView extends StatelessWidget {
  const UrgentCardView({
    super.key,
    required this.card,
    required this.onApply,
    required this.onCancel,
  });

  final UrgentCard card;

  /// [반영]. [UrgentCard.canApply]가 아니면 부르지 않는다.
  final VoidCallback onApply;

  /// [취소]·[확인].
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Rise(
      key: ValueKey('urgent-${card.title}'),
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
                  AppIcon(AppIconName.warning, size: 15, color: colors.alert),
                  const SizedBox(width: AppSpace.s4 + 2),
                  Expanded(
                    child: Text(
                      '급한 할 일',
                      style: AppText.caption.copyWith(
                        color: colors.alert,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
              KeepAllText(card.title, style: AppText.title),
              if (card.lines.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s8),
                for (final line in card.lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      line.text,
                      style: AppText.small.copyWith(
                        color: line.overdue ? colors.alert : colors.ink2,
                        fontWeight: line.overdue
                            ? AppText.semibold
                            : AppText.regular,
                      ),
                    ),
                  ),
              ],
              if (card.missing case final missing?) ...[
                const SizedBox(height: 2),
                Text(
                  missing,
                  style: AppText.small.copyWith(color: colors.alert),
                ),
              ],
              const SizedBox(height: AppSpace.s12),
              Wrap(
                spacing: AppSpace.s8,
                runSpacing: AppSpace.s8,
                children: [
                  if (card.canApply) ...[
                    FilledButton(onPressed: onApply, child: const Text('반영')),
                    OutlinedButton(
                      onPressed: onCancel,
                      child: const Text('취소'),
                    ),
                  ] else
                    FilledButton(onPressed: onCancel, child: const Text('확인')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

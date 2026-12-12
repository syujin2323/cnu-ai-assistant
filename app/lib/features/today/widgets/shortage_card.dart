// 02 홈 '시간이 부족해요' 카드와 선택지 시트. docs/screens.md '시간 부족'.
//
// 보일 것은 `domain/shortage.dart`의 [ShortageCard]이고, 여기서는 그리기만 한다. 카드 모양은 피드백 카드(머리말 줄,
// 제목, 한 줄, 버튼 줄)를 따르고 머리말만 경고 색이다. [방법 보기]는 선택지가 있을 때만 두고, 시트는 선택지마다
// 이름과 한 줄을 보인 뒤 고른 것([ShortageChoice])을 돌려주며 닫는다. 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/motion/press.dart';
import 'package:cnu_ai_assistant/design/motion/rise.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/shortage.dart';
import 'package:material_ui/material_ui.dart';

/// 02 홈 '시간이 부족해요' 카드.
class ShortageCardView extends StatelessWidget {
  const ShortageCardView({super.key, required this.card, required this.onOpen});

  final ShortageCard card;

  /// [방법 보기]. 선택지가 없으면 버튼을 두지 않는다.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Rise(
      key: ValueKey('shortage-${card.taskId}'),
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
                      card.title,
                      style: AppText.caption.copyWith(
                        color: colors.alert,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
              KeepAllText(card.body, style: AppText.title),
              if (card.options.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s12),
                FilledButton(onPressed: onOpen, child: const Text('방법 보기')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 선택지 시트. 고르면 그 선택지를 돌려주며 닫는다.
class ShortageSheet extends StatelessWidget {
  const ShortageSheet({super.key, required this.card});

  final ShortageCard card;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s4,
        AppSpace.screen,
        AppSpace.s20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: KeepAllText(card.title, style: AppText.title),
          ),
          const SizedBox(height: 2),
          KeepAllText(
            card.body,
            style: AppText.small.copyWith(color: colors.muted),
          ),
          const SizedBox(height: AppSpace.s16),
          for (final option in card.options) ...[
            _OptionRow(
              option: option,
              onTap: () => Navigator.of(context).pop(option.choice),
            ),
            const SizedBox(height: AppSpace.s8),
          ],
        ],
      ),
    );
  }
}

/// 선택지 한 줄: 이름과 고르면 무엇이 바뀌는지.
class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.option, required this.onTap});

  final ShortageOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      button: true,
      label: '${option.label}, ${option.detail}',
      excludeSemantics: true,
      child: Press(
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: BorderSide(color: colors.edge),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.minTouch),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s16,
                  vertical: AppSpace.s12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            option.label,
                            style: AppText.body.copyWith(
                              fontWeight: AppText.semibold,
                              color: colors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            option.detail,
                            style: AppText.small.copyWith(color: colors.ink2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    AppIcon(
                      AppIconName.chevronRight,
                      size: 16,
                      color: colors.faint,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// 하단 탭바. docs/screens.md '하단 탭과 AI 비서 버튼', docs/architecture.md '화면 이동',
// '디자인 토큰', '모션 프리셋'.
//
// 기획안 시안(docs/decisions.md 2026-12-10 '디자인은 기획안 시안을 따른다')대로 화면 아래에 붙은 흰 바탕
// 탭바다. 윗변에 얇은 선을 긋고, 탭은 같은 너비로 아이콘과 이름을 모두 그리며 지금 탭만 강조색이다. 오른쪽에
// 'AI 비서에게 말하기' 파란 동그라미(+) 버튼을 둔다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/app_toast.dart';
import 'package:material_ui/material_ui.dart';

/// 탭 하나의 라벨과 아이콘.
class AppTabItem {
  const AppTabItem({required this.label, required this.icon});

  final String label;
  final AppIconName icon;
}

/// 화면 아래의 하단 탭바와 AI 비서 버튼. 누를 영역은 탭마다, 버튼도 48pt 이상이다.
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelected,
    required this.onAssistant,
  });

  final List<AppTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  /// 'AI 비서에게 말하기' 버튼을 눌렀을 때. 셸은 06 AI 비서를 push로 열어, 닫으면 같은 탭으로
  /// 돌아오게 한다.
  final VoidCallback onAssistant;

  /// AI 비서 버튼의 지름.
  static const double assistantSize = 56;

  /// 탭바 안 줄의 기본 높이(AI 비서 버튼).
  static const double barHeight = assistantSize;

  /// 아래 시스템 영역(홈 표시줄·내비게이션 바)이 이보다 작아도 탭 아래에 두는 최소 여백.
  static const double _bottomMinimum = AppSpace.s8;

  /// 탭 줄 위의 여백.
  static const double _topGap = AppSpace.s8;

  /// 화면 아래 끝에서 탭 줄(탭과 AI 비서 버튼) 윗변까지의 거리. 탭바 위에 띄우는 것(토스트)이 쓴다.
  static double barTop(BuildContext context) =>
      math.max(MediaQuery.paddingOf(context).bottom, _bottomMinimum) +
      barHeight;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bg,
        border: Border(top: BorderSide(color: colors.edge)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: _bottomMinimum),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s8,
            _topGap,
            AppSpace.screen - AppSpace.s4,
            0,
          ),
          // 토스트는 탭 줄 윗변 위에 뜬다(글자를 키워 탭바가 커져도 따라감).
          child: ToastAnchor(
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    explicitChildNodes: true,
                    label: '주요 메뉴',
                    child: Material(
                      type: MaterialType.transparency,
                      child: Row(
                        children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                              child: _TabButton(
                                item: items[i],
                                selected: i == currentIndex,
                                onTap: () => onSelected(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                _AssistantButton(onTap: onAssistant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppTabItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = selected ? colors.accent : colors.muted;
    // 탭마다 따로 읽히는 버튼으로 묶고, 안쪽 글자의 의미는 빼서 이름이 두 번 읽히지 않게 한다.
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTabBar.barHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(item.icon, size: AppSize.tabIcon, color: color),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.small.copyWith(
                    fontWeight: AppText.semibold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 탭 오른쪽의 'AI 비서에게 말하기' 파란 동그라미 버튼.
class _AssistantButton extends StatelessWidget {
  const _AssistantButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      button: true,
      label: AppStrings.askAssistant,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: AppStrings.askAssistant,
        excludeFromSemantics: true,
        child: Material(
          color: colors.strong,
          shape: const CircleBorder(),
          elevation: 4,
          shadowColor: colors.strong.withValues(alpha: 0.45),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(
              dimension: AppTabBar.assistantSize,
              child: Center(
                child: AppIcon(
                  AppIconName.plus,
                  size: 28,
                  color: colors.onStrong,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

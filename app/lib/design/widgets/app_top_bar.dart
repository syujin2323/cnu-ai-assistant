// 상단 바. docs/screens.md '상단 바', docs/architecture.md '화면 이동'.
//
// 하단 탭의 첫 화면들(02 홈, 03 할 일, 11 주간, 08 월간) 위에 고정으로 둔다. 왼쪽에 제목, 오른쪽에
// 브리핑('오늘의 브리핑' 시트), 검색(검색 화면), 설정(10 나) 버튼이다. 제목과 누르는 동작은 부르는 쪽
// (`app/tab_top_bar.dart`의 `TabTopBar`)이 정한다.

import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// 하단 탭 화면 위에 고정된 상단 바. 버튼은 누를 영역이 48pt 이상이다.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    required this.onSearch,
    required this.onBriefing,
    required this.onSettings,
  });

  /// 왼쪽 제목. 데일리 탭은 오늘 날짜와 요일('12월 2일 수요일'), 태스크 탭은 '할 일 목록', 캘린더 탭은 '일정'이다.
  final String title;

  /// 검색 버튼을 눌렀을 때.
  final VoidCallback onSearch;

  /// 브리핑 버튼을 눌렀을 때.
  final VoidCallback onBriefing;

  /// 설정 버튼을 눌렀을 때.
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s8,
        AppSpace.s8,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.heading,
              ),
            ),
          ),
          IconButton(
            tooltip: AppStrings.openBriefing,
            onPressed: onBriefing,
            icon: AppIcon(AppIconName.doc, color: colors.ink),
          ),
          IconButton(
            tooltip: AppStrings.openSearch,
            onPressed: onSearch,
            icon: AppIcon(AppIconName.search, color: colors.ink),
          ),
          IconButton(
            tooltip: AppStrings.openSettings,
            onPressed: onSettings,
            icon: AppIcon(AppIconName.settings, color: colors.ink),
          ),
        ],
      ),
    );
  }
}

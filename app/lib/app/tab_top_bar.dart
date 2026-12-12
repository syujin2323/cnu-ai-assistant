// 하단 탭 첫 화면의 상단 바. docs/screens.md '상단 바', docs/architecture.md '화면 이동'.
//
// 02 홈, 03 할 일, 11 주간, 08 월간이 몸통을 [TabScreenBody]로 감싸, 위쪽 시스템 여백(SafeArea) 안 맨 위에 상단 바를
// 스크롤되지 않게 둔다. 상단 바가 그 화면의 일부라서, 탭을 오가거나 덮었던 화면을 닫아도 첫 화면이 보이면 상단 바도
// 함께 보인다. 모양은 `design/widgets/app_top_bar.dart`의 [AppTopBar]이고, [TabTopBar]는 오늘 날짜와 버튼 동작을
// 잇는다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/design/widgets/app_top_bar.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/briefing/today_briefing_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 하단 탭 첫 화면의 상단 바. 날짜는 하루 경계를 넘긴 논리적 오늘이다.
class TabTopBar extends ConsumerWidget {
  const TabTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boundary =
        ref.watch(settingsProvider.select((s) => s.value?.dayBoundaryMin)) ??
        Defaults.dayBoundaryMin;
    final today = logicalDate(
      ref.watch(minuteClockProvider),
      dayBoundaryMin: boundary,
    );
    return AppTopBar(
      dateText: topBarDateText(today),
      // 오늘의 브리핑 시트. [계획 세우기]는 01 계획을 push로 열어 닫을 때 지금 탭으로 돌아온다.
      onBriefing: () => openTodayBriefingSheet(
        context,
        ref,
        onPlan: () => context.push(Routes.briefing),
      ),
      // push라야 닫을 때 지금 탭으로 돌아온다.
      onSearch: () => context.push(Routes.search),
      // 하단 탭 셸 밖(화면만 띄운 테스트)에서는 열 가지가 없다.
      onSettings: () =>
          StatefulNavigationShell.maybeOf(context)?.goBranch(meBranchIndex),
    );
  }
}

/// 하단 탭 첫 화면의 몸통. 위쪽 시스템 여백 안 맨 위에 [TabTopBar]를 두고, [child]는 그 아래 남은 높이를 채운다.
/// 아래 시스템 여백(아래 탭 바 높이 포함)은 지우지 않고 [child]에게 넘긴다.
class TabScreenBody extends StatelessWidget {
  const TabScreenBody({super.key, required this.child});

  /// 상단 바 아래의 내용. 스크롤은 이 안에서만 한다.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TabTopBar(),
          Expanded(child: child),
        ],
      ),
    );
  }
}

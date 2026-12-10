// 하단 탭바 테스트. docs/architecture.md '디자인 토큰', docs/screens.md '하단 탭과 AI 비서 버튼'.

import 'package:cnu_ai_assistant/app/theme.dart';
import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/app_tab_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpBar(WidgetTester tester, {VoidCallback? onAssistant}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            bottomNavigationBar: AppTabBar(
              items: const [
                AppTabItem(label: '오늘', icon: AppIconName.today),
                AppTabItem(label: '나', icon: AppIconName.me),
              ],
              currentIndex: 0,
              onSelected: (_) {},
              onAssistant: onAssistant ?? () {},
            ),
          ),
        ),
      );

  Color textColor(WidgetTester tester, String label) =>
      tester.widget<Text>(find.text(label)).style!.color!;

  testWidgets('모든 탭의 이름을 그리고 지금 탭만 강조색이다', (tester) async {
    await pumpBar(tester);
    expect(textColor(tester, '오늘'), AppColors.light.accent);
    expect(textColor(tester, '나'), AppColors.light.muted);
  });

  testWidgets('흰 바탕에 윗선을 긋고 흐리게 하지 않는다', (tester) async {
    await pumpBar(tester);
    expect(find.byType(BackdropFilter), findsNothing);
    final decoration =
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: find.byType(AppTabBar),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(decoration.color, AppColors.light.bg);
    expect((decoration.border! as Border).top.color, AppColors.light.edge);
  });

  testWidgets('AI 비서 버튼은 강조색 동그라미이고 누르면 부른다', (tester) async {
    var tapped = 0;
    await pumpBar(tester, onAssistant: () => tapped++);
    final button = find.bySemanticsLabel(AppStrings.askAssistant);
    expect(tester.getSize(button).width, AppTabBar.assistantSize);
    expect(
      tester
          .widget<Material>(
            find.descendant(of: button, matching: find.byType(Material)).first,
          )
          .color,
      AppColors.light.strong,
    );
    await tester.tap(button);
    expect(tapped, 1);
  });
}

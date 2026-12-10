// 상단 바 버튼 순서. docs/screens.md '상단 바'.

import 'package:cnu_ai_assistant/app/theme.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/widgets/app_top_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('오른쪽 버튼은 브리핑, 검색, 설정 순서다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: AppTopBar(
            dateText: '12월 1일 화요일',
            onSearch: () {},
            onBriefing: () {},
            onSettings: () {},
          ),
        ),
      ),
    );

    double left(String tooltip) =>
        tester.getTopLeft(find.byTooltip(tooltip)).dx;
    expect(
      left(AppStrings.openBriefing),
      lessThan(left(AppStrings.openSearch)),
    );
    expect(
      left(AppStrings.openSearch),
      lessThan(left(AppStrings.openSettings)),
    );
  });
}

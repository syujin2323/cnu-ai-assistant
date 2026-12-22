import 'package:cnu_ai_assistant/app/theme.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/features/today/widgets/guide_line.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_rate_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _low = <WeekTally>[
  (kept: 1, total: 10),
  (kept: 0, total: 0),
  (kept: 1, total: 10),
  (kept: 1, total: 10),
  (kept: 0, total: 3),
];
const _full = <WeekTally>[
  (kept: 1, total: 1),
  (kept: 1, total: 1),
  (kept: 1, total: 1),
  (kept: 1, total: 1),
  (kept: 1, total: 1),
];

/// 가장 좁은 폭(192pt)과 글자 배율 2.0으로 그래프를 띄운다.
Future<void> _pump(
  WidgetTester tester, {
  required List<WeekTally> tallies,
  int? average,
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildAppTheme(brightness: Brightness.dark),
    home: MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(2)),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 192,
            child: WeekRateChart(tallies: tallies, average: average),
          ),
        ),
      ),
    ),
  ),
);

double _plotHeight(WidgetTester tester) => tester
    .getSize(
      find.descendant(
        of: find.byType(WeekRateChart),
        matching: find.byType(Stack),
      ),
    )
    .height;

void main() {
  testWidgets('평균이 있으면 막대가 낮아도 그래프 높이를 다 찬 막대로 두고 점선 범례와 읽을 글을 더한다', (
    tester,
  ) async {
    await _pump(tester, tallies: _full, average: 50);
    final fullHeight = _plotHeight(tester);

    for (final average in [0, 100, 90]) {
      await _pump(tester, tallies: _low, average: average);
      expect(tester.takeException(), isNull);
      expect(_plotHeight(tester), fullHeight, reason: '평균 $average%');
      expect(find.text('이용자 평균 $average%'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('이번 주 0%, 이용자 평균 $average%\$')),
        findsOneWidget,
      );
    }
  });

  testWidgets('평균이 없으면 점선·범례를 두지 않는다', (tester) async {
    await _pump(tester, tallies: _low);
    expect(tester.takeException(), isNull);
    expect(find.byType(GuideLegend), findsNothing);
    expect(
      find.descendant(
        of: find.byType(WeekRateChart),
        matching: find.byType(Stack),
      ),
      findsNothing,
    );
    expect(find.bySemanticsLabel(RegExp('이용자 평균')), findsNothing);
  });
}

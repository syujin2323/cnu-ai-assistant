import 'package:cnu_ai_assistant/domain/week_eve.dart';
import 'package:cnu_ai_assistant/features/today/widgets/eve_slide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 마감 전날 부담 그래프를 띄운다. 오늘은 2026-11-16(월)이다. 폭은 320pt 폰의 이번 주 돌아보기에서 그래프가
/// 받는 192pt, 글자 배율은 2.0이다.
Future<void> _pump(WidgetTester tester, EveLoad load) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: 192,
                child: EveSlide(load: load, today: DateTime(2026, 11, 16)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('가장 긴 6일에도 넘치지 않고 두 경우의 시간, 날 이름, 기준선 범례를 쓴다', (tester) async {
    await _pump(tester, (days: 6, pileMin: 200, shareMin: 40, overflowMin: 20));

    expect(tester.takeException(), isNull);
    expect(find.text('전날 3시간 20분'), findsOneWidget);
    expect(find.text('하루 40분'), findsOneWidget);
    expect(find.text('하루 기준 3시간'), findsOneWidget);
    expect([
      for (final day in ['오늘', '화', '수', '목', '금', '토']) find.text(day),
    ], everyElement(findsOneWidget));
  });

  testWidgets('이틀 남으면 오늘과 내일 두 칸이고 그래프는 화면 읽기에서 뺀다', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, (days: 2, pileMin: 30, shareMin: 20, overflowMin: 0));

    expect(tester.takeException(), isNull);
    expect(find.text('오늘'), findsOneWidget);
    expect(find.text('화'), findsOneWidget);
    expect(find.text('수'), findsNothing);
    expect(find.bySemanticsLabel('전날 30분'), findsOneWidget);
    expect(find.bySemanticsLabel('오늘'), findsNothing, reason: '날 이름은 읽지 않는다');
    semantics.dispose();
  });
}

import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/features/today/widgets/weekend_slide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 놓지 않은 시간이 [unplacedMin]분인 주말 여유 그래프를 폭 320pt, 글자 배율 [textScale]로 띄운다.
Future<void> _pump(
  WidgetTester tester, {
  required int unplacedMin,
  double textScale = 2.0,
  MotionLevel motion = MotionLevel.full,
}) async {
  tester.view.physicalSize = const Size(320, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MotionScope(
        level: motion,
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: WeekendSlide(
                copy: weekendCopy(
                  unplacedMin: unplacedMin,
                  targetWeekday: DateTime.thursday,
                  todayWeekday: DateTime.monday,
                  shortMin: 0,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 끝낼 때 막대의 강조색 꼬리 폭. 꼬리가 없으면 0이다.
double _tailWidth(WidgetTester tester) {
  final tail = find.byWidgetPredicate(
    (widget) => widget is ColoredBox && widget.color == AppColors.light.accent,
  );
  return tail.evaluate().isEmpty ? 0 : tester.getSize(tail).width;
}

void main() {
  testWidgets('더 쉬는 시간을 크게 쓰고, 미룰 때 넘어오는 시간을 토요일부터 채운다', (tester) async {
    await _pump(tester, unplacedMin: 690);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('+11시간 30분 더 쉬어요', findRichText: true), findsOneWidget);
    expect(find.text('8시간 30분'), findsOneWidget);
    expect(find.text('20시간'), findsOneWidget);
    expect(find.text('토 10시간'), findsOneWidget);
    expect(find.text('일 1.5시간'), findsOneWidget);
    expect(find.text('토 휴일'), findsOneWidget);
    expect(find.text('일 휴일'), findsNWidgets(1));
  });

  testWidgets('놓지 않은 시간이 없으면 더 쉬는 시간과 꼬리를 두지 않는다', (tester) async {
    await _pump(tester, unplacedMin: 0);
    await tester.pumpAndSettle();

    expect(find.textContaining('더 쉬어요', findRichText: true), findsNothing);
    expect(find.text('20시간'), findsNWidgets(2));
    expect(find.text('토 휴일'), findsNWidgets(2));
    expect(_tailWidth(tester), 0);
  });

  testWidgets('꼬리는 나타날 때 0에서 늘어나고, 동작 줄이기면 바로 다 그린다', (tester) async {
    await _pump(tester, unplacedMin: 600, textScale: 1.0);
    expect(_tailWidth(tester), 0);
    await tester.pump(AppMotion.grow ~/ 2);
    final half = _tailWidth(tester);
    await tester.pumpAndSettle();
    final full = _tailWidth(tester);
    expect(half, inExclusiveRange(0, full));

    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      unplacedMin: 600,
      textScale: 1.0,
      motion: MotionLevel.off,
    );
    await tester.pump();
    expect(_tailWidth(tester), full);
  });
}

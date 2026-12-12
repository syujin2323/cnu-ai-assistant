import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/features/today/widgets/weekend_slide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/finders.dart';

/// 놓지 않은 시간이 [unplacedMin]분인 주말 여유 그래프를 글자 배율 [textScale]로 띄운다. 폭은 320pt 폰의
/// 이번 주 돌아보기에서 그래프가 받는 192pt다(화면 여백 20·슬라이드 여백 24·카드 안 여백 20을 양쪽에서 뺌).
/// [above]만큼 위를 비우면 그래프가 처음에 스크롤 아래에 있다.
Future<void> _pump(
  WidgetTester tester, {
  required int unplacedMin,
  double textScale = 2.0,
  MotionLevel motion = MotionLevel.full,
  double above = 0,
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
              child: Column(
                children: [
                  SizedBox(height: above),
                  SizedBox(
                    width: 192,
                    child: WeekendSlide(
                      copy: weekendCopy(
                        unplacedMin: unplacedMin,
                        targetWeekday: DateTime.thursday,
                        todayWeekday: DateTime.monday,
                        shortMin: 0,
                      ),
                    ),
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
    expect(findKeepAllText('+11시간 30분 더 쉬어요'), findsOneWidget);
    expect(find.text('8시간 30분'), findsOneWidget);
    expect(find.text('20시간'), findsOneWidget);
    expect(find.text('토 10시간'), findsOneWidget);
    expect(find.text('일 1.5시간'), findsOneWidget);
    expect(find.text('토 휴일'), findsOneWidget);
    expect(find.text('일 휴일'), findsOneWidget);

    // 시간과 분이 함께 있는 긴 시간도 좁은 폭에서 넘치지 않는다.
    await _pump(tester, unplacedMin: 1);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('19시간 59분'), findsOneWidget);
  });

  testWidgets('놓지 않은 시간이 없으면 더 쉬는 시간과 꼬리를 두지 않는다', (tester) async {
    await _pump(tester, unplacedMin: 0);
    await tester.pumpAndSettle();

    expect(find.byType(KeepAllText), findsNothing);
    expect(find.text('20시간'), findsNWidgets(2));
    expect(find.text('토 휴일'), findsNWidgets(2));
    expect(_tailWidth(tester), 0);
  });

  testWidgets('꼬리는 나타날 때 0에서 늘어나고, 모션이 꺼져 있으면 바로 다 그린다', (tester) async {
    await _pump(tester, unplacedMin: 600, textScale: 1.0);
    expect(_tailWidth(tester), 0);
    await tester.pump(); // 첫 프레임 뒤에 보이는지 보고 시작한다.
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

  testWidgets('끝낼 때 막대가 스크롤 아래에 있으면 보일 때까지 늘리지 않는다', (tester) async {
    await _pump(tester, unplacedMin: 600, textScale: 1.0, above: 2000);
    await tester.pump(AppMotion.grow * 2);
    expect(_tailWidth(tester), 0);

    await tester.scrollUntilVisible(
      find.text('일 휴일').last,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.pump(AppMotion.grow ~/ 2);
    expect(_tailWidth(tester), greaterThan(0));
    await tester.pumpAndSettle();
  });
}

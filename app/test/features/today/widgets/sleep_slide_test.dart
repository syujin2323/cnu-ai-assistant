import 'package:cnu_ai_assistant/domain/week_sleep.dart';
import 'package:cnu_ai_assistant/features/today/widgets/sleep_slide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 오늘 밤 23:30에 자고 내일 08:00에 일어나는 날, 미루면 [lateBedAt]에 자는 수면 그래프를 띄운다. 폭은 320pt
/// 폰의 이번 주 돌아보기에서 그래프가 받는 192pt, 글자 배율은 2.0이다.
Future<void> _pump(WidgetTester tester, {required DateTime lateBedAt}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: 192,
                child: SleepSlide(
                  sleep: SleepNumbers(
                    tomorrowMin: 120,
                    usualBedAt: DateTime(2026, 11, 18, 23, 30),
                    lateBedAt: lateBedAt,
                    nowBedAt: DateTime(2026, 11, 18, 23, 30),
                    wakeAt: DateTime(2026, 11, 19, 8),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('미룰 때와 지금 하면 자는 잠, 시각 눈금과 목표 수면 범례를 쓴다', (tester) async {
    await _pump(tester, lateBedAt: DateTime(2026, 11, 19, 1, 30));

    expect(tester.takeException(), isNull);
    expect(find.text('미룰 때'), findsOneWidget);
    expect(find.text('6시간 30분'), findsOneWidget);
    expect(find.text('지금 하면'), findsOneWidget);
    expect(find.text('8시간 30분'), findsOneWidget);
    expect(find.text('목표 수면 7시간'), findsOneWidget);
    // 23시부터 8시까지 9시간 축은 좁은 폭에서 3시간씩 건너뛰고, 글자 가운데가 그 시각 자리에 온다.
    expect(find.text('23'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    final left = tester.getTopLeft(find.byType(SleepSlide)).dx;
    expect(tester.getCenter(find.text('2')).dx - left, closeTo(192 / 3, 0.5));
    expect(find.text('8'), findsOneWidget);
  });

  testWidgets('미루면 일어날 때를 넘겨 자면 미룰 때 잠은 0분이고 넘치지 않는다', (tester) async {
    await _pump(tester, lateBedAt: DateTime(2026, 11, 19, 10));

    expect(tester.takeException(), isNull);
    expect(find.text('0분'), findsOneWidget);
  });
}

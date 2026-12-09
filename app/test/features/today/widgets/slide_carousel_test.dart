// 이번 주 돌아보기의 슬라이드 자리 테스트. docs/screens.md '이번 주 돌아보기'의 슬라이드.

import 'package:cnu_ai_assistant/features/today/widgets/slide_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 슬라이드 [count]장을 글자 배율 2.0으로 띄운다. 넘기면 화면이 순번을 바꿔 다시 그린다. 돌려준 값을 바꾸면
/// 넘기지 않고 화면이 순번을 바꾼 것이다(할 일을 체크해 장이 바뀐 때처럼).
Future<ValueNotifier<int>> _pump(WidgetTester tester, int count) async {
  final index = ValueNotifier(0);
  addTearDown(index.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: index,
            builder: (context, value, _) => SlideCarousel(
              count: count,
              index: value,
              itemBuilder: (context, i) => SizedBox(
                height: 120,
                child: Center(child: Text('슬라이드 ${i + 1}')),
              ),
              onSelect: (i) => index.value = i,
            ),
          ),
        ),
      ),
    ),
  );
  return index;
}

void main() {
  testWidgets('삼각형으로 넘기고, 끝에서 넘기면 처음으로 돈다', (tester) async {
    await _pump(tester, 3);
    expect(find.text('슬라이드 1'), findsOneWidget);

    tester.semantics.tap(find.semantics.byLabel('이전 슬라이드'));
    await tester.pump();
    expect(find.text('슬라이드 3'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('다음 슬라이드'));
    await tester.pump();
    expect(find.text('슬라이드 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('점을 누르면 그 슬라이드로 가고, 지금 슬라이드의 점은 고른 것으로 읽힌다', (tester) async {
    await _pump(tester, 3);

    tester.semantics.tap(find.semantics.byLabel('3번째 슬라이드'));
    await tester.pump();
    expect(find.text('슬라이드 3'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('3번째 슬라이드')),
      isSemantics(isSelected: true, isButton: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('1번째 슬라이드')),
      isSemantics(isSelected: false, isButton: true),
    );
  });

  testWidgets('한 장뿐이면 삼각형과 점을 두지 않는다', (tester) async {
    await _pump(tester, 1);
    expect(find.text('슬라이드 1'), findsOneWidget);
    expect(find.semantics.byLabel('다음 슬라이드'), findsNothing);
    expect(find.semantics.byLabel('1번째 슬라이드'), findsNothing);
  });

  testWidgets('삼각형과 점은 48pt 이상 눌리는 자리를 갖는다', (tester) async {
    await _pump(tester, 4);
    for (final label in ['이전 슬라이드', '다음 슬라이드', '1번째 슬라이드', '4번째 슬라이드']) {
      final size = tester.getSize(find.bySemanticsLabel(label));
      expect(size.width, greaterThanOrEqualTo(48), reason: label);
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
    }
  });

  testWidgets('넘기면 미끄러지며 바뀌고, 화면이 순번을 바꾸면 바로 바뀐다', (tester) async {
    final index = await _pump(tester, 3);

    tester.semantics.tap(find.semantics.byLabel('다음 슬라이드'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('슬라이드 1'), findsOneWidget);
    expect(find.text('슬라이드 2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('슬라이드 1'), findsNothing);

    index.value = 0;
    await tester.pump();
    expect(find.text('슬라이드 1'), findsOneWidget);
    expect(find.text('슬라이드 2'), findsNothing);
  });
}

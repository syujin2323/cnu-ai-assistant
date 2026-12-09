// 이번 주 돌아보기의 슬라이드 자리 테스트. docs/screens.md '이번 주 돌아보기'의 슬라이드.

import 'package:cnu_ai_assistant/features/today/widgets/slide_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 세로로 긴 목록 맨 위에 슬라이드 [count]장을 글자 배율 2.0으로 띄운다. 넘기면 화면이 순번을 바꿔 다시 그린다. 돌려준 값을 바꾸면
/// 넘기지 않고 화면이 순번을 바꾼 것이다(할 일을 체크해 장이 바뀐 때처럼).
Future<ValueNotifier<int>> _pump(
  WidgetTester tester,
  int count, {
  ValueNotifier<int>? counts,
}) async {
  final index = ValueNotifier(0);
  addTearDown(index.dispose);
  final slideCount = counts ?? ValueNotifier(count);
  if (counts == null) addTearDown(slideCount.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: Scaffold(
          body: ListView(
            children: [
              ListenableBuilder(
                listenable: Listenable.merge([index, slideCount]),
                builder: (context, _) => SlideCarousel(
                  count: slideCount.value,
                  index: index.value,
                  itemBuilder: (context, i) => SizedBox(
                    height: 120,
                    child: Center(child: _Counter(label: '슬라이드 ${i + 1}')),
                  ),
                  onSelect: (i) => index.value = i,
                ),
              ),
              const SizedBox(height: 2000),
            ],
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

  testWidgets('나가는 장은 들어와 있던 때의 상태를 그대로 가지고 나간다', (tester) async {
    await _pump(tester, 2);
    await tester.tap(find.text('슬라이드 1'));
    await tester.pump();
    expect(find.text('슬라이드 1 · 1'), findsOneWidget);

    tester.semantics.tap(find.semantics.byLabel('다음 슬라이드'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('슬라이드 1 · 1'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyOf를 주면 앞에 장이 끼어들어 순번이 바뀌어도 같은 장은 상태를 가진다', (tester) async {
    final slides = ValueNotifier(['가']);
    addTearDown(slides.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: slides,
            builder: (context, names, _) => SlideCarousel(
              count: names.length,
              index: names.indexOf('가'),
              keyOf: (i) => names[i],
              itemBuilder: (context, i) => _Counter(label: names[i]),
              onSelect: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('가'));
    await tester.pump();

    slides.value = ['나', '가'];
    await tester.pump();
    expect(find.text('가 · 1'), findsOneWidget);
  });

  testWidgets('넘기는 도중에 장 수가 줄면 움직임을 멈추고 바로 바꾼다', (tester) async {
    final counts = ValueNotifier(3);
    addTearDown(counts.dispose);
    final index = await _pump(tester, 3, counts: counts);
    index.value = 2;
    await tester.pump();

    tester.semantics.tap(find.semantics.byLabel('다음 슬라이드'));
    await tester.pump(const Duration(milliseconds: 100));
    counts.value = 2;
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('슬라이드 3'), findsNothing);
    expect(find.text('슬라이드 1'), findsOneWidget);
  });

  group('밀어서 넘기기', () {
    /// 보이는 장의 글 가운데(또는 [from])에 손가락을 대고 [moves]만큼 차례로 민다.
    Future<void> swipe(
      WidgetTester tester,
      List<Offset> moves, {
      Offset? from,
    }) async {
      final gesture = await tester.startGesture(
        from ?? tester.getCenter(find.textContaining('슬라이드 ')),
      );
      for (final move in moves) {
        await gesture.moveBy(move);
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('가로로 60pt보다 덜 밀면 넘기지 않는다', (tester) async {
      await _pump(tester, 3);
      await swipe(tester, const [Offset(-25, 0), Offset(-25, 0)]);
      expect(find.text('슬라이드 1'), findsOneWidget);
    });

    testWidgets('왼쪽으로 밀면 다음, 오른쪽으로 밀면 이전 장이다', (tester) async {
      await _pump(tester, 3);
      await swipe(tester, const [Offset(-40, 0), Offset(-40, 0)]);
      expect(find.text('슬라이드 2'), findsOneWidget);

      await swipe(tester, const [Offset(40, 0), Offset(40, 0)]);
      expect(find.text('슬라이드 1'), findsOneWidget);
    });

    testWidgets('장의 빈 곳(왼쪽 여백)에서 밀어도 넘긴다', (tester) async {
      await _pump(tester, 3);
      final gutter =
          tester.getTopLeft(find.byType(SlideCarousel)) + const Offset(12, 8);
      await swipe(tester, const [Offset(-40, 0), Offset(-40, 0)], from: gutter);
      expect(find.text('슬라이드 2'), findsOneWidget);
    });

    testWidgets('가로로 시작해도 세로로 더 많이 밀었으면 넘기지 않는다', (tester) async {
      await _pump(tester, 3);
      await swipe(tester, const [Offset(-30, 0), Offset(-40, -100)]);
      expect(find.text('슬라이드 1'), findsOneWidget);
    });

    testWidgets('세로로 먼저 밀면 넘기지 않고 목록이 스크롤된다', (tester) async {
      await _pump(tester, 3);
      final top = tester.getTopLeft(find.text('슬라이드 1')).dy;
      await swipe(tester, const [Offset(0, -40), Offset(-80, -40)]);
      expect(find.text('슬라이드 1'), findsOneWidget);
      expect(tester.getTopLeft(find.text('슬라이드 1')).dy, lessThan(top));
    });
  });
}

/// 누른 수를 세는 슬라이드 내용. 장의 상태가 남는지 본다.
class _Counter extends StatefulWidget {
  const _Counter({required this.label});

  final String label;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _taps++),
    child: Text(_taps == 0 ? widget.label : '${widget.label} · $_taps'),
  );
}

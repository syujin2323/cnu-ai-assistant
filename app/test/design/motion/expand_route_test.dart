import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/motion/expand_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('expandProgress', () {
    test('열 때는 상자가 펼쳐지고 내용은 160ms(0.4)부터 나타난다', () {
      expect(expandProgress(0, closing: false), (box: 0.0, content: 0.0));
      expect(expandProgress(0.4, closing: false).content, 0);
      expect(expandProgress(0.7, closing: false).content, closeTo(0.5, 1e-9));
      expect(expandProgress(1, closing: false), (box: 1.0, content: 1.0));
    });

    test('닫을 때는 내용이 먼저 사라진 뒤 상자가 줄어든다', () {
      expect(expandProgress(1, closing: true), (box: 1.0, content: 1.0));
      final fading = expandProgress(0.7, closing: true);
      expect(fading.content, closeTo(0.25, 1e-9));
      expect(fading.box, 1);
      expect(expandProgress(0.6, closing: true).content, 0);
      expect(expandProgress(0.3, closing: true).box, inExclusiveRange(0, 1));
      expect(expandProgress(0, closing: true).box, 0);
    });
  });

  group('expandRoute', () {
    final navigator = GlobalKey<NavigatorState>();
    Rect? card;

    Future<void> pump(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: const Scaffold(body: Text('아래 화면')),
      ),
    );

    void open() => navigator.currentState!.push(
      expandRoute<void>(
        fromRect: () => card,
        fromRadius: 24,
        backgroundColor: const Color(0xFF161922),
        motion: MotionLevel.full,
        builder: (context) => const Scaffold(body: Text('펼친 화면')),
      ),
    );

    RRect clip(WidgetTester tester) => tester
        .widget<ClipRRect>(
          find
              .ancestor(
                of: find.text('펼친 화면', skipOffstage: false),
                matching: find.byType(ClipRRect, skipOffstage: false),
              )
              .first,
        )
        .clipper!
        .getClip(Size.zero);

    testWidgets('카드 자리에서 400ms에 펼쳐지고, 다 열리면 아래 화면은 그리지 않는다', (tester) async {
      card = const Rect.fromLTWH(20, 100, 350, 120);
      await pump(tester);
      open();
      // 첫 프레임은 Hero 계산을 위해 화면 밖에 그린다.
      await tester.pump();
      await tester.pump();
      expect(clip(tester).outerRect, card);
      expect(clip(tester).tlRadiusX, 24);

      final full =
          Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
      await tester.pump(const Duration(milliseconds: 200));
      final mid = Rect.lerp(
        card,
        full,
        expandProgress(0.5, closing: false).box,
      )!;
      expect(clip(tester).outerRect.top, closeTo(mid.top, 0.5));
      expect(clip(tester).tlRadiusX, inExclusiveRange(0, 24));

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(clip(tester).outerRect, full);
      expect(clip(tester).tlRadiusX, 0);
      await tester.pumpAndSettle();
      expect(find.text('아래 화면'), findsNothing);
    });

    testWidgets('닫을 때는 그사이 바뀐 카드 자리로 줄어든다', (tester) async {
      card = const Rect.fromLTWH(20, 100, 350, 120);
      await pump(tester);
      open();
      await tester.pumpAndSettle();

      card = const Rect.fromLTWH(20, 140, 350, 160);
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final full =
          Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
      final box = expandProgress(0.25, closing: true).box;
      final expected = Rect.lerp(card, full, box)!;
      expect(clip(tester).outerRect.top, closeTo(expected.top, 0.5));
      expect(clip(tester).outerRect.height, closeTo(expected.height, 0.5));
      await tester.pumpAndSettle();
      expect(find.text('펼친 화면'), findsNothing);
    });

    testWidgets('여는 도중에 닫으면 튀지 않고 그대로 줄어든다', (tester) async {
      card = const Rect.fromLTWH(20, 100, 350, 120);
      await pump(tester);
      open();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final before = clip(tester).outerRect.height;

      navigator.currentState!.pop();
      await tester.pump();
      expect(clip(tester).outerRect.height, closeTo(before, 0.5));
      await tester.pump(const Duration(milliseconds: 16));
      expect(clip(tester).outerRect.height, lessThan(before));
      await tester.pumpAndSettle();
    });

    testWidgets('카드 자리를 모르면 페이드만 한다', (tester) async {
      card = null;
      await pump(tester);
      open();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.ancestor(of: find.text('펼친 화면'), matching: find.byType(ClipRRect)),
        findsNothing,
      );
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: find.text('펼친 화면'),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        inExclusiveRange(0, 1),
      );
    });
  });
}

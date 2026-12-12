// 어절 단위로 줄을 바꾸는 글 테스트. 테스트 글꼴은 글자마다 한 변이 글자 크기인 정사각형이다.

import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _sentence = '미루면 내일 2시간을 몰아서 해요';
const _style = TextStyle(fontSize: 10, height: 1, letterSpacing: 0);

Future<void> _pump(
  WidgetTester tester,
  Widget text, {
  double width = 160,
  TextScaler textScaler = TextScaler.noScaling,
}) => tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: text),
      ),
    ),
  ),
);

RichText _richText(WidgetTester tester) =>
    tester.widget<RichText>(find.byType(RichText));

String _rendered(WidgetTester tester) => _richText(tester).text.toPlainText();

/// [text]를 [width]에 띄우고 그려진 글을 돌려준다.
Future<String> _render(
  WidgetTester tester,
  Widget text, {
  double width = 160,
}) async {
  await _pump(tester, text, width: width);
  return _rendered(tester);
}

void main() {
  const sentence = KeepAllText(_sentence, style: _style);

  testWidgets('어절 사이에서만 줄을 바꾸고 두 줄의 길이를 고르게 맞추며, 너비가 바뀌면 다시 나눈다', (
    tester,
  ) async {
    // 그냥 Text는 '해'와 '요' 사이에서 끊는다(글자 하나가 10이므로 둘째 줄 첫 글자는 17번째).
    await _pump(tester, const Text(_sentence, style: _style), width: 170);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText),
    );
    expect(paragraph.getPositionForOffset(const Offset(2, 15)).offset, 17);

    expect(await _render(tester, sentence, width: 170), '미루면 내일 2시간을\n몰아서 해요');
    expect(tester.getSize(find.byType(RichText)).height, 20);
    expect(await _render(tester, sentence, width: 300), _sentence);
  });

  testWidgets('한 줄보다 긴 어절은 너비 안에서 글자 단위로 끊긴다', (tester) async {
    const text = KeepAllText('가나다라마바사아자차카타파하 끝', style: _style);
    expect(await _render(tester, text, width: 50), '가나다라마바사아자차카타파하\n끝');
    expect(tester.getSize(find.byType(RichText)), const Size(50, 40));
    expect(tester.takeException(), isNull);
  });

  testWidgets('앞뒤 공백과 겹친 공백에서는 줄바꿈을 넣지 않는다', (tester) async {
    for (final text in ['가나다라마 ', ' 가나다라마', '가나다  라마']) {
      final widget = KeepAllText(text, style: _style);
      expect(await _render(tester, widget, width: 50), text);
    }
  });

  testWidgets('줄 수 제한을 넘거나 양쪽 맞춤이면 줄바꿈을 넣지 않는다', (tester) async {
    const text = '가나다 라마바 사아자';
    const ellipsis = TextOverflow.ellipsis;
    for (final (widget, expected) in [
      (
        const KeepAllText(text, style: _style, maxLines: 1, overflow: ellipsis),
        text,
      ),
      (
        const KeepAllText(text, style: _style, textAlign: TextAlign.justify),
        text,
      ),
      (const KeepAllText(text, style: _style, maxLines: 2), '가나다\n라마바 사아자'),
    ]) {
      expect(await _render(tester, widget, width: 80), expected);
    }
  });

  testWidgets('글자 크기 200%에서도 공백에서만 줄을 바꾼다', (tester) async {
    await _pump(
      tester,
      const KeepAllText(
        '이번 주에는 마감 세 개를 모두 지켰어요',
        style: TextStyle(fontSize: 24, height: 1, letterSpacing: -0.6),
      ),
      width: 232,
      textScaler: const TextScaler.linear(2),
    );
    expect(_rendered(tester), '이번\n주에는\n마감 세\n개를\n모두\n지켰어요');
    // 줄바꿈을 넣은 여섯 줄이 더 나뉘지 않는다(줄 높이 48).
    expect(tester.getSize(find.byType(RichText)).height, 6 * 48);
  });

  testWidgets('rich는 span의 글자 모양대로 재고 공백에서만 줄을 바꾼다', (tester) async {
    const span = TextSpan(
      children: [
        TextSpan(text: '미루면 내일 ', style: TextStyle(fontSize: 20)),
        TextSpan(text: '2시간을 몰아서 해요'),
      ],
    );
    const text = KeepAllText.rich(span, style: _style);
    expect(await _render(tester, text), '미루면 내일\n2시간을 몰아서 해요');
    expect(tester.getSize(find.byType(RichText)).height, 30);
    final root = _richText(tester).text as TextSpan;
    final first = (root.children!.single as TextSpan).children!.first;
    expect(first.style?.fontSize, 20);
  });

  testWidgets('화면 읽기는 줄바꿈 없는 원래 글을 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    expect(await _render(tester, sentence), contains('\n'));
    expect(find.bySemanticsLabel(_sentence), findsOneWidget);
    handle.dispose();
  });
}

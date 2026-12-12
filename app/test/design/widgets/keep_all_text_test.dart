// 어절 단위로 줄을 바꾸는 글 테스트. 테스트 글꼴은 글자마다 한 변이 글자 크기인 정사각형이다.

import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/finders.dart';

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

void main() {
  testWidgets('테스트 글꼴의 한글 한 글자는 글자 크기만큼 넓다', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: Text('가', style: _style),
        ),
      ),
    );
    expect(tester.getSize(find.text('가')), const Size(10, 10));
  });

  testWidgets('어절 사이에서만 줄을 바꾸고 두 줄의 길이를 고르게 맞춘다', (tester) async {
    // 그냥 Text는 '해'와 '요' 사이에서 끊는다.
    await _pump(tester, const Text(_sentence, style: _style), width: 170);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText),
    );
    expect(paragraph.getPositionForOffset(const Offset(2, 15)).offset, 17);

    await _pump(tester, const KeepAllText(_sentence, style: _style));
    expect(_rendered(tester), '미루면 내일 2시간을\n몰아서 해요');
    expect(tester.getSize(find.byType(RichText)).height, 20);
    expect(findKeepAllText(_sentence), findsOneWidget);
  });

  testWidgets('너비가 바뀌면 다시 나눈다', (tester) async {
    await _pump(tester, const KeepAllText(_sentence, style: _style));
    expect(_rendered(tester), contains('\n'));

    await _pump(
      tester,
      const KeepAllText(_sentence, style: _style),
      width: 300,
    );
    expect(_rendered(tester), _sentence);
  });

  testWidgets('한 줄보다 긴 어절은 너비 안에서 글자 단위로 끊긴다', (tester) async {
    await _pump(
      tester,
      const KeepAllText('가나다라마바사아자차카타파하 끝', style: _style),
      width: 50,
    );
    expect(_rendered(tester), '가나다라마바사아자차카타파하\n끝');
    expect(tester.getSize(find.byType(RichText)), const Size(50, 40));
    expect(tester.takeException(), isNull);
  });

  testWidgets('글자 크기 200%에서도 공백에서만 줄을 바꾼다', (tester) async {
    const heading = '이번 주에는 마감 세 개를 모두 지켰어요';
    await _pump(
      tester,
      const KeepAllText(
        heading,
        style: TextStyle(fontSize: 24, height: 1.3, letterSpacing: -0.6),
      ),
      width: 232,
      textScaler: const TextScaler.linear(2),
    );
    expect(tester.takeException(), isNull);
    expect(_rendered(tester).replaceAll('\n', ' '), heading);
  });

  testWidgets('rich는 span의 글자 모양대로 재고 공백에서만 줄을 바꾼다', (tester) async {
    const span = TextSpan(
      children: [
        TextSpan(text: '미루면 내일 ', style: TextStyle(fontSize: 20)),
        TextSpan(text: '2시간을 몰아서 해요'),
      ],
    );
    await _pump(tester, const KeepAllText.rich(span, style: _style));
    expect(_rendered(tester), '미루면 내일\n2시간을 몰아서 해요');
    expect(tester.getSize(find.byType(RichText)).height, 30);
    final first =
        ((_richText(tester).text as TextSpan).children!.single as TextSpan)
                .children!
                .first
            as TextSpan;
    expect(first.style?.fontSize, 20);
    expect(findKeepAllText(_sentence), findsOneWidget);
  });

  testWidgets('화면 읽기는 줄바꿈 없는 원래 글을 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, const KeepAllText(_sentence, style: _style));
    final label = tester.getSemantics(find.bySemanticsLabel(_sentence)).label;
    expect(label, isNot(contains('\n')));
    handle.dispose();
  });
}

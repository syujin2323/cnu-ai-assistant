import 'package:cnu_ai_assistant/domain/text/word_break.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('단어 안 글자 사이에만 이음표를 넣고 공백은 그대로 둔다', () {
    const j = wordJoiner;
    expect(keepWordsWhole('4%p 더'), '4$j%${j}p 더');
    expect(keepWordsWhole(''), isEmpty);
    expect(keepWordsWhole('지난주와 같은 속도예요').replaceAll(j, ''), '지난주와 같은 속도예요');
  });

  group('wordLineStarts', () {
    // '미루면 내일 2시간을 몰아서 해요'를 글자 10, 공백 10으로 잰 너비.
    const sentence = [30.0, 20.0, 40.0, 30.0, 20.0];
    List<double> tens(int count) => List.filled(count, 10);

    test('어절이 없으면 줄이 없고, 한 어절은 한 줄이다', () {
      expect(
        wordLineStarts(wordWidths: [], spaceWidth: 10, maxWidth: 100),
        isEmpty,
      );
      expect(wordLineStarts(wordWidths: [30], spaceWidth: 10, maxWidth: 100), [
        0,
      ]);
    });

    test('너비에 꼭 맞으면 한 줄이고, 조금이라도 넘으면 나눈다', () {
      expect(
        wordLineStarts(wordWidths: [20, 20], spaceWidth: 10, maxWidth: 50),
        [0],
      );
      expect(
        wordLineStarts(wordWidths: [20, 20], spaceWidth: 10, maxWidth: 49.9),
        [0, 1],
      );
    });

    test('줄 길이를 맞추지 않으면 앞에서부터 채운다', () {
      expect(
        wordLineStarts(
          wordWidths: sentence,
          spaceWidth: 10,
          maxWidth: 110,
          balanceUpTo: 1,
        ),
        [0, 3],
      );
    });

    test('두 줄은 가장 좁게 두 줄이 되는 너비로 고르게 나눈다', () {
      expect(
        wordLineStarts(wordWidths: sentence, spaceWidth: 10, maxWidth: 160),
        [0, 3],
      );
      expect(wordLineStarts(wordWidths: tens(6), spaceWidth: 0, maxWidth: 50), [
        0,
        3,
      ]);
    });

    test('마지막 줄에 한 어절만 남으면 앞 줄의 마지막 어절을 내린다', () {
      expect(
        wordLineStarts(
          wordWidths: tens(6),
          spaceWidth: 0,
          maxWidth: 50,
          balanceUpTo: 1,
        ),
        [0, 4],
      );
    });

    test('내린 줄이 너비를 넘으면 마지막 줄에 한 어절을 그대로 둔다', () {
      expect(
        wordLineStarts(wordWidths: [30, 30, 40], spaceWidth: 10, maxWidth: 75),
        [0, 2],
      );
    });

    test('한 줄보다 긴 어절은 혼자 한 줄에 둔다', () {
      expect(
        wordLineStarts(wordWidths: [20, 80, 20], spaceWidth: 10, maxWidth: 50),
        [0, 1, 2],
      );
      expect(
        wordLineStarts(wordWidths: [80, 10, 10], spaceWidth: 10, maxWidth: 50),
        [0, 1],
      );
    });

    test('다섯 줄 이상은 길이를 맞추지 않고 앞에서부터 채운 뒤 마지막 줄만 고친다', () {
      expect(
        wordLineStarts(wordWidths: tens(25), spaceWidth: 0, maxWidth: 60),
        [0, 6, 12, 18, 23],
      );
      expect(
        wordLineStarts(
          wordWidths: tens(25),
          spaceWidth: 0,
          maxWidth: 60,
          balanceUpTo: 5,
        ),
        [0, 5, 10, 15, 20],
      );
    });
  });
}

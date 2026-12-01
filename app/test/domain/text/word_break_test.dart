import 'package:cnu_ai_assistant/domain/text/word_break.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('단어 안 글자 사이에만 이음표를 넣고 공백은 그대로 둔다', () {
    const j = wordJoiner;
    expect(keepWordsWhole('4%p 더'), '4$j%${j}p 더');
    expect(keepWordsWhole(''), isEmpty);
    expect(keepWordsWhole('지난주와 같은 속도예요').replaceAll(j, ''), '지난주와 같은 속도예요');
  });
}

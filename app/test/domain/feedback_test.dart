import 'dart:math';

import 'package:cnu_ai_assistant/domain/feedback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  FeedbackDraft draft(String text) =>
      const FeedbackDraft.initial('abcdefghijklmnopqrstuv').replaceText(text);

  test('앞뒤 공백을 지운 코드 포인트로 5자부터 1000자까지 보낸다', () {
    expect(draft('  가나다라마  ').textLength, 5);
    expect(draft('👨‍👩‍👧').textLength, 5);
    expect(draft('   abcd   ').isSendable, isFalse);
    expect(draft('        ').isSendable, isFalse);
    expect(draft('abcde').isSendable, isTrue);
    expect(draft('가' * 1000).isSendable, isTrue);
    expect(draft('가' * 1001).isSendable, isFalse);
    expect(draft('가' * 1001).isTooLong, isTrue);
  });

  test('id는 22자 base64url이고 Firestore 예약 꼴이 아니다', () {
    final random = Random(7);
    final ids = List.generate(200, (_) => createFeedbackId(random));

    expect(ids, everyElement(matches(RegExp(r'^[A-Za-z0-9_-]{22}$'))));
    expect(
      ids.where((id) => id.startsWith('__') && id.endsWith('__')),
      isEmpty,
    );
    expect(ids.toSet(), hasLength(200));
  });
}

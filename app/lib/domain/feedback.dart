import 'dart:convert';
import 'dart:math';

enum FeedbackCategory { bug, idea, other }

enum FeedbackPlatform { android, ios }

abstract final class FeedbackLimits {
  static const textLengthRange = (low: 5, high: 1000);

  /// 서버 설정 `FEEDBACK_DAILY_LIMIT_PER_INSTALL`의 기본값. 화면 문구에만 쓰고, 횟수는 서버가 센다.
  static const sendsPerDay = 3;
}

final class FeedbackDraft {
  const FeedbackDraft({required this.id, this.category, this.text = ''});

  const FeedbackDraft.initial(this.id) : category = null, text = '';

  /// 다시 보내도 서버가 한 번만 저장하게 하는 값. 보낸 뒤나, 응답을 받지 못한 글을 고치면 새로 만든다.
  final String id;
  final FeedbackCategory? category;
  final String text;

  String get trimmedText => text.trim();

  int get textLength => trimmedText.runes.length;

  bool get isTooLong => textLength > FeedbackLimits.textLengthRange.high;

  bool get isSendable =>
      textLength >= FeedbackLimits.textLengthRange.low && !isTooLong;

  FeedbackDraft replaceText(String text) =>
      FeedbackDraft(id: id, category: category, text: text);

  FeedbackDraft replaceCategory(FeedbackCategory? category) =>
      FeedbackDraft(id: id, category: category, text: text);

  FeedbackDraft replaceId(String id) =>
      FeedbackDraft(id: id, category: category, text: text);
}

/// Firestore가 쓰지 못하는 `__…__` 꼴이 나오면 다시 만든다.
String createFeedbackId(Random random) {
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  final id = base64Url.encode(bytes).replaceAll('=', '');
  return id.startsWith('__') && id.endsWith('__')
      ? createFeedbackId(random)
      : id;
}

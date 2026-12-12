// 화면 테스트가 함께 쓰는 찾기 도우미.

import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:flutter_test/flutter_test.dart';

/// 원래 글이 [text]인 `KeepAllText`. 그려진 글에는 줄바꿈이 들어가므로 `find.text` 대신 쓴다.
Finder findKeepAllText(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is KeepAllText &&
      (widget.data ?? widget.textSpan!.toPlainText()) == text,
  description: 'KeepAllText "$text"',
);

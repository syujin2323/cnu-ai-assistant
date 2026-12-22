// 화면 테스트의 찾기 도우미.

import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:flutter_test/flutter_test.dart';

/// 원래 글이 [text]인 `KeepAllText`. 줄바꿈을 넣은 글은 `find.text`로 찾지 못하고, 화면 읽기 이름
/// (`find.bySemanticsLabel`)은 화면에 보이기 전에는 없으므로 위젯이 받은 글로 찾는다.
Finder findKeepAllText(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is KeepAllText &&
      (widget.data ?? widget.textSpan?.toPlainText()) == text,
  description: 'KeepAllText "$text"',
);

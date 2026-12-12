// 어절 단위로 줄을 바꾸는 글. docs/architecture.md '디자인 토큰'의 글자 규칙, docs/decisions.md 2026-12-12 '여러 줄
// 한글 글은 어절 단위로 끊고 줄 길이를 고르게 맞춘다'.
//
// Flutter는 한글을 음절 사이에서도 끊는다. 그릴 너비에서 어절(U+0020으로 나뉜 말)과 공백의 너비를 `Text`와 같은
// 글자 설정으로 재고 `wordLineStarts`로 줄을 정한 뒤, 고른 공백을 줄바꿈으로 바꾼 글을 `Text`로 그린다. U+00A0로
// 이은 말은 한 어절로 본다. 화면 읽기는 원래 글을 읽는다.

import 'package:material_ui/material_ui.dart';

import '../../domain/text/word_break.dart';

/// 어절이 둘 이상인 줄이 그릴 때 다시 나뉘면(잰 너비의 반올림 차이) 너비를 1씩 좁혀 다시 나누는 최대 횟수.
const int _maxRetries = 2;

/// 어절 안에서 끊지 않고, 네 줄까지는 줄 길이를 고르게 맞추며, 마지막 줄에 한 어절만 남기지 않는 글.
///
/// 너비를 알아야 하므로 `LayoutBuilder`로 그리고, 그래서 `IntrinsicWidth`·`IntrinsicHeight` 안에서는 쓰지 못한다.
/// 너비에 끝이 없으면 `Text`와 같다.
class KeepAllText extends StatelessWidget {
  const KeepAllText(
    String this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  }) : textSpan = null;

  /// 글 span만 받는다(`WidgetSpan`은 안 됨).
  const KeepAllText.rich(
    TextSpan this.textSpan, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  }) : data = null;

  final String? data;
  final TextSpan? textSpan;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    assert(
      textSpan?.visitChildren((span) => span is! PlaceholderSpan) ?? true,
      'KeepAllText.rich는 글 span만 받는다.',
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final breaks = constraints.maxWidth.isFinite
            ? _lineBreaks(context, constraints.maxWidth)
            : const <int>{};
        if (breaks.isEmpty) return _text(data, textSpan);
        return _text(
          data == null ? null : _replaceAt(data!, breaks, 0),
          textSpan == null ? null : _withBreaks(textSpan!, breaks),
          semanticsLabel: data ?? textSpan!.toPlainText(),
        );
      },
    );
  }

  Widget _text(String? data, TextSpan? span, {String? semanticsLabel}) =>
      data != null
      ? Text(
          data,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          semanticsLabel: semanticsLabel,
        )
      : Text.rich(
          span!,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          semanticsLabel: semanticsLabel,
        );

  /// [maxWidth]에서 줄바꿈으로 바꿀 공백의 글자 위치. `Text`가 그릴 때와 같은 글자 설정으로 잰다.
  Set<int> _lineBreaks(BuildContext context, double maxWidth) {
    final plain = data ?? textSpan!.toPlainText(includeSemanticsLabels: false);
    final defaults = DefaultTextStyle.of(context);
    if (!plain.contains(' ') || !defaults.softWrap) return const {};

    var effectiveStyle = style == null || style!.inherit
        ? defaults.style.merge(style)
        : style!;
    if (MediaQuery.boldTextOf(context)) {
      effectiveStyle = effectiveStyle.merge(
        const TextStyle(fontWeight: FontWeight.bold),
      );
    }
    var root = TextSpan(
      style: effectiveStyle,
      text: data,
      children: textSpan == null ? null : [textSpan!],
    );
    final letterSpacing = MediaQuery.maybeLetterSpacingOverrideOf(context);
    final wordSpacing = MediaQuery.maybeWordSpacingOverrideOf(context);
    if (letterSpacing != null || wordSpacing != null) {
      root = _withSpacing(
        root,
        TextStyle(letterSpacing: letterSpacing, wordSpacing: wordSpacing),
      );
    }

    final painter = TextPainter(
      text: root,
      textDirection: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
      textScaler: MediaQuery.textScalerOf(context),
      textWidthBasis: defaults.textWidthBasis,
      textHeightBehavior:
          defaults.textHeightBehavior ??
          DefaultTextHeightBehavior.maybeOf(context),
    )..layout();
    try {
      double widthOf(int start, int end) => painter
          .getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: end),
          )
          .fold(0, (sum, box) => sum + box.right - box.left);

      // 문단(원래 있던 줄바꿈으로 나뉜 글)마다 어절의 시작 위치와 너비, 공백 너비.
      final paragraphs = <({List<int> starts, List<double> widths})>[];
      var spaceWidth = 0.0;
      var offset = 0;
      for (final paragraph in plain.split('\n')) {
        final starts = <int>[];
        final widths = <double>[];
        for (final word in paragraph.split(' ')) {
          if (starts.isNotEmpty) {
            final space = widthOf(offset - 1, offset);
            if (space > spaceWidth) spaceWidth = space;
          }
          starts.add(offset);
          widths.add(widthOf(offset, offset + word.length));
          offset += word.length + 1;
        }
        paragraphs.add((starts: starts, widths: widths));
      }

      var breaks = const <int>{};
      for (var attempt = 0; attempt <= _maxRetries; attempt++) {
        breaks = {};
        // 정한 줄마다 어절 수. 줄바꿈을 넣은 글을 다시 놓아 볼 때 쓴다.
        final wordCounts = <int>[];
        for (final paragraph in paragraphs) {
          final lines = wordLineStarts(
            wordWidths: paragraph.widths,
            spaceWidth: spaceWidth,
            maxWidth: maxWidth - attempt,
          );
          for (var i = 0; i < lines.length; i++) {
            if (i > 0) breaks.add(paragraph.starts[lines[i]] - 1);
            final end = i + 1 < lines.length
                ? lines[i + 1]
                : paragraph.starts.length;
            wordCounts.add(end - lines[i]);
          }
        }
        painter
          ..text = _withBreaks(root, breaks)
          ..layout(maxWidth: maxWidth);
        if (_keepsWordsTogether(painter.computeLineMetrics(), wordCounts)) {
          break;
        }
      }
      return breaks;
    } finally {
      painter.dispose();
    }
  }
}

/// 놓인 줄 [metrics]에서, 어절이 둘 이상인 정한 줄이 다시 나뉘지 않았는가. [wordCounts]는 정한 줄마다 어절 수다.
bool _keepsWordsTogether(List<LineMetrics> metrics, List<int> wordCounts) {
  var line = 0;
  var visualLines = 0;
  for (var i = 0; i < metrics.length; i++) {
    visualLines++;
    if (!metrics[i].hardBreak && i < metrics.length - 1) continue;
    if (visualLines > 1 && line < wordCounts.length && wordCounts[line] > 1) {
      return false;
    }
    line++;
    visualLines = 0;
  }
  return true;
}

/// [text]에서 글자 위치 [breaks](앞 글자 수 [base]를 더한 위치)의 글자를 줄바꿈으로 바꾼다.
String _replaceAt(String text, Set<int> breaks, int base) {
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    buffer.write(breaks.contains(base + i) ? '\n' : text[i]);
  }
  return buffer.toString();
}

/// [span] 트리에서 글자 위치 [breaks]의 공백을 줄바꿈으로 바꾼 사본. 글자 위치는 `toPlainText` 순서로 센다.
TextSpan _withBreaks(TextSpan span, Set<int> breaks) {
  var position = 0;
  TextSpan replace(TextSpan node) {
    final text = node.text;
    final replaced = text == null ? null : _replaceAt(text, breaks, position);
    position += text?.length ?? 0;
    return _copy(
      node,
      text: replaced,
      children: node.children
          ?.map((child) => child is TextSpan ? replace(child) : child)
          .toList(),
      style: node.style,
    );
  }

  return replace(span);
}

/// `Text`가 `MediaQuery`의 글자 간격 덮어쓰기를 span마다 합치는 것과 같게 [override]를 합친 사본.
TextSpan _withSpacing(TextSpan span, TextStyle override) => _copy(
  span,
  text: span.text,
  children: span.children
      ?.map(
        (child) => child is TextSpan && child.runtimeType == TextSpan
            ? _withSpacing(child, override)
            : child,
      )
      .toList(),
  style: span.style?.merge(override) ?? override,
);

TextSpan _copy(
  TextSpan node, {
  required String? text,
  required List<InlineSpan>? children,
  required TextStyle? style,
}) => TextSpan(
  text: text,
  children: children,
  style: style,
  recognizer: node.recognizer,
  mouseCursor: node.mouseCursor,
  onEnter: node.onEnter,
  onExit: node.onExit,
  semanticsLabel: node.semanticsLabel,
  semanticsIdentifier: node.semanticsIdentifier,
  locale: node.locale,
  spellOut: node.spellOut,
);

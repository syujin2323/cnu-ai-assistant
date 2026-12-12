// 한글 줄바꿈. docs/architecture.md '디자인 토큰'의 글자 규칙, docs/decisions.md 2026-12-12 '여러 줄 한글 글은
// 어절 단위로 끊고 줄 길이를 고르게 맞춘다'.

const String wordJoiner = '\u2060';

/// 단어 안 글자 사이에 U+2060(WORD JOINER)을 넣어 공백에서만 줄이 바뀌게 한다(word-break: keep-all). Flutter는
/// 한글을 음절 사이에서도 끊기 때문이다. 화면 읽기와 테스트에는 넣기 전 글을 준다.
String keepWordsWhole(String text) => text
    .split(' ')
    .map((word) => word.runes.map(String.fromCharCode).join(wordJoiner))
    .join(' ');

/// 너비를 더할 때 생기는 소수 오차. 이만큼 넘는 것은 들어가는 것으로 본다.
const double _tolerance = 1e-6;

/// 줄 길이를 맞출 때 찾는 너비의 정밀도.
const double _balancePrecision = 0.01;

/// 어절(공백으로 나뉜 말)의 너비 [wordWidths]와 공백 너비 [spaceWidth]로 줄을 나눠, 줄마다 첫 어절의 번호를
/// 돌려준다. 어절이 없으면 빈 목록이다.
///
/// - [maxWidth]에 앞에서부터 채워(greedy) 줄 수 L을 정한다. [maxWidth]보다 긴 어절은 혼자 한 줄에 둔다.
/// - L이 2 이상 [balanceUpTo] 이하면 CSS `text-wrap: balance`처럼, 가장 긴 어절 이상 [maxWidth] 이하에서 여전히
///   L줄이 되는 가장 좁은 너비를 찾아 그 너비로 다시 채운다.
/// - 그 뒤 마지막 줄에 어절 하나만 남고 앞 줄에 어절이 둘 이상이면, 앞 줄의 마지막 어절을 내려도 [maxWidth]에
///   들어갈 때 내린다.
List<int> wordLineStarts({
  required List<double> wordWidths,
  required double spaceWidth,
  required double maxWidth,
  int balanceUpTo = 4,
}) {
  if (wordWidths.isEmpty) return const [];
  var starts = _fillLines(wordWidths, spaceWidth, maxWidth);
  final lineCount = starts.length;
  if (lineCount <= 1) return starts;
  if (lineCount <= balanceUpTo) {
    var low = wordWidths.reduce((a, b) => a > b ? a : b);
    var high = maxWidth;
    if (low < high) {
      while (high - low > _balancePrecision) {
        final middle = (low + high) / 2;
        if (_fillLines(wordWidths, spaceWidth, middle).length <= lineCount) {
          high = middle;
        } else {
          low = middle;
        }
      }
      starts = _fillLines(wordWidths, spaceWidth, high);
    }
  }
  return _avoidLoneLastWord(starts, wordWidths, spaceWidth, maxWidth);
}

/// [limit] 너비에 앞에서부터 어절을 채운 줄마다 첫 어절 번호.
List<int> _fillLines(List<double> widths, double space, double limit) {
  final starts = [0];
  var lineWidth = widths.first;
  for (var i = 1; i < widths.length; i++) {
    final extended = lineWidth + space + widths[i];
    if (extended <= limit + _tolerance) {
      lineWidth = extended;
    } else {
      starts.add(i);
      lineWidth = widths[i];
    }
  }
  return starts;
}

/// 마지막 줄의 홀로 남은 어절 앞에 앞 줄의 마지막 어절을 내린다. 앞 줄이 한 어절이거나 내린 줄이 [maxWidth]를
/// 넘으면 그대로 둔다.
List<int> _avoidLoneLastWord(
  List<int> starts,
  List<double> widths,
  double space,
  double maxWidth,
) {
  final last = widths.length - 1;
  if (starts.length < 2 || starts.last != last) return starts;
  if (last - starts[starts.length - 2] < 2) return starts;
  if (widths[last - 1] + space + widths[last] > maxWidth + _tolerance) {
    return starts;
  }
  return [...starts.sublist(0, starts.length - 1), last - 1];
}

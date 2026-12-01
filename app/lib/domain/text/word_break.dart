const String wordJoiner = '\u2060';

/// 단어 안 글자 사이에 U+2060(WORD JOINER)을 넣어 공백에서만 줄이 바뀌게 한다(word-break: keep-all). Flutter는
/// 한글을 음절 사이에서도 끊기 때문이다. 화면 읽기와 테스트에는 넣기 전 글을 준다.
String keepWordsWhole(String text) => text
    .split(' ')
    .map((word) => word.runes.map(String.fromCharCode).join(wordJoiner))
    .join(' ');

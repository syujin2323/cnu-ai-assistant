// 할 일의 중요도·난이도. docs/decisions.md 2026-12-03 '난이도·중요도는 종류와 제목 낱말 표로 정한다', '기획 답변에
// 없어 구현 전에 정한 것'.
//
// AI를 부르지 않고 폰의 고정 표로 정한다. 값을 정하는 순서는 축(중요도·난이도)마다 아래에서 처음 값이 있는 것이다.
// 1. 사용자가 그 할 일에 정한 값(`tasks.importance`·`difficulty`)
// 2. 과목·종류 짝의 수정값(`task_level_defaults`, 과목이 있는 할 일이고 그 짝을 고친 뒤에 생긴 할 일만)
// 3. 제목 낱말 표([levelWords], 맞는 낱말이 여럿이면 가장 높은 값)
// 4. 종류 기본값([kindLevels])
// 과목 중요도(`courses.importance`)의 한 단계 올림·내림은 3·4번 값의 중요도에만 얹는다. 영상은 난이도가 없다(null).
// 자동값(2–4번)은 저장하지 않고 쓸 때마다 계산하므로 표를 바꿔도(앱 업데이트) 다시 쓸 것이 없다.

import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';

/// 우선도 식에 넣는 단계 값: 낮음 0.25, 보통 0.5, 높음 1.0.
double levelWeight(TaskLevel level) => switch (level) {
  TaskLevel.low => 0.25,
  TaskLevel.normal => 0.5,
  TaskLevel.high => 1.0,
};

/// 단계의 말('낮음'·'보통'·'높음').
String taskLevelText(TaskLevel level) => switch (level) {
  TaskLevel.low => '낮음',
  TaskLevel.normal => '보통',
  TaskLevel.high => '높음',
};

/// 중요도·난이도 가운데 하나.
enum TaskLevelAxis { importance, difficulty }

/// [kind] 할 일에 난이도가 있는지. 영상은 출석 인정 시간을 그대로 쓰고 자료는 할 일이 아니라 없다.
bool hasDifficulty(TaskKind kind) =>
    kind != TaskKind.video && kind != TaskKind.material;

/// 값이 어디서 왔는지.
enum LevelSource {
  /// 사용자가 그 할 일에 정함.
  user,

  /// 과목·종류 짝의 수정값.
  pair,

  /// 제목 낱말 표.
  keyword,

  /// 종류 기본값.
  kind,
}

/// 제목 낱말 표의 한 줄. [importance]·[difficulty]가 null이면 그 축에는 값을 주지 않는다('—').
final class LevelWord {
  const LevelWord(this.words, {this.importance, this.difficulty});

  /// 같은 뜻의 표기. 한글은 띄어쓰기를 지운 제목에서 부분 일치로, 영문은 낱말 단위로 찾는다.
  final List<String> words;
  final TaskLevel? importance;
  final TaskLevel? difficulty;
}

/// 제목 낱말 표(기획 답변 D-2).
const List<LevelWord> levelWords = [
  LevelWord(
    ['기말', '기말고사'],
    importance: TaskLevel.high,
    difficulty: TaskLevel.high,
  ),
  LevelWord(
    ['중간', '중간고사'],
    importance: TaskLevel.high,
    difficulty: TaskLevel.high,
  ),
  LevelWord(
    ['프로젝트', '텀프로젝트'],
    importance: TaskLevel.high,
    difficulty: TaskLevel.high,
  ),
  LevelWord(['최종', '최종보고서'], importance: TaskLevel.high),
  LevelWord(
    ['발표', '프레젠테이션', 'pt'],
    importance: TaskLevel.high,
    difficulty: TaskLevel.normal,
  ),
  LevelWord(['보고서', '레포트', '리포트', 'report'], difficulty: TaskLevel.normal),
  LevelWord(['설계', '구현', '증명', '논문'], difficulty: TaskLevel.high),
  LevelWord(['실험', '실습'], difficulty: TaskLevel.normal),
  LevelWord(['요약', '정리', '감상문', '소감'], difficulty: TaskLevel.low),
  LevelWord(['복습', '예습'], importance: TaskLevel.low),
  LevelWord(
    ['출석', '설문', '확인'],
    importance: TaskLevel.low,
    difficulty: TaskLevel.low,
  ),
  LevelWord(
    ['제안서', '계획서'],
    importance: TaskLevel.normal,
    difficulty: TaskLevel.normal,
  ),
];

/// 종류 기본값(기획 답변 D-11). 영상·자료는 난이도가 없다.
({TaskLevel importance, TaskLevel? difficulty}) kindLevels(
  TaskKind kind,
) => switch (kind) {
  TaskKind.exam => (importance: TaskLevel.high, difficulty: TaskLevel.high),
  TaskKind.assignment => (
    importance: TaskLevel.normal,
    difficulty: TaskLevel.normal,
  ),
  TaskKind.quiz => (importance: TaskLevel.normal, difficulty: TaskLevel.low),
  TaskKind.team => (importance: TaskLevel.high, difficulty: TaskLevel.normal),
  TaskKind.discussion => (importance: TaskLevel.low, difficulty: TaskLevel.low),
  TaskKind.video => (importance: TaskLevel.normal, difficulty: null),
  TaskKind.material => (importance: TaskLevel.normal, difficulty: null),
  TaskKind.personal => (
    importance: TaskLevel.low,
    difficulty: TaskLevel.normal,
  ),
};

/// 낱말을 견줄 꼴: 소문자로 바꾸고 띄어쓰기를 모두 지운다('중간 고사' → '중간고사').
String normalizeTitle(String title) =>
    title.toLowerCase().replaceAll(RegExp(r'\s+'), '');

final _asciiWord = RegExp(r'^[a-z0-9]+$');
final _asciiTokens = RegExp('[a-z0-9]+');

/// [title]에 맞는 낱말 표의 값. 축마다 맞는 낱말 가운데 가장 높은 값이고, 맞는 것이 없는 축은 null이다.
/// 영문 낱말(PT, report)은 낱말 단위로만 견준다('chapter'·'ppt'에 'pt'가 맞지 않게).
({TaskLevel? importance, TaskLevel? difficulty}) keywordLevels(String title) {
  final squeezed = normalizeTitle(title);
  final tokens = {
    for (final match in _asciiTokens.allMatches(title.toLowerCase()))
      match.group(0)!,
  };
  TaskLevel? importance;
  TaskLevel? difficulty;
  for (final row in levelWords) {
    final hit = row.words.any(
      (word) => _asciiWord.hasMatch(word)
          ? tokens.contains(word)
          : squeezed.contains(normalizeTitle(word)),
    );
    if (!hit) continue;
    importance = _higher(importance, row.importance);
    difficulty = _higher(difficulty, row.difficulty);
  }
  return (importance: importance, difficulty: difficulty);
}

/// 할 일의 중요도·난이도와 그 출처.
final class TaskLevels {
  const TaskLevels({
    required this.importance,
    required this.importanceFrom,
    this.difficulty,
    this.difficultyFrom,
    this.courseShift,
  });

  final TaskLevel importance;
  final LevelSource importanceFrom;

  /// 난이도. 영상(·자료)은 null이다.
  final TaskLevel? difficulty;
  final LevelSource? difficultyFrom;

  /// 과목 중요도로 중요도를 한 단계 올렸거나(높음) 내렸으면 그 과목 중요도다. 얹지 않았으면 null이다.
  final TaskLevel? courseShift;

  /// 근거 시트·할 일 시트의 칩 글('중요도 높음 · 난이도 보통'. 난이도가 없으면 중요도만).
  String get text {
    final parts = ['중요도 ${taskLevelText(importance)}'];
    final difficulty = this.difficulty;
    if (difficulty != null) parts.add('난이도 ${taskLevelText(difficulty)}');
    return parts.join(' · ');
  }
}

/// [entry]의 중요도·난이도(이 파일 머리말의 순서).
TaskLevels taskLevelsOf(TaskEntry entry) {
  final task = entry.task;
  final courseId = task.courseIdWith(entry.lmsItem);
  TaskLevel? pairImportance;
  TaskLevel? pairDifficulty;
  if (courseId != null) {
    for (final pair in entry.signals.levelDefaults) {
      if (pair.courseId != courseId ||
          pair.kind != task.kind ||
          task.id <= pair.sinceTaskId) {
        continue;
      }
      pairImportance = pair.importance;
      pairDifficulty = pair.difficulty;
      break;
    }
  }
  final words = keywordLevels(task.title);
  final byKind = kindLevels(task.kind);

  final TaskLevel importance;
  final LevelSource importanceFrom;
  TaskLevel? courseShift;
  if (task.importance case final value?) {
    (importance, importanceFrom) = (value, LevelSource.user);
  } else if (pairImportance != null) {
    (importance, importanceFrom) = (pairImportance, LevelSource.pair);
  } else {
    final (base, from) = words.importance != null
        ? (words.importance!, LevelSource.keyword)
        : (byKind.importance, LevelSource.kind);
    final shift = entry.course?.importance;
    final shifted = _shift(base, shift);
    if (shifted != base) courseShift = shift;
    (importance, importanceFrom) = (shifted, from);
  }

  if (byKind.difficulty == null) {
    return TaskLevels(
      importance: importance,
      importanceFrom: importanceFrom,
      courseShift: courseShift,
    );
  }
  final (TaskLevel difficulty, LevelSource difficultyFrom) = switch ((
    task.difficulty,
    pairDifficulty,
    words.difficulty,
  )) {
    (final value?, _, _) => (value, LevelSource.user),
    (null, final value?, _) => (value, LevelSource.pair),
    (null, null, final value?) => (value, LevelSource.keyword),
    _ => (byKind.difficulty!, LevelSource.kind),
  };
  return TaskLevels(
    importance: importance,
    importanceFrom: importanceFrom,
    difficulty: difficulty,
    difficultyFrom: difficultyFrom,
    courseShift: courseShift,
  );
}

/// 과목 중요도 [course]로 [level]을 한 단계 올리거나(높음) 내린다(낮음). 보통이나 null이면 그대로다.
TaskLevel _shift(TaskLevel level, TaskLevel? course) => switch (course) {
  TaskLevel.high => level == TaskLevel.low ? TaskLevel.normal : TaskLevel.high,
  TaskLevel.low => level == TaskLevel.high ? TaskLevel.normal : TaskLevel.low,
  _ => level,
};

TaskLevel? _higher(TaskLevel? a, TaskLevel? b) {
  if (a == null) return b;
  if (b == null) return a;
  return a.index >= b.index ? a : b;
}

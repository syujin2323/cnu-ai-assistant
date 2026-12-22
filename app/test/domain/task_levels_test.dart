import 'package:cnu_ai_assistant/domain/models/course.dart';
import 'package:cnu_ai_assistant/domain/models/lms_item.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/models/task_level_default.dart';
import 'package:cnu_ai_assistant/domain/models/task_signals.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';
import 'package:flutter_test/flutter_test.dart';

TaskEntry _entry({
  int id = 10,
  String title = '3주차 과제',
  TaskKind kind = TaskKind.assignment,
  int? courseId = 1,
  TaskLevel? importance,
  TaskLevel? difficulty,
  TaskLevel? courseImportance,
  List<TaskLevelDefault> pairs = const [],
}) => TaskEntry(
  task: Task(
    id: id,
    title: title,
    kind: kind,
    dueTimeUnknown: false,
    status: TaskStatus.todo,
    courseId: courseId,
    importance: importance,
    difficulty: difficulty,
  ),
  course: courseId == null
      ? null
      : Course(id: courseId, name: '자료구조', importance: courseImportance),
  signals: TaskSignals(levelDefaults: pairs),
);

TaskLevelDefault _pair({
  int courseId = 1,
  TaskKind kind = TaskKind.assignment,
  TaskLevel? importance,
  TaskLevel? difficulty,
  int sinceTaskId = 5,
}) => TaskLevelDefault(
  id: 1,
  courseId: courseId,
  kind: kind,
  importance: importance,
  difficulty: difficulty,
  sinceTaskId: sinceTaskId,
  updatedAt: DateTime(2026, 12, 3),
);

void main() {
  test('단계 값은 0.25·0.5·1.0이다', () {
    expect(levelWeight(TaskLevel.low), 0.25);
    expect(levelWeight(TaskLevel.normal), 0.5);
    expect(levelWeight(TaskLevel.high), 1.0);
  });

  group('제목 낱말', () {
    test('띄어쓰기와 대소문자를 지우고 견준다', () {
      expect(normalizeTitle(' 중간 고사  준비 '), '중간고사준비');
      expect(keywordLevels('중간 고사 대비'), (
        importance: TaskLevel.high,
        difficulty: TaskLevel.high,
      ));
    });

    test('여러 낱말이 맞으면 축마다 가장 높은 값이다', () {
      // 기말(높음·높음), 복습(낮음·—), 정리(—·낮음).
      expect(keywordLevels('기말 대비 복습 정리'), (
        importance: TaskLevel.high,
        difficulty: TaskLevel.high,
      ));
      // 보고서(—·보통), 요약(—·낮음): 중요도는 없다.
      expect(keywordLevels('보고서 요약'), (
        importance: null,
        difficulty: TaskLevel.normal,
      ));
    });

    test('영문 낱말은 낱말 단위로만 맞는다', () {
      expect(keywordLevels('Chapter 3 정리').importance, isNull);
      expect(keywordLevels('팀 PT 준비').importance, TaskLevel.high);
      expect(keywordLevels('lab report 2').difficulty, TaskLevel.normal);
      expect(keywordLevels('reports').difficulty, isNull);
    });

    test('단서가 없거나 "제출"만 있으면 값이 없다', () {
      expect(keywordLevels('3주차 과제 제출'), (importance: null, difficulty: null));
    });
  });

  group('정하는 순서', () {
    test('단서 없는 제목은 종류 기본값이다', () {
      final levels = taskLevelsOf(_entry());
      expect(levels.importance, TaskLevel.normal);
      expect(levels.importanceFrom, LevelSource.kind);
      expect(levels.difficulty, TaskLevel.normal);
      expect(levels.difficultyFrom, LevelSource.kind);
      expect(levels.text, '중요도 보통 · 난이도 보통');
    });

    test('종류마다 기본값이 다르다', () {
      TaskLevels of(TaskKind kind) =>
          taskLevelsOf(_entry(kind: kind, title: '할 일'));
      expect(of(TaskKind.exam).importance, TaskLevel.high);
      expect(of(TaskKind.quiz).difficulty, TaskLevel.low);
      expect(of(TaskKind.team).importance, TaskLevel.high);
      expect(of(TaskKind.discussion).importance, TaskLevel.low);
      expect(
        taskLevelsOf(
          _entry(kind: TaskKind.personal, title: '운동', courseId: null),
        ).importance,
        TaskLevel.low,
      );
    });

    test('영상은 난이도가 없다', () {
      final levels = taskLevelsOf(
        _entry(kind: TaskKind.video, title: '기말 정리 영상'),
      );
      expect(levels.importance, TaskLevel.high);
      expect(levels.difficulty, isNull);
      expect(levels.difficultyFrom, isNull);
      expect(levels.text, '중요도 높음');
    });

    test('낱말이 그 축의 값을 주면 종류 기본값보다 먼저다(낮은 값도)', () {
      final levels = taskLevelsOf(
        _entry(kind: TaskKind.exam, title: '시험 범위 복습'),
      );
      expect(levels.importance, TaskLevel.low);
      expect(levels.importanceFrom, LevelSource.keyword);
      expect(levels.difficulty, TaskLevel.high);
      expect(levels.difficultyFrom, LevelSource.kind);
    });

    test('짝 수정값은 낱말보다 먼저이고, 고친 뒤에 생긴 같은 과목·종류 할 일에만 쓴다', () {
      final pairs = [_pair(importance: TaskLevel.high, sinceTaskId: 5)];
      final later = taskLevelsOf(_entry(id: 6, title: '복습 과제', pairs: pairs));
      expect(later.importance, TaskLevel.high);
      expect(later.importanceFrom, LevelSource.pair);
      expect(later.difficultyFrom, LevelSource.kind);

      expect(
        taskLevelsOf(_entry(id: 5, pairs: pairs)).importanceFrom,
        LevelSource.kind,
      );
      expect(
        taskLevelsOf(_entry(id: 6, kind: TaskKind.quiz, pairs: pairs))
            .importanceFrom,
        LevelSource.kind,
      );
      expect(
        taskLevelsOf(_entry(id: 6, courseId: 2, pairs: pairs)).importanceFrom,
        LevelSource.kind,
      );
    });

    test('사용자가 정한 값이 가장 먼저다', () {
      final levels = taskLevelsOf(
        _entry(
          title: '기말 프로젝트',
          importance: TaskLevel.low,
          difficulty: TaskLevel.low,
          pairs: [_pair(importance: TaskLevel.high)],
        ),
      );
      expect(levels.importance, TaskLevel.low);
      expect(levels.importanceFrom, LevelSource.user);
      expect(levels.difficulty, TaskLevel.low);
      expect(levels.difficultyFrom, LevelSource.user);
    });

    test('LMS 할 일은 LMS 원본의 과목으로 짝을 찾는다', () {
      final entry = TaskEntry(
        task: const Task(
          id: 9,
          title: '과제',
          kind: TaskKind.assignment,
          dueTimeUnknown: false,
          status: TaskStatus.todo,
          lmsKey: 'k',
        ),
        lmsItem: LmsItem(
          id: 1,
          remoteKey: 'k',
          courseId: 1,
          courseName: '자료구조',
          title: '과제',
          kind: LmsItemKind.assignment,
          dueTimeUnknown: false,
          firstSeenAt: DateTime(2026, 12),
          lastSeenAt: DateTime(2026, 12),
          missCount: 0,
          contentHash: 'h',
        ),
        signals: TaskSignals(
          levelDefaults: [_pair(difficulty: TaskLevel.high)],
        ),
      );
      final levels = taskLevelsOf(entry);
      expect(levels.difficulty, TaskLevel.high);
      expect(levels.difficultyFrom, LevelSource.pair);
    });
  });

  group('과목 중요도', () {
    test('높음이면 표에서 나온 중요도를 한 단계 올리고 낮음이면 내린다', () {
      final up = taskLevelsOf(_entry(courseImportance: TaskLevel.high));
      expect(up.importance, TaskLevel.high);
      expect(up.courseShift, TaskLevel.high);

      final down = taskLevelsOf(_entry(courseImportance: TaskLevel.low));
      expect(down.importance, TaskLevel.low);
      expect(down.courseShift, TaskLevel.low);

      final same = taskLevelsOf(_entry(courseImportance: TaskLevel.normal));
      expect(same.importance, TaskLevel.normal);
      expect(same.courseShift, isNull);
    });

    test('이미 끝 단계면 그대로이고 바뀌지 않았다고 본다', () {
      final top = taskLevelsOf(
        _entry(title: '기말 과제', courseImportance: TaskLevel.high),
      );
      expect(top.importance, TaskLevel.high);
      expect(top.courseShift, isNull);
    });

    test('사용자가 고친 값과 짝 수정값에는 얹지 않는다', () {
      expect(
        taskLevelsOf(
          _entry(
            importance: TaskLevel.normal,
            courseImportance: TaskLevel.high,
          ),
        ).importance,
        TaskLevel.normal,
      );
      expect(
        taskLevelsOf(
          _entry(
            courseImportance: TaskLevel.low,
            pairs: [_pair(importance: TaskLevel.high)],
          ),
        ).importance,
        TaskLevel.high,
      );
    });
  });
}

// 할 일 저장소(`tasks` 표). docs/architecture.md '폰 DB'·'도메인 기본값과 배치 엔진' 5단계.
//
// 목록은 숨긴 LMS 할 일을 뺀 할 일을 LMS 원본·과목과 함께 [TaskEntry]로 준다(끝냈는지·사라졌는지는
// [TaskEntry]가 판단). 동기화가 `title`·`kind`·`dueAt`·`dueTimeUnknown`을 다시 복사하므로, 고치는 동작은
// 바꾸는 사용자 열만 [UndoRecorder.beforeColumns]로 담아 되돌릴 때 그사이 동기화가 바꾼 복사 열을 되돌리지
// 않는다. 할 일을 끝내거나 지우면 아직 시작하지 않은 확정 블록을 지운다(제안 블록은 다음 재계산이 다시
// 만든다). 한 동작의 쓰기와 되돌리기 기록은 한 트랜잭션이다. 폰 DB를 읽거나 쓰지 못하면 [StorageError]를
// 담은 [Err]다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/guard_storage.dart';
import 'package:cnu_ai_assistant/data/repositories/undo_repository.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/estimate.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/course.dart';
import 'package:cnu_ai_assistant/domain/models/entry_source.dart';
import 'package:cnu_ai_assistant/domain/models/lms_item.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/models/task_signals.dart';
import 'package:cnu_ai_assistant/domain/models/undo_log_entry.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';
import 'package:drift/drift.dart';

/// 할 일 저장소.
class TaskRepository {
  TaskRepository(this._db, {this._clock = const Clock()});

  final AppDatabase _db;

  /// 걸린 시간 기록의 120일·1년을 셀 지금([buildTaskSignals]).
  final Clock _clock;

  static const _table = 'tasks';

  /// 숨기지 않은 할 일을 LMS 원본·과목과 함께 지금 읽고, 할 일·LMS 원본·과목이 바뀔 때마다 다시 읽는다.
  /// 마감순(마감 없는 일은 맨 뒤)이고 같으면 id 순서다. 바뀜을 알리는 쿼리 문장은 저장소마다 다르게 둔다
  /// (`ScheduleRepository.watch`의 설명).
  Stream<List<TaskEntry>> watch() => _db
      .customSelect(
        'SELECT 1 AS task_tables',
        readsFrom: {
          _db.tasks,
          _db.lmsItems,
          _db.courses,
          _db.taskLevelDefaults,
        },
      )
      .watch()
      .asyncMap((_) => _read());

  /// [watch]와 같은 목록을 한 번 읽는다.
  Future<Result<List<TaskEntry>>> read() =>
      guardStorage('tasks.read', () => _db.transaction(_read));

  /// 직접 추가 폼·06 AI 비서가 만든 할 일을 넣고 id를 돌려준다(되돌리면 지운다). [importance]·[difficulty]는
  /// 사용자가 고른 값이고 null이면 자동값이다(과목·종류 짝의 수정값은 남기지 않음).
  ///
  /// 제목이 비었거나, LMS '자료'이거나, 예상 시간이 0 이하이거나, 개인 할 일에 과목을 두거나, 난이도가 없는
  /// 종류(영상)에 난이도를 주면 [ArgumentError]다(개인 할 일은 과목이 없고 과목 할 일의 종류에 '개인'이 없다).
  Future<Result<int>> add({
    required String title,
    required TaskKind kind,
    DateTime? dueAt,
    bool dueTimeUnknown = false,
    int? estimateMin,
    int? courseId,
    TaskLevel? importance,
    TaskLevel? difficulty,
    required EntrySource source,
    required DateTime now,
  }) {
    if (difficulty != null && !hasDifficulty(kind)) {
      throw ArgumentError.value(difficulty, 'difficulty', 'kind $kind');
    }
    if (title.trim().isEmpty) throw ArgumentError.value(title, 'title');
    if (kind == TaskKind.material) throw ArgumentError.value(kind, 'kind');
    if (estimateMin != null && estimateMin <= 0) {
      throw ArgumentError.value(estimateMin, 'estimateMin');
    }
    if (kind == TaskKind.personal && courseId != null) {
      throw ArgumentError.value(courseId, 'courseId', 'personal task');
    }
    return guardStorage(
      'tasks.add',
      () => _db.transaction(() async {
        final id = await _db
            .into(_db.tasks)
            .insert(
              TasksCompanion.insert(
                title: title,
                kind: kind,
                dueAt: Value(dueAt),
                dueTimeUnknown: dueTimeUnknown,
                estimateMin: Value(estimateMin),
                status: TaskStatus.todo,
                courseId: Value(courseId),
                source: Value(source),
                importance: Value(importance),
                difficulty: Value(difficulty),
              ),
            );
        final undo = UndoRecorder(_db)..inserted(_table, id);
        await undo.write(table: _table, action: UndoAction.insert, now: now);
        return id;
      }),
    );
  }

  /// 할 일을 끝낸다(03 할 일의 동그라미). 끝낸 시각을 [now]로 적고 아직 시작하지 않은 확정 블록을
  /// 지운다. 할 일이 없거나 남은 일(`todo`)이 아니면 false다.
  Future<Result<bool>> complete(int id, {required DateTime now}) =>
      guardStorage(
        'tasks.complete',
        () => _db.transaction(() async {
          final task = await _byId(id);
          if (task == null || task.status != TaskStatus.todo) return false;
          final undo = UndoRecorder(_db);
          await undo.beforeColumns(_table, id, const {
            'status',
            'completed_at',
          });
          await _write(
            id,
            TasksCompanion(
              status: const Value(TaskStatus.done),
              completedAt: Value(now),
            ),
          );
          await _deleteUpcomingConfirmed(id, now, undo);
          await _finishRunning(id, now, undo);
          await undo.write(table: _table, action: UndoAction.update, now: now);
          return true;
        }),
      );

  /// 사용자가 급하다고 말한 할 일로 둔다([urgent]). 급한 할 일은 마감이 48시간보다 멀어도 긴급 완화 규칙으로 놓는다.
  /// 할 일이 없거나 값이 같으면 false다(10초 되돌리기).
  Future<Result<bool>> setUrgent(
    int id,
    bool urgent, {
    required DateTime now,
  }) => _setShortageColumn(
    'tasks.setUrgent',
    id,
    column: 'urgent',
    unchanged: (task) => task.urgent == urgent,
    values: TasksCompanion(urgent: Value(urgent)),
    now: now,
  );

  /// '얼마나 더 걸릴까요?'에 답한 남은 시간([minutes], 분)을 이 할 일의 예상에 더한다(`extraMin`, 기획 답변 T-14).
  /// 다음 재계산이 그만큼 다시 놓는다. [minutes]가 0 이하면 [ArgumentError]다. 할 일이 없으면 false다(10초 되돌리기).
  Future<Result<bool>> addExtraMin(
    int id,
    int minutes, {
    required DateTime now,
  }) {
    if (minutes <= 0) throw ArgumentError.value(minutes, 'minutes');
    return guardStorage(
      'tasks.addExtraMin',
      () => _db.transaction(() async {
        final task = await _byId(id);
        if (task == null) return false;
        final undo = UndoRecorder(_db);
        await undo.beforeColumns(_table, id, const {'extra_min'});
        await _write(
          id,
          TasksCompanion(extraMin: Value((task.extraMin ?? 0) + minutes)),
        );
        await undo.write(table: _table, action: UndoAction.update, now: now);
        return true;
      }),
    );
  }

  /// 끝낸 할 일을 다시 남은 일로 돌린다(동그라미를 다시 누름). 끝낼 때 적은 걸린 시간 기록(`actualMin`·
  /// `actualAt`)도 지운다(다시 끝내면 다시 묻는다. 남은 일의 기록이 보정 계수·과목별 기록에 들지 않게). 지운 블록은
  /// 되살리지 않고 다음 재계산이 다시 놓는다. 할 일이 없거나 끝낸 일이 아니면 false다.
  Future<Result<bool>> reopen(int id, {required DateTime now}) => guardStorage(
    'tasks.reopen',
    () => _db.transaction(() async {
      final task = await _byId(id);
      if (task == null || task.status != TaskStatus.done) return false;
      final undo = UndoRecorder(_db);
      await undo.beforeColumns(_table, id, const {
        'status',
        'completed_at',
        'actual_min',
        'actual_at',
      });
      await _write(
        id,
        const TasksCompanion(
          status: Value(TaskStatus.todo),
          completedAt: Value(null),
          actualMin: Value(null),
          actualAt: Value(null),
        ),
      );
      await undo.write(table: _table, action: UndoAction.update, now: now);
      return true;
    }),
  );

  /// 06 AI 비서의 할 일 고치기(기획 답변 C-2): 제목·마감·과목·종류·예상 시간 가운데 넘긴 것만 한 번에 바꾸고
  /// 하나의 되돌리기 기록으로 남긴다. LMS 할 일은 제목·마감·과목·종류를 바꾸지 않는다(동기화가 원본 값으로
  /// 되돌리므로. 넘기면 [ArgumentError]). 빈 제목, 0 이하의 예상 시간, 자료 종류도 [ArgumentError]다. 할 일이 없거나
  /// 바뀌는 것이 없으면 false이고 기록을 남기지 않는다.
  Future<Result<bool>> edit(
    int id, {
    String? title,
    DateTime? dueAt,
    bool dueTimeUnknown = false,
    int? courseId,
    TaskKind? kind,
    int? estimateMin,
    required DateTime now,
  }) {
    if (title != null && title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title');
    }
    if (estimateMin != null && estimateMin <= 0) {
      throw ArgumentError.value(estimateMin, 'estimateMin');
    }
    if (kind == TaskKind.material) throw ArgumentError.value(kind, 'kind');
    return guardStorage(
      'tasks.edit',
      () => _db.transaction(() async {
        final task = await _byId(id);
        if (task == null) return false;
        final lmsFields =
            title != null || dueAt != null || courseId != null || kind != null;
        if (task.lmsKey != null && lmsFields) {
          throw ArgumentError.value(id, 'id', 'LMS task fields are read-only');
        }
        final values = TasksCompanion(
          title: title == null || title.trim() == task.title
              ? const Value.absent()
              : Value(title.trim()),
          dueAt: dueAt == null || dueAt == task.dueAt
              ? const Value.absent()
              : Value(dueAt),
          dueTimeUnknown: dueAt == null || dueAt == task.dueAt
              ? const Value.absent()
              : Value(dueTimeUnknown),
          courseId: courseId == null || courseId == task.courseId
              ? const Value.absent()
              : Value(courseId),
          kind: kind == null || kind == task.kind
              ? const Value.absent()
              : Value(kind),
          estimateMin:
              estimateMin == null ||
                  estimateMin == task.estimateMin ||
                  task.kind == TaskKind.video
              ? const Value.absent()
              : Value(estimateMin),
        );
        final columns = {
          if (values.title.present) 'title',
          if (values.dueAt.present) ...const {'due_at', 'due_time_unknown'},
          if (values.courseId.present) 'course_id',
          if (values.kind.present) 'kind',
          if (values.estimateMin.present) 'estimate_min',
        };
        if (columns.isEmpty) return false;
        final undo = UndoRecorder(_db);
        await undo.beforeColumns(_table, id, columns);
        await _write(id, values);
        await undo.write(table: _table, action: UndoAction.update, now: now);
        return true;
      }),
    );
  }

  /// 할 일의 예상 시간(분)을 바꾼다(작은 할 일 시트의 예상 시간 칩). 다음 재계산이 그 시간으로 다시 놓는다.
  /// [minutes]가 0 이하면 [ArgumentError]다. 할 일이 없거나, 영상이거나(출석 인정 시간을 씀), 값이 같으면 false이고
  /// 기록을 남기지 않는다.
  Future<Result<bool>> setEstimate(
    int id,
    int minutes, {
    required DateTime now,
  }) {
    if (minutes <= 0) throw ArgumentError.value(minutes, 'minutes');
    return guardStorage(
      'tasks.setEstimate',
      () => _db.transaction(() async {
        final task = await _byId(id);
        if (task == null ||
            task.kind == TaskKind.video ||
            task.estimateMin == minutes) {
          return false;
        }
        final undo = UndoRecorder(_db);
        await undo.beforeColumns(_table, id, const {'estimate_min'});
        await _write(id, TasksCompanion(estimateMin: Value(minutes)));
        await undo.write(table: _table, action: UndoAction.update, now: now);
        return true;
      }),
    );
  }

  /// 할 일의 중요도나 난이도([axis])를 [level]로 정한다(할 일 시트의 칩). null이면 자동값으로 돌린다.
  ///
  /// 과목이 있는 할 일에 값을 정하면 그 (과목, 종류) 짝의 수정값(`task_level_defaults`)에도 적어, 같은 과목·
  /// 종류로 그 뒤에 생기는 할 일에 쓴다(docs/decisions.md 2026-12-03 '난이도·중요도는 종류와 제목 낱말 표로
  /// 정한다'). 짝을 처음 만들 때 그때까지의 가장 큰 할 일 id를 `sinceTaskId`로 적고, 고칠 때는 그대로 둔다
  /// (이미 그 짝을 쓰던 할 일이 다시 표의 값으로 돌아가지 않게). 자동값으로 돌리면 그 할 일만 돌리고 짝은 두며,
  /// 할 일과 짝은 한 번에 되돌린다. 할 일이 없거나, 난이도가 없는 종류(영상)의 난이도이거나, 값이 같으면
  /// false이고 기록을 남기지 않는다.
  Future<Result<bool>> setLevel(
    int id,
    TaskLevelAxis axis,
    TaskLevel? level, {
    required DateTime now,
  }) => guardStorage(
    'tasks.setLevel',
    () => _db.transaction(() async {
      final task = await _byId(id);
      if (task == null) return false;
      final isImportance = axis == TaskLevelAxis.importance;
      if (!isImportance && !hasDifficulty(task.kind)) return false;
      if ((isImportance ? task.importance : task.difficulty) == level) {
        return false;
      }
      final undo = UndoRecorder(_db);
      await undo.beforeColumns(_table, id, {
        isImportance ? 'importance' : 'difficulty',
      });
      await _write(
        id,
        isImportance
            ? TasksCompanion(importance: Value(level))
            : TasksCompanion(difficulty: Value(level)),
      );
      final courseId = await _courseIdOf(task);
      if (level != null && courseId != null) {
        await _savePair(courseId, task.kind, axis, level, undo, now);
      }
      await undo.write(table: _table, action: UndoAction.update, now: now);
      return true;
    }),
  );

  /// 시간 부족에서 '밤 시간 쓰기'를 고른다: [fromDate](`YYYY-MM-DD`, 오늘)부터 이 할 일의 마감일까지 하루 창 끝을
  /// 늘린다(docs/screens.md '시간 부족'). 할 일이 없거나 이미 골랐으면 false다.
  Future<Result<bool>> useNightWindow(
    int id, {
    required String fromDate,
    required DateTime now,
  }) => _setShortageColumn(
    'tasks.useNightWindow',
    id,
    column: 'night_window_from',
    unchanged: (task) => task.nightWindowFrom != null,
    values: TasksCompanion(nightWindowFrom: Value(fromDate)),
    now: now,
  );

  /// 시간 부족에서 '부분 목표'를 고른다: 이 할 일은 [minutes]만 놓고 블록에 '부분'을 붙인다. [minutes]가 0 이하면
  /// [ArgumentError]다. 할 일이 없거나 이미 골랐으면 false다.
  Future<Result<bool>> setPartialGoal(
    int id,
    int minutes, {
    required DateTime now,
  }) {
    if (minutes <= 0) throw ArgumentError.value(minutes, 'minutes');
    return _setShortageColumn(
      'tasks.setPartialGoal',
      id,
      column: 'partial_goal_min',
      unchanged: (task) => task.partialGoalMin != null,
      values: TasksCompanion(partialGoalMin: Value(minutes)),
      now: now,
    );
  }

  /// 시간 부족에서 '다른 일 미루기'로 이 할 일을 이번 계획에서 뺀다: [untilDate](`YYYY-MM-DD`)부터 다시 놓고, 아직
  /// 시작하지 않은 확정 블록은 지운다(완료 블록은 남김). 고른 할 일과 함께 한 번에 되돌린다. 할 일이 없거나 이미
  /// 뺐으면 false다.
  Future<Result<bool>> deferTask(
    int id, {
    required String untilDate,
    required DateTime now,
  }) => guardStorage(
    'tasks.deferTask',
    () => _db.transaction(() async {
      final task = await _byId(id);
      if (task == null || task.deferredUntil != null) return false;
      final undo = UndoRecorder(_db);
      await undo.beforeColumns(_table, id, const {'deferred_until'});
      await _write(id, TasksCompanion(deferredUntil: Value(untilDate)));
      await _deleteUpcomingConfirmed(id, now, undo);
      await undo.write(table: _table, action: UndoAction.update, now: now);
      return true;
    }),
  );

  Future<Result<bool>> _setShortageColumn(
    String label,
    int id, {
    required String column,
    required bool Function(Task task) unchanged,
    required TasksCompanion values,
    required DateTime now,
  }) => guardStorage(
    label,
    () => _db.transaction(() async {
      final task = await _byId(id);
      if (task == null || unchanged(task)) return false;
      final undo = UndoRecorder(_db);
      await undo.beforeColumns(_table, id, {column});
      await _write(id, values);
      await undo.write(table: _table, action: UndoAction.update, now: now);
      return true;
    }),
  );

  /// '얼마나 걸렸어요?'에 답한 걸린 시간(분)을 적는다. [minutes]가 0 이하면 [ArgumentError]다. 할 일이
  /// 없으면 false다.
  Future<Result<bool>> setActualMin(
    int id,
    int minutes, {
    required DateTime now,
  }) {
    if (minutes <= 0) throw ArgumentError.value(minutes, 'minutes');
    return guardStorage(
      'tasks.setActualMin',
      () => _db.transaction(() async {
        if (await _byId(id) == null) return false;
        final undo = UndoRecorder(_db);
        await undo.beforeColumns(_table, id, const {'actual_min', 'actual_at'});
        await _write(
          id,
          TasksCompanion(actualMin: Value(minutes), actualAt: Value(now)),
        );
        await undo.write(table: _table, action: UndoAction.update, now: now);
        return true;
      }),
    );
  }

  /// '말한 값으로 두기'([exact] true)를 정하거나 푼다. true면 그 할 일의 예상 시간에 보정 계수를 곱하지 않는다
  /// (docs/decisions.md 2026-12-03 '예상 시간은 말한 값, …'). 할 일이 없거나 값이 같으면 false이고 기록을 남기지
  /// 않는다.
  Future<Result<bool>> setEstimateExact(
    int id,
    bool exact, {
    required DateTime now,
  }) => guardStorage(
    'tasks.setEstimateExact',
    () => _db.transaction(() async {
      final task = await _byId(id);
      if (task == null || task.estimateExact == exact) return false;
      final undo = UndoRecorder(_db);
      await undo.beforeColumns(_table, id, const {'estimate_exact'});
      await _write(id, TasksCompanion(estimateExact: Value(exact)));
      await undo.write(table: _table, action: UndoAction.update, now: now);
      return true;
    }),
  );

  /// 03 할 일의 '얼마나 걸렸어요?'를 마친다. [completed]는 그 할 일을 끝낸 동작([complete]에 넘긴 시각)의
  /// 되돌리기 기록이다. 그 기록이 아직 마지막 기록이면 걸린 시간([minutes], 건너뛰었으면 null)도 그 기록에 담아
  /// 끝내기와 함께 되돌리게 하고, 기록 시각을 [now]로 옮겨 토스트의 10초가 지금부터 시작하게 한 뒤 true다. 그사이
  /// 다른 동작을 했으면 걸린 시간만 따로 기록하고 false다(되돌리면 걸린 시간만 지움). [minutes]가 0 이하면
  /// [ArgumentError]다.
  Future<Result<bool>> recordTook(
    int id, {
    int? minutes,
    required UndoMark completed,
    required DateTime now,
  }) {
    if (minutes != null && minutes <= 0) {
      throw ArgumentError.value(minutes, 'minutes');
    }
    return guardStorage(
      'tasks.recordTook',
      () => _db.transaction(() async {
        final merged = await amendUndo(
          _db,
          completed,
          table: _table,
          id: id,
          columns: {
            if (minutes != null) ...const {'actual_min', 'actual_at'},
          },
          now: now,
        );
        if (minutes == null || await _byId(id) == null) return merged;
        final undo = merged ? null : UndoRecorder(_db);
        await undo?.beforeColumns(_table, id, const {
          'actual_min',
          'actual_at',
        });
        await _write(
          id,
          TasksCompanion(actualMin: Value(minutes), actualAt: Value(now)),
        );
        await undo?.write(table: _table, action: UndoAction.update, now: now);
        return merged;
      }),
    );
  }

  /// 할 일을 지운다. LMS 할 일은 행을 남기고 숨기며(`hidden`. 동기화가 다시 만들지 않음), 직접 넣은
  /// 할 일은 그 블록과 함께 행을 지운다. LMS 할 일도 아직 시작하지 않은 확정 블록은 지운다. 할 일이
  /// 없거나 이미 숨겼으면 false다.
  Future<Result<bool>> remove(int id, {required DateTime now}) => guardStorage(
    'tasks.remove',
    () => _db.transaction(() async {
      final task = await _byId(id);
      if (task == null || task.status == TaskStatus.hidden) return false;
      final undo = UndoRecorder(_db);
      if (task.lmsKey != null) {
        await undo.beforeColumns(_table, id, const {'status'});
        await _write(
          id,
          const TasksCompanion(status: Value(TaskStatus.hidden)),
        );
        await _deleteUpcomingConfirmed(id, now, undo);
        await undo.write(table: _table, action: UndoAction.update, now: now);
        return true;
      }
      final blocks = await (_db.select(
        _db.planBlocks,
      )..where((b) => b.taskId.equals(id))).get();
      for (final block in blocks) {
        await undo.before('plan_blocks', block.id);
      }
      await (_db.delete(
        _db.planBlocks,
      )..where((b) => b.taskId.equals(id))).go();
      await undo.before(_table, id);
      await (_db.delete(_db.tasks)..where((t) => t.id.equals(id))).go();
      await undo.write(table: _table, action: UndoAction.delete, now: now);
      return true;
    }),
  );

  Future<List<TaskEntry>> _read() async {
    final rows =
        await (_db.select(_db.tasks).join([
                leftOuterJoin(
                  _db.lmsItems,
                  _db.lmsItems.remoteKey.equalsExp(_db.tasks.lmsKey),
                ),
              ])
              ..where(_db.tasks.status.equalsValue(TaskStatus.hidden).not())
              ..orderBy([
                OrderingTerm(expression: _db.tasks.dueAt.isNull()),
                OrderingTerm(expression: _db.tasks.dueAt),
                OrderingTerm(expression: _db.tasks.id),
              ]))
            .get();
    final courses = <int, Course>{
      for (final course in await _db.select(_db.courses).get())
        course.id: course,
    };
    final signals = buildTaskSignals(
      levelDefaults: List.unmodifiable(
        await _db.select(_db.taskLevelDefaults).get(),
      ),
      records: [for (final row in rows) ?_tookRecord(row)],
      now: _clock.now(),
    );
    return [
      for (final row in rows)
        _entry(
          row.readTable(_db.tasks),
          row.readTableOrNull(_db.lmsItems),
          courses,
          signals,
        ),
    ];
  }

  TookRecord? _tookRecord(TypedResult row) {
    final task = row.readTable(_db.tasks);
    return tookRecordOf(
      task,
      courseId: task.courseIdWith(row.readTableOrNull(_db.lmsItems)),
    );
  }

  static TaskEntry _entry(
    Task task,
    LmsItem? lmsItem,
    Map<int, Course> courses,
    TaskSignals signals,
  ) {
    final courseId = task.courseIdWith(lmsItem);
    return TaskEntry(
      task: task,
      lmsItem: lmsItem,
      course: courseId == null ? null : courses[courseId],
      signals: signals,
    );
  }

  Future<Task?> _byId(int id) =>
      (_db.select(_db.tasks)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// [task]의 과목 id([Task.courseIdWith]). LMS 할 일은 그 LMS 원본의 과목이다.
  Future<int?> _courseIdOf(Task task) async {
    final lmsKey = task.lmsKey;
    if (lmsKey == null) return task.courseId;
    final item = await (_db.select(
      _db.lmsItems,
    )..where((i) => i.remoteKey.equals(lmsKey))).getSingleOrNull();
    return task.courseIdWith(item);
  }

  /// (과목, 종류) 짝의 [axis] 수정값을 [level]로 적는다(없으면 만든다). [setLevel]의 설명.
  Future<void> _savePair(
    int courseId,
    TaskKind kind,
    TaskLevelAxis axis,
    TaskLevel level,
    UndoRecorder undo,
    DateTime now,
  ) async {
    const pairs = 'task_level_defaults';
    final existing =
        await (_db.select(_db.taskLevelDefaults)..where(
              (p) => p.courseId.equals(courseId) & p.kind.equalsValue(kind),
            ))
            .getSingleOrNull();
    final isImportance = axis == TaskLevelAxis.importance;
    if (existing != null) {
      await undo.before(pairs, existing.id);
      await (_db.update(
        _db.taskLevelDefaults,
      )..where((p) => p.id.equals(existing.id))).write(
        TaskLevelDefaultsCompanion(
          importance: isImportance ? Value(level) : const Value.absent(),
          difficulty: isImportance ? const Value.absent() : Value(level),
          updatedAt: Value(now),
        ),
      );
      return;
    }
    final maxId = _db.tasks.id.max();
    final since =
        await (_db.selectOnly(
          _db.tasks,
        )..addColumns([maxId])).map((row) => row.read(maxId)).getSingle() ??
        0;
    final pairId = await _db
        .into(_db.taskLevelDefaults)
        .insert(
          TaskLevelDefaultsCompanion.insert(
            courseId: courseId,
            kind: kind,
            importance: Value(isImportance ? level : null),
            difficulty: Value(isImportance ? null : level),
            sinceTaskId: since,
            updatedAt: now,
          ),
        );
    undo.inserted(pairs, pairId);
  }

  Future<void> _write(int id, TasksCompanion values) =>
      (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(values);

  /// [taskId]의 하는 중인 확정 블록(시작했고 아직 끝나지 않음)을 [now]까지로 줄여 완료로 둔다. 블록 도중에 할 일을
  /// 끝내면 남은 블록 시간이 바쁜 시간으로 남아 추천할 빈 시간이 생기지 않기 때문이다(docs/decisions.md 2026-12-03
  /// '기획 답변에 없어 구현 전에 정한 것'). 5분이 안 됐으면 블록을 지운다.
  Future<void> _finishRunning(
    int taskId,
    DateTime now,
    UndoRecorder undo,
  ) async {
    final running =
        await (_db.select(_db.planBlocks)..where(
              (b) =>
                  b.taskId.equals(taskId) &
                  b.status.equalsValue(PlanBlockStatus.confirmed) &
                  b.startAt.isSmallerOrEqualValue(kstToUtc(now)) &
                  b.endAt.isBiggerThanValue(kstToUtc(now)),
            ))
            .get();
    for (final block in running) {
      await undo.before('plan_blocks', block.id);
      if (now.difference(block.startAt).inMinutes < 5) {
        await (_db.delete(
          _db.planBlocks,
        )..where((b) => b.id.equals(block.id))).go();
        continue;
      }
      await (_db.update(
        _db.planBlocks,
      )..where((b) => b.id.equals(block.id))).write(
        PlanBlocksCompanion(
          endAt: Value(now),
          status: const Value(PlanBlockStatus.done),
        ),
      );
    }
  }

  /// [taskId]의 확정 블록 가운데 [now]보다 늦게 시작하는 것을 담고 지운다.
  Future<void> _deleteUpcomingConfirmed(
    int taskId,
    DateTime now,
    UndoRecorder undo,
  ) async {
    final upcoming =
        await (_db.select(_db.planBlocks)..where(
              (b) =>
                  b.taskId.equals(taskId) &
                  b.status.equalsValue(PlanBlockStatus.confirmed) &
                  b.startAt.isBiggerThanValue(kstToUtc(now)),
            ))
            .get();
    if (upcoming.isEmpty) return;
    for (final block in upcoming) {
      await undo.before('plan_blocks', block.id);
    }
    await (_db.delete(
      _db.planBlocks,
    )..where((b) => b.id.isIn([for (final block in upcoming) block.id]))).go();
  }
}

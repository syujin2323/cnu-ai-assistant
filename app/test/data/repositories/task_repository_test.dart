// 할 일 저장소 테스트. docs/architecture.md '폰 DB'(동기화·되돌리기), docs/screens.md '03 할 일'.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/schedule_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/undo_repository.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

T _ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final error) => fail('$error'),
};

void main() {
  late AppDatabase db;
  late TaskRepository repository;
  late UndoRepository undo;

  // 닫힌 DB 테스트는 AppDatabase를 한 번에 둘 연다.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    db = AppDatabase.memory();
    repository = TaskRepository(db);
    undo = UndoRepository(db);
  });

  tearDown(() => db.close());

  final now = DateTime(2026, 11, 15, 12);
  const key = '1:1:assignment:1';

  Future<int> addCourse(String name) =>
      db.into(db.courses).insert(CoursesCompanion.insert(name: name));

  Future<void> addLmsItem(int courseId, {bool? submitted}) => db
      .into(db.lmsItems)
      .insert(
        LmsItemsCompanion.insert(
          remoteKey: key,
          courseId: courseId,
          courseName: '자료구조',
          title: '과제1',
          kind: LmsItemKind.assignment,
          dueTimeUnknown: false,
          firstSeenAt: now,
          lastSeenAt: now,
          missCount: 0,
          contentHash: 'h',
          submitted: Value(submitted),
        ),
      );

  Future<int> addTask({
    String title = '할 일',
    TaskKind kind = TaskKind.assignment,
    DateTime? dueAt,
    String? lmsKey,
    int? courseId,
    TaskStatus status = TaskStatus.todo,
  }) => db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: title,
          kind: kind,
          dueAt: Value(dueAt),
          dueTimeUnknown: false,
          status: status,
          lmsKey: Value(lmsKey),
          courseId: Value(courseId),
        ),
      );

  Future<int> addBlock(
    int taskId,
    DateTime start, {
    PlanBlockStatus status = PlanBlockStatus.confirmed,
  }) => db
      .into(db.planBlocks)
      .insert(
        PlanBlocksCompanion.insert(
          taskId: taskId,
          startAt: start,
          endAt: start.add(const Duration(hours: 1)),
          status: status,
          source: BlockSource.auto,
        ),
      );

  Future<Task?> taskById(int id) =>
      (db.select(db.tasks)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Set<int>> blockIds() async => {
    for (final block in await db.select(db.planBlocks).get()) block.id,
  };

  group('목록', () {
    test('숨긴 할 일을 빼고 LMS 원본과 과목을 함께 주며, 마감순(마감 없는 일은 맨 뒤)이다', () async {
      final lmsCourse = await addCourse('자료구조');
      final ownCourse = await addCourse('선형대수');
      await addLmsItem(lmsCourse, submitted: true);
      final noDue = await addTask(title: '언젠가');
      final lms = await addTask(
        title: '과제1',
        dueAt: DateTime(2026, 11, 20, 23, 59),
        lmsKey: key,
      );
      final mine = await addTask(
        title: '퀴즈 공부',
        kind: TaskKind.quiz,
        dueAt: DateTime(2026, 11, 18, 9),
        courseId: ownCourse,
      );
      await addTask(title: '숨김', status: TaskStatus.hidden);

      final entries = _ok(await repository.read());

      expect(entries.map((e) => e.task.id), [mine, lms, noDue]);
      final lmsEntry = entries.firstWhere((e) => e.task.id == lms);
      expect(lmsEntry.lmsItem?.remoteKey, key);
      expect(lmsEntry.course?.name, '자료구조');
      // LMS가 제출을 알려 준 할 일은 끝낸 일이다.
      expect(lmsEntry.isDone, isTrue);
      expect(entries.firstWhere((e) => e.task.id == mine).course?.name, '선형대수');
      expect(entries.firstWhere((e) => e.task.id == noDue).course, isNull);
    });

    test('watch는 할 일·LMS 원본·과목이 바뀌면 다시 읽는다', () async {
      final seen = <List<String>>[];
      final subscription = repository.watch().listen(
        (entries) => seen.add([for (final e in entries) e.task.title]),
      );
      await pumpEventQueue();
      await addTask(title: '새 할 일');
      await pumpEventQueue();
      await subscription.cancel();

      expect(seen.first, isEmpty);
      expect(seen.last, ['새 할 일']);
    });

    test('일정 스트림을 먼저 보고 있어도 할 일이 바뀌면 다시 읽고, 일정 스트림은 일정 표만 본다', () async {
      // 같은 쿼리 문장이면 drift가 스트림을 하나로 묶어 먼저 만든 쪽의 표만 본다(02 홈이 둘을 함께 봄).
      var schedules = 0;
      final schedule = ScheduleRepository(db)
          .watch(start: DateTime(2026, 11, 16), end: DateTime(2026, 11, 17))
          .listen((_) => schedules++);
      final seen = <List<String>>[];
      final tasks = repository.watch().listen(
        (entries) => seen.add([for (final e in entries) e.task.title]),
      );
      await pumpEventQueue();
      final schedulesBefore = schedules;
      await addTask(title: '새 할 일');
      await pumpEventQueue();
      await tasks.cancel();
      await schedule.cancel();

      expect(seen.last, ['새 할 일']);
      expect(schedules, schedulesBefore);
    });
  });

  group('넣기', () {
    test('직접 넣은 할 일을 저장하고, 되돌리면 지운다', () async {
      final courseId = await addCourse('자료구조');
      final id = _ok(
        await repository.add(
          title: '보고서',
          kind: TaskKind.assignment,
          dueAt: DateTime(2026, 11, 20, 18),
          estimateMin: 90,
          courseId: courseId,
          source: EntrySource.ai,
          now: now,
        ),
      );

      final task = (await taskById(id))!;
      expect(task.status, TaskStatus.todo);
      expect(task.source, EntrySource.ai);
      expect(task.courseId, courseId);
      expect(task.estimateMin, 90);

      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect(await taskById(id), isNull);
    });

    test('넣은 뒤 재계산이 만든 제안·지운 블록이 있어도 되돌리면 블록과 함께 지운다', () async {
      final other = await addTask(title: '다른 일');
      final otherBlock = await addBlock(
        other,
        now.add(const Duration(hours: 5)),
        status: PlanBlockStatus.suggested,
      );
      final id = _ok(
        await repository.add(
          title: '보고서',
          kind: TaskKind.personal,
          source: EntrySource.ai,
          now: now,
        ),
      );
      // 재계산은 되돌리기 기록을 남기지 않으므로 넣기의 기록이 그대로 마지막 동작이다.
      await addBlock(
        id,
        now.add(const Duration(hours: 1)),
        status: PlanBlockStatus.suggested,
      );
      await addBlock(
        id,
        now.add(const Duration(hours: 3)),
        status: PlanBlockStatus.dismissed,
      );

      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect(await taskById(id), isNull);
      // 다른 할 일의 블록은 그대로다.
      expect(await blockIds(), {otherBlock});
    });

    test('넣은 할 일에 확정 블록이 생겼으면 되돌리지 못하고 아무것도 지우지 않는다', () async {
      final id = _ok(
        await repository.add(
          title: '보고서',
          kind: TaskKind.personal,
          source: EntrySource.ai,
          now: now,
        ),
      );
      final suggested = await addBlock(
        id,
        now.add(const Duration(hours: 1)),
        status: PlanBlockStatus.suggested,
      );
      final confirmed = await addBlock(id, now.add(const Duration(hours: 3)));

      expect(await undo.undoLast(now: now), isA<Err<bool>>());
      expect(await taskById(id), isNotNull);
      expect(await blockIds(), {suggested, confirmed});
    });

    test('빈 제목·자료·0 이하 예상 시간·과목 있는 개인 할 일은 ArgumentError다', () async {
      Future<Result<int>> add({
        String title = '할 일',
        TaskKind kind = TaskKind.assignment,
        int? estimateMin,
        int? courseId,
      }) => repository.add(
        title: title,
        kind: kind,
        estimateMin: estimateMin,
        courseId: courseId,
        source: EntrySource.manual,
        now: now,
      );
      expect(() => add(title: '  '), throwsArgumentError);
      expect(() => add(kind: TaskKind.material), throwsArgumentError);
      expect(() => add(estimateMin: 0), throwsArgumentError);
      final courseId = await addCourse('자료구조');
      expect(
        () => add(kind: TaskKind.personal, courseId: courseId),
        throwsArgumentError,
      );
      expect(await db.select(db.tasks).get(), isEmpty);
    });
  });

  group('고치기(06 AI 비서)', () {
    test('넘긴 칸만 한 번에 바꾸고 한 번에 되돌린다', () async {
      final course = await addCourse('선형대수');
      final id = await addTask(
        title: '과제',
        dueAt: DateTime(2026, 11, 20, 23, 59),
      );
      final due = DateTime(2026, 11, 22, 18);
      expect(
        _ok(
          await repository.edit(
            id,
            title: '과제 3',
            dueAt: due,
            courseId: course,
            kind: TaskKind.team,
            estimateMin: 120,
            now: now,
          ),
        ),
        isTrue,
      );
      final edited = (await taskById(id))!;
      expect(edited.title, '과제 3');
      expect(edited.dueAt, due);
      expect(edited.courseId, course);
      expect(edited.kind, TaskKind.team);
      expect(edited.estimateMin, 120);
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      final back = (await taskById(id))!;
      expect(back.title, '과제');
      expect(back.dueAt, DateTime(2026, 11, 20, 23, 59));
      expect(back.courseId, isNull);
      expect(back.kind, TaskKind.assignment);
      expect(back.estimateMin, isNull);
    });

    test(
      '바뀌는 것이 없거나 없는 할 일은 false, LMS 할 일의 제목·마감과 빈 제목은 ArgumentError다',
      () async {
        final id = await addTask(title: '과제');
        expect(_ok(await repository.edit(id, title: '과제', now: now)), isFalse);
        expect(_ok(await repository.edit(999, title: 'x', now: now)), isFalse);
        expect(
          () => repository.edit(id, title: ' ', now: now),
          throwsArgumentError,
        );
        await addLmsItem(await addCourse('자료구조'));
        final lms = await addTask(title: 'LMS 과제', lmsKey: key);
        expect(
          () => repository.edit(lms, dueAt: DateTime(2026, 11, 22), now: now),
          throwsArgumentError,
        );
        // LMS 할 일도 예상 시간은 바꾼다.
        expect(
          _ok(await repository.edit(lms, estimateMin: 30, now: now)),
          isTrue,
        );
      },
    );
  });

  group('예상 시간 바꾸기', () {
    test('예상 시간을 바꾸고 되돌리면 전 값으로 돌아간다', () async {
      final id = await addTask();
      expect(_ok(await repository.setEstimate(id, 120, now: now)), isTrue);
      expect((await taskById(id))!.estimateMin, 120);
      expect(_ok(await repository.setEstimate(id, 90, now: now)), isTrue);
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.estimateMin, 120);
    });

    test('같은 값·영상·없는 할 일은 false이고 기록을 남기지 않으며, 0 이하는 ArgumentError다', () async {
      final id = await addTask();
      expect(_ok(await repository.setEstimate(id, 60, now: now)), isTrue);
      await db.delete(db.undoLog).go();
      expect(_ok(await repository.setEstimate(id, 60, now: now)), isFalse);
      final video = await addTask(kind: TaskKind.video);
      expect(_ok(await repository.setEstimate(video, 60, now: now)), isFalse);
      expect(_ok(await repository.setEstimate(999, 60, now: now)), isFalse);
      expect(await db.select(db.undoLog).getSingleOrNull(), isNull);
      expect(
        () => repository.setEstimate(id, 0, now: now),
        throwsArgumentError,
      );
    });
  });

  group('중요도·난이도 정하기', () {
    Future<List<TaskLevelDefault>> pairs() =>
        db.select(db.taskLevelDefaults).get();

    test('과목 할 일에 정하면 할 일과 짝 수정값에 적고, 되돌리면 둘 다 돌아간다', () async {
      final courseId = await addCourse('자료구조');
      final older = await addTask(courseId: courseId);
      final id = await addTask(courseId: courseId);

      expect(
        _ok(
          await repository.setLevel(
            id,
            TaskLevelAxis.importance,
            TaskLevel.high,
            now: now,
          ),
        ),
        isTrue,
      );
      expect((await taskById(id))!.importance, TaskLevel.high);
      final saved = (await pairs()).single;
      expect(saved.courseId, courseId);
      expect(saved.kind, TaskKind.assignment);
      expect(saved.importance, TaskLevel.high);
      expect(saved.difficulty, isNull);
      // 그때 있던 할 일(older, id)에는 쓰지 않고 그 뒤에 생기는 할 일에만 쓴다.
      expect(saved.sinceTaskId, id);
      expect(saved.sinceTaskId, greaterThan(older));

      final entries = _ok(await repository.read());
      expect(entries.first.signals.levelDefaults.single.id, saved.id);

      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.importance, isNull);
      expect(await pairs(), isEmpty);
    });

    test('짝을 고칠 때는 처음 적은 sinceTaskId를 두고 그 축만 바꾼다', () async {
      final courseId = await addCourse('자료구조');
      final first = await addTask(courseId: courseId);
      await repository.setLevel(
        first,
        TaskLevelAxis.importance,
        TaskLevel.high,
        now: now,
      );
      final second = await addTask(courseId: courseId);
      await repository.setLevel(
        second,
        TaskLevelAxis.difficulty,
        TaskLevel.low,
        now: now,
      );
      final saved = (await pairs()).single;
      expect(saved.sinceTaskId, first);
      expect(saved.importance, TaskLevel.high);
      expect(saved.difficulty, TaskLevel.low);

      // 되돌리면 짝은 고치기 전으로 돌아간다.
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      final reverted = (await pairs()).single;
      expect(reverted.importance, TaskLevel.high);
      expect(reverted.difficulty, isNull);
    });

    test('LMS 할 일은 LMS 원본의 과목으로 짝을 적고, 개인 할 일은 짝을 적지 않는다', () async {
      final courseId = await addCourse('자료구조');
      await addLmsItem(courseId);
      final lms = await addTask(lmsKey: key);
      await repository.setLevel(
        lms,
        TaskLevelAxis.difficulty,
        TaskLevel.high,
        now: now,
      );
      expect((await pairs()).single.courseId, courseId);

      await db.delete(db.taskLevelDefaults).go();
      final personal = await addTask(kind: TaskKind.personal);
      expect(
        _ok(
          await repository.setLevel(
            personal,
            TaskLevelAxis.importance,
            TaskLevel.high,
            now: now,
          ),
        ),
        isTrue,
      );
      expect((await taskById(personal))!.importance, TaskLevel.high);
      expect(await pairs(), isEmpty);
    });

    test('자동값으로 돌리면 그 할 일만 돌리고 짝은 둔다', () async {
      final courseId = await addCourse('자료구조');
      final id = await addTask(courseId: courseId);
      await repository.setLevel(
        id,
        TaskLevelAxis.importance,
        TaskLevel.low,
        now: now,
      );
      expect(
        _ok(
          await repository.setLevel(
            id,
            TaskLevelAxis.importance,
            null,
            now: now,
          ),
        ),
        isTrue,
      );
      expect((await taskById(id))!.importance, isNull);
      expect((await pairs()).single.importance, TaskLevel.low);
    });

    test('같은 값·영상의 난이도·없는 할 일은 false이고 기록을 남기지 않는다', () async {
      final id = await addTask();
      await repository.setLevel(
        id,
        TaskLevelAxis.importance,
        TaskLevel.high,
        now: now,
      );
      await db.delete(db.undoLog).go();
      expect(
        _ok(
          await repository.setLevel(
            id,
            TaskLevelAxis.importance,
            TaskLevel.high,
            now: now,
          ),
        ),
        isFalse,
      );
      final video = await addTask(kind: TaskKind.video);
      expect(
        _ok(
          await repository.setLevel(
            video,
            TaskLevelAxis.difficulty,
            TaskLevel.high,
            now: now,
          ),
        ),
        isFalse,
      );
      expect(
        _ok(
          await repository.setLevel(
            999,
            TaskLevelAxis.importance,
            TaskLevel.low,
            now: now,
          ),
        ),
        isFalse,
      );
      expect(await db.select(db.undoLog).getSingleOrNull(), isNull);
    });

    test('넣을 때 고른 값은 할 일에만 적고, 영상에 난이도를 주면 ArgumentError다', () async {
      final id = _ok(
        await repository.add(
          title: '기말 준비',
          kind: TaskKind.personal,
          importance: TaskLevel.high,
          difficulty: TaskLevel.low,
          source: EntrySource.manual,
          now: now,
        ),
      );
      final task = (await taskById(id))!;
      expect(task.importance, TaskLevel.high);
      expect(task.difficulty, TaskLevel.low);
      expect(await pairs(), isEmpty);
      expect(
        () => repository.add(
          title: '영상',
          kind: TaskKind.video,
          difficulty: TaskLevel.low,
          source: EntrySource.manual,
          now: now,
        ),
        throwsArgumentError,
      );
    });
  });

  group('시간 부족 선택', () {
    test('밤 시간 쓰기·부분 목표를 적고 되돌리며, 이미 골랐으면 false다', () async {
      final id = await addTask();
      expect(
        _ok(
          await repository.useNightWindow(id, fromDate: '2026-11-15', now: now),
        ),
        isTrue,
      );
      expect((await taskById(id))!.nightWindowFrom, '2026-11-15');
      expect(
        _ok(
          await repository.useNightWindow(id, fromDate: '2026-11-16', now: now),
        ),
        isFalse,
      );
      expect(_ok(await repository.setPartialGoal(id, 90, now: now)), isTrue);
      expect((await taskById(id))!.partialGoalMin, 90);
      expect(_ok(await repository.setPartialGoal(id, 60, now: now)), isFalse);
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.partialGoalMin, isNull);
      expect((await taskById(id))!.nightWindowFrom, '2026-11-15');
      expect(
        () => repository.setPartialGoal(id, 0, now: now),
        throwsArgumentError,
      );
    });

    test('급한 할 일로 두고 되돌리며, 같은 값이면 false다', () async {
      final id = await addTask();
      expect(_ok(await repository.setUrgent(id, true, now: now)), isTrue);
      expect((await taskById(id))!.urgent, isTrue);
      expect(_ok(await repository.setUrgent(id, true, now: now)), isFalse);
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.urgent, isFalse);
    });

    test('다른 일 미루기는 다시 놓는 날을 적고 시작 전 확정 블록을 지우며 한 번에 되돌린다', () async {
      final id = await addTask();
      final done = await addBlock(
        id,
        now.subtract(const Duration(hours: 3)),
        status: PlanBlockStatus.done,
      );
      final upcoming = await addBlock(id, now.add(const Duration(hours: 2)));
      expect(
        _ok(await repository.deferTask(id, untilDate: '2026-11-18', now: now)),
        isTrue,
      );
      expect((await taskById(id))!.deferredUntil, '2026-11-18');
      expect(await blockIds(), {done});
      expect(
        _ok(await repository.deferTask(id, untilDate: '2026-11-19', now: now)),
        isFalse,
      );
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.deferredUntil, isNull);
      expect(await blockIds(), {done, upcoming});
    });
  });

  group('남은 시간과 하는 중인 블록', () {
    test('남은 시간을 예상에 더하고 되돌리며, 0 이하는 ArgumentError다', () async {
      final id = await addTask();
      expect(_ok(await repository.addExtraMin(id, 30, now: now)), isTrue);
      expect(_ok(await repository.addExtraMin(id, 60, now: now)), isTrue);
      expect((await taskById(id))!.extraMin, 90);
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.extraMin, 30);
      expect(_ok(await repository.addExtraMin(999, 30, now: now)), isFalse);
      expect(
        () => repository.addExtraMin(id, 0, now: now),
        throwsArgumentError,
      );
    });

    test('블록 도중에 끝내면 하는 중인 블록을 지금까지로 줄여 완료로 두고, 되돌리면 되살린다', () async {
      final id = await addTask();
      final running = await addBlock(
        id,
        now.subtract(const Duration(minutes: 30)),
      );
      expect(_ok(await repository.complete(id, now: now)), isTrue);
      final block = await (db.select(
        db.planBlocks,
      )..where((b) => b.id.equals(running))).getSingle();
      expect(block.endAt, now);
      expect(block.status, PlanBlockStatus.done);
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      final back = await (db.select(
        db.planBlocks,
      )..where((b) => b.id.equals(running))).getSingle();
      expect(back.status, PlanBlockStatus.confirmed);
      expect(back.endAt.isAfter(now), isTrue);
    });
  });

  group('끝내기', () {
    test('끝낸 시각을 적고 아직 시작하지 않은 확정 블록만 지우며, 되돌리면 모두 되살린다', () async {
      final id = await addTask();
      final past = await addBlock(id, now.subtract(const Duration(hours: 3)));
      final running = await addBlock(
        id,
        now.subtract(const Duration(minutes: 30)),
      );
      final upcoming = await addBlock(id, now.add(const Duration(hours: 2)));
      final suggested = await addBlock(
        id,
        now.add(const Duration(hours: 4)),
        status: PlanBlockStatus.suggested,
      );

      expect(_ok(await repository.complete(id, now: now)), isTrue);

      final done = (await taskById(id))!;
      expect(done.status, TaskStatus.done);
      expect(done.completedAt, now);
      expect(await blockIds(), {past, running, suggested});

      expect(_ok(await undo.undoLast(now: now)), isTrue);
      final reverted = (await taskById(id))!;
      expect(reverted.status, TaskStatus.todo);
      expect(reverted.completedAt, isNull);
      expect(await blockIds(), {past, running, upcoming, suggested});
    });

    test('되돌릴 때 그사이 동기화가 바꾼 복사 열은 그대로 둔다', () async {
      final courseId = await addCourse('자료구조');
      await addLmsItem(courseId);
      final id = await addTask(title: '과제1', lmsKey: key);
      expect(_ok(await repository.complete(id, now: now)), isTrue);
      // 동기화가 제목을 다시 복사한다.
      await (db.update(db.tasks)..where((t) => t.id.equals(id))).write(
        const TasksCompanion(title: Value('과제1 (수정)')),
      );

      expect(_ok(await undo.undoLast(now: now)), isTrue);
      final task = (await taskById(id))!;
      expect(task.status, TaskStatus.todo);
      expect(task.title, '과제1 (수정)');
    });

    test('끝낸 일·숨긴 일·없는 할 일은 false이고 기록을 남기지 않는다', () async {
      final done = await addTask(status: TaskStatus.done);
      final hidden = await addTask(status: TaskStatus.hidden);
      expect(_ok(await repository.complete(done, now: now)), isFalse);
      expect(_ok(await repository.complete(hidden, now: now)), isFalse);
      expect(_ok(await repository.complete(999, now: now)), isFalse);
      expect(await db.select(db.undoLog).getSingleOrNull(), isNull);
    });

    test('다시 남은 일로 돌리면 끝낸 시각과 걸린 시간을 지우고, 되돌리면 끝낸 상태로 돌아간다', () async {
      final id = await addTask();
      expect(_ok(await repository.complete(id, now: now)), isTrue);
      expect(_ok(await repository.setActualMin(id, 40, now: now)), isTrue);
      final later = now.add(const Duration(minutes: 1));
      expect(_ok(await repository.reopen(id, now: later)), isTrue);
      final reopened = (await taskById(id))!;
      expect(reopened.status, TaskStatus.todo);
      expect(reopened.completedAt, isNull);
      expect(reopened.actualMin, isNull);
      expect(reopened.actualAt, isNull);
      expect(_ok(await repository.reopen(id, now: later)), isFalse);

      expect(_ok(await undo.undoLast(now: later)), isTrue);
      final task = (await taskById(id))!;
      expect(task.status, TaskStatus.done);
      expect(task.completedAt, now);
      expect(task.actualMin, 40);
    });
  });

  group("'얼마나 걸렸어요?'", () {
    test('걸린 시간을 적고 되돌리면 지우며, 0 이하는 ArgumentError다', () async {
      final id = await addTask(status: TaskStatus.done);
      expect(_ok(await repository.setActualMin(id, 75, now: now)), isTrue);
      expect((await taskById(id))!.actualMin, 75);
      expect((await taskById(id))!.actualAt, now);
      expect(_ok(await repository.setActualMin(999, 30, now: now)), isFalse);

      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.actualMin, isNull);
      expect((await taskById(id))!.actualAt, isNull);
      expect(
        () => repository.setActualMin(id, 0, now: now),
        throwsArgumentError,
      );
    });
  });

  group('예상 시간 신호', () {
    test('끝낸 할 일의 걸린 시간으로 보정 계수와 과목·종류 가운데 값을 실어 준다', () async {
      final courseId = await addCourse('자료구조');
      Future<void> done(int said, int actual) async {
        final id = await addTask(courseId: courseId, status: TaskStatus.done);
        await repository.setEstimate(id, said, now: now);
        await repository.setActualMin(id, actual, now: now);
      }

      await done(60, 90);
      await done(60, 78);
      await done(100, 130);
      final open = await addTask(courseId: courseId);
      final entry = _ok(await TaskRepository(db, clock: FixedClock(now)).read())
          .firstWhere((e) => e.task.id == open);
      expect(entry.signals.factorTenths, 13);
      expect(entry.signals.factorRecords, 3);
      expect(
        entry.signals.history[(courseId, TaskKind.assignment)],
        const PairHistory(minutes: 90, count: 3),
      );
    });

    test("'말한 값으로 두기'를 정하고 되돌리며, 같은 값·없는 할 일은 false다", () async {
      final id = await addTask();
      expect(
        _ok(await repository.setEstimateExact(id, true, now: now)),
        isTrue,
      );
      expect((await taskById(id))!.estimateExact, isTrue);
      expect(
        _ok(await repository.setEstimateExact(id, true, now: now)),
        isFalse,
      );
      expect(
        _ok(await repository.setEstimateExact(999, true, now: now)),
        isFalse,
      );
      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.estimateExact, isFalse);
    });
  });

  group("끝낸 뒤 '얼마나 걸렸어요?'", () {
    test('걸린 시간을 끝내기 기록에 담아 함께 되돌리고, 기록 시각을 옮긴다', () async {
      final id = await addTask();
      final upcoming = await addBlock(id, now.add(const Duration(hours: 2)));
      expect(_ok(await repository.complete(id, now: now)), isTrue);
      // 시트에서 고르는 데 9초가 걸렸다.
      final picked = now.add(const Duration(seconds: 9));
      expect(
        _ok(
          await repository.recordTook(
            id,
            minutes: 90,
            completed: UndoMark('tasks', now),
            now: picked,
          ),
        ),
        isTrue,
      );
      expect((await taskById(id))!.actualMin, 90);

      // 끝낸 때부터는 10초가 넘었어도 고른 때부터 10초 안이면 되돌린다.
      final later = picked.add(const Duration(seconds: 8));
      expect(_ok(await undo.undoLast(now: later)), isTrue);
      final task = (await taskById(id))!;
      expect(task.status, TaskStatus.todo);
      expect(task.completedAt, isNull);
      expect(task.actualMin, isNull);
      expect(await blockIds(), {upcoming});
    });

    test('같은 끝내기에 두 번 적어도 되돌리면 끝내기 전 값으로 돌아간다', () async {
      final id = await addTask();
      expect(_ok(await repository.complete(id, now: now)), isTrue);
      final first = now.add(const Duration(seconds: 2));
      expect(
        _ok(
          await repository.recordTook(
            id,
            minutes: 30,
            completed: UndoMark('tasks', now),
            now: first,
          ),
        ),
        isTrue,
      );
      final second = first.add(const Duration(seconds: 2));
      expect(
        _ok(
          await repository.recordTook(
            id,
            minutes: 60,
            completed: UndoMark('tasks', first),
            now: second,
          ),
        ),
        isTrue,
      );
      expect((await taskById(id))!.actualMin, 60);

      expect(_ok(await undo.undoLast(now: second)), isTrue);
      final task = (await taskById(id))!;
      expect(task.actualMin, isNull);
      expect(task.status, TaskStatus.todo);
    });

    test('건너뛰면 걸린 시간은 그대로 두고 기록 시각만 옮긴다', () async {
      final id = await addTask();
      expect(_ok(await repository.complete(id, now: now)), isTrue);
      final skipped = now.add(const Duration(seconds: 30));
      expect(
        _ok(
          await repository.recordTook(
            id,
            completed: UndoMark('tasks', now),
            now: skipped,
          ),
        ),
        isTrue,
      );
      expect((await taskById(id))!.actualMin, isNull);
      expect(
        _ok(await undo.undoLast(now: skipped.add(const Duration(seconds: 5)))),
        isTrue,
      );
      expect((await taskById(id))!.status, TaskStatus.todo);
    });

    test('그사이 다른 동작을 했으면 걸린 시간만 따로 기록한다', () async {
      final id = await addTask();
      final other = await addTask(title: '다른 일');
      expect(_ok(await repository.complete(id, now: now)), isTrue);
      final next = now.add(const Duration(seconds: 1));
      expect(_ok(await repository.complete(other, now: next)), isTrue);
      expect(
        _ok(
          await repository.recordTook(
            id,
            minutes: 30,
            completed: UndoMark('tasks', now),
            now: next,
          ),
        ),
        isFalse,
      );
      expect((await taskById(id))!.actualMin, 30);

      expect(_ok(await undo.undoLast(now: next)), isTrue);
      final task = (await taskById(id))!;
      expect(task.actualMin, isNull);
      expect(task.status, TaskStatus.done);
      expect((await taskById(other))!.status, TaskStatus.done);
    });

    test('없는 할 일은 false이고, 0 이하는 ArgumentError다', () async {
      expect(
        _ok(
          await repository.recordTook(
            999,
            minutes: 30,
            completed: UndoMark('tasks', now),
            now: now,
          ),
        ),
        isFalse,
      );
      expect(
        () => repository.recordTook(
          1,
          minutes: 0,
          completed: UndoMark('tasks', now),
          now: now,
        ),
        throwsArgumentError,
      );
    });
  });

  group('지우기', () {
    test('LMS 할 일은 숨기고 아직 시작하지 않은 확정 블록만 지우며, 되돌리면 되살린다', () async {
      final courseId = await addCourse('자료구조');
      await addLmsItem(courseId);
      final id = await addTask(lmsKey: key);
      final past = await addBlock(id, now.subtract(const Duration(hours: 3)));
      final upcoming = await addBlock(id, now.add(const Duration(hours: 2)));

      expect(_ok(await repository.remove(id, now: now)), isTrue);
      expect((await taskById(id))!.status, TaskStatus.hidden);
      expect(await blockIds(), {past});
      expect(_ok(await repository.remove(id, now: now)), isFalse);

      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.status, TaskStatus.todo);
      expect(await blockIds(), {past, upcoming});
    });

    test('직접 넣은 할 일은 그 블록과 함께 지우고, 되돌리면 할 일과 블록을 되살린다', () async {
      final id = await addTask(title: '보고서');
      final other = await addTask(title: '다른 일');
      final past = await addBlock(id, now.subtract(const Duration(hours: 3)));
      final upcoming = await addBlock(id, now.add(const Duration(hours: 2)));
      final keep = await addBlock(other, now.add(const Duration(hours: 5)));

      expect(_ok(await repository.remove(id, now: now)), isTrue);
      expect(await taskById(id), isNull);
      expect(await blockIds(), {keep});

      expect(_ok(await undo.undoLast(now: now)), isTrue);
      expect((await taskById(id))!.title, '보고서');
      expect(await blockIds(), {past, upcoming, keep});
    });
  });

  test('닫힌 DB에서는 Err(StorageError)다', () async {
    final closed = AppDatabase.memory();
    await closed.customSelect('SELECT 1').get();
    await closed.close();
    final result = await TaskRepository(closed).complete(1, now: now);
    expect(result, isA<Err<bool>>());
    expect((result as Err).error, isA<StorageError>());
  });
}

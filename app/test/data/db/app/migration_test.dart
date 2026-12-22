// 폰 DB 스키마와 마이그레이션 테스트. docs/architecture.md '폰 DB'.
//
// `drift_schemas/app/`의 스냅샷(`drift_schema_v<N>.json`)과 그것으로 만든 도우미(`generated/`)로, 지금 코드가 만드는 표·인덱스가
// 지금 버전의 스냅샷과 같은지, 옛 버전 스냅샷의 파일을 지금 앱으로 열면(마이그레이션) 지금 버전의 스냅샷과 같아지는지 본다.
// 버전을 올린 단계마다 옛 판에 넣은 행이 새 판에서 그대로 읽히는지도 본다(데이터 유지).
//
// 표나 인덱스를 바꾸면 `schemaVersion`을 올리고 레포 루트의 `make db-schema`로 스냅샷과 도우미를 만들어 같은 PR에 넣는다.
// 이 파일과 `generated/`는 `lib/`의 원본이 없어 '원본과 같은 경로' 규칙의 예외다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('스냅샷의 마지막 버전이 지금 schemaVersion이다', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    expect(GeneratedHelper.versions.last, db.schemaVersion);
  });

  test('새로 만든 파일의 표·인덱스는 지금 버전의 스냅샷과 같다', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
  });

  for (final from in GeneratedHelper.versions) {
    test('v$from 스냅샷의 파일을 지금 앱으로 열면 지금 버전의 스냅샷과 같다', () async {
      final db = AppDatabase(await verifier.startAt(from));
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, db.schemaVersion);
    });
  }

  test('v1의 과목·할 일·블록은 v2에서 그대로이고 새 열은 기본값이다', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase
      ..execute("INSERT INTO courses (id, name) VALUES (1, '자료구조')")
      ..execute(
        'INSERT INTO tasks (id, title, kind, due_at, due_time_unknown, '
        'estimate_min, spent_min, status, course_id, source, completed_at, '
        'actual_min) VALUES '
        "(7, '과제 1', 'assignment', '2026-11-20T14:59:00.000Z', 0, 90, 30, "
        "'done', 1, 'ai', '2026-11-20T10:00:00.000Z', 120)",
      )
      ..execute(
        'INSERT INTO plan_blocks (id, task_id, start_at, end_at, status, source) '
        "VALUES (3, 7, '2026-11-19T06:00:00.000Z', "
        "'2026-11-19T07:00:00.000Z', 'done', 'auto')",
      );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 2);

    final course = await db.select(db.courses).getSingle();
    expect(course.name, '자료구조');
    expect(course.importance, isNull);

    final task = await db.select(db.tasks).getSingle();
    expect(task.id, 7);
    expect(task.title, '과제 1');
    expect(task.kind, TaskKind.assignment);
    expect(task.estimateMin, 90);
    expect(task.spentMin, 30);
    expect(task.status, TaskStatus.done);
    expect(task.courseId, 1);
    expect(task.actualMin, 120);
    expect(task.completedAt, DateTime(2026, 11, 20, 19));
    expect(task.importance, isNull);
    expect(task.difficulty, isNull);
    expect(task.estimateExact, isFalse);
    expect(task.extraMin, isNull);
    expect(task.urgent, isFalse);
    expect(task.actualAt, isNull);

    final block = await db.select(db.planBlocks).getSingle();
    expect(block.taskId, 7);
    expect(block.status, PlanBlockStatus.done);

    expect(await db.select(db.taskLevelDefaults).get(), isEmpty);
    final id = await db
        .into(db.taskLevelDefaults)
        .insert(
          TaskLevelDefaultsCompanion.insert(
            courseId: 1,
            kind: TaskKind.assignment,
            importance: const Value(TaskLevel.high),
            sinceTaskId: 7,
            updatedAt: DateTime(2026, 12, 3, 9),
          ),
        );
    final saved = await (db.select(
      db.taskLevelDefaults,
    )..where((row) => row.id.equals(id))).getSingle();
    expect(saved.importance, TaskLevel.high);
    expect(saved.difficulty, isNull);
  });

  test('v2의 할 일은 v3에서 그대로이고 주 고정 표는 비어 있다', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase.execute(
      'INSERT INTO tasks (id, title, kind, due_time_unknown, status, importance, '
      "urgent) VALUES (3, '보고서', 'assignment', 0, 'todo', 'high', 1)",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 3);
    final task = await db.select(db.tasks).getSingle();
    expect(task.importance, TaskLevel.high);
    expect(task.urgent, isTrue);
    expect(await db.select(db.weekPins).get(), isEmpty);
  });

  test('v3의 주 고정은 v4에서 그대로이고 알림·쉬는 시간 표는 비어 있다', () async {
    final schema = await verifier.schemaAt(3);
    schema.rawDatabase.execute(
      'INSERT INTO week_pins (week_start, task_id, include, created_at) '
      "VALUES ('2026-12-07', 4, 1, '2026-12-07T01:00:00.000Z')",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 4);
    expect((await db.select(db.weekPins).getSingle()).taskId, 4);
    expect(await db.select(db.homeNotices).get(), isEmpty);
    expect(await db.select(db.restMarks).get(), isEmpty);
  });

  test('v4의 일정은 v5에서 그대로이고 여가 표시는 고르지 않은 것이다', () async {
    final schema = await verifier.schemaAt(4);
    schema.rawDatabase.execute(
      'INSERT INTO events (id, title, start_at, end_at, all_day, source) '
      "VALUES (2, '동아리', '2026-12-12T09:00:00.000Z', "
      "'2026-12-12T11:00:00.000Z', 0, 'manual')",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 5);
    final event = await db.select(db.events).getSingle();
    expect(event.title, '동아리');
    expect(event.startAt, DateTime(2026, 12, 12, 18));
    expect(event.leisure, isNull);
  });
}

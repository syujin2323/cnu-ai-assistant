// 주간 리스트 고정 저장소 테스트.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/undo_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/week_pin_repository.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

T _ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final error) => fail('$error'),
};

void main() {
  late AppDatabase db;
  late WeekPinRepository repository;
  late UndoRepository undo;
  final now = DateTime(2026, 12, 7, 10);
  const week = '2026-12-07';

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    db = AppDatabase.memory();
    repository = WeekPinRepository(db);
    undo = UndoRepository(db);
  });

  tearDown(() => db.close());

  test('넣기·빼기·풀기를 적고 그 주의 것만 읽으며, 같은 값이면 false다', () async {
    expect(_ok(await repository.set(week, 1, true, now: now)), isTrue);
    expect(_ok(await repository.set(week, 2, false, now: now)), isTrue);
    expect(_ok(await repository.set('2026-12-14', 3, true, now: now)), isTrue);
    expect(_ok(await repository.read(week)), {1: true, 2: false});
    expect(_ok(await repository.set(week, 1, true, now: now)), isFalse);

    expect(_ok(await repository.set(week, 1, false, now: now)), isTrue);
    expect(_ok(await repository.set(week, 2, null, now: now)), isTrue);
    expect(_ok(await repository.read(week)), {1: false});
    expect(_ok(await repository.set(week, 9, null, now: now)), isFalse);
  });

  test('되돌리면 직전으로 돌아간다', () async {
    await repository.set(week, 1, true, now: now);
    expect(_ok(await undo.undoLast(now: now)), isTrue);
    expect(_ok(await repository.read(week)), isEmpty);

    await repository.set(week, 1, true, now: now);
    await repository.set(week, 1, null, now: now);
    expect(_ok(await undo.undoLast(now: now)), isTrue);
    expect(_ok(await repository.read(week)), {1: true});
  });

  test('바뀌면 다시 읽는다', () async {
    final stream = repository.watch(week);
    final first = stream.first;
    expect(await first, isEmpty);
    await repository.set(week, 4, true, now: now);
    expect(await repository.watch(week).first, {4: true});
  });
}

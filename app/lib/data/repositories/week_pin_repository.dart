// 주간 리스트에 넣거나 뺀 할 일(`week_pins` 표). docs/decisions.md 2026-12-03 '주간 리스트는 앱을 열 때와 데이터가
// 바뀔 때 놓아 보고 뽑는다'.
//
// 넣기·빼기는 그 주가 끝날 때까지 자동 선정이 바꾸지 않는 '고정'이다. 한 동작의 쓰기와 되돌리기 기록은 한
// 트랜잭션이다. 폰 DB를 읽거나 쓰지 못하면 [StorageError]를 담은 [Err]다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/guard_storage.dart';
import 'package:cnu_ai_assistant/data/repositories/undo_repository.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/week_pin.dart';
import 'package:cnu_ai_assistant/domain/models/undo_log_entry.dart';
import 'package:drift/drift.dart';

/// 주간 리스트 고정 저장소.
class WeekPinRepository {
  WeekPinRepository(this._db);

  final AppDatabase _db;

  static const _table = 'week_pins';

  /// [weekStart](`YYYY-MM-DD`, 그 주 월요일)의 고정(할 일 id → 넣음 true·뺌 false)을 지금 읽고 바뀔 때마다 다시 읽는다.
  Stream<Map<int, bool>> watch(String weekStart) =>
      _query(weekStart).watch().map(_toMap);

  /// [watch]와 같은 값을 한 번 읽는다.
  Future<Result<Map<int, bool>>> read(String weekStart) => guardStorage(
    'weekPins.read',
    () async => _toMap(await _query(weekStart).get()),
  );

  /// [weekStart] 주에 할 일 [taskId]를 넣거나([include] true) 뺀다(false). [include]가 null이면 고정을 푼다. 값이
  /// 같으면 false이고 기록을 남기지 않는다(10초 되돌리기).
  Future<Result<bool>> set(
    String weekStart,
    int taskId,
    bool? include, {
    required DateTime now,
  }) => guardStorage(
    'weekPins.set',
    () => _db.transaction(() async {
      final existing =
          await (_db.select(_db.weekPins)..where(
                (p) => p.weekStart.equals(weekStart) & p.taskId.equals(taskId),
              ))
              .getSingleOrNull();
      if (existing?.include == include) return false;
      final undo = UndoRecorder(_db);
      if (existing != null) {
        await undo.before(_table, existing.id);
        if (include == null) {
          await (_db.delete(
            _db.weekPins,
          )..where((p) => p.id.equals(existing.id))).go();
        } else {
          await (_db.update(_db.weekPins)
                ..where((p) => p.id.equals(existing.id)))
              .write(WeekPinsCompanion(include: Value(include)));
        }
      } else {
        final id = await _db
            .into(_db.weekPins)
            .insert(
              WeekPinsCompanion.insert(
                weekStart: weekStart,
                taskId: taskId,
                include: include!,
                createdAt: now,
              ),
            );
        undo.inserted(_table, id);
      }
      await undo.write(
        table: _table,
        action: existing == null
            ? UndoAction.insert
            : include == null
            ? UndoAction.delete
            : UndoAction.update,
        now: now,
      );
      return true;
    }),
  );

  SimpleSelectStatement<$WeekPinsTable, WeekPin> _query(String weekStart) =>
      _db.select(_db.weekPins)..where((p) => p.weekStart.equals(weekStart));

  static Map<int, bool> _toMap(List<WeekPin> pins) => {
    for (final pin in pins) pin.taskId: pin.include,
  };
}

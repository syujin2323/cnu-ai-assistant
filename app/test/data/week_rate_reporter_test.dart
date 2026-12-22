// 지난주 지킨 비율 보내기 테스트. docs/architecture.md '앱과 서버 사이 약속 (API)'의 주간 비율.
//
// 지금은 2026-11-19(목) 10:00이고 하루 경계는 04:00이다. 이번 주 월요일은 11/16, 지난주 월요일은 11/9다. 지난주에
// 마감인 할 일은 둘이고 하나를 끝냈다(50%). 이번 주 마감인 할 일은 세지 않는다.

import 'dart:async';

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/data/week_rate_reporter.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

class _FixedClock extends Clock {
  const _FixedClock(this.at);

  final DateTime at;

  @override
  DateTime now() => at;
}

/// 보낸 주와 비율을 모으고, [fails]면 실패를 돌려준다. [gate]가 있으면 열릴 때까지 기다린다.
class _Server {
  final sent = <(DateTime, int)>[];
  bool fails = false;
  Completer<void>? gate;

  Future<Result<void>> send({
    required DateTime week,
    required int percent,
  }) async {
    sent.add((week, percent));
    await gate?.future;
    return fails ? const Err(ApiError(null, 'timeout')) : const Ok(null);
  }
}

void main() {
  late AppDatabase db;
  late _Server server;
  var demo = false;

  WeekRateReporter reporter() => WeekRateReporter(
    realDb: db,
    send: server.send,
    clock: _FixedClock(DateTime(2026, 11, 19, 10)),
    isDemo: () => demo,
  );

  Future<AppSettings> settings() async =>
      (await SettingsRepository(db).read() as Ok<AppSettings>).value;

  Future<void> task(DateTime dueAt, TaskStatus status) => db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: '과제',
          kind: TaskKind.assignment,
          dueAt: Value(dueAt),
          dueTimeUnknown: false,
          status: status,
        ),
      );

  setUp(() async {
    db = AppDatabase.memory();
    server = _Server();
    demo = false;
    await task(DateTime(2026, 11, 10, 23, 59), TaskStatus.done);
    await task(DateTime(2026, 11, 15, 23, 59), TaskStatus.todo);
    await task(DateTime(2026, 11, 18, 23, 59), TaskStatus.done);
  });
  tearDown(() => db.close());

  test('지난주 비율을 한 번만 보내고, 보내기 전에 보낸 주를 적는다', () async {
    server.gate = Completer<void>();
    final first = reporter();
    final runs = [first.run(), first.run()];
    await pumpEventQueue();
    // 보내는 동안 이미 적혀 있다(닿았는지 모르는 보고를 다시 보내지 않게).
    expect((await settings()).weekRateSentFor, '2026-11-09');
    server.gate!.complete();
    await Future.wait(runs);
    await reporter().run();

    expect(server.sent, [(DateTime(2026, 11, 9), 50)]);
  });

  test('보내다 실패한 주는 다시 보내지 않는다', () async {
    server.fails = true;
    await reporter().run();
    await reporter().run();
    expect(server.sent, hasLength(1));
    expect((await settings()).weekRateSentFor, '2026-11-09');
  });

  test('지표를 껐거나 데모 모드거나 지난주 마감이 없으면 적지도 보내지도 않는다', () async {
    await SettingsRepository(db).write(SettingKeys.metricsEnabled, false);
    await reporter().run();

    await SettingsRepository(db).write(SettingKeys.metricsEnabled, true);
    demo = true;
    await reporter().run();

    demo = false;
    await db.delete(db.tasks).go();
    await reporter().run();

    expect(server.sent, isEmpty);
    expect((await settings()).weekRateSentFor, isNull);
  });
}

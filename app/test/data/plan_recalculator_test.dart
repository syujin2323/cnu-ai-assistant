// 재계산 서비스 테스트. docs/architecture.md '도메인 기본값과 배치 엔진' 4–5단계.
//
// 데모 시드로 연 폰 DB에서 계산해, 제안을 바꿔 끼우고 다시 돌리면 바뀌는 것이 없는지, 다음에 깰 때를 맞게
// 고르는지 본다.

import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/demo/demo_seed.dart';
import 'package:cnu_ai_assistant/data/plan_recalculator.dart';
import 'package:cnu_ai_assistant/data/repositories/home_notice_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/plan_apply_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/rules_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/schedule_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/week_pin_repository.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart' show TestClock;

T _ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final error) => fail('$error'),
};

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  // 2026-11-13(금) 09:00에 데모 시드를 넣는다. 오늘 확정 블록은 13:00–13:30이다.
  final seededAt = DateTime(2026, 11, 13, 9);

  Future<(AppDatabase, PlanRecalculator, TestClock)> open() async {
    final clock = TestClock(seededAt);
    final db = AppDatabase(
      NativeDatabase.memory(),
      demoSeeder: seedDemo,
      clock: clock,
    );
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    return (
      db,
      PlanRecalculator(
        schedule: ScheduleRepository(db),
        tasks: TaskRepository(db),
        rules: RulesRepository(db),
        settings: SettingsRepository(db),
        apply: PlanApplyRepository(db),
        weekPins: WeekPinRepository(db),
        notices: HomeNoticeRepository(db),
        clock: clock,
      ),
      clock,
    );
  }

  test('계산한 제안을 폰 DB에 바꿔 끼우고, 다시 계산하면 바뀌는 것이 없다', () async {
    final (db, recalculator, _) = await open();
    final first = _ok(await recalculator.recalculate());
    expect(first.changed, isTrue);
    final suggested = await (db.select(
      db.planBlocks,
    )..where((b) => b.status.equalsValue(PlanBlockStatus.suggested))).get();
    expect(
      {for (final b in suggested) (b.taskId, b.startAt, b.endAt)},
      {for (final b in first.result.blocks) (b.taskId, b.startAt, b.endAt)},
    );
    expect(first.result.shortages, isEmpty);
    expect(first.result.ranked, isNotEmpty);

    final second = _ok(await recalculator.recalculate());
    expect(second.changed, isFalse);
  });

  test('다음에 깰 때는 15분 뒤, 확정 블록의 놓침 판정, 논리적 하루의 끝 가운데 가장 이른 때다', () async {
    final (_, recalculator, clock) = await open();
    expect(
      _ok(await recalculator.recalculate()).nextWake,
      seededAt.add(PlanRecalculator.recheckEvery),
    );
    // 오늘 확정 블록(13:00–13:30)은 14:00에 놓침이 된다.
    clock.current = DateTime(2026, 11, 13, 13, 50);
    expect(
      _ok(await recalculator.recalculate()).nextWake,
      DateTime(2026, 11, 13, 14),
    );
    // 하루 경계 04:00 직전에는 하루 끝에 깬다.
    clock.current = DateTime(2026, 11, 14, 3, 55);
    expect(
      _ok(await recalculator.recalculate()).nextWake,
      DateTime(2026, 11, 14, 4),
    );
  });

  test('남은 할 일이 마감 48시간 안에 드는 때에도 깬다', () async {
    final (db, recalculator, clock) = await open();
    final due = DateTime(2026, 11, 16, 12);
    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            title: '보고서',
            kind: TaskKind.assignment,
            dueAt: Value(due),
            dueTimeUnknown: false,
            status: TaskStatus.todo,
          ),
        );
    clock.current = DateTime(2026, 11, 14, 11, 50);
    expect(
      _ok(await recalculator.recalculate()).nextWake,
      DateTime(2026, 11, 14, 12),
    );
  });

  test('놓침 판정 시각이 지나면 확정 블록을 놓침으로 바꾼다', () async {
    final (db, recalculator, clock) = await open();
    clock.current = DateTime(2026, 11, 13, 14);
    expect(_ok(await recalculator.recalculate()).changed, isTrue);
    final quiz = await (db.select(
      db.planBlocks,
    )..where((b) => b.source.equalsValue(BlockSource.manual))).getSingle();
    expect(quiz.status, PlanBlockStatus.missed);
  });

  test('주간 넣기를 저장하지 않고 미리 계산해 넣기 전후의 주간 리스트를 돌려준다(C-5)', () async {
    final (db, recalculator, _) = await open();
    final first = _ok(await recalculator.recalculate()).result.week!;
    // 이번 주 리스트의 할 일 하나를 빼 두고 다시 계산한 뒤, 넣기를 미리 계산해 본다.
    final taskId = first.entries.last.taskId;
    _ok(
      await WeekPinRepository(db)
          .set('2026-11-09', taskId, false, now: seededAt),
    );
    final before = _ok(await recalculator.recalculate()).result.week!;
    expect(before.entries.map((e) => e.taskId), isNot(contains(taskId)));
    Future<Set<(int, bool?)>> pins() async => {
      for (final pin in await db.select(db.weekPins).get())
        (pin.taskId, pin.include),
    };
    final pinsBefore = await pins();

    final preview = _ok(await recalculator.previewWeekPin(taskId, true))!;
    expect(
      preview.before.entries.map((e) => e.taskId),
      before.entries.map((e) => e.taskId),
    );
    expect(preview.after.entries.map((e) => e.taskId), contains(taskId));
    // 빼기 확인 카드의 미루면 과부하(M-6)에 쓰는 날마다 배치량도 함께 낸다.
    expect(preview.beforeDays, isNotEmpty);
    expect(
      preview.afterDays.map((d) => d.date),
      preview.beforeDays.map((d) => d.date),
    );
    // 저장하지 않는다.
    expect(await pins(), pinsBefore);
  });

  test('블록 옮기기를 저장하지 않고 미리 계산해 날마다 배치량을 돌려준다(M-6)', () async {
    final (db, recalculator, _) = await open();
    _ok(await recalculator.recalculate());
    final block =
        await (db.select(db.planBlocks)
              ..where((b) => b.status.equalsValue(PlanBlockStatus.confirmed))
              ..where((b) => b.startAt.equalsValue(DateTime(2026, 11, 13, 13))))
            .getSingle();
    // 월요일(11-16)에 하루 최대 공부량(데모 규칙 4시간)만큼 확정 블록을 둔다.
    await db
        .into(db.planBlocks)
        .insert(
          PlanBlocksCompanion.insert(
            taskId: block.taskId,
            startAt: DateTime(2026, 11, 16, 19),
            endAt: DateTime(2026, 11, 16, 23),
            status: PlanBlockStatus.confirmed,
            source: BlockSource.manual,
          ),
        );
    _ok(await recalculator.recalculate());
    Future<List<(int, PlanBlockStatus, DateTime, DateTime)>> rows() async => [
      for (final b in await db.select(db.planBlocks).get())
        (b.id, b.status, b.startAt, b.endAt),
    ];
    final rowsBefore = await rows();

    final preview = _ok(
      await recalculator.previewMoves(block.id, [
        TimeSpan(block.startAt, block.endAt),
        TimeSpan(DateTime(2026, 11, 16, 10), DateTime(2026, 11, 16, 10, 30)),
      ]),
    )!;
    expect(preview.after, hasLength(2));
    // 제자리로 옮겨 보면 바뀌는 것이 없다.
    expect(preview.after.first, preview.before);
    final monday = preview.after.last.singleWhere(
      (d) => d.date == DateTime(2026, 11, 16),
    );
    expect((monday.plannedMin, monday.limitMin), (270, 240));
    expect(
      deferOverloadText(
        action: DeferAction.move,
        before: preview.before,
        after: preview.after.last,
        now: seededAt,
        dayBoundaryMin: Defaults.dayBoundaryMin,
      ),
      '옮기면 월요일 계획이 4시간 30분이 돼요.',
    );
    // 저장하지 않는다.
    expect(await rows(), rowsBefore);
  });

  test('닫힌 DB에서는 Err(StorageError)다', () async {
    final (db, recalculator, _) = await open();
    await db.close();
    final result = await recalculator.recalculate();
    expect(result, isA<Err<PlanRun>>());
    expect((result as Err).error, isA<StorageError>());
  });

  test('시작 전 확정 블록과 겹치는 일정이 들어오면 블록을 빼고 02 홈 알림을 만든다', () async {
    final (db, recalculator, _) = await open();
    final taskId = await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            title: '보고서',
            kind: TaskKind.personal,
            dueAt: Value(DateTime(2026, 11, 20, 23)),
            dueTimeUnknown: false,
            status: TaskStatus.todo,
          ),
        );
    final blockId = await db
        .into(db.planBlocks)
        .insert(
          PlanBlocksCompanion.insert(
            taskId: taskId,
            startAt: DateTime(2026, 11, 14, 15),
            endAt: DateTime(2026, 11, 14, 16),
            status: PlanBlockStatus.confirmed,
            source: BlockSource.manual,
          ),
        );
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            title: '동아리 회의',
            startAt: DateTime(2026, 11, 14, 15, 30),
            endAt: DateTime(2026, 11, 14, 17),
            allDay: false,
            source: EventSource.manual,
          ),
        );
    expect(_ok(await recalculator.recalculate()).changed, isTrue);
    expect(
      await (db.select(
        db.planBlocks,
      )..where((b) => b.id.equals(blockId))).getSingleOrNull(),
      isNull,
    );
    final notice = (await db.select(db.homeNotices).get()).singleWhere(
      (n) => n.kind == HomeNoticeKind.eventOverlap,
    );
    expect(notice.title, '동아리 회의');
    expect(notice.taskId, taskId);
  });
}

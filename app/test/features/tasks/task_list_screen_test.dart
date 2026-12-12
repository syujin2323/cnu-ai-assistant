// 03 할 일 화면 테스트. docs/screens.md '03 할 일'.

import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/rules_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/task_took.dart';
import 'package:cnu_ai_assistant/lms/lms_config.dart';
import 'package:cnu_ai_assistant/features/assistant/assistant_screen.dart';
import 'package:cnu_ai_assistant/design/widgets/block_sheet.dart';
import 'package:cnu_ai_assistant/design/widgets/lms_status_line.dart';
import 'package:cnu_ai_assistant/features/lms_connect/relogin_screen.dart';
import 'package:cnu_ai_assistant/features/tasks/task_list_screen.dart';
import 'package:cnu_ai_assistant/features/tasks/widgets/task_sheet.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// 2026-11-16(월) 10:00.
final _now = DateTime(2026, 11, 16, 10);

DateTime _at(int day, [int hour = 23, int minute = 59]) =>
    DateTime(2026, 11, day, hour, minute);

/// LMS 할 일 하나를 넣는다(원본과 할 일).
Future<int> _lmsTask(
  AppDatabase db,
  String title, {
  required int course,
  required String courseName,
  DateTime? due,
  TaskKind kind = TaskKind.assignment,
}) async {
  final key = 'k:$title';
  await db
      .into(db.lmsItems)
      .insert(
        LmsItemsCompanion.insert(
          remoteKey: key,
          courseId: course,
          courseName: courseName,
          title: title,
          kind: LmsItemKind.values.byName(kind.name),
          dueAt: Value(due),
          dueTimeUnknown: false,
          firstSeenAt: _now,
          lastSeenAt: _now,
          missCount: 0,
          contentHash: key,
        ),
      );
  return db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: title,
          kind: kind,
          dueAt: Value(due),
          dueTimeUnknown: false,
          status: TaskStatus.todo,
          lmsKey: Value(key),
        ),
      );
}

/// 개인 할 일 하나를 넣는다.
Future<int> _personalTask(AppDatabase db, String title, {DateTime? due}) => db
    .into(db.tasks)
    .insert(
      TasksCompanion.insert(
        title: title,
        kind: TaskKind.personal,
        dueAt: Value(due),
        dueTimeUnknown: false,
        status: TaskStatus.todo,
        source: const Value(EntrySource.manual),
      ),
    );

Future<int> _course(AppDatabase db, String name) =>
    db.into(db.courses).insert(CoursesCompanion.insert(name: name));

/// 과목 둘의 LMS 할 일 셋(내일, 모레, 열흘 뒤 마감)과 개인 할 일 둘(목요일 마감, 마감 없음).
Future<void> _seed(AppDatabase db) async {
  final ds = await _course(db, '자료구조');
  final la = await _course(db, '선형대수');
  await _lmsTask(db, '연결 리스트 과제', course: ds, courseName: '자료구조', due: _at(17));
  await _lmsTask(
    db,
    '고윳값 퀴즈',
    course: la,
    courseName: '선형대수',
    due: _at(18),
    kind: TaskKind.quiz,
  );
  await _lmsTask(db, '트리 과제', course: ds, courseName: '자료구조', due: _at(26));
  await _personalTask(db, '장학금 서류', due: _at(19));
  await _personalTask(db, '책 반납');
}

Future<TestApp> _open(
  WidgetTester tester, {
  bool seed = true,
  TestStart start = TestStart.loggedIn,
  double textScale = 1.0,
  Size size = phonePortrait,
}) async {
  final app = await pumpTestApp(
    tester,
    start: start,
    now: _now,
    textScale: textScale,
    size: size,
  );
  if (seed) await _seed(app.db);
  await tapTab(tester, AppStrings.tabTasks);
  return app;
}

/// 제목이 [title]인 할 일(저장된 값).
Future<Task> _task(TestApp app, String title) async =>
    switch (await TaskRepository(app.db).read()) {
      Ok(:final value) =>
        value.firstWhere((entry) => entry.task.title == title).task,
      Err(:final error) => fail('할 일을 읽지 못했다: $error'),
    };

/// 할 일 동기화 기록 하나를 [result]로 남긴다(실패한 과목 [failed], 시작 [at]. 없으면 지금).
Future<void> _syncRun(
  TestApp app,
  SyncResultKind result, {
  List<int>? failed,
  DateTime? at,
}) => app.db
    .into(app.db.syncRuns)
    .insert(
      SyncRunsCompanion.insert(
        startedAt: at ?? app.clock.now(),
        trigger: SyncTrigger.periodic,
        scope: SyncScope.list,
        result: result,
        changedCount: 0,
        failedCourseIds: Value(failed),
        elapsedMs: 10,
      ),
    );

/// [text]가 보이고 누를 수 있는지(접히지 않음).
bool _shown(String text) => find.text(text).hitTestable().evaluate().isNotEmpty;

void main() {
  testWidgets('주간 할 일이 먼저 열리고 탭 숫자·요약·줄을 보인다', (tester) async {
    final app = await _open(tester);
    expect(find.byType(TaskListScreen), findsOneWidget);
    expect(find.bySemanticsLabel('주간 할 일 3개'), findsOneWidget);
    expect(find.bySemanticsLabel('전체 할 일 5개'), findsOneWidget);
    // 탭에 보이는 이름은 '주간'·'전체'이고, 화면 읽기 프로그램은 '주간 할 일 3개'처럼 읽는다.
    expect(find.text('주간 3', findRichText: true), findsOneWidget);
    expect(find.text('전체 5', findRichText: true), findsOneWidget);
    expect(find.text('11월 23일 (월)까지 · 남은 일 약 3시간'), findsOneWidget);
    // 줄은 체크 상자, 제목, D-day 칩만이다(머리·마감 문구·덧줄 없음).
    expect(find.text('연결 리스트 과제'), findsOneWidget);
    expect(find.text('D-1'), findsOneWidget);
    expect(find.text('자료구조 · 과제'), findsNothing);
    expect(find.text('내일 23:59 마감'), findsNothing);
    expect(find.text('개인'), findsNothing);
    // 7일 뒤가 넘는 마감과 마감 없는 일은 주간에 없다.
    expect(find.text('트리 과제'), findsNothing);
    expect(find.text('책 반납'), findsNothing);
    expect(find.text('시간표를 받으면 빈 시간에 놓아요'), findsNothing);
    await app.dispose(tester);
  });

  group('비교 문구', () {
    // 이번 주 월요일은 11월 16일이다. 최근 4주(10월 19일–11월 9일)는 80%, 그 전 4주(9월 21일–10월 12일)는 50%.
    Future<void> records(TestApp app) async {
      final weeks = [
        for (var i = 1; i <= 8; i++)
          WeekRecord(
            monday: DateTime(2026, 11, 16 - 7 * i),
            quotaMin: 100,
            doneMin: i <= 4 ? 80 : 50,
          ),
      ];
      final saved = await SettingsRepository(app.db)
          .write(SettingKeys.weekRecords, weeks);
      expect(saved, isA<Ok<void>>());
    }

    const text = '지난 4주 동안 이번 주 할 일을 80% 끝냈어요. 그 전 4주보다 30% 높아요.';

    testWidgets('좋아졌으면 주간 할 일 탭 위에 보이고 전체 할 일에는 없다', (tester) async {
      final app = await _open(tester);
      await records(app);
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('전체 할 일 5개'));
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);
      await app.dispose(tester);
    });

    testWidgets("10 나의 '기록 비교 문구 보기'를 끄면 보이지 않는다", (tester) async {
      final app = await _open(tester);
      await records(app);
      await SettingsRepository(app.db)
          .write(SettingKeys.showRecordComparison, false);
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);
      await app.dispose(tester);
    });
  });

  testWidgets('전체 할 일은 마감 없음 묶음을 맨 아래에 두고, 주소의 탭도 바꾼다', (tester) async {
    final app = await _open(tester);
    await tester.tap(find.bySemanticsLabel('전체 할 일 5개'));
    await tester.pumpAndSettle();
    expect(find.text('트리 과제'), findsOneWidget);
    // 묶음 머리만 있고 줄에는 마감 문구가 없다.
    expect(find.text('마감 없음'), findsOneWidget);
    expect(find.text('7일 안 마감 3개 · 남은 일 약 3시간'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('책 반납')).dy,
      greaterThan(tester.getTopLeft(find.text('트리 과제')).dy),
    );
    expect(
      app.router.routeInformationProvider.value.uri.toString(),
      Routes.tasksTab(TaskListTab.all),
    );

    // 화면에서 주간으로 바꾼 뒤 다시 전체 탭으로 열면(01 계획의 '할 일 전체 보기') 전체 탭이다.
    await tester.tap(find.bySemanticsLabel('주간 할 일 3개'));
    await tester.pumpAndSettle();
    expect(find.text('트리 과제'), findsNothing);
    app.router.go(Routes.tasksTab(TaskListTab.all));
    await tester.pumpAndSettle();
    expect(find.text('트리 과제'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets("'LMS만'은 개인 할 일을 접고 숫자를 LMS로 센다", (tester) async {
    final app = await _open(tester);
    expect(_shown('장학금 서류'), isTrue);
    await tester.tap(find.bySemanticsLabel('LMS 할 일만 보기'));
    await tester.pumpAndSettle();
    expect(_shown('장학금 서류'), isFalse);
    expect(find.bySemanticsLabel('주간 할 일 2개'), findsOneWidget);
    expect(find.bySemanticsLabel('전체 할 일 3개'), findsOneWidget);
    expect(
      find.text('LMS 할 일 2개 · 11월 23일 (월)까지 · 남은 일 약 2시간'),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('LMS 할 일만 보기'));
    await tester.pumpAndSettle();
    expect(_shown('장학금 서류'), isTrue);
    await app.dispose(tester);
  });

  testWidgets("로그인 전에는 'LMS만' 칩이 없다", (tester) async {
    final app = await pumpTestApp(tester, now: _now);
    await writeLmsSessionState(app, LmsSessionState.disconnected);
    await _seed(app.db);
    app.router.go(Routes.tasks);
    await tester.pumpAndSettle();
    expect(find.text('LMS에 로그인하면 마감을 모아 와요'), findsOneWidget);
    expect(find.bySemanticsLabel('LMS 할 일만 보기'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('분류별은 급한 과목부터 묶고 개인은 마지막이며 줄 머리에서 과목을 뺀다', (tester) async {
    // 모든 줄을 한 화면에 그리도록 키 큰 화면에서 본다(목록은 보이는 줄만 만든다).
    final app = await _open(tester, size: const Size(390, 1800));
    await tester.tap(find.bySemanticsLabel('전체 할 일 5개'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('분류별'));
    await tester.pumpAndSettle();
    final heads = ['자료구조', '선형대수', '개인'];
    final tops = [
      for (final head in heads) tester.getTopLeft(find.text(head)).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(find.text('2개'), findsNWidgets(2));
    await app.dispose(tester);
  });

  testWidgets('동그라미를 누르면 줄을 접고 완료로 저장한 뒤 걸린 시간을 묻고, 함께 되돌린다', (tester) async {
    final app = await _open(tester);
    await tester.tap(find.bySemanticsLabel('연결 리스트 과제 공부 완료로 표시'));
    await tester.pumpAndSettle();
    expect(find.text('얼마나 걸렸어요?'), findsOneWidget);
    expect(find.text('공부 완료로 옮겼어요'), findsOneWidget);
    expect(find.text('연결 리스트 과제 · 예상 1시간이었어요. 다음 예상에 써요'), findsOneWidget);
    expect((await _task(app, '연결 리스트 과제')).status, TaskStatus.done);

    // 예상(1시간)과 같으면 묻지 않고 기록한다.
    await tapText(tester, '1시간');
    expect(find.text('얼마나 걸렸어요?'), findsNothing);
    expect(find.text('연결 리스트 과제 · 공부 완료 · 1시간 걸렸다고 기록했어요'), findsOneWidget);
    // 남은 할 일에서 빠지고 접힌 '완료' 묶음으로 옮긴다.
    expect(_shown('연결 리스트 과제'), isFalse);
    expect(find.bySemanticsLabel('완료 1개'), findsOneWidget);
    expect(find.bySemanticsLabel('주간 할 일 2개'), findsOneWidget);
    final done = await _task(app, '연결 리스트 과제');
    expect(done.status, TaskStatus.done);
    expect(done.completedAt, _now);
    expect(done.actualMin, 60);

    // 되돌리면 끝내기와 걸린 시간을 함께 되돌린다.
    await tapText(tester, '되돌리기');
    expect(_shown('연결 리스트 과제'), isTrue);
    expect(find.bySemanticsLabel('주간 할 일 3개'), findsOneWidget);
    final back = await _task(app, '연결 리스트 과제');
    expect(back.status, TaskStatus.todo);
    expect(back.actualMin, isNull);
    await app.dispose(tester);
  });

  group('완료 묶음', () {
    /// 2026-11-16(월) 주에 끝낸 일 하나, 지난주에 끝낸 일 하나, LMS가 제출을 알려 준 일 하나.
    Future<TestApp> openWithDone(WidgetTester tester) async {
      final app = await _open(tester);
      final ds = await _course(app.db, '운영체제');
      Future<void> done(String title, DateTime at) => app.db
          .into(app.db.tasks)
          .insert(
            TasksCompanion.insert(
              title: title,
              kind: TaskKind.personal,
              dueTimeUnknown: false,
              status: TaskStatus.done,
              source: const Value(EntrySource.manual),
              completedAt: Value(at),
              actualMin: const Value(30),
              actualAt: Value(at),
            ),
          );
      await done('세탁', _at(16, 8, 0));
      await done('지난주 청소', _at(13, 20, 0));
      final key = await _lmsTask(
        app.db,
        '스케줄링 과제',
        course: ds,
        courseName: '운영체제',
        due: _at(18),
      );
      final item = (await (app.db.select(
        app.db.tasks,
      )..where((t) => t.id.equals(key))).getSingle()).lmsKey!;
      await (app.db.update(app.db.lmsItems)
            ..where((i) => i.remoteKey.equals(item)))
          .write(const LmsItemsCompanion(submitted: Value(true)));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('주간은 이번 주에 끝낸 일을 접어 두고, 머리를 누르면 편다', (tester) async {
      final app = await openWithDone(tester);
      expect(find.bySemanticsLabel('완료 2개'), findsOneWidget);
      expect(_shown('세탁'), isFalse);
      await scrollTo(tester, find.bySemanticsLabel('완료 2개'));
      await tester.tap(find.bySemanticsLabel('완료 2개'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('스케줄링 과제'));
      expect(_shown('세탁'), isTrue);
      expect(_shown('스케줄링 과제'), isTrue);
      // 상태는 그리지 않고 화면 읽기 프로그램에만 알린다.
      expect(find.text('LMS 제출 확인'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('LMS 제출 확인')), findsOneWidget);
      expect(find.text('지난주 청소'), findsNothing);
      // 남은 할 일 수에는 세지 않는다.
      expect(find.bySemanticsLabel('주간 할 일 3개'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('전체는 끝낸 일 전부를 늦게 끝낸 것부터 둔다', (tester) async {
      final app = await openWithDone(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^전체 할 일 ')));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.bySemanticsLabel('완료 3개'));
      await tester.tap(find.bySemanticsLabel('완료 3개'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('지난주 청소'));
      final y = [
        for (final title in ['세탁', '지난주 청소', '스케줄링 과제'])
          tester.getTopLeft(find.text(title)).dy,
      ];
      expect(y[0] < y[1] && y[1] < y[2], isTrue);
      await app.dispose(tester);
    });

    testWidgets('동그라미를 다시 누르면 걸린 시간 기록과 함께 남은 일로 돌리고, 되돌릴 수 있다', (
      tester,
    ) async {
      final app = await openWithDone(tester);
      await scrollTo(tester, find.bySemanticsLabel('완료 2개'));
      await tester.tap(find.bySemanticsLabel('완료 2개'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.bySemanticsLabel('세탁 남은 일로 돌리기'));
      await tester.tap(find.bySemanticsLabel('세탁 남은 일로 돌리기'));
      await tester.pumpAndSettle();
      expect(find.text('세탁 · 남은 일로 돌렸어요'), findsOneWidget);
      final back = await _task(app, '세탁');
      expect(back.status, TaskStatus.todo);
      expect(back.completedAt, isNull);
      expect(back.actualMin, isNull);
      expect(find.bySemanticsLabel('완료 1개'), findsOneWidget);

      await tapText(tester, '되돌리기');
      final again = await _task(app, '세탁');
      expect(again.status, TaskStatus.done);
      expect(again.actualMin, 30);
      expect(find.bySemanticsLabel('완료 2개'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('LMS가 제출을 알려 준 일은 남은 일로 돌릴 수 없다', (tester) async {
      final app = await openWithDone(tester);
      await scrollTo(tester, find.bySemanticsLabel('완료 2개'));
      await tester.tap(find.bySemanticsLabel('완료 2개'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.bySemanticsLabel('스케줄링 과제 남은 일로 돌리기'));
      await tester.tap(find.bySemanticsLabel('스케줄링 과제 남은 일로 돌리기'));
      await tester.pumpAndSettle();
      expect(find.textContaining('남은 일로 돌렸어요'), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('글자 2.0에서도 넘치지 않는다', (tester) async {
      final app = await _open(tester, textScale: 2.0);
      await app.db
          .into(app.db.tasks)
          .insert(
            TasksCompanion.insert(
              title: '아주 긴 제목의 끝낸 개인 할 일 하나',
              kind: TaskKind.personal,
              dueTimeUnknown: false,
              status: TaskStatus.done,
              source: const Value(EntrySource.manual),
              completedAt: Value(_now),
            ),
          );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.bySemanticsLabel('완료 1개'));
      await tester.tap(find.bySemanticsLabel('완료 1개'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('아주 긴 제목의 끝낸 개인 할 일 하나'));
      await app.dispose(tester);
    });
  });

  testWidgets('예상과 크게 다르면 다음 예상을 묻고, 그렇게 할게요면 예상 시간 규칙으로 저장한다', (tester) async {
    final app = await _open(tester);
    await tester.tap(find.bySemanticsLabel('연결 리스트 과제 공부 완료로 표시'));
    await tester.pumpAndSettle();
    await tapText(tester, '3시간 이상');
    expect(find.text('3시간 넘게 걸렸다고 기록했어요'), findsOneWidget);
    expect(find.text('다음 자료구조 과제는 4시간으로 잡을까요?'), findsOneWidget);
    expect(find.text('자료구조 과제는 보통 4시간으로 잡아요'), findsOneWidget);
    await tapText(tester, '그렇게 할게요');
    expect(find.text('다음 자료구조 과제는 4시간으로 잡을게요'), findsOneWidget);
    expect((await _task(app, '연결 리스트 과제')).actualMin, tookLongMin);
    final rules = switch (await RulesRepository(app.db).read()) {
      Ok(:final value) => value,
      Err(:final error) => fail('규칙을 읽지 못했다: $error'),
    };
    final rule = rules.single;
    expect(rule.kind, RuleKind.estimate);
    expect(rule.params.taskKind, TaskKind.assignment);
    expect(rule.params.minutes, tookLongMin);
    expect(rule.params.courseId, isNotNull);

    // 이 토스트의 되돌리기는 규칙만 되돌린다.
    await tapText(tester, '되돌리기');
    expect(switch (await RulesRepository(app.db).read()) {
      Ok(:final value) => value,
      Err(:final error) => fail('$error'),
    }, isEmpty);
    expect((await _task(app, '연결 리스트 과제')).status, TaskStatus.done);
    await app.dispose(tester);
  });

  testWidgets('이번만이에요면 걸린 시간만 기록한다', (tester) async {
    final app = await _open(tester);
    await tester.tap(find.bySemanticsLabel('연결 리스트 과제 공부 완료로 표시'));
    await tester.pumpAndSettle();
    await tapText(tester, '3시간 이상');
    await tapText(tester, '이번만이에요');
    expect(find.text('연결 리스트 과제 · 공부 완료 · 3시간 넘게 걸렸다고 기록했어요'), findsOneWidget);
    expect(switch (await RulesRepository(app.db).read()) {
      Ok(:final value) => value,
      Err(:final error) => fail('$error'),
    }, isEmpty);
    await app.dispose(tester);
  });

  testWidgets('건너뛰거나 시트를 닫으면 걸린 시간 없이 옮겼다고 알린다', (tester) async {
    final app = await _open(tester);
    await tester.tap(find.bySemanticsLabel('장학금 서류 완료로 표시'));
    await tester.pumpAndSettle();
    expect(find.text('장학금 서류 · 예상 1시간이었어요. 기록만 해 둘게요'), findsOneWidget);
    expect(find.text('10분'), findsOneWidget);
    await tapText(tester, '건너뛰기');
    expect(find.text('장학금 서류 · 완료로 옮겼어요'), findsOneWidget);
    expect((await _task(app, '장학금 서류')).actualMin, isNull);

    await tester.tap(find.bySemanticsLabel('고윳값 퀴즈 공부 완료로 표시'));
    await tester.pumpAndSettle();
    // 시트 바깥(어두운 곳)을 눌러 닫는다.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('얼마나 걸렸어요?'), findsNothing);
    expect(find.text('고윳값 퀴즈 · 공부 완료로 옮겼어요'), findsOneWidget);
    expect((await _task(app, '고윳값 퀴즈')).status, TaskStatus.done);
    await app.dispose(tester);
  });

  testWidgets('영상은 걸린 시간을 묻지 않는다', (tester) async {
    final app = await _open(tester, seed: false);
    final course = await _course(app.db, '확률과 통계');
    await _lmsTask(
      app.db,
      '조건부 확률',
      course: course,
      courseName: '확률과 통계',
      due: _at(18),
      kind: TaskKind.video,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('조건부 확률 다 봤어요로 표시'));
    await tester.pumpAndSettle();
    expect(find.text('얼마나 걸렸어요?'), findsNothing);
    expect(find.text('조건부 확률 · 다 봤어요로 옮겼어요'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('남은 할 일이 없으면 빈 화면과 할 일 추가를 보인다', (tester) async {
    final app = await _open(tester, seed: false);
    expect(find.text('남은 할 일이 없어요'), findsOneWidget);
    expect(find.text('LMS 정보를 아직 받지 않았어요'), findsOneWidget);
    expect(find.text('새 할 일이 올라오면 정해진 시간에 가져와요'), findsOneWidget);
    // 머리에는 [할 일 추가]가 없고 빈 화면에만 있다.
    expect(find.text('할 일 추가'), findsOneWidget);
    await tester.tap(find.text('할 일 추가'));
    await tester.pumpAndSettle();
    expect(find.byType(AssistantScreen), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('주간이 비었으면 전체 할 일 보기로 옮긴다', (tester) async {
    final app = await _open(tester, seed: false);
    await _personalTask(app.db, '책 반납');
    await tester.pumpAndSettle();
    expect(find.text('7일 안에 마감인 할 일이 없어요'), findsOneWidget);
    expect(find.text('11월 23일 (월)까지는 비어 있어요'), findsOneWidget);
    expect(find.text('나머지 할 일 1개는 전체 할 일에 있어요'), findsOneWidget);
    await tapText(tester, '전체 할 일 보기');
    expect(find.text('책 반납'), findsOneWidget);
    expect(find.text('7일 안에 마감인 할 일이 없어요'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets("'LMS만'인데 개인 할 일만 있으면 개인 할 일도 보기로 끈다", (tester) async {
    final app = await _open(tester, seed: false);
    await _personalTask(app.db, '장학금 서류', due: _at(19));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('LMS 할 일만 보기'));
    await tester.pumpAndSettle();
    expect(find.text('남은 LMS 할 일이 없어요'), findsOneWidget);
    expect(find.text('개인 할 일 1개는 LMS만을 끄면 보여요'), findsOneWidget);
    await tapText(tester, '개인 할 일도 보기');
    expect(_shown('장학금 서류'), isTrue);
    expect(find.text('남은 LMS 할 일이 없어요'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('LMS 상태 줄은 없고, 다시 로그인이 필요하면 칩이 다시 로그인 화면을 연다', (tester) async {
    final app = await _open(tester);
    expect(find.text('LMS 정보 받기 전'), findsNothing);
    expect(find.byType(LmsReloginChip), findsNothing);

    await writeLmsSessionState(app, LmsSessionState.reconnectRequired);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LmsReloginChip));
    await tester.pumpAndSettle();
    expect(find.byType(ReloginScreen), findsOneWidget);
    expect(app.router.state.uri.path, Routes.login);
    await app.dispose(tester);
  });

  group('안내 칸', () {
    testWidgets('연동을 멈추면 받아 둔 할 일이 그대로라고 알린다', (tester) async {
      final app = await pumpTestApp(
        tester,
        now: _now,
        overrides: [
          lmsConfigProvider.overrideWith(
            () => _FixedLmsConfig(
              const LmsConfig(enabled: false, requestParams: null),
            ),
          ),
        ],
      );
      await _seed(app.db);
      await tapTab(tester, AppStrings.tabTasks);

      expect(find.text('LMS 연동을 잠시 멈췄어요'), findsOneWidget);
      expect(find.text('받아 둔 할 일은 그대로 있어요. 직접 추가는 계속 쓸 수 있어요'), findsOneWidget);
      expect(find.widgetWithText(TextButton, '로그인'), findsNothing);
      expect(find.text('연결 리스트 과제'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('로그인 전이면 로그인을 권하고, [로그인]은 다시 로그인 화면을 연다', (tester) async {
      final app = await pumpTestApp(tester, now: _now);
      await writeLmsSessionState(app, LmsSessionState.disconnected);
      await _seed(app.db);
      app.router.go(Routes.tasks);
      await tester.pumpAndSettle();

      expect(find.text('LMS에 로그인하면 마감을 모아 와요'), findsOneWidget);
      expect(find.text('학번과 비밀번호로 로그인해요. 그전에는 할 일을 직접 넣어요'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, '로그인'));
      await tester.pumpAndSettle();
      expect(find.byType(ReloginScreen), findsOneWidget);
      expect(app.router.state.uri.path, Routes.login);
      await app.dispose(tester);
    });

    testWidgets('마지막 동기화가 일부 과목을 받지 못했으면 그 과목을 알리고 줄에 확인 못 함을 붙인다', (
      tester,
    ) async {
      final app = await _open(tester);
      final la = (await (app.db.select(
        app.db.courses,
      )..where((course) => course.name.equals('선형대수'))).getSingle()).id;
      await _syncRun(
        app,
        SyncResultKind.partial,
        failed: [la],
        at: _now.subtract(const Duration(minutes: 12)),
      );
      await tester.pumpAndSettle();

      expect(find.text('선형대수는 확인하지 못했어요'), findsOneWidget);
      expect(
        find.text('다른 과목은 12분 전에 새로 받았어요. 확인하지 못한 과목은 전에 받은 할 일을 보여 드려요'),
        findsOneWidget,
      );
      // 마감순: 줄에는 붙이지 않는다(줄은 제목과 D-day만).
      expect(find.text(' · 확인 못 함'), findsNothing);

      // 분류별: 그 과목 묶음 머리에 붙인다.
      await tester.tap(find.bySemanticsLabel('분류별'));
      await tester.pumpAndSettle();
      expect(find.text(' · 확인 못 함'), findsNothing);
      expect(find.text('확인 못 함'), findsOneWidget);

      // 마지막 성공이 일부 과목 실패가 아니면(실패 과목이 적혀 있어도) 알리지 않는다.
      await _syncRun(app, SyncResultKind.normal, failed: [la]);
      await tester.pumpAndSettle();
      expect(find.text('선형대수는 확인하지 못했어요'), findsNothing);
      expect(find.text('확인 못 함'), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('글자 2.0에서도 안내 칸이 넘치지 않는다', (tester) async {
      final app = await pumpTestApp(tester, now: _now, textScale: 2.0);
      await writeLmsSessionState(app, LmsSessionState.disconnected);
      await _seed(app.db);
      app.router.go(Routes.tasks);
      await tester.pumpAndSettle();
      expect(find.text('LMS에 로그인하면 마감을 모아 와요'), findsOneWidget);
      expect(find.widgetWithText(TextButton, '로그인'), findsOneWidget);

      await writeLmsSessionState(app, LmsSessionState.active);
      final courses = await app.db.select(app.db.courses).get();
      await _syncRun(
        app,
        SyncResultKind.partial,
        failed: [for (final course in courses) course.id],
      );
      await tester.pumpAndSettle();
      // 과목 이름은 고를 수 있는 과목의 순서(이름순)다.
      expect(find.text('선형대수·자료구조는 확인하지 못했어요'), findsOneWidget);
      await app.dispose(tester);
    });
  });

  testWidgets('데모 모드는 샘플 할 일을 보이고 넘치지 않는다', (tester) async {
    final app = await _open(tester, seed: false, start: TestStart.demo);
    expect(find.byType(TaskListScreen), findsOneWidget);
    expect(find.text('샘플 데이터예요'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^전체 할 일 ')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('분류별'));
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });

  testWidgets('글자 2.0에서도 걸린 시간 시트의 두 화면이 넘치지 않는다', (tester) async {
    final app = await _open(tester, textScale: 2.0);
    await tester.tap(find.bySemanticsLabel('연결 리스트 과제 공부 완료로 표시'));
    await tester.pumpAndSettle();
    expect(find.text('얼마나 걸렸어요?'), findsOneWidget);
    await tapText(tester, '3시간 이상');
    expect(find.text('다음 자료구조 과제는 4시간으로 잡을까요?'), findsOneWidget);
    await tapText(tester, '이번만이에요');
    await app.dispose(tester);
  });

  group('작은 할 일 시트', () {
    Finder inSheet(Finder finder) =>
        find.descendant(of: find.byType(TaskSheet), matching: finder);

    testWidgets('줄을 누르면 열리고, 예상 시간 칩을 고르면 그 값으로 저장한다', (tester) async {
      final app = await _open(tester);
      await tester.tap(find.text('연결 리스트 과제'));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('자료구조 · 과제')), findsOneWidget);
      expect(inSheet(find.text('연결 리스트 과제')), findsOneWidget);
      expect(inSheet(find.text('내일 23:59 마감')), findsOneWidget);
      expect(inSheet(find.text('과제 · 난이도 보통 기본값 1시간')), findsOneWidget);
      expect(inSheet(find.text('아직 놓인 시간이 없어요')), findsOneWidget);
      expect(inSheet(find.text('끝내기')), findsOneWidget);
      expect(inSheet(find.text('숨기기')), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('예상 2시간'));
      await tester.pumpAndSettle();
      expect((await _task(app, '연결 리스트 과제')).estimateMin, 120);
      // 고른 값이면 안내를 두지 않는다. 시트는 연 채로 둔다.
      expect(inSheet(find.text('과제 · 난이도 보통 기본값 1시간')), findsNothing);
      expect(find.byType(TaskSheet), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('평소 배율을 곱한 예상이면 [말한 값으로 두기]를 두고, 누르면 곱하지 않는다', (tester) async {
      final app = await _open(tester);
      // 말한 1시간이 1시간 30분 걸린 기록 셋: 평소 1.5배.
      for (var i = 0; i < 3; i++) {
        await app.db
            .into(app.db.tasks)
            .insert(
              TasksCompanion.insert(
                title: '지난 일 $i',
                kind: TaskKind.personal,
                dueTimeUnknown: false,
                status: TaskStatus.done,
                source: const Value(EntrySource.manual),
                estimateMin: const Value(60),
                actualMin: const Value(90),
                completedAt: Value(_now.subtract(Duration(days: i + 1))),
                actualAt: Value(_now.subtract(Duration(days: i + 1))),
              ),
            );
      }
      await app.db
          .into(app.db.tasks)
          .insert(
            TasksCompanion.insert(
              title: '발표 준비',
              kind: TaskKind.personal,
              dueAt: Value(_at(18)),
              dueTimeUnknown: false,
              status: TaskStatus.todo,
              source: const Value(EntrySource.manual),
              estimateMin: const Value(120),
            ),
          );
      await tester.pumpAndSettle();
      await tester.tap(find.text('발표 준비'));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('말한 2시간 × 평소 1.5배')), findsOneWidget);
      await scrollTo(tester, inSheet(find.text('2시간으로 두기')));
      await tester.tap(inSheet(find.text('2시간으로 두기')));
      await tester.pumpAndSettle();
      expect((await _task(app, '발표 준비')).estimateExact, isTrue);
      expect(inSheet(find.text('2시간으로 두기')), findsNothing);
      expect(inSheet(find.text('말한 2시간 × 평소 1.5배')), findsNothing);
      expect(find.byType(TaskSheet), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('곱하지 않은 예상이면 [말한 값으로 두기]가 없다', (tester) async {
      final app = await _open(tester);
      await tester.tap(find.text('연결 리스트 과제'));
      await tester.pumpAndSettle();
      expect(inSheet(find.textContaining('으로 두기')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('중요도·난이도 칩을 누르면 고르는 줄을 펼치고, 고르면 저장하고 되돌릴 수 있다', (tester) async {
      final app = await _open(tester);
      await tester.tap(find.text('연결 리스트 과제'));
      await tester.pumpAndSettle();
      final importance = find.bySemanticsLabel(RegExp(r'^중요도 (낮음|보통|높음)$'));
      final difficulty = find.bySemanticsLabel(RegExp(r'^난이도 (낮음|보통|높음)$'));
      expect(importance, findsOneWidget);
      expect(difficulty, findsOneWidget);
      expect(find.bySemanticsLabel('중요도 높음 고르기'), findsNothing);

      await scrollTo(tester, importance);
      await tester.tap(importance);
      await tester.pumpAndSettle();
      // 정한 값이 없으면 '자동'이 칠해져 있다.
      expect(find.bySemanticsLabel('중요도 자동 고르기'), findsOneWidget);
      await scrollTo(tester, find.bySemanticsLabel('중요도 높음 고르기'));
      await tester.tap(find.bySemanticsLabel('중요도 높음 고르기'));
      await tester.pumpAndSettle();
      expect((await _task(app, '연결 리스트 과제')).importance, TaskLevel.high);
      expect(find.text('중요도를 높음으로 바꿨어요'), findsOneWidget);
      expect(find.bySemanticsLabel('중요도 높음 고르기'), findsNothing);
      expect(find.bySemanticsLabel('중요도 높음'), findsOneWidget);
      expect(find.byType(TaskSheet), findsOneWidget);

      await scrollTo(tester, difficulty);
      await tester.tap(difficulty);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.bySemanticsLabel('난이도 높음 고르기'));
      await tester.tap(find.bySemanticsLabel('난이도 높음 고르기'));
      await tester.pumpAndSettle();
      expect((await _task(app, '연결 리스트 과제')).difficulty, TaskLevel.high);
      expect(find.text('난이도를 높음으로 바꿨어요'), findsOneWidget);
      await tapText(tester, '되돌리기');
      expect((await _task(app, '연결 리스트 과제')).difficulty, isNull);

      await scrollTo(tester, importance);
      await tester.tap(importance);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.bySemanticsLabel('중요도 자동 고르기'));
      await tester.tap(find.bySemanticsLabel('중요도 자동 고르기'));
      await tester.pumpAndSettle();
      expect((await _task(app, '연결 리스트 과제')).importance, isNull);
      expect(find.text('중요도를 자동으로 돌렸어요'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('영상은 중요도 칩만 둔다', (tester) async {
      final app = await _open(tester);
      final course = await _course(app.db, '운영체제');
      await _lmsTask(
        app.db,
        '1주차 강의',
        course: course,
        courseName: '운영체제',
        due: _at(18),
        kind: TaskKind.video,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('1주차 강의'));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp(r'^중요도 (낮음|보통|높음)$')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp(r'^난이도 (낮음|보통|높음)$')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('[끝내기]는 걸린 시간을 묻고 끝낸다', (tester) async {
      final app = await _open(tester);
      await tester.tap(find.text('연결 리스트 과제'));
      await tester.pumpAndSettle();
      await tester.tap(inSheet(find.text('끝내기')));
      await tester.pumpAndSettle();
      expect(find.text('얼마나 걸렸어요?'), findsOneWidget);
      await tapText(tester, '건너뛰기');
      expect(find.text('연결 리스트 과제 · 공부 완료로 옮겼어요'), findsOneWidget);
      expect((await _task(app, '연결 리스트 과제')).status, TaskStatus.done);
      await app.dispose(tester);
    });

    testWidgets('직접 넣은 할 일은 지우고 LMS 할 일은 숨기며, 되돌릴 수 있다', (tester) async {
      final app = await _open(tester);
      await tester.tap(find.text('장학금 서류'));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('숨겨도 LMS에서는 그대로예요')), findsNothing);
      await tester.tap(inSheet(find.text('지우기')));
      await tester.pumpAndSettle();
      expect(find.text('장학금 서류를 지웠어요'), findsOneWidget);
      expect(find.text('장학금 서류'), findsNothing);
      await tapText(tester, '되돌리기');
      expect(find.text('장학금 서류'), findsOneWidget);

      await tester.tap(find.text('연결 리스트 과제'));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('숨겨도 LMS에서는 그대로예요')), findsOneWidget);
      await tester.tap(inSheet(find.text('숨기기')));
      await tester.pumpAndSettle();
      expect(find.text('연결 리스트 과제를 숨겼어요'), findsOneWidget);
      expect(find.text('연결 리스트 과제'), findsNothing);
      final hidden = await TaskRepository(app.db).read();
      expect(switch (hidden) {
        Ok(:final value) => value.where(
          (entry) => entry.task.title == '연결 리스트 과제',
        ),
        Err(:final error) => fail('$error'),
      }, isEmpty);
      await app.dispose(tester);
    });

    testWidgets('블록 줄을 누르면 근거 시트를 연다', (tester) async {
      final app = await _open(tester);
      final task = await _task(app, '연결 리스트 과제');
      await app.db
          .into(app.db.planBlocks)
          .insert(
            PlanBlocksCompanion.insert(
              taskId: task.id,
              startAt: _at(17, 14, 0),
              endAt: _at(17, 15, 0),
              status: PlanBlockStatus.confirmed,
              source: BlockSource.manual,
            ),
          );
      await tester.pumpAndSettle();
      await tester.tap(find.text('연결 리스트 과제'));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('내일 14:00–15:00 · 확정')), findsOneWidget);
      await tester.tap(inSheet(find.text('내일 14:00–15:00 · 확정')));
      await tester.pumpAndSettle();
      expect(find.byType(TaskSheet), findsNothing);
      expect(find.byType(BlockSheet), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('글자 2.0에서도 넘치지 않는다', (tester) async {
      final app = await _open(tester, textScale: 2.0);
      await tester.tap(find.text('연결 리스트 과제'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskSheet), findsOneWidget);
      final importance = find.bySemanticsLabel(RegExp(r'^중요도 (낮음|보통|높음)$'));
      await scrollTo(tester, importance);
      await tester.tap(importance);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.bySemanticsLabel('중요도 자동 고르기'));
      await scrollTo(tester, inSheet(find.text('숨기기')));
      await app.dispose(tester);
    });
  });

  for (final (name, scale, size) in [
    ('글자 2.0', 2.0, phonePortrait),
    ('태블릿 가로', 1.0, tabletLandscape),
  ]) {
    testWidgets('$name에서도 넘치지 않는다', (tester) async {
      final app = await _open(tester, textScale: scale, size: size);
      await tester.tap(find.bySemanticsLabel('LMS 할 일만 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp('^전체 할 일 ')));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('분류별'));
      await tester.pumpAndSettle();
      await app.dispose(tester);
    });
  }
}

/// Remote Config를 읽지 않고 [config]를 돌려주는 LMS 설정.
class _FixedLmsConfig extends LmsConfigController {
  _FixedLmsConfig(this.config);

  final LmsConfig config;

  @override
  Future<LmsConfig> build() async => config;
}

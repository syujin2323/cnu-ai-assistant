// 알림 권한을 물을 차례 테스트. docs/screens.md '18 알림'의 알림 권한.
//
// 되돌리기 토스트의 10초를 가짜 시계로 재려고 testWidgets 안에서 ProviderContainer를 만든다.

import 'package:cnu_ai_assistant/app/notification_permission.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/toast_controller.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/plan_block_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart' show TestClock;

final _now = DateTime(2026, 12, 14, 10);

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  /// LMS에 로그인했고 제안 블록 하나(15:00–16:00)가 있는 폰 DB와 컨테이너. 블록 id를 함께 돌려준다.
  Future<(ProviderContainer, AppDatabase, int)> start({
    bool demo = false,
  }) async {
    SharedPreferences.setMockInitialValues({if (demo) 'app_mode': 'demo'});
    final preferences = await SharedPreferences.getInstance();
    final db = AppDatabase.memory();
    await SettingsRepository(db)
        .write(SettingKeys.lmsSessionState, LmsSessionState.active);
    final task = await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            title: '보고서',
            kind: TaskKind.assignment,
            dueAt: Value(DateTime(2026, 12, 15, 20)),
            dueTimeUnknown: false,
            status: TaskStatus.todo,
          ),
        );
    final block = await db
        .into(db.planBlocks)
        .insert(
          PlanBlocksCompanion.insert(
            taskId: task,
            startAt: DateTime(2026, 12, 14, 15),
            endAt: DateTime(2026, 12, 14, 16),
            status: PlanBlockStatus.suggested,
            source: BlockSource.auto,
          ),
        );
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(TestClock(_now)),
      ],
    );
    container.listen(notificationPermissionAskProvider, (_, _) {});
    container.listen(settingsProvider, (_, _) {});
    return (container, db, block);
  }

  /// 컨테이너를 정리한 뒤 DB를 닫는다. drift가 보던 스트림을 닫는 타이머가 돌도록 가짜 시간을 조금 흘린다.
  Future<void> finish(
    WidgetTester tester,
    ProviderContainer container,
    AppDatabase db,
  ) async {
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  }

  /// 블록을 확정하고 확정 토스트를 띄운다(확정하는 곳이 하는 일).
  Future<void> confirm(
    ProviderContainer container,
    AppDatabase db,
    int id,
  ) async {
    await PlanBlockRepository(db).confirm([id], now: _now);
    container
        .read(toastControllerProvider.notifier)
        .show('확정했어요', undoable: true);
  }

  testWidgets('확정한 토스트가 되돌리지 않고 닫히면 물을 차례이고, 한 번 꺼내면 지운다', (tester) async {
    final (container, db, block) = await start();
    await confirm(container, db, block);
    await tester.pump();
    expect(container.read(notificationPermissionAskProvider), isFalse);

    await tester.pump(const Duration(seconds: 11));
    final ask = container.read(notificationPermissionAskProvider.notifier);
    expect(ask.take(), isTrue);
    expect(ask.take(), isFalse);

    await finish(tester, container, db);
  });

  testWidgets('확정을 되돌렸거나 확정이 아닌 동작이면 묻지 않는다', (tester) async {
    final (container, db, block) = await start();
    final toasts = container.read(toastControllerProvider.notifier);
    await confirm(container, db, block);
    await tester.pump();
    await toasts.undo();
    await tester.pump(const Duration(seconds: 11));
    expect(container.read(notificationPermissionAskProvider), isFalse);

    // 블록 지우기(되돌리기 기록은 남지만 확정이 아님)는 토스트가 닫혀도 묻지 않는다.
    await PlanBlockRepository(db).dismiss(block, now: _now);
    toasts.show('지웠어요', undoable: true);
    await tester.pump(const Duration(seconds: 11));
    expect(container.read(notificationPermissionAskProvider), isFalse);

    await finish(tester, container, db);
  });

  testWidgets('끝낸 블록의 체크를 풀어 확정으로 돌아가는 것은 확정이 아니다', (tester) async {
    final (container, db, block) = await start();
    final blocks = PlanBlockRepository(db);
    await blocks.confirm([block], now: _now);
    await blocks.complete(block, now: _now);
    await blocks.uncomplete(block, now: _now);
    container
        .read(toastControllerProvider.notifier)
        .show('체크를 풀었어요', undoable: true);
    await tester.pump(const Duration(seconds: 11));
    expect(container.read(notificationPermissionAskProvider), isFalse);

    await finish(tester, container, db);
  });

  testWidgets('[되돌리기]를 눌렀어도 되돌리지 못했으면 되돌리지 않은 것으로 본다', (tester) async {
    final (container, db, block) = await start();
    await confirm(container, db, block);
    await tester.pump();
    await db.delete(db.undoLog).go();
    await container.read(toastControllerProvider.notifier).undo();
    await tester.pump();
    expect(
      container.read(toastControllerProvider)?.text,
      ToastController.undoFailedText,
    );
    expect(container.read(notificationPermissionAskProvider), isTrue);

    await finish(tester, container, db);
  });

  testWidgets('로그인 전이 되면 물을 차례를 잊는다', (tester) async {
    final (container, db, block) = await start();
    await confirm(container, db, block);
    await tester.pump(const Duration(seconds: 11));
    expect(container.read(notificationPermissionAskProvider), isTrue);

    await SettingsRepository(db)
        .write(SettingKeys.lmsSessionState, LmsSessionState.disconnected);
    await tester.pump();
    expect(container.read(notificationPermissionAskProvider), isFalse);

    await finish(tester, container, db);
  });

  testWidgets('다른 토스트로 바뀌어도 되돌리지 않은 것으로 보고, 안내 시트를 띄운 뒤로는 묻지 않는다', (
    tester,
  ) async {
    final (container, db, block) = await start();
    final toasts = container.read(toastControllerProvider.notifier);
    await confirm(container, db, block);
    await tester.pump();
    toasts.show('다른 동작');
    await tester.pump();
    expect(container.read(notificationPermissionAskProvider), isTrue);
    container.read(notificationPermissionAskProvider.notifier).take();

    await SettingsRepository(db)
        .write(SettingKeys.notifyPermissionAskedAt, _now);
    await tester.pump();
    await db
        .update(db.planBlocks)
        .write(
          const PlanBlocksCompanion(status: Value(PlanBlockStatus.suggested)),
        );
    await confirm(container, db, block);
    await tester.pump(const Duration(seconds: 11));
    expect(container.read(notificationPermissionAskProvider), isFalse);

    await finish(tester, container, db);
  });

  testWidgets('데모 모드에서는 묻지 않는다', (tester) async {
    final (container, db, block) = await start(demo: true);
    await confirm(container, db, block);
    await tester.pump(const Duration(seconds: 11));
    expect(container.read(notificationPermissionAskProvider), isFalse);

    await finish(tester, container, db);
  });
}

// 알림 권한 안내 시트 테스트. docs/screens.md '18 알림'의 알림 권한.
//
// 2026-12-14(월) 10:00이고, 실제 모드에서 LMS에 로그인해 02 홈에 있다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/plan_block_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/design/widgets/app_sheet.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/platform/notifications.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_notification_client.dart';
import '../../helpers/finders.dart';
import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 12, 14, 10);

const _title = '할 일을 시작할 때 알려 드릴까요?';

/// 02 홈을 띄우고, 15:00 제안 블록을 확정한 뒤 확정 토스트가 되돌리지 않고 닫히게 한다. [beforeClose]는 토스트가
/// 보이는 동안 할 일이다.
Future<TestApp> confirmOnHome(
  WidgetTester tester,
  FakeNotificationClient client, {
  Future<void> Function(TestApp app)? beforeClose,
}) async {
  final app = await pumpTestApp(
    tester,
    now: _now,
    overrides: [
      appNotificationsProvider.overrideWithValue(AppNotifications(client)),
    ],
  );
  final db = app.db;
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
  await PlanBlockRepository(db).confirm([block], now: _now);
  app.container
      .read(toastControllerProvider.notifier)
      .show('확정했어요', undoable: true);
  await tester.pump();
  await beforeClose?.call(app);
  await tester.pump(const Duration(seconds: 11));
  await tester.pumpAndSettle();
  return app;
}

Future<AppSettings> readSettings(TestApp app) async =>
    (await SettingsRepository(app.db).read() as Ok<AppSettings>).value;

void main() {
  testWidgets('02 홈에서 확정 토스트가 닫히면 안내 시트를 띄워 시각을 적고, [알림 받기]는 OS 권한 창을 띄운다', (
    tester,
  ) async {
    final client = FakeNotificationClient(allowed: false, grantOnRequest: true);
    final app = await confirmOnHome(tester, client);

    expect(findKeepAllText(_title), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is KeepAllText &&
            widget.data!.endsWith('23:30부터 08:00까지는 보내지 않아요.'),
      ),
      findsOneWidget,
    );
    expect((await readSettings(app)).notifyPermissionAskedAt, _now);

    await tester.tap(find.text('알림 받기'));
    await tester.pumpAndSettle();
    expect(client.requests, 1);
    expect(client.allowed, isTrue);
    expect(findKeepAllText(_title), findsNothing);

    await app.dispose(tester);
  });

  testWidgets('[나중에]는 권한을 묻지 않고 닫는다', (tester) async {
    final client = FakeNotificationClient(allowed: false);
    final app = await confirmOnHome(tester, client);

    expect(findKeepAllText(_title), findsOneWidget);
    await tester.tap(find.text('나중에'));
    await tester.pumpAndSettle();
    expect(client.requests, 0);
    expect(findKeepAllText(_title), findsNothing);

    await app.dispose(tester);
  });

  testWidgets('다음 동작의 토스트가 보이는 동안에는 띄우지 않고, 그 토스트가 닫힌 뒤 띄운다', (tester) async {
    final app = await confirmOnHome(
      tester,
      FakeNotificationClient(allowed: false),
      beforeClose: (app) async {
        app.container
            .read(toastControllerProvider.notifier)
            .show('옮겼어요', undoable: true);
        await tester.pumpAndSettle();
        expect(find.text('되돌리기'), findsOneWidget);
        expect(findKeepAllText(_title), findsNothing);
      },
    );
    expect(findKeepAllText(_title), findsOneWidget);

    await app.dispose(tester);
  });

  testWidgets('토스트가 닫힐 때 02 홈 위에 시트가 있으면 그 시트가 닫힌 뒤 띄운다', (tester) async {
    NavigatorState root(TestApp app) =>
        app.router.routerDelegate.navigatorKey.currentState!;
    final app = await confirmOnHome(
      tester,
      FakeNotificationClient(allowed: false),
      beforeClose: (app) async {
        // 시트를 열면 토스트를 거둔다(되돌리지 않은 것).
        unawaited(
          showAppSheet<void>(
            context: root(app).context,
            builder: (_) => const Text('다른 시트'),
          ),
        );
        await tester.pumpAndSettle();
      },
    );
    expect(find.text('다른 시트'), findsOneWidget);
    expect(findKeepAllText(_title), findsNothing);

    root(app).pop();
    await tester.pumpAndSettle();
    expect(findKeepAllText(_title), findsOneWidget);

    await app.dispose(tester);
  });

  testWidgets('토스트가 닫힐 때 다른 탭에 있으면 다음에 02 홈이 보일 때 띄운다', (tester) async {
    final app = await confirmOnHome(
      tester,
      FakeNotificationClient(allowed: false),
      beforeClose: (app) async {
        app.router.go(Routes.calendar);
        await tester.pumpAndSettle();
      },
    );
    expect(findKeepAllText(_title), findsNothing);

    app.router.go(Routes.today);
    await tester.pumpAndSettle();
    expect(findKeepAllText(_title), findsOneWidget);

    await app.dispose(tester);
  });

  testWidgets('이미 권한이 있으면 띄우지 않고 시각도 적지 않는다', (tester) async {
    final app = await confirmOnHome(tester, FakeNotificationClient());

    expect(findKeepAllText(_title), findsNothing);
    expect((await readSettings(app)).notifyPermissionAskedAt, isNull);

    await app.dispose(tester);
  });
}

// 누른 알림의 화면 이동 테스트. docs/screens.md '18 알림'의 '알림을 눌렀을 때', docs/architecture.md '알림'.
//
// 앱을 켠 알림(`launchPayloadProvider`)과 앱이 켜져 있는 동안 누른 알림(`AppNotifications.taps`)이 정한 화면을 여는지,
// 옮기지 않는 화면(01 계획)과 데모 모드에서는 그대로 두는지 본다. 누른 알림은 가짜 플러그인의 누름 처리기로 낸다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/features/briefing/briefing_screen.dart';
import 'package:cnu_ai_assistant/features/tasks/task_list_screen.dart';
import 'package:cnu_ai_assistant/features/tasks/widgets/task_sheet.dart';
import 'package:cnu_ai_assistant/features/today/today_screen.dart';
import 'package:cnu_ai_assistant/platform/notifications.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_notification_client.dart';
import '../helpers/pump_app.dart';

void main() {
  final now = DateTime(2026, 12, 14, 10);

  /// 남은 할 일(id 1)과 끝낸 할 일(id 2)을 넣는다.
  Future<void> seedTasks(AppDatabase db) async {
    for (final (title, status) in [
      ('보고서', TaskStatus.todo),
      ('퀴즈', TaskStatus.done),
    ]) {
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              title: title,
              kind: TaskKind.assignment,
              dueAt: Value(DateTime(2026, 12, 16, 23, 59)),
              dueTimeUnknown: false,
              status: status,
            ),
          );
    }
  }

  /// 누름 처리기를 받아 둔 가짜 플러그인과 그 앱 알림.
  Future<(FakeNotificationClient, AppNotifications)> tapSource() async {
    final client = FakeNotificationClient();
    final notifications = AppNotifications(client);
    await notifications.initialize();
    return (client, notifications);
  }

  testWidgets('마감 임박 알림으로 켜면 01 계획 없이 03 할 일에서 그 할 일의 시트를 연다', (tester) async {
    final app = await pumpTestApp(
      tester,
      now: now,
      briefingOpenedToday: false,
      launchPayload: Routes.tasksTaskSheet(1),
      seed: seedTasks,
    );

    expect(find.byType(TaskListScreen), findsOneWidget);
    expect(find.byType(TaskSheet), findsOneWidget);
    // 주소에서 할 일을 빼, 같은 할 일의 알림을 다시 눌러도 새 값으로 받는다.
    expect(app.router.state.uri.toString(), Routes.tasks);

    await app.dispose(tester);
  });

  testWidgets('끝낸 할 일의 마감 임박 알림은 03 할 일만 연다', (tester) async {
    final app = await pumpTestApp(
      tester,
      now: now,
      launchPayload: Routes.tasksTaskSheet(2),
      seed: seedTasks,
    );

    expect(find.byType(TaskListScreen), findsOneWidget);
    expect(find.byType(TaskSheet), findsNothing);

    await app.dispose(tester);
  });

  testWidgets('앱을 쓰는 중에 누르면 열린 대화 상자를 닫고 그 화면을 연다', (tester) async {
    final (client, notifications) = await tapSource();
    final app = await pumpTestApp(
      tester,
      now: now,
      seed: seedTasks,
      overrides: [appNotificationsProvider.overrideWithValue(notifications)],
    );
    expect(find.byType(TodayScreen), findsOneWidget);
    unawaited(
      showDialog<void>(
        context: app.router.routerDelegate.navigatorKey.currentContext!,
        builder: (_) => const Text('열린 대화 상자'),
      ),
    );
    await tester.pumpAndSettle();

    client.onTap!(Routes.tasksTaskSheet(1));
    await tester.pumpAndSettle();
    expect(find.text('열린 대화 상자'), findsNothing);
    expect(find.byType(TaskListScreen), findsOneWidget);
    expect(find.byType(TaskSheet), findsOneWidget);

    // 경로가 없는 알림(아침 브리핑)은 02 홈을 연다. 그 앞의 시트는 닫는다.
    client.onTap!('');
    await tester.pumpAndSettle();
    expect(find.byType(TaskSheet), findsNothing);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(app.router.state.uri.path, Routes.today);

    await app.dispose(tester);
  });

  testWidgets('01 계획에 있거나 데모 모드면 옮기지 않는다', (tester) async {
    for (final (start, screen) in [
      (TestStart.loggedIn, BriefingScreen),
      (TestStart.demo, TodayScreen),
    ]) {
      final (client, notifications) = await tapSource();
      final app = await pumpTestApp(
        tester,
        start: start,
        now: now,
        briefingOpenedToday: start == TestStart.demo,
        overrides: [appNotificationsProvider.overrideWithValue(notifications)],
      );
      expect(find.byType(screen), findsOneWidget, reason: start.name);

      client.onTap!(Routes.tasks);
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget, reason: start.name);
      expect(find.byType(TaskListScreen), findsNothing, reason: start.name);

      await app.dispose(tester);
    }
  });
}

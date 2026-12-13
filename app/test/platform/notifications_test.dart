// 예약 알림 테스트. docs/architecture.md '알림'.
//
// payload 검사, 앱을 켠 알림과 실행 중에 누른 알림의 경로 넘기기, 초기화 실패, Android 알림 아이콘 리소스, 정확한
// 알람 권한과 예약 방식을 본다. 플러그인 대신 정한 값을 돌려주는 가짜를 쓰고, 예약 방식만 플러그인의 채널을 흉내 낸다.

import 'dart:io';

import 'package:cnu_ai_assistant/domain/notification_plan.dart';
import 'package:cnu_ai_assistant/platform/notifications.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// 앱을 켠 payload를 정해 두고, 초기화에서 받은 누름 처리기를 테스트가 부르게 하는 가짜.
class _FakeNotificationClient implements NotificationClient {
  _FakeNotificationClient({this.launch, this.failInitialize = false});

  final String? launch;
  final bool failInitialize;
  void Function(String? payload)? onTap;

  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
  }) async {
    if (failInitialize) throw StateError('합성');
    this.onTap = onTap;
  }

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> permitted() async => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<bool> openSettings() async => false;

  @override
  Future<void> schedule(PlannedNotification notification) async {}

  @override
  Future<Set<int>> pendingIds() async => {};

  @override
  Future<Set<int>> activeIds() async => {};

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> cancelAll() async {}
}

void main() {
  test('Android 알림 아이콘이 리소스에 있고 keep.xml이 release 빌드에서 지킨다', () {
    final source = File('lib/platform/notifications.dart').readAsStringSync();
    final icon = RegExp(r"_androidIcon = '(\w+)'").firstMatch(source)![1]!;
    const res = 'android/app/src/main/res';

    expect(File('$res/drawable/$icon.xml').existsSync(), isTrue);
    expect(
      File('$res/raw/keep.xml').readAsStringSync(),
      contains('@drawable/$icon'),
    );
  });

  group('Android 정확한 알람', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');

    /// 정확한 알람을 쓸 수 있는지가 [exact]인 기기에서 예약할 때 플러그인에 넘기는 예약 방식.
    Future<Object?> modeWhen({required bool exact}) async {
      final messenger =
          TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      Object? mode;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
            return true;
          case 'canScheduleExactNotifications':
            return exact;
          case 'zonedSchedule':
            final arguments = call.arguments as Map<Object?, Object?>;
            final android = arguments['platformSpecifics'];
            mode = (android! as Map<Object?, Object?>)['scheduleMode'];
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final client = PluginNotificationClient();
      await client.initialize(onTap: (_) {});
      await client.schedule(
        PlannedNotification(
          id: 1,
          kind: NotificationKind.taskStart,
          at: DateTime(2100, 1, 1, 9),
          body: '합성',
        ),
      );
      return mode;
    }

    test('쓸 수 있으면 정한 시각에 보내는 예약을 쓴다', () async {
      expect(await modeWhen(exact: true), 'exactAllowWhileIdle');
    });

    test('쓸 수 없으면 OS가 늦출 수 있는 예약으로 둔다', () async {
      expect(await modeWhen(exact: false), 'inexactAllowWhileIdle');
    });

    test('매니페스트에 권한이 있다', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();

      expect(manifest, contains('"android.permission.USE_EXACT_ALARM"'));
      expect(
        manifest,
        matches(
          RegExp(
            r'"android\.permission\.SCHEDULE_EXACT_ALARM"\s+'
            'android:maxSdkVersion="32"',
          ),
        ),
      );
    });
  });

  group('경로 검사', () {
    test('02 홈과 03 할 일, 할 일 id를 붙인 03 할 일만 받는다', () {
      expect(notificationRoute('/today'), '/today');
      expect(notificationRoute('/tasks'), '/tasks');
      expect(notificationRoute('/tasks?task=12'), '/tasks?task=12');
      expect(notificationTaskRoute(12), '/tasks?task=12');
    });

    test('다른 경로·쿼리, 바깥 주소, 잘못된 id는 버린다', () {
      for (final payload in [
        null,
        '',
        '/',
        '/briefing',
        '/onboarding',
        '/tasks/3',
        '/today/day/2026-12-12',
        '/today?from=week',
        '/tasks?tab=all',
        '/tasks?task=0',
        '/tasks?task=-1',
        '/tasks?task=abc',
        '/tasks?task=1&task=2',
        '/tasks?task=1&tab=all',
        '/today#top',
        'https://example.invalid/today',
        '//example.invalid/today',
        'today',
        '/tasks/../today',
        '/to%64ay',
        '/tasks%3Ftask=1',
        '/today?',
        '/tasks?task=0x1F',
        '/tasks?task=+5',
        '/tasks?task=%205',
        '/tasks?task=05',
        '/tasks?task=99999999999999999999',
      ]) {
        expect(notificationRoute(payload), isNull, reason: '$payload');
      }
    });
  });

  group('누른 알림', () {
    test('앱을 켠 알림의 경로를 돌려주고, 정해 둔 꼴이 아니면 null이다', () async {
      expect(
        await AppNotifications(_FakeNotificationClient(launch: '/tasks?task=3'))
            .initialize(),
        '/tasks?task=3',
      );
      expect(
        await AppNotifications(_FakeNotificationClient(launch: '/briefing'))
            .initialize(),
        isNull,
      );
      expect(
        await AppNotifications(_FakeNotificationClient()).initialize(),
        isNull,
      );
    });

    test('실행 중에 누른 알림은 정해 둔 꼴의 경로만 낸다', () async {
      final client = _FakeNotificationClient();
      final notifications = AppNotifications(client);
      final taps = <(String, bool)>[];
      notifications.taps.listen((tap) => taps.add((tap.route, tap.routed)));
      await notifications.initialize();

      client.onTap!('/tasks?task=5');
      client.onTap!('/today');
      client.onTap!('/me');
      client.onTap!('https://example.invalid/today');
      await pumpEventQueue();

      expect(taps, [('/tasks?task=5', true), ('/today', true)]);
    });

    test('경로가 없는 알림(아침 브리핑)은 경로를 싣지 않은 02 홈으로 내고, 앱을 켠 때는 null이다', () async {
      final client = _FakeNotificationClient(launch: '');
      final notifications = AppNotifications(client);
      final taps = <(String, bool)>[];
      notifications.taps.listen((tap) => taps.add((tap.route, tap.routed)));

      expect(await notifications.initialize(), isNull);
      client.onTap!(null);
      client.onTap!('');
      await pumpEventQueue();

      expect(taps, [('/today', false), ('/today', false)]);
    });

    test('듣는 쪽이 생기기 전에 누른 알림은 마지막 하나를 처음 듣는 쪽에 낸다', () async {
      final client = _FakeNotificationClient();
      final notifications = AppNotifications(client);
      await notifications.initialize();

      client.onTap!('/today');
      client.onTap!('/tasks?task=7');
      final first = <String>[];
      notifications.taps.listen((tap) => first.add(tap.route));
      await pumpEventQueue();
      final second = <String>[];
      notifications.taps.listen((tap) => second.add(tap.route));
      await pumpEventQueue();

      expect(first, ['/tasks?task=7']);
      expect(second, isEmpty);
    });

    test('초기화가 실패하면 던지지 않고 null이다', () async {
      final notifications = AppNotifications(
        _FakeNotificationClient(launch: '/today', failInitialize: true),
      );

      expect(await notifications.initialize(), isNull);
    });
  });
}

// 화면 테스트가 함께 쓰는 RootApp 띄우기 도우미. docs/architecture.md '확인과 CI'.
//
// Firebase 없이 RootApp만 띄운다. ProviderScope overrides로 폰 DB는 모드마다 메모리 DB, 모션 등급은
// off, SharedPreferences는 모의 값, 시계는 테스트가 옮길 수 있는 [TestClock], 오늘 브리핑을 열었는지는
// 테스트가 바꿀 수 있는 값으로 바꾼다. 시작 상태는 [TestStart] 고정값 넷 가운데 하나로 정하고, 앱이
// 읽는 곳(SharedPreferences와 실제 모드 DB의 settings)에 그대로 쓴다. 셸 테스트와 온보딩 테스트가 이
// 도우미를 함께 쓴다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/app.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/widgets/app_tab_bar.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/app_settings.dart';
import 'package:cnu_ai_assistant/domain/models/lms_session_state.dart';
import 'package:cnu_ai_assistant/features/briefing/briefing_controller.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 폰 화면 크기(세로, 390×844pt).
const phonePortrait = Size(390, 844);

/// Android 16이 방향 고정을 따르지 않는 큰 화면(태블릿 가로) 크기.
const tabletLandscape = Size(1280, 800);

/// 시작 상태 고정값. docs/architecture.md '화면 이동'의 시작 위치 규칙이 보는 값이다.
enum TestStart {
  /// 온보딩을 끝냈고 LMS에 로그인한 상태(`onboarding_done` + `lmsSessionState` active).
  loggedIn,

  /// 온보딩을 끝냈지만 로그아웃한 상태(`onboarding_done` + `lmsSessionState` disconnected).
  loggedOut,

  /// 처음 설치한 상태(아무 값 없음).
  fresh,

  /// 로그인 화면의 '로그인 없이 둘러보기'로 들어간 데모 모드(`app_mode` demo, `demo_entry` onboarding).
  demo,
}

/// 테스트 중에 옮길 수 있는 시계. [current]를 바꾸면 앱의 '지금'이 바뀐다.
class TestClock extends Clock {
  TestClock(this.current);

  /// 지금 시각.
  DateTime current;

  @override
  DateTime now() => current;
}

/// 오늘 브리핑을 열었는지 확인하는 가짜 함수. 테스트 중에 돌려줄 값을 바꿀 수 있다.
class _FakeBriefingCheck {
  _FakeBriefingCheck({
    required this._opened,
    required this.fails,
    required this.real,
  });

  bool _opened;
  final bool fails;

  /// 폰 DB의 기록을 보게 띄웠는지([pumpTestApp]의 `realBriefingCheck`). 그러면 이 가짜 값은 쓰이지
  /// 않으므로 읽거나 바꾸면 StateError다(아무것도 시험하지 않는 테스트가 되지 않게).
  final bool real;

  bool get opened => _checked(_opened);
  set opened(bool value) => _opened = _checked(value);

  /// 지금까지 부른 횟수.
  int _calls = 0;

  /// 붙잡아 둘 확인의 차례와 그 확인을 놓아줄 문.
  int? _holdAt;
  Completer<void>? _gate;

  /// 지금부터 [nth]번째 확인을 [release]까지 붙잡아 둔다.
  void hold(int nth) {
    _checked(true);
    _holdAt = _calls + nth;
    _gate = Completer<void>();
  }

  /// 붙잡아 둔 확인이 시작되어 기다리는 중인지.
  bool get held => _gate != null && _calls >= _holdAt!;

  /// 붙잡아 둔 확인을 놓아준다. 그 확인은 놓아줄 때의 값을 돌려준다.
  void release() {
    _gate?.complete();
    _gate = null;
    _holdAt = null;
  }

  Future<bool> call() async {
    _calls++;
    if (fails) throw StateError('브리핑 확인 실패(시험)');
    final gate = _gate;
    if (gate != null && _calls == _holdAt) await gate.future;
    return _opened;
  }

  bool _checked(bool value) {
    if (real) {
      throw StateError('realBriefingCheck로 띄운 앱은 briefingOpenedToday를 쓰지 않는다');
    }
    return value;
  }
}

/// 띄운 앱과 정리 함수.
class TestApp {
  TestApp._(
    this.db,
    this._demoDbs,
    this.preferences,
    this.container,
    this.clock,
    this._briefingCheck,
  );

  /// 실제 모드의 폰 DB(메모리).
  final AppDatabase db;

  /// 지금(마지막으로 들어간) 데모 세션의 폰 DB(메모리). 실제처럼 데모에 들어갈 때마다 새로 열고, 끝내기가
  /// 닫는다. 첫 데모 세션은 띄울 때 만든 것이라 띄우기 전후에 행을 넣을 수 있다.
  AppDatabase get demoDb => _demoDbs.last;

  final List<AppDatabase> _demoDbs;
  final SharedPreferences preferences;
  final ProviderContainer container;

  /// 앱이 보는 시계.
  final TestClock clock;

  final _FakeBriefingCheck _briefingCheck;

  GoRouter get router => container.read(routerProvider);

  /// 오늘(논리적 하루) 브리핑을 이미 열었는지. 앱이 다음에 확인할 때 이 값을 받는다.
  bool get briefingOpenedToday => _briefingCheck.opened;
  set briefingOpenedToday(bool value) => _briefingCheck.opened = value;

  /// 지금부터 [nth]번째 브리핑 확인을 [releaseBriefingCheck]까지 붙잡아 둔다. 시작 위치 규칙이 확인을
  /// 기다리는 사이에 다른 이동이 끼어드는 경우를 흉내 낸다.
  void holdBriefingCheck({int nth = 1}) => _briefingCheck.hold(nth);

  /// 붙잡아 둔 브리핑 확인이 시작되어 기다리는 중인지.
  bool get briefingCheckHeld => _briefingCheck.held;

  /// 붙잡아 둔 브리핑 확인을 놓아준다.
  void releaseBriefingCheck() => _briefingCheck.release();

  /// 위젯 트리를 내려 provider를 정리한 뒤 DB를 닫는다(drift 스트림 타이머가 남지 않게).
  ///
  /// drift는 provider가 보던 스트림(`watch`)을 닫을 때 `Timer.run`으로 정리하고 `close`가 그 타이머를
  /// 기다린다. 위젯 트리를 내린 뒤 그 타이머가 생기므로 가짜 시간을 조금 흘린 뒤 닫는다(흘리지 않으면 `close`가
  /// 돌아오지 않는다).
  Future<void> dispose(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
    for (final demoDb in _demoDbs) {
      await demoDb.close();
    }
  }
}

/// [size](기본은 폰 세로)에서 [start] 상태로 RootApp을 띄운다.
///
/// [preferences]·[settings]는 고정값 위에 덧쓴다. [briefingCheckFails]가 true면 오늘 브리핑을
/// 열었는지 확인하는 함수가 예외를 던진다. [realBriefingCheck]가 true면 그 함수를 덮어쓰지 않고 폰
/// DB의 브리핑 기록을 그대로 본다([briefingOpenedToday]·[briefingCheckFails]는 쓰지 않음). 시계는
/// [now](없으면 띄우는 때)에 멈춰 있고 [TestApp.clock]으로 옮긴다. [overrides]는 위 덮어쓰기 뒤에 더한다(저장 실패 흉내 등).
/// [seed]는 띄우기 전에 실제 모드 DB에 행을 넣는다(앱을 켤 때 이미 있는 할 일 등).
Future<TestApp> pumpTestApp(
  WidgetTester tester, {
  TestStart start = TestStart.loggedIn,
  Map<String, Object> preferences = const {},
  Map<String, Object?> settings = const {},
  bool briefingOpenedToday = true,
  bool briefingCheckFails = false,
  bool realBriefingCheck = false,
  String? launchPayload,
  DateTime? now,
  double textScale = 1.0,
  Size size = phonePortrait,
  List<Override> overrides = const [],
  Future<void> Function(AppDatabase db)? seed,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({
    if (start == TestStart.loggedIn || start == TestStart.loggedOut)
      PrefKeys.onboardingDone: true,
    if (start == TestStart.demo) ...{
      PrefKeys.appMode: AppMode.demo.name,
      PrefKeys.demoEntry: DemoEntry.onboarding.name,
    },
    ...preferences,
  });
  final sharedPreferences = await SharedPreferences.getInstance();
  // 모드마다 다른 메모리 DB 두 개를 함께 열어 둔다. drift의 '같은 DB 클래스를 여러 번 만듦' 경고는
  // 두 인스턴스가 같은 연결을 쓸 때를 알리는 것이라 여기에는 해당하지 않으므로 끈다.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = AppDatabase.memory();
  // 데모 DB는 실제처럼 데모에 들어갈 때마다 새로 연다(끝내기가 비운 뒤 닫으므로). 첫 데모 세션은 미리 만든
  // 것을 쓴다.
  final demoDbs = [AppDatabase.memory()];
  var demoSessions = 0;

  // LMS 상태는 앱 모드와 관계없이 실제 DB의 settings에 있다(docs/architecture.md '데모 모드').
  final settingsRepository = SettingsRepository(db);
  final startSettings = <String, Object?>{
    if (start == TestStart.loggedIn)
      SettingKeys.lmsSessionState: LmsSessionState.active,
    if (start == TestStart.loggedOut)
      SettingKeys.lmsSessionState: LmsSessionState.disconnected,
    ...settings,
  };
  for (final MapEntry(:key, :value) in startSettings.entries) {
    expect(
      await settingsRepository.write(key, value),
      isA<Ok<void>>(),
      reason: 'settings $key',
    );
  }

  await seed?.call(db);

  final clock = TestClock(now ?? const Clock().now());
  assert(
    !(realBriefingCheck && briefingCheckFails),
    'realBriefingCheck로 띄우면 briefingCheckFails는 쓰이지 않는다',
  );
  final briefingCheck = _FakeBriefingCheck(
    opened: briefingOpenedToday,
    fails: briefingCheckFails,
    real: realBriefingCheck,
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        // 앱처럼(bootstrap) 실제 모드의 폰 DB를 하나로 둔다. 설치 표식·LMS 상태·데이터 삭제가 이 DB를 본다.
        realDatabaseProvider.overrideWithValue(db),
        // 실제 databaseProvider처럼 앱 모드를 보고 DB를 고르게 해, 데모 전환이 provider 사이
        // 의존 관계까지 그대로 돌게 한다. 파일 대신 모드마다 메모리 DB를 쓴다.
        databaseProvider.overrideWith((ref) {
          switch (ref.watch(appModeProvider)) {
            case AppMode.real:
              return db;
            case AppMode.demo:
              if (demoSessions++ > 0) demoDbs.add(AppDatabase.memory());
              return demoDbs.last;
          }
        }),
        motionLevelProvider.overrideWithValue(MotionLevel.off),
        if (!realBriefingCheck)
          briefingOpenedTodayProvider.overrideWithValue(briefingCheck.call),
        launchPayloadProvider.overrideWithValue(launchPayload),
        clockProvider.overrideWithValue(clock),
        ...overrides,
      ],
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: const RootApp(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(RootApp)),
  );
  return TestApp._(
    db,
    demoDbs,
    sharedPreferences,
    container,
    clock,
    briefingCheck,
  );
}

/// 앱이 백그라운드로 갔다가 돌아온 것처럼(resumed) 생명주기를 차례로 바꾸고 화면이 멈출 때까지 기다린다.
Future<void> sendAppToBackgroundAndBack(WidgetTester tester) async {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

/// 실제 모드 DB의 LMS 상태를 [state]로 쓴다(로그인·로그아웃이 쓰는 값).
Future<void> writeLmsSessionState(TestApp app, LmsSessionState state) async {
  expect(
    await SettingsRepository(app.db).write(SettingKeys.lmsSessionState, state),
    isA<Ok<void>>(),
  );
}

/// 실제 모드 DB의 LMS 상태.
Future<LmsSessionState> readLmsSessionState(TestApp app) async =>
    switch (await SettingsRepository(app.db).read()) {
      Ok(:final value) => value.lmsSessionState,
      Err(:final error) => fail('settings를 읽지 못했다: $error'),
    };

/// 하단 탭 [label]. 지금 탭이 아니면 글자가 없으므로 접근성 이름으로 찾는다.
Finder tabButton(String label) => find.descendant(
  of: find.byType(AppTabBar),
  matching: find.bySemanticsLabel(label),
);

/// 하단 탭 옆 'AI 비서에게 말하기' 버튼.
Finder assistantButton() => find.descendant(
  of: find.byType(AppTabBar),
  matching: find.bySemanticsLabel(AppStrings.askAssistant),
);

/// 상단 바의 설정 버튼(10 나를 엶). docs/screens.md '상단 바'.
Finder settingsButton() => find.byTooltip(AppStrings.openSettings);

/// 상단 바의 브리핑 버튼(01 계획을 엶).
Finder briefingButton() => find.byTooltip(AppStrings.openBriefing);

/// 상단 바의 설정 버튼으로 10 나를 연다. 상단 바가 없는 화면(09 일간 등)이면 먼저 데일리 탭의 첫 화면으로 간다.
Future<void> openMe(WidgetTester tester) async {
  if (settingsButton().evaluate().isEmpty) {
    await tapTab(tester, AppStrings.tabToday);
  }
  await tester.tap(settingsButton());
  await tester.pumpAndSettle();
}

/// 하단 탭 [label]을 누른다.
Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(tabButton(label));
  await tester.pumpAndSettle();
}

/// 글자 [text]를 누른다. 글자가 크면 버튼이 화면 밖에 있을 수 있으므로 먼저 보이게 스크롤한다.
Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  await scrollTo(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// [target]이 화면에 보이게 스크롤한다. 글자가 크면 아래쪽 버튼은 스크롤해야 그려지므로,
/// 아직 없으면 세로로 스크롤되는 첫 영역을 내려 가며 찾는다.
Future<void> scrollTo(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

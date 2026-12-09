// 앱 전역 provider. docs/architecture.md '앱 코드 규약', '데모 모드', '모션 프리셋'.
//
// provider는 `Provider`(의존성·설정), `NotifierProvider`·`AsyncNotifierProvider`(화면 상태·동작),
// `StreamProvider`(drift `watch()` 결과) 셋만 쓴다. 코드 생성과 legacy provider는 쓰지 않는다.
// 기능별 provider는 그 기능 폴더의 `<화면>_controller.dart`에 둔다.
//
// 루트 scope는 `main.dart` 한 곳뿐이다. 테스트는 `overrides`로 [databaseProvider]·
// [motionLevelProvider]·[sharedPreferencesProvider] 등을 바꾼다. 데모 모드는 overrides를 쓰지 않고
// [databaseProvider]가 [appModeProvider]를 보고 폰 DB 파일을 고른다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/config.dart';
import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/plan_controller.dart';
import 'package:cnu_ai_assistant/app/toast_controller.dart';
import 'package:cnu_ai_assistant/data/api/agent_client.dart';
import 'package:cnu_ai_assistant/data/api/feedback_client.dart';
import 'package:cnu_ai_assistant/data/api/install_token.dart';
import 'package:cnu_ai_assistant/data/api/parse_client.dart';
import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/data/api/week_rate_client.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/db/demo_database_files.dart';
import 'package:cnu_ai_assistant/data/demo/demo_seed.dart';
import 'package:cnu_ai_assistant/data/plan_recalculator.dart';
import 'package:cnu_ai_assistant/data/remote_config.dart';
import 'package:cnu_ai_assistant/data/repositories/briefing_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/class_exception_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/class_slot_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/course_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/demo_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/event_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/fixed_block_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/lms_item_change_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/home_notice_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/plan_apply_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/rest_mark_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/plan_block_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/rules_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/schedule_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/sync_run_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/undo_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/week_pin_repository.dart';
import 'package:cnu_ai_assistant/data/secure_storage.dart';
import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/lms_status.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/class_slot_entry.dart';
import 'package:cnu_ai_assistant/domain/models/course.dart';
import 'package:cnu_ai_assistant/domain/models/event.dart';
import 'package:cnu_ai_assistant/domain/models/fixed_block.dart';
import 'package:cnu_ai_assistant/domain/models/lms_session_state.dart';
import 'package:cnu_ai_assistant/domain/models/rule.dart';
import 'package:cnu_ai_assistant/domain/models/sync_run.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/lms/lms_config.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/models/app_settings.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `shared_preferences` 키. 보안 저장소에는 두지 않는다(iOS Keychain 값은 앱을 지워도 남는다).
abstract final class PrefKeys {
  /// 온보딩을 끝냈는지(bool).
  static const String onboardingDone = 'onboarding_done';

  /// 앱 모드. `AppMode`의 이름(`real`/`demo`).
  static const String appMode = 'app_mode';

  /// 데모 모드에 들어온 곳. [DemoEntry]의 이름(`onboarding`/`me`).
  static const String demoEntry = 'demo_entry';
}

/// 데모 모드에 들어온 곳. 데모를 끝내면 여기로 돌아간다.
enum DemoEntry {
  /// 14 온보딩 1단계(로그인 화면)의 '로그인 없이 둘러보기'. 끝내면 1단계로 돌아간다.
  onboarding,

  /// 나 탭의 '데모 모드 들어가기'. 끝내면 `/me`로 돌아간다.
  me,
}

/// `SharedPreferences` 인스턴스. `main.dart`(bootstrap)와 테스트가 덮어쓴다.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in bootstrap or tests',
  ),
);

/// 지금 앱 모드. `shared_preferences`의 `app_mode`를 읽고, 데모에 들어가고 나올 때 바꾼다.
final appModeProvider = NotifierProvider<AppModeController, AppMode>(
  AppModeController.new,
);

/// 앱 모드를 읽고 바꾼다. 데모 모드 전환 장치(docs/architecture.md '데모 모드').
///
/// 샘플은 데모 DB를 열 때 넣고(`AppDatabase`의 데모 시드, [databaseProvider]가 넘김) 끝낼 때 비운다
/// ([DemoRepository]). 이 노티파이어는 [databaseProvider]를 읽지 않는다. 그 provider가 이것을 보므로
/// 읽으면 순환 의존이 되고, 모드를 바꾸기 전에 읽은 DB는 실제 DB일 수 있어 비우기를 잘못 붙이면 실제
/// 데이터를 지운다. 들어가기와 끝내기는 진행 중이면 같은 Future를 돌려준다(두 번 눌러도 한 번만 함).
///
/// 데모를 끝낼 때는 데모 DB의 표를 한 트랜잭션으로 비운 직후 그 연결을 닫으므로, 그 뒤에 오는 데모 DB 저장은
/// 닫힌 DB의 `StorageError`로 끝난다. 다만 끝내기 전에 시작한 저장은 끝난 뒤 비워지고, 비우는 동안 들어와
/// 그 뒤에 줄 선 저장은 비운 DB에 남을 수 있다(남으면 다음 데모에 샘플을 넣지 않음). 그래서 사용자가 누르지
/// 않았는데 화면이 저절로 쓰는 기록은 끝내는 중([exiting])이면 쓰지 않는다(01 계획의 본 것처럼). 데모에
/// 들어갈 때는 실제 DB(`app.sqlite`)가 열린 채라 그때 돌던 저장은 그대로 끝난다.
class AppModeController extends Notifier<AppMode> {
  Future<void>? _entering;
  Future<Result<DemoEntry>>? _exiting;

  /// 데모를 끝내는 중인지. 그동안 화면이 저절로 쓰는 기록(01 계획의 본 것)은 데모 DB에 적지 않는다
  /// (비운 뒤에 남으면 다음 데모의 샘플을 막음).
  bool get exiting => _exiting != null;

  @override
  AppMode build() {
    final saved = ref
        .watch(sharedPreferencesProvider)
        .getString(PrefKeys.appMode);
    return saved == AppMode.demo.name ? AppMode.demo : AppMode.real;
  }

  /// 데모 모드에 들어간다. 들어온 곳을 남기면 [databaseProvider]가 데모 DB 파일로 바뀐다.
  Future<void> enterDemo(DemoEntry entry) =>
      _entering ??= _enter(entry).whenComplete(() => _entering = null);

  Future<void> _enter(DemoEntry entry) async {
    if (state == AppMode.demo) return;
    final preferences = ref.read(sharedPreferencesProvider);
    await preferences.setString(PrefKeys.demoEntry, entry.name);
    await preferences.setString(PrefKeys.appMode, AppMode.demo.name);
    // (알림은 재설계 예정) 재설계 때 다시 본다. 그전까지 여기에 알림 코드를 붙이지 않는다.
    if (!ref.mounted) return;
    state = AppMode.demo;
  }

  /// 데모 모드를 끝낸다. 데모 DB를 비우고 실제 DB로 돌아간 뒤, 들어온 곳을 돌려준다. 데모 DB를 비우지
  /// 못하면 모드를 바꾸지 않고 [Err]다(10 나의 '데모 모드 끝내기'가 안내한다).
  ///
  /// [demoDatabase]는 부르는 쪽이 `databaseProvider`에서 읽어 넘긴 지금의 데모 DB다. 데모 모드가 아니면
  /// 비우지 않는다.
  Future<Result<DemoEntry>> exitDemo(AppDatabase demoDatabase) =>
      _exiting ??= _exit(demoDatabase).whenComplete(() => _exiting = null);

  Future<Result<DemoEntry>> _exit(AppDatabase demoDatabase) async {
    final preferences = ref.read(sharedPreferencesProvider);
    final entry =
        DemoEntry.values.asNameMap()[preferences.getString(
          PrefKeys.demoEntry,
        )] ??
        (preferences.getBool(PrefKeys.onboardingDone) ?? false
            ? DemoEntry.me
            : DemoEntry.onboarding);
    if (state != AppMode.demo) return Ok(entry);
    if (await DemoRepository(demoDatabase).clearAll() case Err(:final error)) {
      appLog('demo_exit_failed', area: 'app', data: errorLogData(error));
      return Err(error);
    }
    // 비운 데모 DB에 그 뒤의 저장이 남지 않게 모드를 바꾸기 전에 바로 닫는다.
    await _closeQuietly(demoDatabase);
    await preferences.setString(PrefKeys.appMode, AppMode.real.name);
    await preferences.remove(PrefKeys.demoEntry);
    // (알림은 재설계 예정) 재설계 때 다시 본다. 그전까지 여기에 알림 코드를 붙이지 않는다.
    if (ref.mounted) state = AppMode.real;
    return Ok(entry);
  }

  /// 앱을 켤 때 데모 DB를 열지 못해(파일 손상 등) 데모를 버린다(docs/decisions.md 2026-11-14 '앱을 켤 때 데모
  /// DB를 열지 못하면 실제 모드로 돌아간다'). [demoDatabase]를 닫고 실제 모드로 돌린 뒤 들어온 곳을 지우고,
  /// 샘플만 든 데모 파일을 지운다(다음에 데모에 들어가면 새로 만듦). bootstrap이 runApp 전에 부른다.
  Future<void> abandonDemo(AppDatabase demoDatabase) async {
    if (state != AppMode.demo) return;
    await _closeQuietly(demoDatabase);
    final preferences = ref.read(sharedPreferencesProvider);
    await preferences.setString(PrefKeys.appMode, AppMode.real.name);
    await preferences.remove(PrefKeys.demoEntry);
    if (!ref.mounted) return;
    state = AppMode.real;
    if (await ref.read(demoDatabaseFilesProvider).delete() case Err(
      :final error,
    )) {
      appLog(
        'demo_files_delete_failed',
        area: 'app',
        data: errorLogData(error),
      );
    }
  }

  /// 데모 DB 연결을 닫는다. 닫다가 실패해도(이미 망가진 연결 등) 기록만 남긴다.
  ///
  /// 실행기를 먼저 닫아 그 뒤의 문장을 막고, 스트림 정리(`close()`)는 기다리지 않는다. drift는 닫을 때 스트림마다
  /// 끝 신호가 구독자에게 닿기를 기다리는데, 가려진 탭의 화면이 보는 스트림은 Riverpod이 구독을 멈춰 두어 끝
  /// 신호가 쌓이기만 하므로(그 탭에 돌아가거나 구독이 취소될 때 닿음) 기다리면 끝내기가 멈춘다. 실행기는 두 번
  /// 닫아도 된다.
  Future<void> _closeQuietly(AppDatabase demoDatabase) async {
    try {
      await demoDatabase.executor.close();
    } catch (error) {
      _logCloseFailed(error);
    }
    unawaited(demoDatabase.close().catchError(_logCloseFailed));
  }

  void _logCloseFailed(Object error) => appLog(
    'demo_close_failed',
    area: 'app',
    data: {'error': errorKind(error)},
  );
}

/// 열지 못한 데모 DB 파일을 지우는 것([AppModeController.abandonDemo]). 테스트가 덮어쓴다.
final demoDatabaseFilesProvider = Provider<DemoDatabaseFiles>(
  (ref) => const DemoDatabaseFiles(),
);

/// 실제 모드의 폰 DB(`app.sqlite`). 앱 모드와 관계없이 앱 수명 동안 열어 둔다.
///
/// 설치 표식(`installedAt`)과 LMS 상태(`lms*` 키)는 데모 모드에서도 늘 이 DB에서 읽고 쓴다
/// (docs/lms.md '쿠키 금고'). bootstrap이 runApp 전에 열어 시작 작업을 한 인스턴스로 덮어쓴다.
final realDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open(AppMode.real);
  ref.onDispose(() => unawaited(db.close()));
  return db;
});

/// 화면이 보는 폰 DB. real이면 [realDatabaseProvider]의 `app.sqlite`를 그대로 쓰고, demo면
/// `app_demo.sqlite`를 따로 열고(표가 모두 비었으면 샘플을 넣음) 데모를 끝내면 닫는다. 화면 쪽 `AppDatabase` 인스턴스는 이 provider
/// 하나로만 얻는다. 설치 표식·LMS 상태는 이 provider가 아니라 [realDatabaseProvider]로 다룬다.
final databaseProvider = Provider<AppDatabase>((ref) {
  switch (ref.watch(appModeProvider)) {
    case AppMode.real:
      return ref.watch(realDatabaseProvider);
    case AppMode.demo:
      final db = AppDatabase.open(
        AppMode.demo,
        demoSeeder: seedDemo,
        clock: ref.read(clockProvider),
      );
      ref.onDispose(() => unawaited(db.close()));
      return db;
  }
});

/// `settings` 표 저장소. 지금 모드의 폰 DB를 보므로 데모 모드에서는 데모 DB의 설정이다.
/// 설치 표식·LMS 상태(`lms*` 키)는 앱 모드와 관계없이 실제 DB에서 읽고 쓴다(`app/startup.dart`).
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

/// `rules` 표 저장소(내 규칙). 지금 모드의 폰 DB를 본다.
final rulesRepositoryProvider = Provider<RulesRepository>(
  (ref) => RulesRepository(ref.watch(databaseProvider)),
);

/// 아침 브리핑 기록 저장소. 지금 모드의 폰 DB를 본다(데모에서는 데모 DB의 기록).
final briefingRepositoryProvider = Provider<BriefingRepository>(
  (ref) => BriefingRepository(ref.watch(databaseProvider)),
);

/// 되돌리기 저장소. 지금 모드의 폰 DB를 본다.
final undoRepositoryProvider = Provider<UndoRepository>(
  (ref) => UndoRepository(ref.watch(databaseProvider)),
);

/// 배치 계산의 입력(수업 칸·수업 예외·고정 일정·일정·블록) 읽기 저장소. 지금 모드의 폰 DB를 본다.
final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepository(ref.watch(databaseProvider)),
);

/// 할 일 저장소(`tasks` 표, LMS 원본·과목과 함께 읽음). 지금 모드의 폰 DB를 본다.
final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// 할 일 블록 저장소(`plan_blocks` 표). 지금 모드의 폰 DB를 본다.
final planBlockRepositoryProvider = Provider<PlanBlockRepository>(
  (ref) => PlanBlockRepository(ref.watch(databaseProvider)),
);

/// 동기화 기록 저장소(`sync_runs` 표). 지금 모드의 폰 DB를 본다(데모 DB에는 기록이 없다).
final syncRunRepositoryProvider = Provider<SyncRunRepository>(
  (ref) => SyncRunRepository(ref.watch(databaseProvider)),
);

/// LMS 항목 변경 기록 저장소(`lms_item_changes` 표). 지금 모드의 폰 DB를 본다.
final lmsItemChangeRepositoryProvider = Provider<LmsItemChangeRepository>(
  (ref) => LmsItemChangeRepository(ref.watch(databaseProvider)),
);

/// 일정 저장소(`events` 표). 지금 모드의 폰 DB를 본다.
final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => EventRepository(ref.watch(databaseProvider)),
);

/// 모든 일정(시작 순서). 검색 화면이 쓴다.
final allEventsProvider = StreamProvider<List<Event>>(
  (ref) => ref.watch(eventRepositoryProvider).watchAll(),
);

/// 고정 일정 저장소(`fixed_blocks` 표). 지금 모드의 폰 DB를 본다.
final fixedBlockRepositoryProvider = Provider<FixedBlockRepository>(
  (ref) => FixedBlockRepository(ref.watch(databaseProvider)),
);

/// 재계산 결과를 쓰는 저장소(`plan_blocks` 표의 제안·놓침·지운 블록 정리). 지금 모드의 폰 DB를 본다.
final planApplyRepositoryProvider = Provider<PlanApplyRepository>(
  (ref) => PlanApplyRepository(ref.watch(databaseProvider)),
);

/// 재계산 서비스. 지금 모드의 폰 DB를 본다.
final planRecalculatorProvider = Provider<PlanRecalculator>(
  (ref) => PlanRecalculator(
    schedule: ref.watch(scheduleRepositoryProvider),
    tasks: ref.watch(taskRepositoryProvider),
    rules: ref.watch(rulesRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    apply: ref.watch(planApplyRepositoryProvider),
    weekPins: ref.watch(weekPinRepositoryProvider),
    notices: ref.watch(homeNoticeRepositoryProvider),
    rests: RestMarkRepository(ref.watch(databaseProvider)),
    clock: ref.watch(clockProvider),
  ),
);

/// 02 홈 알림 카드(`home_notices` 표). 지금 모드의 폰 DB를 본다.
final homeNoticeRepositoryProvider = Provider<HomeNoticeRepository>(
  (ref) => HomeNoticeRepository(ref.watch(databaseProvider)),
);

/// 주간 리스트에 넣거나 뺀 할 일(`week_pins` 표). 지금 모드의 폰 DB를 본다.
final weekPinRepositoryProvider = Provider<WeekPinRepository>(
  (ref) => WeekPinRepository(ref.watch(databaseProvider)),
);

/// 재계산 계기와 마지막 결과(시간 부족, 급한 순서). `RootApp`이 앱을 켠 동안 늘 듣는다.
final planControllerProvider = NotifierProvider<PlanController, PlanResult?>(
  PlanController.new,
);

/// 앱의 토스트 하나와 그 '되돌리기'. `RootApp`이 모든 화면 위에 그린다.
final toastControllerProvider = NotifierProvider<ToastController, ToastState?>(
  ToastController.new,
);

/// 과목 저장소(`courses` 표의 읽기). 지금 모드의 폰 DB를 본다.
final courseRepositoryProvider = Provider<CourseRepository>(
  (ref) => CourseRepository(ref.watch(databaseProvider)),
);

/// 수업 칸 저장소(`class_slots` 표). 지금 모드의 폰 DB를 본다.
final classSlotRepositoryProvider = Provider<ClassSlotRepository>(
  (ref) => ClassSlotRepository(ref.watch(databaseProvider)),
);

/// 수업 예외 저장소(`class_exceptions` 표). 지금 모드의 폰 DB를 본다.
final classExceptionRepositoryProvider = Provider<ClassExceptionRepository>(
  (ref) => ClassExceptionRepository(ref.watch(databaseProvider)),
);

/// 설정 값. 표에 없는 키는 기본값으로 채워진다.
final settingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// 모션 등급(docs/architecture.md '모션 프리셋'). 앱은 늘 [MotionLevel.full]이다. 앱 안의 모션 선택은
/// 없고 OS의 동작 줄이기·애니메이션 삭제와 기기를 보지 않는다(docs/decisions.md 2026-11-13 '모션은 모든
/// 사람에게 같게 보인다'). 이 값과 별개로 Flutter가 OS 신호를 보고 애니메이션을 줄이는 것은 앱 바인딩이
/// 막는다(`app/app_binding.dart`). 화면 테스트는 이 provider를 [MotionLevel.off]로 덮어쓴다.
final motionLevelProvider = Provider<MotionLevel>((ref) => MotionLevel.full);

/// 설치 토큰 저장소. 앱 수명 동안 하나를 써서 읽은 토큰을 기억한다(docs/architecture.md '앱과 서버 사이 약속
/// (API)').
final installTokenStoreProvider = Provider<InstallTokenStore>(
  (ref) => InstallTokenStore(appSecureStorage),
);

/// 앱 서버 API 클라이언트. 주소는 `AppConfig.apiBase`(`--dart-define=API_BASE_URL`로 덮어씀).
/// 모든 요청에 App Check 토큰과 설치 토큰을 붙인다(`/v1/metrics`·`/v1/week-rate`에는 설치 토큰을 붙이지 않고,
/// `POST /v1/week-rate`에는 제한 사용 App Check 토큰을 붙임). 데모 모드에서는 요청을 보내지 않고 오류를
/// 돌려준다(`ServerApi.demo`).
final apiProvider = Provider<ServerApi>((ref) {
  final installTokens = ref.watch(installTokenStoreProvider);
  final api = ServerApi(
    baseUrl: AppConfig.apiBase,
    demo: ref.watch(appModeProvider) == AppMode.demo,
    appCheckToken: () => FirebaseAppCheck.instance.getToken(),
    limitedAppCheckToken: () => FirebaseAppCheck.instance.getLimitedUseToken(),
    installToken: installTokens.read,
  );
  ref.onDispose(api.close);
  return api;
});

/// /v1/parse 클라이언트. Remote Config `ai_open`이 꺼져 있으면 문장을 보내지 않는다.
final parseClientProvider = Provider<ParseClient>(
  (ref) => ParseClient(ref.watch(apiProvider), aiOpen: readAiOpen),
);

/// AI 비서 에이전트(`/v1/agent`) 클라이언트. 서버가 404를 준 뒤로는 그 실행 동안 닫힌 것으로 기억한다.
final agentClientProvider = Provider<AgentClient>(
  (ref) => AgentClient(
    ref.watch(apiProvider),
    agentOpen: readAgentOpen,
    aiOpen: readAiOpen,
  ),
);

final feedbackClientProvider = Provider<FeedbackClient>(
  (ref) => FeedbackClient(ref.watch(apiProvider)),
);

/// /v1/week-rate 클라이언트(이번 주 돌아보기의 이용자 평균).
final weekRateClientProvider = Provider<WeekRateClient>(
  (ref) => WeekRateClient(ref.watch(apiProvider)),
);

/// Remote Config `feedback_open`. 가져오기가 끝난 뒤의 값이고, 읽지 못하면 닫힌 것으로 본다.
final feedbackOpenProvider = FutureProvider<bool>((ref) async {
  await ref.watch(remoteConfigFetchProvider).done;
  try {
    return FirebaseRemoteConfig.instance.getBool(RemoteConfigKeys.feedbackOpen);
  } on Exception catch (error) {
    appLog(
      'feedback_open_read_failed',
      area: 'feedback',
      data: {'error': errorKind(error)},
    );
    return false;
  }
});

/// 지금 시각. 테스트는 `FixedClock`으로 덮어쓴다.
final clockProvider = Provider<Clock>((ref) => const Clock());

/// 분이 바뀔 때마다 새 값을 내는 지금 시각. 'N분 전'처럼 분마다 바뀌는 문구가 본다.
final minuteClockProvider = NotifierProvider<MinuteClock, DateTime>(
  MinuteClock.new,
);

/// [minuteClockProvider]의 노티파이어. 다음 분이 시작될 때 [clockProvider]의 지금으로 바꾼다.
class MinuteClock extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    final now = ref.watch(clockProvider).now();
    _schedule(now);
    return now;
  }

  void _schedule(DateTime now) {
    _timer?.cancel();
    final next = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    _timer = Timer(next.difference(now), () {
      final current = ref.read(clockProvider).now();
      state = current;
      _schedule(current);
    });
  }
}

/// 숨기지 않은 할 일과 그 LMS 원본·과목(마감순). 할 일·LMS 원본·과목이 바뀌면 다시 낸다.
final taskEntriesProvider = StreamProvider<List<TaskEntry>>(
  (ref) => ref.watch(taskRepositoryProvider).watch(),
);

/// 내 규칙 전부(꺼진 것 포함). 규칙이 바뀌면 다시 낸다.
final rulesProvider = StreamProvider<List<Rule>>(
  (ref) => ref.watch(rulesRepositoryProvider).watch(),
);

/// 배치 설정([PlannerConfig.from], 켜진 규칙을 기본값 위에 덮음). 규칙을 아직 읽지 못했거나 읽지 못하면
/// null이다.
final plannerConfigProvider = Provider<PlannerConfig?>((ref) {
  final rules = ref.watch(rulesProvider).value;
  return rules == null ? null : PlannerConfig.from(rules);
});

/// 모든 수업 칸과 그 과목(숨긴 수업 제외). 수업 카드의 과목 이름, 13·14의 시간표 격자, 수업 시트의 겹침에 쓴다.
final classSlotEntriesProvider = StreamProvider<List<ClassSlotEntry>>(
  (ref) => ref.watch(classSlotRepositoryProvider).watch(),
);

/// 고를 수 있는 과목(이번 학기 LMS 과목과 직접 만든 과목, `CourseRepository.watchSelectable`). 13 수업 시트의
/// 과목 칩이 쓴다.
final selectableCoursesProvider = StreamProvider<List<Course>>(
  (ref) => ref.watch(courseRepositoryProvider).watchSelectable(),
);

/// 모든 고정 일정(`FixedBlockRepository.watch`). 13 고정 일정 탭과 14 온보딩 3단계가 쓴다.
final fixedBlocksProvider = StreamProvider<List<FixedBlock>>(
  (ref) => ref.watch(fixedBlockRepositoryProvider).watch(),
);

/// 논리적 하루 [day](그날 0시)의 일정(`ScheduleRepository.watch`). 하루 경계 설정으로 그날의 범위를 정하고,
/// 일정 표가 바뀌면 다시 낸다. 설정을 읽지 못하면 기본 하루 경계로 본다.
final dayScheduleProvider = StreamProvider.family<Schedule, DateTime>((
  ref,
  day,
) {
  final boundary = ref.watch(
    settingsProvider.select(
      (settings) =>
          settings.value?.dayBoundaryMin ??
          (settings.hasError ? Defaults.dayBoundaryMin : null),
    ),
  );
  if (boundary == null) return const Stream.empty();
  final date = DateTime(day.year, day.month, day.day);
  return ref
      .watch(scheduleRepositoryProvider)
      .watch(
        start: logicalDayStart(date, dayBoundaryMin: boundary),
        end: logicalDayEnd(date, dayBoundaryMin: boundary),
      );
});

/// 마지막 LMS 동기화 시도(건너뛴 기록 제외). LMS 상태 줄의 실패 상태(점검·연결 실패)에 쓴다.
final latestSyncAttemptProvider = StreamProvider<SyncRun?>(
  (ref) => ref.watch(syncRunRepositoryProvider).watchLatestAttempt(),
);

/// 마지막으로 성공한 LMS 동기화. LMS 상태 줄의 '방금'(사용자 새로 고침)에 쓴다.
final latestSyncSuccessProvider = StreamProvider<SyncRun?>(
  (ref) => ref.watch(syncRunRepositoryProvider).watchLatestSuccess(),
);

/// LMS 상태 줄(docs/screens.md 'LMS 상태 줄과 다시 로그인'). 데모 모드면 '샘플 데이터 · 데모'로 고정이다. 실제
/// 모드에서 설정이나 동기화 기록을 아직 읽지 못했거나 읽지 못하면 null이고, 화면은 상태 줄을 그리지 않는다. 원격
/// 스위치는 Remote Config를 가져오는 동안과 읽지 못했을 때 켜진 것으로 본다(앱 기본값과 같음).
final lmsStatusProvider = Provider<LmsStatus?>((ref) {
  final now = ref.watch(minuteClockProvider);
  if (ref.watch(appModeProvider) == AppMode.demo) {
    return lmsStatus(
      demo: true,
      enabled: true,
      session: LmsSessionState.disconnected,
      lastAttempt: null,
      lastSuccessAt: null,
      byUserRefresh: false,
      now: now,
    );
  }
  final settings = ref.watch(settingsProvider).value;
  final attempt = ref.watch(latestSyncAttemptProvider);
  final success = ref.watch(latestSyncSuccessProvider);
  if (settings == null || !attempt.hasValue || !success.hasValue) return null;
  final lastSuccessAt = settings.lmsLastSuccessAt;
  final latestSuccess = success.value;
  return lmsStatus(
    demo: false,
    enabled: ref.watch(lmsConfigProvider).value?.enabled ?? true,
    session: settings.lmsSessionState,
    lastAttempt: attempt.value?.result,
    lastAttemptOffline: attempt.value?.detail == SyncRunDetail.offline,
    lastSuccessAt: lastSuccessAt,
    // '방금'은 마지막 확인을 남긴 동기화가 사용자 새로 고침일 때만이다.
    byUserRefresh:
        latestSuccess != null &&
        latestSuccess.trigger == SyncTrigger.manual &&
        latestSuccess.startedAt == lastSuccessAt,
    now: now,
  );
});

/// Remote Config `fetchAndActivate()`가 끝났는지.
///
/// bootstrap이 runApp 뒤에 시작한 `fetchAndActivate()`가 끝나면(성공·실패·시간 초과 모두)
/// [RemoteConfigFetch.markDone]을 부른다. 앱 열기 계기의 동기화와 `lms/lms_config.dart`의
/// 읽기는 [RemoteConfigFetch.done]을 기다린 뒤에만 시작한다(docs/architecture.md '실행 방법').
final remoteConfigFetchProvider = Provider<RemoteConfigFetch>(
  (ref) => RemoteConfigFetch(),
);

/// [remoteConfigFetchProvider]의 값.
class RemoteConfigFetch {
  final Completer<void> _completer = Completer<void>();

  /// `fetchAndActivate()`가 끝나면 완료된다.
  Future<void> get done => _completer.future;

  /// 끝났는지.
  bool get isDone => _completer.isCompleted;

  /// 끝났음을 알린다. 여러 번 불러도 된다.
  void markDone() {
    if (!_completer.isCompleted) _completer.complete();
  }
}

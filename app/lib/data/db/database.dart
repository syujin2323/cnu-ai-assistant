import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/data/db/database.steps.dart';
import 'package:cnu_ai_assistant/data/db/enum_converter.dart';
import 'package:cnu_ai_assistant/data/db/json_converters.dart';
import 'package:cnu_ai_assistant/data/db/kst_date_time_converter.dart';
import 'package:cnu_ai_assistant/data/db/tables.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// 폰 DB. docs/architecture.md '폰 DB (drift)'.
///
/// 화면 쪽 인스턴스는 `databaseProvider` 하나로만 만든다. 앱 모드에 따라 파일이 다르다
/// ([open]). 첫 테스트 배포(0.1.0+1, 1판) 뒤라 테이블을 바꿀 때는 [schemaVersion]을 1 올리고
/// `make db-schema`로 스냅샷과 단계 도우미를 만든 뒤 [_upgrade]에 그 단계를 더한다.
@DriftDatabase(
  tables: [
    Courses,
    ClassSlots,
    ClassExceptions,
    FixedBlocks,
    Events,
    Tasks,
    PlanBlocks,
    Rules,
    LmsItems,
    LmsItemChanges,
    Briefings,
    SyncRuns,
    SyncLeases,
    Settings,
    UndoLog,
    TaskLevelDefaults,
    WeekPins,
    HomeNotices,
    RestMarks,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// [demoSeeder]가 있으면 데모 DB다. 열 때 모든 표가 비어 있으면(파일을 처음 만들었거나 데모를 끝내며
  /// 비운 뒤) 한 트랜잭션 안에서 그 함수로 샘플을 넣고, [clock]의 지금을 넘긴다(docs/architecture.md
  /// '데모 모드'). 행이 하나라도 있으면(하루를 넘긴 데모 포함) 다시 넣지 않는다.
  AppDatabase(super.e, {this._demoSeeder, this._clock = const Clock()});

  final DemoSeeder? _demoSeeder;
  final Clock _clock;

  /// 앱 모드의 DB 파일을 연다. real은 `app.sqlite`, demo는 `app_demo.sqlite`이고
  /// 둘 다 앱 문서 폴더에 있다. iOS는 `AppDelegate.swift`가 이 폴더를 백업에서
  /// 빼므로, 앱에서 폴더를 바꾸면 그 코드도 함께 바꾼다. 데모 DB는
  /// [demoSeeder]로 샘플을 넣는다(`databaseProvider`가 넘긴다). [native]는 테스트가 임시 폴더의 파일 DB를
  /// 백그라운드 연결로 열 때만 넘긴다.
  static AppDatabase open(
    AppMode mode, {
    DemoSeeder? demoSeeder,
    Clock clock = const Clock(),
    DriftNativeOptions? native,
  }) => AppDatabase(
    driftDatabase(name: fileName(mode), native: native),
    demoSeeder: demoSeeder,
    clock: clock,
  );

  /// 다른 연결이 쓰는 동안 쓰기가 기다리는 시간(밀리초, `PRAGMA busy_timeout`).
  static const int busyTimeoutMs = 5000;

  /// 앱 모드의 DB 파일 이름(확장자 `.sqlite` 앞). 열지 못한 데모 DB를 지울 때도 쓴다
  /// (`data/db/demo_database_files.dart`).
  static String fileName(AppMode mode) => switch (mode) {
    AppMode.real => 'app',
    AppMode.demo => 'app_demo',
  };

  /// 메모리에만 있는 DB(테스트용).
  factory AppDatabase.memory() => AppDatabase(NativeDatabase.memory());

  /// 백그라운드 작업 엔진(다른 연결)이 썼을 수 있는 표의 스트림을 다시 읽게 한다. 다른 연결의 쓰기는 이 연결의
  /// 스트림에 전해지지 않으므로 앱으로 돌아올 때 부른다(docs/architecture.md '앱 코드 규약'의 백그라운드 작업).
  void markBackgroundWritesUpdated() => markTablesUpdated([
    lmsItems,
    lmsItemChanges,
    courses,
    syncRuns,
    tasks,
    settings,
  ]);

  Future<void>? _closing;

  /// 연결을 닫는다. 여러 곳이 불러도(데모 끝내기와 `databaseProvider`의 정리 등) 한 번만 닫고 모두 같은 끝을
  /// 기다린다. drift의 닫기를 겹쳐 부르면 두 스트림 정리가 같은 목록을 돌며 바꿔 오류가 난다.
  @override
  Future<void> close() => _closing ??= super.close();

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // 파일이 이 앱보다 새 스키마 버전이면(옛 빌드를 다시 설치했거나, 표를 바꾼 Shorebird 패치를 되돌린
    // 경우) 알아볼 수 있는 오류로 멈추고 파일은 그대로 둔다(지우거나 덮어쓰지 않음). 시작 실패 화면이 최신
    // 빌드를 안내한다. 올리는 단계는 버전마다 하나이고 지난 단계는 고치지 않는다(docs/architecture.md
    // '폰 DB'). 단계는 `make db-schema`가 만든 `database.steps.dart`의 그 버전 스키마로 쓴다.
    onUpgrade: (migrator, from, to) async {
      if (from > to) throw NewerDatabaseException(from, to);
      await _upgrade(migrator, from, to);
    },
    beforeOpen: (details) async {
      // SQLite는 외래 키 검사를 연결마다 켜야 한다.
      await customStatement('PRAGMA foreign_keys = ON');
      // 백그라운드 isolate(R1)와 같은 파일을 함께 쓰므로 WAL 모드로 두고, 다른 연결이 쓰는 동안에는 곧바로
      // 'database is locked'로 실패하지 않고 5초까지 기다린다(docs/architecture.md '앱 코드 규약'의 백그라운드
      // 작업). 메모리 DB에서는 효과가 없다.
      await customStatement('PRAGMA busy_timeout = $busyTimeoutMs');
      await customStatement('PRAGMA journal_mode = WAL');
      if (_demoSeeder case final seed?) await _seedIfEmpty(seed);
    },
  );

  /// [from] 판의 파일을 [to] 판으로 올린다. 버전마다 한 단계이고, 단계 안의 표 정의는 그 버전의 스냅샷
  /// (`database.steps.dart`)을 쓴다. 지금 코드의 표 정의를 쓰면 나중에 열을 더 넣었을 때 옛 단계가 바뀐다.
  static final _upgrade = stepByStep(
    // 2판(docs/decisions.md 2026-12-03 자동 배치 앞단): 할 일의 중요도·난이도·'말한 값으로 두기'·남은 시간
    // 조정분·급함·걸린 시간을 적은 때, 과목 중요도, 과목·종류 짝 수정값 표. 모두 null이나 기본값이 있어
    // 이미 있는 행은 그대로이고, 난이도·중요도의 자동값은 저장하지 않으므로 채울 것이 없다.
    from1To2: (m, schema) async {
      await m.addColumn(schema.courses, schema.courses.importance);
      for (final column in [
        schema.tasks.importance,
        schema.tasks.difficulty,
        schema.tasks.estimateExact,
        schema.tasks.extraMin,
        schema.tasks.urgent,
        schema.tasks.actualAt,
      ]) {
        await m.addColumn(schema.tasks, column);
      }
      await m.createTable(schema.taskLevelDefaults);
    },
    // 3판(docs/decisions.md 2026-12-03 '주간 리스트는 …'): 주간 리스트에 넣거나 뺀 할 일.
    from2To3: (m, schema) async {
      await m.createTable(schema.weekPins);
    },
    // 4판(docs/decisions.md 2026-12-03 '실행 결과를 …', '조기 완료 추천 카드와 …'): 02 홈 알림 카드와 쉬는 시간.
    from3To4: (m, schema) async {
      await m.createTable(schema.homeNotices);
      await m.createTable(schema.restMarks);
    },
    // 5판(docs/decisions.md 2026-12-09 '이번 주 돌아보기를 기획 명세 2판대로 넓힌다'): 일정의 여가 표시.
    // null이 '고르지 않음'이라 이미 있는 일정은 그대로 둔다.
    from4To5: (m, schema) async {
      await m.addColumn(schema.events, schema.events.leisure);
    },
  );

  /// 모든 표가 비어 있으면 [seed]로 샘플을 넣는다. 비었는지 보거나 넣다가 무엇이 실패하든(샘플 코드의
  /// `Error`까지. 넣기는 트랜잭션이라 아무것도 남지 않음) 기록만 남기고 빈 데모로 연다. 여기서 던지면 데모
  /// DB가 열리지 않아 데모를 끝낼 수도 없게 되고, 처음 만들 때라면 그 파일은 다음에도 열리지 않기 때문이다.
  Future<void> _seedIfEmpty(DemoSeeder seed) async {
    try {
      for (final table in allTables) {
        final row = await customSelect(
          'SELECT 1 FROM "${table.actualTableName}" LIMIT 1',
        ).getSingleOrNull();
        if (row != null) return;
      }
      await transaction(() => seed(this, _clock.now()));
    } catch (error) {
      // 샘플 코드의 Error도 열기를 막지 않도록 모두 잡는다(위 설명).
      appLog(
        'demo_seed_failed',
        area: 'storage',
        data: {'error': errorKind(error)},
      );
    }
  }
}

/// 데모 DB에 샘플을 넣는 함수(`data/demo/demo_seed.dart`의 `seedDemo`). [now]는 넣는 때다.
typedef DemoSeeder = Future<void> Function(AppDatabase db, DateTime now);

/// 폰 DB 파일이 이 앱보다 새 스키마 버전으로 만들어졌다. 파일은 그대로 두고 앱을 시작하지 않는다
/// (20 시스템의 시작 실패 화면, docs/screens.md '20 시스템').
final class NewerDatabaseException implements Exception {
  const NewerDatabaseException(this.fileVersion, this.appVersion);

  /// 파일의 스키마 버전(`user_version`).
  final int fileVersion;

  /// 이 앱의 [AppDatabase.schemaVersion].
  final int appVersion;

  @override
  String toString() =>
      'NewerDatabaseException(file: $fileVersion, app: $appVersion)';
}

// 지난주 지킨 비율 보내기. docs/architecture.md '앱과 서버 사이 약속 (API)'의 주간 비율.
//
// 이번 주 돌아보기의 이용자 평균에 쓰도록, 사용 지표를 켠 동안(실제 DB `settings`의 `metricsEnabled`) 실제 모드에서
// 지난주(월–일) 마감의 지킨 비율 하나를 보낸다. 사용 지표와 같은 계기(앱을 켤 때 Remote Config를 받은 뒤, 앱으로
// 돌아올 때)에 [WeekRateReporter.run]이 돈다.
// - 지난주에 마감인 할 일이 없으면 보내지 않는다(비율이 없음).
// - 보내기 전에 `weekRateSentFor`를 지난주 월요일로 적는다. 그래서 한 주는 많아야 한 번 보내고, 보내다 실패한 주는
//   다시 보내지 않는다. 서버는 설치 토큰을 받지 않아 같은 보고를 가려내지 못하므로, 닿았는지 모르는 보고를 다시 보내면
//   두 번 셀 수 있다(docs/decisions.md 2026-12-09 '이번 주 돌아보기를 기획 명세 2판대로 넓힌다'의 이용자 평균).
// - 데모 모드에서는 적지도 보내지도 않는다(실제 모드로 돌아온 뒤 보냄). 비율은 실제 모드의 할 일로만 센다.
// 로그에는 결과와 이름 꼴 값만 남긴다.

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 한 주(그 주 월요일)의 지킨 비율 하나를 보낸다(`POST /v1/week-rate`).
typedef WeekRateSend = Future<Result<void>> Function({
  required DateTime week,
  required int percent,
});

/// 지난주 지킨 비율을 한 주에 많아야 한 번 보낸다.
class WeekRateReporter {
  WeekRateReporter({
    required AppDatabase realDb,
    required this._send,
    required this._clock,
    required this._isDemo,
  }) : _db = realDb;

  final AppDatabase _db;
  final WeekRateSend _send;
  final Clock _clock;
  final bool Function() _isDemo;
  Future<void>? _running;

  /// 한 번 돈다. 돌고 있으면 그 Future를 돌려준다. 던지지 않는다.
  Future<void> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<void> _run() async {
    if (_isDemo()) return;
    final settingsRepository = SettingsRepository(_db);
    final AppSettings settings;
    switch (await settingsRepository.read()) {
      case Ok(:final value):
        settings = value;
      case Err(:final error):
        _log('week_rate_settings_failed', errorLogData(error));
        return;
    }
    if (!settings.metricsEnabled) return;

    final thisMonday = logicalWeekStart(
      _clock.now(),
      dayBoundaryMin: settings.dayBoundaryMin,
    );
    final lastMonday = DateTime(
      thisMonday.year,
      thisMonday.month,
      thisMonday.day - 7,
    );
    final week = isoDate(lastMonday);
    if (settings.weekRateSentFor == week) return;

    final List<TaskEntry> tasks;
    switch (await TaskRepository(_db).read()) {
      case Ok(:final value):
        tasks = value;
      case Err(:final error):
        _log('week_rate_read_failed', errorLogData(error));
        return;
    }
    final percent = computeKeptPercent(
      countWeekTallies(tasks, monday: lastMonday, weeks: 1).single,
    );
    if (percent == null) return;

    // 보내기 전에 적는다. 적지 못하면 보내지 않는다(다시 보낼 수 있게 되므로).
    final saved = await settingsRepository.write(
      SettingKeys.weekRateSentFor,
      week,
    );
    if (saved case Err(:final error)) {
      _log('week_rate_save_failed', errorLogData(error));
      return;
    }
    switch (await _send(week: lastMonday, percent: percent)) {
      case Ok():
        _log('week_rate_sent', const {});
      case Err(:final error):
        _log('week_rate_send_failed', errorLogData(error));
    }
  }

  static void _log(String event, Map<String, Object> data) =>
      appLog(event, area: 'week_rate', data: data);
}

/// 앱의 지난주 지킨 비율 보내기. 늘 실제 DB를 읽고, 보낼 때마다 지금 모드의 서버 클라이언트를 쓴다.
final weekRateReporterProvider = Provider<WeekRateReporter>(
  (ref) => WeekRateReporter(
    realDb: ref.watch(realDatabaseProvider),
    send: ({required week, required percent}) =>
        ref.read(weekRateClientProvider).post(week: week, percent: percent),
    clock: ref.watch(clockProvider),
    isDemo: () => ref.read(appModeProvider) == AppMode.demo,
  ),
);

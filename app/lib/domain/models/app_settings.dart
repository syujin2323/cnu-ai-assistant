// 설정 값. docs/architecture.md '폰 DB'의 `settings` 표(key TEXT 기본 키, value TEXT JSON).
//
// [AppSettings]는 그 표의 행을 읽어 만든 값 객체다. 표에 없거나 형식이 맞지 않는 키는
// [AppSettings.defaults]의 값을 쓴다. 키를 더하면 docs/architecture.md의 키 목록,
// [SettingKeys], [AppSettings]를 같은 PR에서 함께 고친다.
//
// 하루 창·수업 버퍼·식사는 여기에 두지 않는다. 기본값은 `domain/defaults.dart`(임시값)에, 사용자가 바꾼 값은
// `rules` 표에 있다. 알림 설정(`notify*`)은 여기에 두고 10 나 › 알림에서만 바꾼다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/lms_session_state.dart';
import 'package:cnu_ai_assistant/domain/models/value_codec.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';

/// `settings` 표의 키 이름.
abstract final class SettingKeys {
  static const dayBoundaryMin = 'dayBoundaryMin';
  static const aiEnabled = 'aiEnabled';
  static const aiConsentAt = 'aiConsentAt';
  static const aiConsentVersion = 'aiConsentVersion';
  static const aiLimitReachedOn = 'aiLimitReachedOn';
  static const privacyConsentAt = 'privacyConsentAt';
  static const metricsEnabled = 'metricsEnabled';
  static const metricsLastSentOn = 'metricsLastSentOn';
  static const metricsSuggestedDays = 'metricsSuggestedDays';
  static const metricsConfirmedDays = 'metricsConfirmedDays';
  static const weekRateSentFor = 'weekRateSentFor';
  static const lmsSessionState = 'lmsSessionState';
  static const lmsLastSuccessAt = 'lmsLastSuccessAt';
  static const lmsLastConnectedAt = 'lmsLastConnectedAt';
  static const lmsCredentialRejected = 'lmsCredentialRejected';
  static const lmsTimetableImportedAt = 'lmsTimetableImportedAt';
  static const dueTodayTimeSensitive = 'dueTodayTimeSensitive';
  static const showTravelMeal = 'showTravelMeal';
  static const onboardingSkipped = 'onboardingSkipped';
  static const installedAt = 'installedAt';
  static const weekRecords = 'weekRecords';
  static const showRecordComparison = 'showRecordComparison';
  static const notifyEnabled = 'notifyEnabled';
  static const notifyWakeMin = 'notifyWakeMin';
  static const notifyBedMin = 'notifyBedMin';
  static const notifyBriefing = 'notifyBriefing';
  static const notifyTaskStart = 'notifyTaskStart';
  static const notifyDailyCap = 'notifyDailyCap';
  static const notifyPermissionAskedAt = 'notifyPermissionAskedAt';

  /// 모든 키. docs/architecture.md '폰 DB'의 목록과 같은 순서다.
  static const List<String> all = [
    dayBoundaryMin,
    aiEnabled,
    aiConsentAt,
    aiConsentVersion,
    aiLimitReachedOn,
    privacyConsentAt,
    metricsEnabled,
    metricsLastSentOn,
    metricsSuggestedDays,
    metricsConfirmedDays,
    weekRateSentFor,
    lmsSessionState,
    lmsLastSuccessAt,
    lmsLastConnectedAt,
    lmsCredentialRejected,
    lmsTimetableImportedAt,
    dueTodayTimeSensitive,
    showTravelMeal,
    onboardingSkipped,
    installedAt,
    weekRecords,
    showRecordComparison,
    notifyEnabled,
    notifyWakeMin,
    notifyBedMin,
    notifyBriefing,
    notifyTaskStart,
    notifyDailyCap,
    notifyPermissionAskedAt,
  ];
}

/// `settings` 표를 읽어 만든 설정 값.
class AppSettings {
  const AppSettings({
    required this.dayBoundaryMin,
    required this.aiEnabled,
    required this.aiConsentAt,
    required this.aiConsentVersion,
    required this.aiLimitReachedOn,
    required this.privacyConsentAt,
    required this.metricsEnabled,
    required this.metricsLastSentOn,
    required this.metricsSuggestedDays,
    required this.metricsConfirmedDays,
    required this.weekRateSentFor,
    required this.lmsSessionState,
    required this.lmsLastSuccessAt,
    required this.lmsLastConnectedAt,
    required this.lmsCredentialRejected,
    required this.lmsTimetableImportedAt,
    required this.dueTodayTimeSensitive,
    required this.showTravelMeal,
    required this.onboardingSkipped,
    required this.installedAt,
    required this.weekRecords,
    required this.showRecordComparison,
    required this.notifyEnabled,
    required this.notifyWakeMin,
    required this.notifyBedMin,
    required this.notifyBriefing,
    required this.notifyTaskStart,
    required this.notifyDailyCap,
    required this.notifyPermissionAskedAt,
  });

  /// 표가 비어 있을 때의 값. docs/architecture.md '폰 DB'의 키별 기본값이다.
  static const defaults = AppSettings(
    dayBoundaryMin: Defaults.dayBoundaryMin,
    aiEnabled: false,
    aiConsentAt: null,
    aiConsentVersion: null,
    aiLimitReachedOn: null,
    privacyConsentAt: null,
    metricsEnabled: true,
    metricsLastSentOn: null,
    metricsSuggestedDays: [],
    metricsConfirmedDays: [],
    weekRateSentFor: null,
    lmsSessionState: LmsSessionState.disconnected,
    lmsLastSuccessAt: null,
    lmsLastConnectedAt: null,
    lmsCredentialRejected: false,
    lmsTimetableImportedAt: null,
    dueTodayTimeSensitive: false,
    showTravelMeal: true,
    onboardingSkipped: [],
    installedAt: null,
    weekRecords: [],
    showRecordComparison: true,
    notifyEnabled: true,
    notifyWakeMin: Defaults.wakeMin,
    notifyBedMin: Defaults.bedtimeMin,
    notifyBriefing: true,
    notifyTaskStart: true,
    notifyDailyCap: Defaults.notifyCap,
    notifyPermissionAskedAt: null,
  );

  /// `settings` 표의 값(키별로 JSON을 풀어 둔 값)으로 만든다.
  /// 없는 키와 형식이 맞지 않는 값은 [defaults]의 값을 쓴다.
  factory AppSettings.fromValues(Map<String, Object?> values) {
    const d = defaults;
    return AppSettings(
      dayBoundaryMin:
          _minuteOfDayOrNull(values[SettingKeys.dayBoundaryMin]) ??
          d.dayBoundaryMin,
      aiEnabled: _boolOrNull(values[SettingKeys.aiEnabled]) ?? d.aiEnabled,
      aiConsentAt:
          tryDecodeDateTime(values[SettingKeys.aiConsentAt]) ?? d.aiConsentAt,
      aiConsentVersion:
          _positiveIntOrNull(values[SettingKeys.aiConsentVersion]) ??
          d.aiConsentVersion,
      aiLimitReachedOn:
          _isoDateOrNull(values[SettingKeys.aiLimitReachedOn]) ??
          d.aiLimitReachedOn,
      privacyConsentAt:
          tryDecodeDateTime(values[SettingKeys.privacyConsentAt]) ??
          d.privacyConsentAt,
      metricsEnabled:
          _boolOrNull(values[SettingKeys.metricsEnabled]) ?? d.metricsEnabled,
      metricsLastSentOn:
          _isoDateOrNull(values[SettingKeys.metricsLastSentOn]) ??
          d.metricsLastSentOn,
      metricsSuggestedDays:
          _isoDatesOrNull(values[SettingKeys.metricsSuggestedDays]) ??
          d.metricsSuggestedDays,
      metricsConfirmedDays:
          _isoDatesOrNull(values[SettingKeys.metricsConfirmedDays]) ??
          d.metricsConfirmedDays,
      weekRateSentFor:
          _isoDateOrNull(values[SettingKeys.weekRateSentFor]) ??
          d.weekRateSentFor,
      lmsSessionState:
          tryEnumFromSnake(
            LmsSessionState.values,
            values[SettingKeys.lmsSessionState],
          ) ??
          d.lmsSessionState,
      lmsLastSuccessAt:
          tryDecodeDateTime(values[SettingKeys.lmsLastSuccessAt]) ??
          d.lmsLastSuccessAt,
      lmsLastConnectedAt:
          tryDecodeDateTime(values[SettingKeys.lmsLastConnectedAt]) ??
          d.lmsLastConnectedAt,
      lmsCredentialRejected:
          _boolOrNull(values[SettingKeys.lmsCredentialRejected]) ??
          d.lmsCredentialRejected,
      lmsTimetableImportedAt:
          tryDecodeDateTime(values[SettingKeys.lmsTimetableImportedAt]) ??
          d.lmsTimetableImportedAt,
      dueTodayTimeSensitive:
          _boolOrNull(values[SettingKeys.dueTodayTimeSensitive]) ??
          d.dueTodayTimeSensitive,
      showTravelMeal:
          _boolOrNull(values[SettingKeys.showTravelMeal]) ?? d.showTravelMeal,
      onboardingSkipped:
          _onboardingStepsOrNull(values[SettingKeys.onboardingSkipped]) ??
          d.onboardingSkipped,
      installedAt:
          tryDecodeDateTime(values[SettingKeys.installedAt]) ?? d.installedAt,
      weekRecords:
          _weekRecordsOrNull(values[SettingKeys.weekRecords]) ?? d.weekRecords,
      showRecordComparison:
          _boolOrNull(values[SettingKeys.showRecordComparison]) ??
          d.showRecordComparison,
      notifyEnabled:
          _boolOrNull(values[SettingKeys.notifyEnabled]) ?? d.notifyEnabled,
      notifyWakeMin:
          _minuteOfDayOrNull(values[SettingKeys.notifyWakeMin]) ??
          d.notifyWakeMin,
      notifyBedMin:
          _minuteOfDayOrNull(values[SettingKeys.notifyBedMin]) ??
          d.notifyBedMin,
      notifyBriefing:
          _boolOrNull(values[SettingKeys.notifyBriefing]) ?? d.notifyBriefing,
      notifyTaskStart:
          _boolOrNull(values[SettingKeys.notifyTaskStart]) ?? d.notifyTaskStart,
      notifyDailyCap:
          _notifyCapOrNull(values[SettingKeys.notifyDailyCap]) ??
          d.notifyDailyCap,
      notifyPermissionAskedAt:
          tryDecodeDateTime(values[SettingKeys.notifyPermissionAskedAt]) ??
          d.notifyPermissionAskedAt,
    );
  }

  /// 하루 경계(자정 기준 분). 기본값은 [Defaults.dayBoundaryMin](임시값).
  ///
  /// 쓸 때는 [Defaults.dayBoundaryChoices]만 받고, 읽을 때는 하루 안(0–1439)이면 그대로 쓴다.
  /// 고르는 값이 바뀌어도 이미 저장된 사용자의 값을 말없이 되돌리지 않기 위해서다.
  final int dayBoundaryMin;

  /// AI 사용 여부(선택 동의). false면 AI 경로(`/v1/parse`, 스토어 공개 뒤의 `/v1/extract`)를 부르지 않고
  /// 06 AI 비서는 직접 추가 폼으로 동작한다(docs/screens.md '06 AI 비서'·'AI 사용 동의').
  final bool aiEnabled;

  /// AI 사용에 동의한 시각.
  final DateTime? aiConsentAt;

  /// 동의한 AI 사용 동의 문구의 판. null이면 1판(판을 적기 전의 동의)이다. 2판은 AI 비서 에이전트가 보내는
  /// 항목(할 일·일정의 제목 등)을 적은 문구이고, `agent_open`이 켜진 뒤 1판 동의자는 06에 들어올 때 다시
  /// 묻는다(docs/decisions.md 2026-12-03 'AI 비서를 도구를 쓰는 에이전트로 바꾼다').
  final int? aiConsentVersion;

  /// `/v1/parse`에서 429(`install_limit`, 설치당 하루 한도를 다 씀)를 받은 한국 달력 날짜(`YYYY-MM-DD`). 그날은
  /// 문장을 보내지 않고 10 나 › AI가 '오늘 사용량을 다 썼어요'를 보인다(docs/decisions.md 2026-11-15 '오늘 AI
  /// 사용량을 다 쓴 날을 기억한다'). 서버가 한도를 세는 날이라 논리적 하루가 아니라 달력 날짜다. 적는 곳은 06 AI
  /// 비서다.
  final String? aiLimitReachedOn;

  /// 14 온보딩 1단계에서 개인정보 처리 안내(필수)에 동의한 시각. 로그인 폼 PR이 적는다.
  final DateTime? privacyConsentAt;

  /// (R1) 지표 전송을 켰는지. AI 동의와 별개다.
  final bool metricsEnabled;

  /// (R1) 마지막으로 지표를 보낸 논리적 하루(`YYYY-MM-DD`). 이 날까지는 다시 보내지 않는다. 지표를 켤 때
  /// 어제로 적어 켠 날부터의 숫자만 보낸다.
  final String? metricsLastSentOn;

  /// (R1) 배치 엔진의 제안이 있던 논리적 하루(`YYYY-MM-DD`, 오름차순, 겹치지 않음). 지난 날의 제안 블록은 다음
  /// 재계산이 지우므로, 지표를 켠 동안 앱이 그날 본 것을 적어 두었다가 지표의 `todaySuggested`에 쓴다. 지표를 끄면
  /// 비운다.
  final List<String> metricsSuggestedDays;

  /// (R1) 09 일간의 '모두 확정'이나 근거 시트의 [확정]으로 블록을 확정한 논리적 하루(`YYYY-MM-DD`, 오름차순,
  /// 겹치지 않음. 확정한 블록의 날이 아니라 누른 날). 01 계획의 확정은 `briefings.confirmedAt`에 있으므로, 지표를
  /// 켠 동안 이 둘의 확정을 적어 두었다가 지표의 `planConfirmed`에 함께 쓴다. 지표를 끄면 비운다.
  final List<String> metricsConfirmedDays;

  /// (R1) 지난주 지킨 비율을 보낸 주의 월요일(`YYYY-MM-DD`). 보내기 전에 적으므로 이 주는 다시 보내지 않는다
  /// (`data/week_rate_reporter.dart`). 사용 지표를 다시 켤 때 지난주 월요일로 적어 꺼 둔 동안의 주를 보내지 않는다.
  final String? weekRateSentFor;

  /// LMS 세션 상태.
  final LmsSessionState lmsSessionState;

  /// 화면의 '마지막 확인 시각'. `normal`·`empty`·`partial`로 끝난 동기화의 시작
  /// 시각이고, 지금 값보다 늦을 때만 바꾼다.
  final DateTime? lmsLastSuccessAt;

  /// 마지막으로 `connecting`에서 `active`가 된 시각.
  final DateTime? lmsLastConnectedAt;

  /// 저장된 학번·비밀번호로 조용히 다시 로그인했다가 '학번·비밀번호 틀림'을 받았는지(docs/lms.md '학번·비밀번호와
  /// 자동 재로그인'). true면 사용자가 다시 로그인할 때까지 그 값으로 다시 시도하지 않고, 다시 로그인에 성공하면
  /// false로 돌린다. 앱을 다시 켜도 남고 백그라운드도 읽는다.
  final bool lmsCredentialRejected;

  /// 통합정보시스템에서 시간표를 마지막으로 불러온 시각(처음 불러오기와 13 시간표·고정 일정의 새로 고침). 13의 부제
  /// '{날짜} 불러옴'에 쓴다. 불러온 적이 없으면 null이다.
  final DateTime? lmsTimetableImportedAt;

  /// (R1) 마감 당일 알림을 '시간 민감' 알림으로 보낼지.
  final bool dueTodayTimeSensitive;

  /// 10 나 › 일정의 '이동·점심 시간 표시'(기본 켬). 끄면 01 계획·02 홈·09 일간이 이동·점심 카드를
  /// 그리지 않고 11 주간은 막대에서 이동을 뺀다. 배치는 그 시간을 그대로 비운다(docs/screens.md '이동·점심 시간
  /// 표시').
  final bool showTravelMeal;

  /// 건너뛴 온보딩 단계의 번호(docs/architecture.md '온보딩'의 1–4. 지금은 3단계만 건너뛸 수 있다).
  /// 이 값을 쓰는 화면은 문서에 없다(홈 위 카드가 아님). 늘 1–4의 중복 없는 오름차순 목록이다.
  final List<int> onboardingSkipped;

  /// 설치 표식. 첫 실행 때 보안 저장소를 비운 뒤 적는다(docs/lms.md '쿠키 금고').
  final DateTime? installedAt;

  /// 이번 주와 지난 주들의 주간 리스트 기록(분량과 한 시간, 오래된 주부터 9주까지). 재계산이 이번 주 값을 바꿔
  /// 적고, 03 주간 탭의 비교 문구(기획 답변 M-1)가 읽는다(domain/motivation.dart).
  final List<WeekRecord> weekRecords;

  /// 10 나의 '기록 비교 문구 보기'(기본 켬, 기획 답변 M-14). 끄면 비교 문구를 보이지 않는다. 추천 카드와 과부하
  /// 숫자는 기능이라 이 스위치로 끄지 않는다.
  final bool showRecordComparison;

  /// (R1) 10 나 › 알림의 '알림 전체'(기본 켬). 끄면 아무 알림도 예약하지 않는다(docs/screens.md '18 알림').
  final bool notifyEnabled;

  /// (R1) 평소 기상 시각(자정 기준 분). 방해 금지가 끝나고 아침 브리핑 시각을 정한다. 쓸 때와 읽을 때 모두 하루
  /// 안(0–1439)이면 받는다. 10 나가 고르는 범위([Defaults.notifyWakeRange])가 바뀌어도 저장된 값을 되돌리지 않는다.
  final int notifyWakeMin;

  /// (R1) 평소 취침 시각(자정 기준 분, 0–1439). 방해 금지가 시작한다. [notifyWakeMin]보다 늦으면 자정을 넘는다.
  final int notifyBedMin;

  /// (R1) 아침 브리핑 알림(기본 켬).
  final bool notifyBriefing;

  /// (R1) 할 일 시작 알림(기본 켬).
  final bool notifyTaskStart;

  /// (R1) 논리적 하루에 보내는 할 일 시작·마감 임박 알림 수([Defaults.notifyCapRange] 안. 아침 브리핑은 세지 않음).
  /// 범위 밖의 값은 읽을 때 기본값이다.
  final int notifyDailyCap;

  /// (R1) 앱이 알림 권한을 물은 시각(첫 확정 뒤의 안내 시트, 10 나 › 알림의 [켜기]가 OS 권한 창을 띄울 때 적음). 적힌
  /// 뒤로는 안내 시트를 저절로 띄우지 않고, [켜기]는 이 앱의 OS 알림 설정을 연다(docs/screens.md '10 나'·'18 알림').
  final DateTime? notifyPermissionAskedAt;

  /// [key]에 쓸 Dart 값을 `settings` 표의 JSON 값으로 바꾼다.
  ///
  /// 값의 형은 그 키의 필드와 같아야 한다. 예를 들어 `lmsSessionState`에는
  /// [LmsSessionState], `aiConsentAt`에는 `DateTime` 또는 null을 넘긴다. 모르는 키,
  /// 맞지 않는 형, null을 받지 않는 키의 null, 고를 수 없는 하루 경계, 1–4의 중복 없는
  /// 오름차순 목록이 아닌 건너뛴 온보딩 단계, 하루 밖의 알림 시각, 범위 밖의 하루 최대 알림 수는 프로그래밍 오류로
  /// 보고 [ArgumentError]를 던진다.
  static Object? encodeValue(String key, Object? value) {
    return switch (key) {
      SettingKeys.dayBoundaryMin => _requireDayBoundary(key, value),
      SettingKeys.aiEnabled ||
      SettingKeys.metricsEnabled ||
      SettingKeys.lmsCredentialRejected ||
      SettingKeys.dueTodayTimeSensitive ||
      SettingKeys.showTravelMeal ||
      SettingKeys.showRecordComparison ||
      SettingKeys.notifyEnabled ||
      SettingKeys.notifyBriefing ||
      SettingKeys.notifyTaskStart => _require<bool>(key, value),
      SettingKeys.notifyWakeMin ||
      SettingKeys.notifyBedMin => _requireMinuteOfDay(key, value),
      SettingKeys.notifyDailyCap => _requireNotifyCap(key, value),
      SettingKeys.weekRecords => [
        for (final record in _require<List<WeekRecord>>(key, value))
          record.toJson(),
      ],
      SettingKeys.aiConsentAt ||
      SettingKeys.privacyConsentAt ||
      SettingKeys.lmsLastSuccessAt ||
      SettingKeys.lmsLastConnectedAt ||
      SettingKeys.lmsTimetableImportedAt ||
      SettingKeys.installedAt ||
      SettingKeys.notifyPermissionAskedAt =>
        value == null ? null : encodeDateTime(_require<DateTime>(key, value)),
      SettingKeys.aiConsentVersion =>
        value == null ? null : _requirePositiveInt(key, value),
      SettingKeys.aiLimitReachedOn ||
      SettingKeys.metricsLastSentOn ||
      SettingKeys.weekRateSentFor =>
        value == null ? null : _requireIsoDate(key, value),
      SettingKeys.lmsSessionState => snakeName(
        _require<LmsSessionState>(key, value),
      ),
      SettingKeys.metricsSuggestedDays ||
      SettingKeys.metricsConfirmedDays => _requireIsoDates(key, value),
      SettingKeys.onboardingSkipped => _requireOnboardingSteps(key, value),
      _ => throw ArgumentError.value(key, 'key', 'Unknown settings key'),
    };
  }

  /// 모든 키의 JSON 값. `settings` 표에 그대로 적을 수 있는 모양이다.
  Map<String, Object?> toValues() => {
    for (final key in SettingKeys.all) key: encodeValue(key, _valueOf(key)),
  };

  Object? _valueOf(String key) => switch (key) {
    SettingKeys.dayBoundaryMin => dayBoundaryMin,
    SettingKeys.aiEnabled => aiEnabled,
    SettingKeys.aiConsentAt => aiConsentAt,
    SettingKeys.aiConsentVersion => aiConsentVersion,
    SettingKeys.aiLimitReachedOn => aiLimitReachedOn,
    SettingKeys.privacyConsentAt => privacyConsentAt,
    SettingKeys.metricsEnabled => metricsEnabled,
    SettingKeys.metricsLastSentOn => metricsLastSentOn,
    SettingKeys.metricsSuggestedDays => metricsSuggestedDays,
    SettingKeys.metricsConfirmedDays => metricsConfirmedDays,
    SettingKeys.weekRateSentFor => weekRateSentFor,
    SettingKeys.lmsSessionState => lmsSessionState,
    SettingKeys.lmsLastSuccessAt => lmsLastSuccessAt,
    SettingKeys.lmsLastConnectedAt => lmsLastConnectedAt,
    SettingKeys.lmsCredentialRejected => lmsCredentialRejected,
    SettingKeys.lmsTimetableImportedAt => lmsTimetableImportedAt,
    SettingKeys.dueTodayTimeSensitive => dueTodayTimeSensitive,
    SettingKeys.showTravelMeal => showTravelMeal,
    SettingKeys.onboardingSkipped => onboardingSkipped,
    SettingKeys.installedAt => installedAt,
    SettingKeys.weekRecords => weekRecords,
    SettingKeys.showRecordComparison => showRecordComparison,
    SettingKeys.notifyEnabled => notifyEnabled,
    SettingKeys.notifyWakeMin => notifyWakeMin,
    SettingKeys.notifyBedMin => notifyBedMin,
    SettingKeys.notifyBriefing => notifyBriefing,
    SettingKeys.notifyTaskStart => notifyTaskStart,
    SettingKeys.notifyDailyCap => notifyDailyCap,
    SettingKeys.notifyPermissionAskedAt => notifyPermissionAskedAt,
    _ => throw ArgumentError.value(key, 'key', 'Unknown settings key'),
  };

  /// 일부 값만 바꾼 사본. null을 받는 필드에 null을 넘기면 그 값을 비운다.
  AppSettings copyWith({
    int? dayBoundaryMin,
    bool? aiEnabled,
    Object? aiConsentAt = _keep,
    Object? aiConsentVersion = _keep,
    Object? aiLimitReachedOn = _keep,
    Object? privacyConsentAt = _keep,
    bool? metricsEnabled,
    Object? metricsLastSentOn = _keep,
    List<String>? metricsSuggestedDays,
    List<String>? metricsConfirmedDays,
    Object? weekRateSentFor = _keep,
    LmsSessionState? lmsSessionState,
    Object? lmsLastSuccessAt = _keep,
    Object? lmsLastConnectedAt = _keep,
    bool? lmsCredentialRejected,
    Object? lmsTimetableImportedAt = _keep,
    bool? dueTodayTimeSensitive,
    bool? showTravelMeal,
    List<int>? onboardingSkipped,
    Object? installedAt = _keep,
    List<WeekRecord>? weekRecords,
    bool? showRecordComparison,
    bool? notifyEnabled,
    int? notifyWakeMin,
    int? notifyBedMin,
    bool? notifyBriefing,
    bool? notifyTaskStart,
    int? notifyDailyCap,
    Object? notifyPermissionAskedAt = _keep,
  }) {
    return AppSettings(
      dayBoundaryMin: dayBoundaryMin ?? this.dayBoundaryMin,
      aiEnabled: aiEnabled ?? this.aiEnabled,
      aiConsentAt: identical(aiConsentAt, _keep)
          ? this.aiConsentAt
          : aiConsentAt as DateTime?,
      aiConsentVersion: identical(aiConsentVersion, _keep)
          ? this.aiConsentVersion
          : aiConsentVersion as int?,
      aiLimitReachedOn: identical(aiLimitReachedOn, _keep)
          ? this.aiLimitReachedOn
          : aiLimitReachedOn as String?,
      privacyConsentAt: identical(privacyConsentAt, _keep)
          ? this.privacyConsentAt
          : privacyConsentAt as DateTime?,
      metricsEnabled: metricsEnabled ?? this.metricsEnabled,
      metricsLastSentOn: identical(metricsLastSentOn, _keep)
          ? this.metricsLastSentOn
          : metricsLastSentOn as String?,
      metricsSuggestedDays: metricsSuggestedDays ?? this.metricsSuggestedDays,
      metricsConfirmedDays: metricsConfirmedDays ?? this.metricsConfirmedDays,
      weekRateSentFor: identical(weekRateSentFor, _keep)
          ? this.weekRateSentFor
          : weekRateSentFor as String?,
      lmsSessionState: lmsSessionState ?? this.lmsSessionState,
      lmsLastSuccessAt: identical(lmsLastSuccessAt, _keep)
          ? this.lmsLastSuccessAt
          : lmsLastSuccessAt as DateTime?,
      lmsLastConnectedAt: identical(lmsLastConnectedAt, _keep)
          ? this.lmsLastConnectedAt
          : lmsLastConnectedAt as DateTime?,
      lmsCredentialRejected:
          lmsCredentialRejected ?? this.lmsCredentialRejected,
      lmsTimetableImportedAt: identical(lmsTimetableImportedAt, _keep)
          ? this.lmsTimetableImportedAt
          : lmsTimetableImportedAt as DateTime?,
      dueTodayTimeSensitive:
          dueTodayTimeSensitive ?? this.dueTodayTimeSensitive,
      showTravelMeal: showTravelMeal ?? this.showTravelMeal,
      onboardingSkipped: onboardingSkipped ?? this.onboardingSkipped,
      installedAt: identical(installedAt, _keep)
          ? this.installedAt
          : installedAt as DateTime?,
      weekRecords: weekRecords ?? this.weekRecords,
      showRecordComparison: showRecordComparison ?? this.showRecordComparison,
      notifyEnabled: notifyEnabled ?? this.notifyEnabled,
      notifyWakeMin: notifyWakeMin ?? this.notifyWakeMin,
      notifyBedMin: notifyBedMin ?? this.notifyBedMin,
      notifyBriefing: notifyBriefing ?? this.notifyBriefing,
      notifyTaskStart: notifyTaskStart ?? this.notifyTaskStart,
      notifyDailyCap: notifyDailyCap ?? this.notifyDailyCap,
      notifyPermissionAskedAt: identical(notifyPermissionAskedAt, _keep)
          ? this.notifyPermissionAskedAt
          : notifyPermissionAskedAt as DateTime?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.dayBoundaryMin == dayBoundaryMin &&
      other.aiEnabled == aiEnabled &&
      other.aiConsentAt == aiConsentAt &&
      other.aiConsentVersion == aiConsentVersion &&
      other.aiLimitReachedOn == aiLimitReachedOn &&
      other.privacyConsentAt == privacyConsentAt &&
      other.metricsEnabled == metricsEnabled &&
      other.metricsLastSentOn == metricsLastSentOn &&
      _sameStrings(other.metricsSuggestedDays, metricsSuggestedDays) &&
      _sameStrings(other.metricsConfirmedDays, metricsConfirmedDays) &&
      other.weekRateSentFor == weekRateSentFor &&
      other.lmsSessionState == lmsSessionState &&
      other.lmsLastSuccessAt == lmsLastSuccessAt &&
      other.lmsLastConnectedAt == lmsLastConnectedAt &&
      other.lmsCredentialRejected == lmsCredentialRejected &&
      other.lmsTimetableImportedAt == lmsTimetableImportedAt &&
      other.dueTodayTimeSensitive == dueTodayTimeSensitive &&
      other.showTravelMeal == showTravelMeal &&
      _sameInts(other.onboardingSkipped, onboardingSkipped) &&
      other.installedAt == installedAt &&
      _sameRecords(other.weekRecords, weekRecords) &&
      other.showRecordComparison == showRecordComparison &&
      other.notifyEnabled == notifyEnabled &&
      other.notifyWakeMin == notifyWakeMin &&
      other.notifyBedMin == notifyBedMin &&
      other.notifyBriefing == notifyBriefing &&
      other.notifyTaskStart == notifyTaskStart &&
      other.notifyDailyCap == notifyDailyCap &&
      other.notifyPermissionAskedAt == notifyPermissionAskedAt;

  @override
  int get hashCode => Object.hashAll([
    dayBoundaryMin,
    aiEnabled,
    aiConsentAt,
    aiConsentVersion,
    aiLimitReachedOn,
    privacyConsentAt,
    metricsEnabled,
    metricsLastSentOn,
    Object.hashAll(metricsSuggestedDays),
    Object.hashAll(metricsConfirmedDays),
    weekRateSentFor,
    lmsSessionState,
    lmsLastSuccessAt,
    lmsLastConnectedAt,
    lmsCredentialRejected,
    lmsTimetableImportedAt,
    dueTodayTimeSensitive,
    showTravelMeal,
    Object.hashAll(onboardingSkipped),
    installedAt,
    Object.hashAll(weekRecords),
    showRecordComparison,
    notifyEnabled,
    notifyWakeMin,
    notifyBedMin,
    notifyBriefing,
    notifyTaskStart,
    notifyDailyCap,
    notifyPermissionAskedAt,
  ]);

  @override
  String toString() => 'AppSettings(${toValues()})';
}

const Object _keep = Object();

bool? _boolOrNull(Object? value) => value is bool ? value : null;

int? _positiveIntOrNull(Object? value) =>
    value is int && value > 0 ? value : null;

int _requirePositiveInt(String key, Object? value) {
  final number = _require<int>(key, value);
  if (number <= 0) throw ArgumentError.value(number, key, 'Expected > 0');
  return number;
}

int? _minuteOfDayOrNull(Object? value) =>
    value is int && value >= 0 && value < 1440 ? value : null;

int _requireMinuteOfDay(String key, Object? value) {
  final minute = _require<int>(key, value);
  if (_minuteOfDayOrNull(minute) == null) {
    throw ArgumentError.value(minute, key, 'Expected 0-1439');
  }
  return minute;
}

int? _notifyCapOrNull(Object? value) =>
    value is int &&
        value >= Defaults.notifyCapRange.low &&
        value <= Defaults.notifyCapRange.high
    ? value
    : null;

int _requireNotifyCap(String key, Object? value) {
  final cap = _require<int>(key, value);
  if (_notifyCapOrNull(cap) == null) {
    throw ArgumentError.value(cap, key, 'Expected ${Defaults.notifyCapRange}');
  }
  return cap;
}

String? _isoDateOrNull(Object? value) =>
    value is String && tryParseIsoDate(value) != null ? value : null;

/// 날짜 목록을 읽는다. 문자열이 아닌 값이 섞였으면 형이 다른 것으로 보고 null(기본값)이고, 꼴이 맞지 않는 날짜와
/// 중복은 버리고 오름차순으로 둔다(쓰기는 엄격하게, 읽기는 너그럽게).
List<String>? _isoDatesOrNull(Object? value) {
  if (value is! List || !value.every((element) => element is String)) {
    return null;
  }
  final days = {
    for (final day in value.cast<String>())
      if (tryParseIsoDate(day) != null) day,
  }.toList()..sort();
  return List<String>.unmodifiable(days);
}

/// 날짜 목록은 `YYYY-MM-DD`의 중복 없는 오름차순 목록만 쓴다.
List<String> _requireIsoDates(String key, Object? value) {
  final days = _require<List<String>>(key, value);
  for (var i = 0; i < days.length; i++) {
    final valid = tryParseIsoDate(days[i]) != null;
    if (!valid || (i > 0 && days[i].compareTo(days[i - 1]) <= 0)) {
      throw ArgumentError.value(
        days,
        key,
        'Expected unique YYYY-MM-DD dates in order',
      );
    }
  }
  return List<String>.of(days);
}

/// 온보딩 단계 수(docs/screens.md '14 온보딩'). `features/onboarding/`의 `OnboardingStep`과 같아야 한다.
const int _onboardingStepCount = 4;

/// 건너뛴 온보딩 단계 목록을 읽는다. 정수가 아닌 값이 섞였으면 형이 다른 것으로 보고 null(기본값)이고,
/// 1–4 밖의 수와 중복은 버리고 오름차순으로 둔다(쓰기는 엄격하게, 읽기는 너그럽게).
List<int>? _onboardingStepsOrNull(Object? value) {
  if (value is! List) return null;
  if (!value.every((element) => element is int)) return null;
  final steps = {
    for (final step in value.cast<int>())
      if (step >= 1 && step <= _onboardingStepCount) step,
  }.toList()..sort();
  return List<int>.unmodifiable(steps);
}

/// 건너뛴 온보딩 단계 목록은 1–4의 중복 없는 오름차순 목록만 쓴다.
List<int> _requireOnboardingSteps(String key, Object? value) {
  final steps = _require<List<int>>(key, value);
  for (var i = 0; i < steps.length; i++) {
    final inRange = steps[i] >= 1 && steps[i] <= _onboardingStepCount;
    if (!inRange || (i > 0 && steps[i] <= steps[i - 1])) {
      throw ArgumentError.value(
        steps,
        key,
        'Expected unique onboarding steps 1-$_onboardingStepCount in order',
      );
    }
  }
  return List<int>.of(steps);
}

T _require<T>(String key, Object? value) {
  if (value is T) return value;
  throw ArgumentError.value(value, key, 'Expected $T');
}

int _requireDayBoundary(String key, Object? value) {
  final minute = _require<int>(key, value);
  if (!Defaults.dayBoundaryChoices.contains(minute)) {
    throw ArgumentError.value(
      minute,
      key,
      'Expected one of ${Defaults.dayBoundaryChoices}',
    );
  }
  return minute;
}

String _requireIsoDate(String key, Object? value) {
  final text = _require<String>(key, value);
  if (tryParseIsoDate(text) == null) {
    throw ArgumentError.value(text, key, 'Expected YYYY-MM-DD');
  }
  return text;
}

/// 주간 리스트 기록을 읽는다. 목록이 아니면 null(기본값)이고, 꼴이 틀린 항목과 같은 주의 앞 항목은 버리고 오래된
/// 주부터 둔다(쓰기는 엄격하게, 읽기는 너그럽게).
List<WeekRecord>? _weekRecordsOrNull(Object? value) {
  if (value is! List) return null;
  var records = <WeekRecord>[];
  for (final item in value) {
    final record = WeekRecord.tryFromJson(item);
    if (record != null) records = withWeekRecord(records, record);
  }
  return List<WeekRecord>.unmodifiable(records);
}

bool _sameRecords(List<WeekRecord> a, List<WeekRecord> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameInts(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameStrings(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

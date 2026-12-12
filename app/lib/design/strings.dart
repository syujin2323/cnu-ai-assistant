// 두 화면 이상이 쓰는 문구. docs/architecture.md '앱 코드 규약'의 문구 규칙.
//
// 한 화면만 쓰는 문구는 그 위젯 코드에 직접 쓴다. ARB 번역 파일과 `flutter gen-l10n`은
// 쓰지 않는다. 말투는 차분한 존댓말("~해요")이다.

/// 여러 화면이 함께 쓰는 문구.
abstract final class AppStrings {
  /// 앱 표시 이름(docs/decisions.md 2026-12-11 '앱 이름은 Univ Planner …'). Android `android:label`,
  /// iOS `CFBundleDisplayName`과 같게 두고, test/app/app_test.dart가 확인한다.
  static const String appName = 'Univ Planner';

  // '충남대 비공식 앱' 표시 두 가지. 놓는 곳은 docs/screens.md ''충남대 비공식 앱' 표시'다.

  /// 로그인·다시 로그인 화면 아래와 10 나 맨 위 앱 이름 옆.
  static const String unofficialShort = '충남대 비공식 앱';

  /// LMS 정보 시트(10 나 › LMS 계정에서 엶) 아래.
  static const String unofficialReadOnly = '충남대 비공식 앱 · LMS에서 읽기만 해요';

  /// 데모 모드에서 LMS 버튼(다시 로그인, LMS 정보 시트 등)을 눌렀을 때의 안내(docs/architecture.md '데모 모드').
  static const String demoNoLms = '데모에서는 LMS에 연결하지 않아요';

  // 하단 탭(데일리 · 태스크 · 캘린더 순서). docs/screens.md '하단 탭과 AI 비서 버튼'.
  static const String tabToday = '데일리';
  static const String tabTasks = '태스크';
  static const String tabCalendar = '캘린더';

  // 상단 바 제목. 데일리 탭은 오늘 날짜를 쓴다. docs/screens.md '상단 바'.
  static const String tasksTitle = '할 일 목록';
  static const String calendarTitle = '일정';

  /// 하단 탭 옆 둥근 버튼의 이름(접근성 이름과 툴팁). 누르면 06 AI 비서를 연다.
  static const String askAssistant = 'AI 비서에게 말하기';

  // 상단 바 버튼의 이름(접근성 이름과 툴팁). docs/screens.md '상단 바'.

  /// '오늘의 브리핑' 시트를 연다.
  static const String openBriefing = '브리핑';

  /// 검색 화면을 연다.
  static const String openSearch = '검색';

  /// 10 나를 연다.
  static const String openSettings = '설정';

  /// 아직 내용이 없는 화면의 안내.
  static const String inProgress = '이 화면은 아직 만들고 있어요';

  /// 내 규칙 화면의 이름. 10 나의 항목과 `/me/rules`의 제목이 함께 쓴다.
  static const String myRules = '내 규칙';

  /// 시간표·고정 일정 편집 화면의 이름. 10 나의 항목과 `/me/timetable`의 제목이 함께 쓴다.
  static const String timetableAndFixed = '시간표·고정 일정';

  /// 폰 DB에 쓰지 못한 동작의 토스트(디자인 전 임시 문구).
  static const String saveFailed = '저장하지 못했어요';
}

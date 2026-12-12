// 10 나 화면 테스트. docs/screens.md '10 나'·'AI 사용 동의'·'이동·점심 시간 표시', docs/lms.md '로그아웃, 데이터 삭제'.
//
// 2026-11-16(월) 10:00이고, 실제 모드에서 LMS에 로그인해 있다(저장된 학번 202412345).

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/app/update_required.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/design/legal_texts.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/widgets/legal_document.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/features/lms_connect/relogin_screen.dart';
import 'package:cnu_ai_assistant/features/me/me_controller.dart';
import 'package:cnu_ai_assistant/features/me/me_screen.dart';
import 'package:cnu_ai_assistant/features/me/widgets/me_rows.dart';
import 'package:cnu_ai_assistant/features/onboarding/onboarding_screen.dart';
import 'package:cnu_ai_assistant/lms/account.dart';
import 'package:cnu_ai_assistant/platform/notifications.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_notification_client.dart';
import '../../helpers/finders.dart';
import '../../helpers/pump_app.dart';

final now = DateTime(2026, 11, 16, 10);

/// 저장된 학번·비밀번호(보안 저장소 키는 `SecureKeys.lmsCredential`).
const _credential = '{"studentId":"202412345","password":"pw-1"}';

/// 과목 둘과 할 일 셋(사흘 뒤 마감, 열흘 뒤 마감, 어제 마감)을 넣는다.
Future<void> seed(AppDatabase db) async {
  await db.into(db.courses).insert(CoursesCompanion.insert(name: '자료구조'));
  await db.into(db.courses).insert(CoursesCompanion.insert(name: '선형대수'));
  for (final (title, due) in [
    ('사흘 뒤 과제', DateTime(2026, 11, 19, 23, 59)),
    ('열흘 뒤 과제', DateTime(2026, 11, 26, 23, 59)),
    ('어제 과제', DateTime(2026, 11, 15, 23, 59)),
  ]) {
    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            title: title,
            kind: TaskKind.assignment,
            dueAt: Value(due),
            dueTimeUnknown: false,
            status: TaskStatus.todo,
          ),
        );
  }
}

/// 10 나를 띄운다. [logout]은 로그아웃을 흉내 낸다(없으면 LMS 상태만 로그인 전으로 바꾸고 성공).
Future<TestApp> pumpMe(
  WidgetTester tester, {
  double textScale = 1.0,
  Size size = phonePortrait,
  TestStart start = TestStart.loggedIn,
  Map<String, Object?> settings = const {},
  Future<Result<void>> Function(TestApp app)? logout,
  Map<String, String> secure = const {'lms_credential': _credential},
  FakeNotificationClient? notifications,
}) async {
  FlutterSecureStorage.setMockInitialValues({...secure});
  late TestApp app;
  app = await pumpTestApp(
    tester,
    now: now,
    textScale: textScale,
    size: size,
    start: start,
    settings: settings,
    overrides: [
      appVersionProvider.overrideWith((ref) async => '0.1.0'),
      lmsClearWebViewCookiesProvider.overrideWithValue(() async {}),
      appNotificationsProvider.overrideWithValue(
        AppNotifications(notifications ?? FakeNotificationClient()),
      ),
      logoutProvider.overrideWithValue(
        () =>
            logout?.call(app) ??
            SettingsRepository(
              app.db,
            ).write(SettingKeys.lmsSessionState, LmsSessionState.disconnected),
      ),
    ],
  );
  await seed(app.db);
  await tester.pumpAndSettle();
  await openMe(tester);
  expect(find.byType(MeScreen), findsOneWidget);
  return app;
}

Future<void> tapFinder(WidgetTester tester, Finder target) async {
  await scrollTo(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<AppSettings> readSettings(AppDatabase db) async =>
    (await SettingsRepository(db).read() as Ok<AppSettings>).value;

/// 제목이 [label]인 줄의 오른쪽 값이 [value]인지.
Finder rowValue(String label, String value) => find.descendant(
  of: find.widgetWithText(MeRow, label),
  matching: find.text(value),
);

/// 제목이 [label]인 스위치 줄.
Finder switchRow(String label) => find.widgetWithText(MeSwitchRow, label);

void main() {
  group('maskStudentId', () {
    test('앞 4자리와 끝 2자리만 보이고, 짧으면 끝 2자리만 보인다', () {
      expect(maskStudentId('202412345'), '2024•••45');
      expect(maskStudentId(' 20241234 '), '2024••34');
      expect(maskStudentId('123456'), '••••56');
      expect(maskStudentId('12'), '••');
    });
  });

  test('AI 사용의 상태는 켜짐·꺼짐·오늘 사용량 다 씀이고, 오늘은 한국 달력 날짜다', () {
    final on = AppSettings.defaults.copyWith(aiEnabled: true);
    expect(aiStatusOf(AppSettings.defaults, now: now), AiStatus.off);
    expect(aiStatusOf(on, now: now), AiStatus.on);
    expect(
      aiStatusOf(on.copyWith(aiLimitReachedOn: '2026-11-16'), now: now),
      AiStatus.limitReached,
    );
    expect(
      aiStatusOf(on.copyWith(aiLimitReachedOn: '2026-11-15'), now: now),
      AiStatus.on,
    );
    // 하루 경계(04:00) 전 새벽 02:00도 서버가 세는 날은 그날(11월 17일)이다.
    expect(
      aiStatusOf(
        on.copyWith(aiLimitReachedOn: '2026-11-17'),
        now: DateTime(2026, 11, 17, 2),
      ),
      AiStatus.limitReached,
    );
    // 꺼져 있으면 한도를 다 쓴 날이어도 꺼짐이다.
    expect(
      aiStatusOf(
        AppSettings.defaults.copyWith(aiLimitReachedOn: '2026-11-16'),
        now: now,
      ),
      AiStatus.off,
    );
  });

  test('문의 메일은 처리방침의 연락처에서 읽고, 없으면 null이다', () {
    expect(
      contactEmailFrom('- 운영자: 송유진\n- 연락처: team@example.invalid\n'),
      'team@example.invalid',
    );
    expect(contactEmailFrom('연락처 없음'), isNull);
    expect(contactEmailFrom(privacyPolicyMarkdown), isNotNull);
  });

  for (final textScale in [1.0, 2.0]) {
    group('글자 배율 $textScale', () {
      testWidgets('머리·학기 카드·LMS 계정·일정·데이터·앱 정보를 보이고, 학기 카드는 03 할 일을 연다', (
        tester,
      ) async {
        final app = await pumpMe(tester, textScale: textScale);

        expect(find.text('Univ Planner'), findsOneWidget);
        expect(find.text('충남대 비공식 앱'), findsOneWidget);
        expect(find.text('과목 2개 · 이번 주 할 일 2개'), findsOneWidget);
        expect(find.text('2024•••45'), findsOneWidget);
        expect(find.text('지금 새로 고침'), findsOneWidget);
        await scrollTo(tester, find.text('로그아웃'));
        expect(find.textContaining('PC·웹 LMS 세션이 끊길 수 있어요'), findsOneWidget);
        await scrollTo(tester, find.text('글자 크기'));
        expect(rowValue('글자 크기', '시스템'), findsOneWidget);
        await scrollTo(tester, find.text('데이터 삭제'));
        await scrollTo(tester, find.text('버전'));
        expect(find.text('0.1.0'), findsOneWidget);
        expect(
          find.text(contactEmailFrom(privacyPolicyMarkdown)!),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(find.text('이번 학기'), -200);
        await tapFinder(tester, find.text('이번 학기'));
        expect(app.router.state.uri.path, Routes.tasks);

        await app.dispose(tester);
      });

      testWidgets('로그아웃은 지우는 것과 두는 것을 보이고, 하면 14 온보딩 1단계로 간다', (tester) async {
        final app = await pumpMe(tester, textScale: textScale);

        await tapFinder(tester, find.text('로그아웃'));
        expect(find.text('로그아웃할까요?'), findsOneWidget);
        expect(find.text('그대로 두는 것'), findsOneWidget);
        await tapFinder(tester, find.widgetWithText(FilledButton, '로그아웃'));

        expect(find.byType(OnboardingScreen), findsOneWidget);

        await app.dispose(tester);
      });

      testWidgets('로그아웃 시트를 [취소]하면 그대로이고, 로그아웃하지 못하면 알린다', (tester) async {
        final app = await pumpMe(
          tester,
          textScale: textScale,
          logout: (_) async => const Err(StorageError('vault.clear')),
        );

        await tapFinder(tester, find.text('로그아웃'));
        await tapFinder(tester, find.text('취소'));
        expect(find.byType(MeScreen), findsOneWidget);

        await tapFinder(tester, find.text('로그아웃'));
        await tapFinder(tester, find.widgetWithText(FilledButton, '로그아웃'));
        expect(find.text('로그아웃하지 못했어요. 다시 해 주세요'), findsOneWidget);
        expect(find.byType(MeScreen), findsOneWidget);

        await app.dispose(tester);
      });

      testWidgets('데이터 삭제는 되돌릴 수 없다고 알리고, 지우면 모든 것을 비우고 14 온보딩 1단계로 간다', (
        tester,
      ) async {
        final app = await pumpMe(tester, textScale: textScale);

        await tapFinder(tester, find.text('데이터 삭제'));
        expect(find.text('지운 데이터는 되돌릴 수 없어요'), findsOneWidget);
        await tapFinder(tester, find.text('취소'));
        expect(await app.db.select(app.db.tasks).get(), hasLength(3));

        await tapFinder(tester, find.text('데이터 삭제'));
        await tapFinder(tester, find.text('모두 지우기'));

        expect(find.byType(OnboardingScreen), findsOneWidget);
        expect(await app.db.select(app.db.tasks).get(), isEmpty);
        expect(await app.db.select(app.db.courses).get(), isEmpty);
        expect(app.preferences.containsKey(PrefKeys.onboardingDone), isFalse);
        expect(await const FlutterSecureStorage().readAll(), isEmpty);
        final settings = await SettingsRepository(app.db).read();
        expect((settings as Ok<AppSettings>).value.installedAt, isNotNull);

        await app.dispose(tester);
      });

      testWidgets('다시 로그인해야 하면 다시 로그인 줄이 다시 로그인 화면을 연다', (tester) async {
        final app = await pumpMe(
          tester,
          textScale: textScale,
          settings: {
            SettingKeys.lmsSessionState: LmsSessionState.reconnectRequired,
          },
        );

        await tapFinder(tester, find.text('다시 로그인'));

        expect(find.byType(ReloginScreen), findsOneWidget);
        expect(app.router.state.uri.path, Routes.login);

        await app.dispose(tester);
      });

      testWidgets('로그인 정보가 없으면 LMS에 로그인 줄이 있고 로그아웃은 없다', (tester) async {
        final app = await pumpMe(
          tester,
          textScale: textScale,
          secure: const {},
        );
        await SettingsRepository(app.db)
            .write(SettingKeys.lmsSessionState, LmsSessionState.disconnected);
        await tester.pumpAndSettle();

        expect(find.text('로그인하지 않았어요'), findsOneWidget);
        expect(find.text('LMS에 로그인'), findsOneWidget);
        expect(find.text('로그아웃'), findsNothing);

        await app.dispose(tester);
      });

      testWidgets('하루 경계는 시트에서 고르면 바꾸고 알리며, 지금 값을 고르면 그대로다', (tester) async {
        final app = await pumpMe(tester, textScale: textScale);
        await scrollTo(tester, find.text('하루 경계'));
        expect(rowValue('하루 경계', '04:00'), findsOneWidget);

        await tapFinder(tester, find.text('하루 경계'));
        expect(find.text('하루를 몇 시에 나눌까요?'), findsOneWidget);
        await tapFinder(tester, find.text('04:00 · 기본'));
        expect(find.text('하루를 몇 시에 나눌까요?'), findsNothing);
        expect(
          [
            for (final row in await app.db.select(app.db.settings).get())
              row.key,
          ],
          isNot(contains(SettingKeys.dayBoundaryMin)),
          reason: '지금 값을 고르면 쓰지 않는다',
        );

        await tapFinder(tester, find.text('하루 경계'));
        await tapFinder(tester, find.text('05:00'));
        expect(find.text('하루를 몇 시에 나눌까요?'), findsNothing);
        expect((await readSettings(app.db)).dayBoundaryMin, 300);
        expect(rowValue('하루 경계', '05:00'), findsOneWidget);
        expect(find.text('하루 경계를 05:00으로 바꿨어요'), findsOneWidget);

        await app.dispose(tester);
      });

      testWidgets('이동·점심 시간 표시 스위치는 설정을 끄고 켠다', (tester) async {
        final app = await pumpMe(tester, textScale: textScale);
        final row = switchRow('이동·점심 시간 표시');
        await scrollTo(tester, row);
        expect(tester.widget<MeSwitchRow>(row).value, isTrue);

        await tapFinder(tester, row);
        expect((await readSettings(app.db)).showTravelMeal, isFalse);
        expect(tester.widget<MeSwitchRow>(row).value, isFalse);

        await tapFinder(tester, row);
        expect((await readSettings(app.db)).showTravelMeal, isTrue);

        await app.dispose(tester);
      });

      testWidgets('기록 비교 문구 보기 스위치는 설정을 끄고 켠다', (tester) async {
        final app = await pumpMe(tester, textScale: textScale);
        final row = switchRow('기록 비교 문구 보기');
        await scrollTo(tester, row);
        expect(tester.widget<MeSwitchRow>(row).value, isTrue);

        await tapFinder(tester, row);
        expect((await readSettings(app.db)).showRecordComparison, isFalse);
        expect(tester.widget<MeSwitchRow>(row).value, isFalse);

        await tapFinder(tester, row);
        expect((await readSettings(app.db)).showRecordComparison, isTrue);

        await app.dispose(tester);
      });

      testWidgets('AI 사용은 켜면 동의를 묻고, 동의하면 켜고 동의 시각을 적으며, 끄면 바로 끈다', (
        tester,
      ) async {
        final app = await pumpMe(tester, textScale: textScale);
        final ai = switchRow('AI 사용');
        await scrollTo(tester, ai);
        expect(find.text('꺼져 있어요'), findsOneWidget);
        expect(find.textContaining('AI를 끄면 AI 비서는'), findsOneWidget);

        await tapFinder(tester, ai);
        expect(findKeepAllText('AI를 쓸까요?'), findsOneWidget);
        expect(find.text('보내는 것'), findsOneWidget);
        await tapFinder(tester, find.text('동의하지 않음'));
        expect(findKeepAllText('AI를 쓸까요?'), findsNothing);
        expect((await readSettings(app.db)).aiEnabled, isFalse);

        await tapFinder(tester, ai);
        await tapFinder(tester, find.text('동의하고 켜기'));
        var settings = await readSettings(app.db);
        expect(settings.aiEnabled, isTrue);
        expect(settings.aiConsentAt, now);
        expect(find.text('켜져 있어요'), findsOneWidget);
        expect(find.textContaining('AI를 끄면 AI 비서는'), findsNothing);
        expect(find.textContaining('AI 사용에 동의했어요'), findsOneWidget);

        await tapFinder(tester, ai);
        expect(findKeepAllText('AI를 쓸까요?'), findsNothing);
        settings = await readSettings(app.db);
        expect(settings.aiEnabled, isFalse);
        expect(settings.aiConsentAt, now);
        expect(find.text('꺼져 있어요'), findsOneWidget);
        expect(find.textContaining('AI 사용을 껐어요'), findsOneWidget);

        await app.dispose(tester);
      });

      testWidgets('오늘 사용량을 다 쓴 날에는 그렇게 알리고, 다른 날이면 켜짐이다', (tester) async {
        final app = await pumpMe(
          tester,
          textScale: textScale,
          settings: {
            SettingKeys.aiEnabled: true,
            SettingKeys.aiLimitReachedOn: '2026-11-16',
          },
        );
        await scrollTo(tester, switchRow('AI 사용'));
        expect(find.text('오늘 사용량을 다 썼어요'), findsOneWidget);
        expect(find.textContaining('내일 다시 쓸 수 있어요'), findsOneWidget);
        expect(tester.widget<MeSwitchRow>(switchRow('AI 사용')).value, isTrue);

        await SettingsRepository(app.db)
            .write(SettingKeys.aiLimitReachedOn, '2026-11-15');
        await tester.pumpAndSettle();
        expect(find.text('켜져 있어요'), findsOneWidget);
        expect(find.textContaining('내일 다시 쓸 수 있어요'), findsNothing);

        await app.dispose(tester);
      });

      testWidgets(
        '사용 지표 보내기는 처음부터 켜져 있고, 끄면 적어 둔 제안·확정 날짜를 비우고, 다시 켜면 어제를 보낸 날로, 지난주를 비율을 보낸 주로 적는다',
        (tester) async {
          final app = await pumpMe(
            tester,
            textScale: textScale,
            settings: {
              SettingKeys.metricsSuggestedDays: ['2026-11-15'],
              SettingKeys.metricsConfirmedDays: ['2026-11-15'],
            },
          );
          final row = switchRow('사용 지표 보내기');
          await scrollTo(tester, row);
          // 기본은 켜짐이고, 처음부터 켜진 설치는 보낸 날 기록이 없다(설치한 날부터 보냄).
          expect(tester.widget<MeSwitchRow>(row).value, isTrue);
          var settings = await readSettings(app.db);
          expect(settings.metricsEnabled, isTrue);
          expect(settings.metricsLastSentOn, isNull);

          await tapFinder(tester, row);
          settings = await readSettings(app.db);
          expect(settings.metricsEnabled, isFalse);
          expect(settings.metricsSuggestedDays, isEmpty);
          expect(settings.metricsConfirmedDays, isEmpty);
          expect(find.textContaining('사용 지표를 보내지 않아요'), findsOneWidget);
          expect(tester.widget<MeSwitchRow>(row).value, isFalse);

          await tapFinder(tester, row);
          settings = await readSettings(app.db);
          expect(settings.metricsEnabled, isTrue);
          // 2026-11-16(월) 10:00의 어제. 다시 켠 날(오늘)부터의 숫자만 보낸다.
          expect(settings.metricsLastSentOn, '2026-11-15');
          // 지난주(11/9–15)는 꺼 둔 동안이므로 지킨 비율을 보낸 주로 적는다.
          expect(settings.weekRateSentFor, '2026-11-09');
          expect(find.textContaining('사용 지표를 보내요'), findsOneWidget);

          await app.dispose(tester);
        },
      );

      testWidgets('동의 문구 다시 보기는 같은 문구를 보이고, 켜져 있으면 동의한 날을 보인다', (tester) async {
        final app = await pumpMe(
          tester,
          textScale: textScale,
          settings: {
            SettingKeys.aiEnabled: true,
            SettingKeys.aiConsentAt: DateTime(2026, 11, 10, 9),
          },
        );

        await tapFinder(tester, find.text('동의 문구 다시 보기'));
        expect(findKeepAllText('AI에 보내는 것'), findsOneWidget);
        expect(findKeepAllText('11월 10일 (화)에 동의했어요'), findsOneWidget);
        expect(find.text('보내는 것'), findsOneWidget);
        expect(find.text('동의하고 켜기'), findsNothing);
        await tapFinder(tester, find.widgetWithText(FilledButton, '확인'));
        expect(findKeepAllText('AI에 보내는 것'), findsNothing);

        await SettingsRepository(app.db).write(SettingKeys.aiEnabled, false);
        await tester.pumpAndSettle();
        await tapFinder(tester, find.text('동의 문구 다시 보기'));
        expect(findKeepAllText('AI에 보내는 것'), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('에 동의했어요')), findsNothing);

        await app.dispose(tester);
      });

      testWidgets('처리방침·이용약관은 앱 안 화면으로, 오픈소스 라이선스는 라이선스 화면으로 연다', (
        tester,
      ) async {
        final app = await pumpMe(tester, textScale: textScale);

        await tapFinder(tester, find.text(LegalDocument.privacy.title));
        expect(
          tester
              .widget<LegalDocumentPage>(find.byType(LegalDocumentPage))
              .document,
          LegalDocument.privacy,
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tapFinder(tester, find.text(LegalDocument.terms.title));
        expect(
          tester
              .widget<LegalDocumentPage>(find.byType(LegalDocumentPage))
              .document,
          LegalDocument.terms,
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tapFinder(tester, find.text('오픈소스 라이선스'));
        expect(find.byType(LicensePage), findsOneWidget);

        await app.dispose(tester);
      });
    });
  }

  testWidgets('LMS 계정의 학번 줄을 누르면 LMS 정보 시트를 연다', (tester) async {
    final app = await pumpMe(tester);

    expect(
      find.bySemanticsLabel('2024•••45, LMS 정보 받기 전, LMS 정보 보기'),
      findsOneWidget,
    );
    await tapFinder(tester, find.text('2024•••45'));
    expect(find.text('LMS와 연동돼 있어요'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '새로 고침'), findsOneWidget);
    expect(find.text(AppStrings.unofficialReadOnly), findsOneWidget);

    await app.dispose(tester);
  });

  group('알림', () {
    testWidgets('기본값을 보이고, 바꾸면 실제 DB에 쓰며, 알림 전체를 끄면 아래 줄을 바꿀 수 없다', (
      tester,
    ) async {
      final app = await pumpMe(tester);
      await scrollTo(tester, find.text('하루 최대 알림 수'));
      expect(rowValue('평소 기상 시각', '08:00'), findsOneWidget);
      expect(rowValue('평소 취침 시각', '23:30'), findsOneWidget);
      expect(rowValue('하루 최대 알림 수', '6회'), findsOneWidget);
      expect(find.text('아침 브리핑은 세지 않아요'), findsOneWidget);
      // 권한이 있으면 [켜기] 줄이 없다.
      expect(find.text('알림 권한이 꺼져 있어요'), findsNothing);

      await tapFinder(tester, switchRow('할 일 시작 알림'));
      expect((await readSettings(app.db)).notifyTaskStart, isFalse);
      await tapFinder(tester, find.text('하루 최대 알림 수'));
      await tapFinder(tester, find.text('8회'));
      expect((await readSettings(app.db)).notifyDailyCap, 8);
      expect(rowValue('하루 최대 알림 수', '8회'), findsOneWidget);

      final semantics = tester.ensureSemantics();
      await tapFinder(tester, switchRow('알림 전체'));
      expect((await readSettings(app.db)).notifyEnabled, isFalse);
      // 흐린 줄은 따로 읽히고 바꿀 수 없다고 알린다.
      expect(
        tester.getSemantics(find.widgetWithText(MeRow, '하루 최대 알림 수')),
        isSemantics(
          label: '하루 최대 알림 수, 아침 브리핑은 세지 않아요, 8회',
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      semantics.dispose();
      expect(tester.widget<MeSwitchRow>(switchRow('아침 브리핑')).onChanged, isNull);
      await tapFinder(tester, find.text('하루 최대 알림 수'));
      expect(find.text('하루에 알림을 몇 번까지 받을까요?'), findsNothing);

      await app.dispose(tester);
    });

    testWidgets('OS 권한이 없으면 [켜기]로 권한 창을 띄우고, 허용하면 줄을 거둔다', (tester) async {
      final client = FakeNotificationClient(
        allowed: false,
        grantOnRequest: true,
      );
      final app = await pumpMe(tester, notifications: client);

      // 읽기 도구에서 [켜기]는 묶음 제목·알림 전체와 합쳐지지 않은 자기 노드이고, 누르면 권한 창을 띄운다.
      final semantics = tester.ensureSemantics();
      await scrollTo(tester, find.text('알림 권한이 꺼져 있어요'));
      final node = tester.getSemantics(
        find.widgetWithText(MeRow, '알림 권한이 꺼져 있어요'),
      );
      expect(
        node,
        isSemantics(
          label: '알림 권한이 꺼져 있어요, 켜기',
          isButton: true,
          hasTapAction: true,
          isHeader: false,
          hasToggledState: false,
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('알림 권한이 꺼져 있어요, 켜기'));
      await tester.pumpAndSettle();
      semantics.dispose();
      expect(client.requests, 1);
      expect((await readSettings(app.db)).notifyEnabled, isTrue);
      expect(client.settingsOpened, 0);
      expect(find.text('알림 권한이 꺼져 있어요'), findsNothing);
      // 앱이 물은 시각을 적어 첫 확정 뒤의 안내 시트를 띄우지 않는다.
      expect((await readSettings(app.db)).notifyPermissionAskedAt, now);

      await app.dispose(tester);
    });

    testWidgets(
      '권한 창 뒤에도 권한이 없으면 켜는 곳을 알리고, 이미 물었으면 OS 알림 설정을 열며 열지 못하면 켜는 곳을 알린다',
      (tester) async {
        final client = FakeNotificationClient(allowed: false);
        final app = await pumpMe(tester, notifications: client);
        final where = find.text('폰 설정 › 알림에서 ${AppStrings.appName}를 켜 주세요');

        // 권한 창에서 허용하지 않았거나 OS가 창을 띄우지 않았으면 켜는 곳을 알린다.
        await tapFinder(tester, find.text('알림 권한이 꺼져 있어요'));
        expect(client.requests, 1);
        expect(client.settingsOpened, 0);
        expect(where, findsOneWidget);
        app.container.read(toastControllerProvider.notifier).hide();
        await tester.pumpAndSettle();
        expect(where, findsNothing);

        await tapFinder(tester, find.text('알림 권한이 꺼져 있어요'));
        expect(client.requests, 1);
        expect(client.settingsOpened, 1);

        expect(where, findsNothing);

        client.settingsOpen = false;
        await tapFinder(tester, find.text('알림 권한이 꺼져 있어요'));
        expect(where, findsOneWidget);

        await app.dispose(tester);
      },
    );
  });

  testWidgets('데모 모드에서는 LMS 계정 동작과 데이터 삭제가 없고, 태블릿 가로 폭에서도 넘치지 않는다', (
    tester,
  ) async {
    final app = await pumpMe(
      tester,
      textScale: 2.0,
      size: tabletLandscape,
      start: TestStart.demo,
    );

    expect(find.text('데모 계정'), findsOneWidget);
    expect(find.text('로그아웃'), findsNothing);
    expect(find.text('지금 새로 고침'), findsNothing);
    // 데모 계정 줄은 눌리지 않는다(LMS 정보 시트를 열지 않음).
    await tapFinder(tester, find.text('데모 계정'));
    expect(find.text(AppStrings.demoNoLms), findsNothing);

    // 하루 경계 같은 설정은 그 모드의 폰 DB(데모 DB)에 쓴다.
    await tapFinder(tester, find.text('하루 경계'));
    await tapFinder(tester, find.text('06:00'));
    expect((await readSettings(app.demoDb)).dayBoundaryMin, 360);
    expect((await readSettings(app.db)).dayBoundaryMin, 240);

    // 사용 지표는 실제 모드의 숫자만 보내므로 데모에서는 스위치를 두지 않는다. 알림도 보내지 않으므로 알림 묶음이 없다.
    await scrollTo(tester, find.text('동의 문구 다시 보기'));
    expect(find.text('사용 지표 보내기'), findsNothing);
    expect(find.text('알림 전체'), findsNothing);

    await scrollTo(tester, find.text('데모 모드 끝내기'));
    expect(find.text('데이터 삭제'), findsNothing);

    await app.dispose(tester);
  });
}

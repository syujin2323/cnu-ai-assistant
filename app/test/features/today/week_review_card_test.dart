import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/app_top_bar.dart';
import 'package:cnu_ai_assistant/features/today/week_review_screen.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_streak_circles.dart';
import 'package:flutter/services.dart' show SystemChrome;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/finders.dart';
import '../../helpers/pump_app.dart';
import 'today_screen_test.dart' show pumpHome;

void main() {
  for (final (textScale, size) in [
    (1.0, phonePortrait),
    (2.0, phonePortrait),
    (1.0, tabletLandscape),
  ]) {
    testWidgets('글자 배율 $textScale, $size: 카드를 보이고 누르면 이번 주 돌아보기를 연다', (
      tester,
    ) async {
      final (app, _) = await pumpHome(tester, textScale: textScale, size: size);
      final card = find.semantics.byLabel('이번 주 돌아보기 열기');

      expect(card, findsOneWidget);
      expect(find.textContaining('13:00 · '), findsOneWidget);
      expect(find.text('0/1'), findsOneWidget);
      final style = DefaultTextStyle.of(tester.element(find.text('0/1'))).style;
      expect(style.color, AppColors.dark.ink);

      tester.semantics.tap(card);
      await tester.pumpAndSettle();
      expect(find.byType(WeekReviewScreen), findsOneWidget);
      // 어두운 화면이라 상태 표시줄 아이콘이 밝다.
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        Brightness.light,
      );
      expect(findKeepAllText('이번 주 0% 해냈어요'), findsOneWidget);
      expect(find.text('4주 전'), findsOneWidget);
      expect(find.text('–'), findsNWidgets(4));
      await scrollTo(tester, findKeepAllText('이번 주 몫을 다 해 뒀어요'));
      expect(find.text('20시간'), findsNWidgets(2));
      expect(find.text('토 휴일'), findsNWidgets(2));

      await tester.dragUntilVisible(
        find.byType(BackButton),
        find.byType(ListView).last,
        const Offset(0, 300),
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(WeekReviewScreen), findsNothing);
      expect(find.byType(AppTopBar), findsOneWidget);
      // 닫으면 상태 표시줄·내비게이션 바가 밝은 테마의 어두운 아이콘으로 돌아온다(docs/architecture.md '화면 이동').
      final restored = SystemChrome.latestStyle;
      expect(restored?.statusBarIconBrightness, Brightness.dark);
      expect(restored?.systemNavigationBarIconBrightness, Brightness.dark);
      expect(restored?.systemNavigationBarColor, AppColors.light.bg);
      await app.dispose(tester);
    });
  }

  testWidgets('할 일을 체크하면 남은 수와 연속 달성이 바뀌고, 풀면 남은 일로 돌린다', (tester) async {
    final (app, _) = await pumpHome(tester, textScale: 2.0);
    tester.semantics.tap(find.semantics.byLabel('이번 주 돌아보기 열기'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byType(WeekStreakCircles));
    expect(findKeepAllText('오늘 할 일을 다 끝내면 기록이 시작돼요'), findsOneWidget);
    expect(findKeepAllText('남은 할 일은 1개예요'), findsOneWidget);
    const past = '화 할 일 없음, 수 할 일 없음, 목 할 일 없음, 금 할 일 없음, 토 할 일 없음, 일 할 일 없음, ';
    expect(find.semantics.byLabel('$past오늘 남음'), findsOneWidget);
    await scrollTo(tester, findKeepAllText('이번 주 남은 할 일 1개'));
    final row = find.semantics.byLabel('과제 1, D-4');

    tester.semantics.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('건너뛰기'));
    await tester.pumpAndSettle();
    expect(findKeepAllText('이번 주 할 일을 모두 끝냈어요'), findsOneWidget);
    await tester.dragUntilVisible(
      find.byType(WeekStreakCircles),
      find.byType(ListView).last,
      const Offset(0, 300),
    );
    expect(findKeepAllText('1일 연속 오늘 할 일을 다 끝냈어요'), findsOneWidget);
    expect(find.semantics.byLabel('$past오늘 끝냄'), findsOneWidget);
    await scrollTo(tester, findKeepAllText('이번 주 할 일을 모두 끝냈어요'));

    tester.semantics.tap(row);
    await tester.pumpAndSettle();
    await scrollTo(tester, findKeepAllText('이번 주 남은 할 일 1개'));
    expect(findKeepAllText('이번 주 남은 할 일 1개'), findsOneWidget);
    expect(find.text('과제 1 · 남은 일로 돌렸어요'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('오늘 일정과 할 일이 없으면 그렇게 말하고 진행 막대를 두지 않는다', (tester) async {
    final app = await pumpTestApp(tester, now: DateTime(2026, 11, 16, 11));
    await tester.pumpAndSettle();

    expect(find.textContaining('오늘 남은 일정이 없어요'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await app.dispose(tester);
  });
}

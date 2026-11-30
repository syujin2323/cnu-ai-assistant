import 'dart:async';

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/update_required.dart';
import 'package:cnu_ai_assistant/data/api/feedback_client.dart';
import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/feedback.dart';
import 'package:cnu_ai_assistant/features/me/feedback_controller.dart';
import 'package:cnu_ai_assistant/features/me/feedback_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

class _FakeFeedbackClient extends FeedbackClient {
  _FakeFeedbackClient(this.answer)
    : super(ServerApi(baseUrl: 'https://example.invalid'));

  final Result<void> answer;
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<Result<void>> send(
    FeedbackDraft draft, {
    required String appVersion,
    required FeedbackPlatform platform,
  }) async {
    calls++;
    await gate?.future;
    return answer;
  }
}

const _text = '합성 의견 문장입니다';

Future<(TestApp, _FakeFeedbackClient)> _openFeedback(
  WidgetTester tester, {
  Result<void> answer = const Ok(null),
  bool open = true,
  TestStart start = TestStart.loggedIn,
  double textScale = 1.0,
  Size size = phonePortrait,
}) async {
  final client = _FakeFeedbackClient(answer);
  final app = await pumpTestApp(
    tester,
    start: start,
    textScale: textScale,
    size: size,
    overrides: [
      feedbackOpenProvider.overrideWith((ref) async => open),
      feedbackClientProvider.overrideWithValue(client),
      appVersionProvider.overrideWith((ref) async => '0.1.0'),
      feedbackPlatformProvider.overrideWithValue(FeedbackPlatform.ios),
    ],
  );
  await tapTab(tester, '나');
  final row = find.text('의견 보내기');
  if (!open || start == TestStart.demo) return (app, client);
  await scrollTo(tester, row);
  await tester.tap(row);
  await tester.pumpAndSettle();
  expect(find.byType(FeedbackScreen), findsOneWidget);
  return (app, client);
}

Finder get _sendButton => find.widgetWithText(FilledButton, '보내기');

Future<void> _write(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

void main() {
  for (final (textScale, size) in [
    (1.0, phonePortrait),
    (2.0, phonePortrait),
    (1.0, tabletLandscape),
  ]) {
    testWidgets('글자 배율 $textScale, $size: 5자부터 보내고, 보내면 닫고 고맙다고 알린다', (
      tester,
    ) async {
      final (app, client) = await _openFeedback(
        tester,
        textScale: textScale,
        size: size,
      );

      await _write(tester, '짧은글');
      expect(find.text('5자 이상 써 주세요'), findsOneWidget);
      expect(tester.widget<FilledButton>(_sendButton).onPressed, isNull);

      await tester.tap(find.text('제안'));
      await _write(tester, _text);
      expect(find.text('11/1000'), findsOneWidget);
      await tester.ensureVisible(_sendButton);
      await tester.tap(_sendButton);
      await tester.pumpAndSettle();

      expect(client.calls, 1);
      expect(find.byType(FeedbackScreen), findsNothing);
      expect(find.text('의견을 보냈어요. 고마워요'), findsOneWidget);
      await app.dispose(tester);
    });
  }

  testWidgets('1000자를 넘으면 알리고 보내지 않는다', (tester) async {
    final (app, _) = await _openFeedback(tester, size: tabletLandscape);

    await _write(tester, '👨‍👩‍👧' * 201);

    expect(find.text('1000자를 넘었어요'), findsOneWidget);
    expect(find.text('1005/1000'), findsOneWidget);
    expect(tester.widget<FilledButton>(_sendButton).onPressed, isNull);
    await app.dispose(tester);
  });

  testWidgets('보내지 못하면 알리고, 닫았다 다시 열어도 쓴 글이 남는다', (tester) async {
    final (app, _) = await _openFeedback(
      tester,
      answer: const Err(ApiError(null, 'timeout')),
    );
    await _write(tester, _text);
    await tester.tap(_sendButton);
    await tester.pumpAndSettle();
    expect(find.text('보내지 못했어요. 쓴 글은 그대로예요'), findsOneWidget);

    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('의견 보내기'));
    await tester.pumpAndSettle();

    expect(find.text(_text), findsOneWidget);
    expect(find.text('보내지 못했어요. 쓴 글은 그대로예요'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('보내는 동안에는 닫지 않는다', (tester) async {
    final (app, client) = await _openFeedback(tester);
    client.gate = Completer<void>();
    await _write(tester, _text);
    await tester.tap(_sendButton);
    await tester.pump();

    await tester.tap(find.byTooltip('닫기'));
    await tester.pump();
    expect(find.text('보내는 중이에요'), findsOneWidget);

    client.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackScreen), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('오늘 다 보냈으면 알리고 버튼을 막는다', (tester) async {
    final (app, _) = await _openFeedback(
      tester,
      answer: const Err(ApiError(429, 'install_limit')),
    );
    await _write(tester, _text);
    await tester.tap(_sendButton);
    await tester.pumpAndSettle();

    expect(find.text('오늘은 더 보낼 수 없어요. 내일 다시 보내 주세요'), findsOneWidget);
    expect(tester.widget<FilledButton>(_sendButton).onPressed, isNull);
    await app.dispose(tester);
  });

  for (final (name, open, start) in [
    ('스위치가 꺼져 있으면', false, TestStart.loggedIn),
    ('데모 모드에서는', true, TestStart.demo),
  ]) {
    testWidgets('$name 줄을 두지 않는다', (tester) async {
      final (app, _) = await _openFeedback(tester, open: open, start: start);
      expect(find.text('의견 보내기'), findsNothing);
      await app.dispose(tester);
    });
  }
}

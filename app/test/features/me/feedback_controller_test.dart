import 'dart:async';

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/update_required.dart';
import 'package:cnu_ai_assistant/data/api/feedback_client.dart';
import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/feedback.dart';
import 'package:cnu_ai_assistant/features/me/feedback_controller.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart' show TestClock;

class _FakeFeedbackClient extends FeedbackClient {
  _FakeFeedbackClient() : super(ServerApi(baseUrl: 'https://example.invalid'));

  final sent = <FeedbackDraft>[];
  final answers = <Result<void>>[];
  Completer<void>? gate;

  @override
  Future<Result<void>> send(
    FeedbackDraft draft, {
    required String appVersion,
    required FeedbackPlatform platform,
  }) async {
    sent.add(draft);
    await gate?.future;
    return answers.isEmpty ? const Ok(null) : answers.removeAt(0);
  }
}

const _text = '합성 의견 문장입니다';

void main() {
  late ProviderContainer container;
  late _FakeFeedbackClient client;
  late TestClock clock;

  setUp(() {
    client = _FakeFeedbackClient();
    clock = TestClock(DateTime(2026, 11, 30, 21));
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        feedbackClientProvider.overrideWithValue(client),
        appVersionProvider.overrideWith((ref) async => '0.1.0'),
        feedbackPlatformProvider.overrideWithValue(FeedbackPlatform.android),
      ],
    );
    addTearDown(container.dispose);
  });

  FeedbackController controller() =>
      container.read(feedbackControllerProvider.notifier);
  FeedbackFormState form() => container.read(feedbackControllerProvider);

  test('보내면 글을 비우고 새 id를 쓰며, 열 때 결과를 지운다', () async {
    controller().editText(_text);
    final firstId = form().draft.id;

    expect(await controller().send(), FeedbackSendStatus.sent);
    controller().resetStatus();

    expect(client.sent.single.id, firstId);
    expect(form().draft.text, isEmpty);
    expect(form().draft.id, isNot(firstId));
    expect(form().status, FeedbackSendStatus.idle);
  });

  test('보내지 못하면 글과 id를 두고, 고치면 새 id로 보낸다', () async {
    client.answers.addAll([
      const Err(ApiError(null, 'timeout')),
      const Err(ApiError(503, 'service_limit')),
    ]);
    controller().editText(_text);

    expect(await controller().send(), FeedbackSendStatus.failed);
    expect(await controller().send(), FeedbackSendStatus.failed);
    controller().editText('$_text 덧붙임');
    await controller().send();

    expect(form().draft.text, isEmpty);
    expect(client.sent[0].id, client.sent[1].id);
    expect(client.sent[2].id, isNot(client.sent[1].id));
  });

  test('429면 그날은 더 보내지 않고 다음 날 다시 보낸다', () async {
    client.answers.add(const Err(ApiError(429, 'install_limit')));
    controller().editText(_text);

    expect(await controller().send(), FeedbackSendStatus.idle);
    expect(isFeedbackLimitReached(form(), clock.now()), isTrue);
    await controller().send();
    expect(client.sent, hasLength(1));

    clock.current = DateTime(2026, 12, 1, 9);
    expect(await controller().send(), FeedbackSendStatus.sent);
    expect(client.sent, hasLength(2));
  });

  test('보내는 동안 다시 눌러도 한 번만 보낸다', () async {
    client.gate = Completer<void>();
    controller().editText(_text);

    final first = controller().send();
    final second = await controller().send();
    client.gate!.complete();

    expect(second, FeedbackSendStatus.sending);
    expect(await first, FeedbackSendStatus.sent);
    expect(client.sent, hasLength(1));
  });

  test('짧은 글은 보내지 않고, 종류는 다시 누르면 비운다', () async {
    controller()
      ..editText('짧음')
      ..toggleCategory(FeedbackCategory.idea);
    await controller().send();
    controller().toggleCategory(FeedbackCategory.idea);

    expect(client.sent, isEmpty);
    expect(form().draft.category, isNull);
    expect(resolveFeedbackPlatform(TargetPlatform.macOS), isNull);
  });

  test('데이터 삭제로 다시 만들면 글을 비우고 늦게 온 응답은 버린다', () async {
    client.gate = Completer<void>();
    controller().editText(_text);
    final sending = controller().send();

    container.invalidate(feedbackControllerProvider);
    final fresh = form();
    client.gate!.complete();

    expect(await sending, FeedbackSendStatus.failed);
    expect(fresh.draft.text, isEmpty);
    expect(form().status, FeedbackSendStatus.idle);
    expect(form().draft.id, fresh.draft.id);
  });
}

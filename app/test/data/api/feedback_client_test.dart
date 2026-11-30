import 'dart:convert';
import 'dart:typed_data';

import 'package:cnu_ai_assistant/data/api/feedback_client.dart';
import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/feedback.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final requests = <(String, Object?)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = await requestStream!.expand((chunk) => chunk).toList();
    requests.add((options.path, jsonDecode(utf8.decode(bytes))));
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('다듬은 글과 종류·버전·기기 종류를 보내고 204면 Ok다', () async {
    final adapter = _RecordingAdapter();
    final client = FeedbackClient(
      ServerApi(baseUrl: 'https://example.invalid', adapter: adapter),
    );

    final result = await client.send(
      const FeedbackDraft(id: 'abcdefghijklmnopqrstuv', text: '  합성 의견  '),
      appVersion: '0.1.0',
      platform: FeedbackPlatform.ios,
    );

    expect(result, isA<Ok<void>>());
    final (path, body) = adapter.requests.single;
    expect(path, '/v1/feedback');
    expect(body, {
      'id': 'abcdefghijklmnopqrstuv',
      'category': null,
      'text': '합성 의견',
      'appVersion': '0.1.0',
      'platform': 'ios',
    });
  });
}

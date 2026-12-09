// /v1/week-rate 클라이언트 테스트. docs/architecture.md '앱과 서버 사이 약속 (API)'의 주간 비율.
//
// 보내기는 주 월요일과 비율을 제한 사용 App Check 토큰과 함께 보내는지, 평균 읽기는 응답을 정수나 null로
// 읽고 약속과 다른 응답을 오류로 돌려주는지, 데모 모드와 잘못된 값에서는 보내지 않는지 본다. 토큰은 합성 값이다.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/data/api/week_rate_client.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final monday = DateTime(2026, 11, 30);

  (WeekRateClient, _RecordingAdapter) clientWith(
    ResponseBody Function() respond, {
    bool demo = false,
  }) {
    final adapter = _RecordingAdapter(respond);
    final api = ServerApi(
      baseUrl: 'https://example.invalid',
      demo: demo,
      appCheckToken: () async => 'app-check-synthetic',
      limitedAppCheckToken: () async => 'limited-synthetic',
      adapter: adapter,
    );
    addTearDown(api.close);
    return (WeekRateClient(api), adapter);
  }

  test('주 월요일과 비율을 제한 사용 토큰과 함께 보내고 204면 Ok다', () async {
    final (client, adapter) = clientWith(
      () => ResponseBody.fromString('', 204),
    );

    expect(await client.post(week: monday, percent: 57), isA<Ok<void>>());

    final (request, body) = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/v1/week-rate');
    expect(request.headers['X-Firebase-AppCheck'], 'limited-synthetic');
    expect(body, {'week': '2026-11-30', 'percent': 57});
  });

  test('월요일이 아니거나 비율이 0–100 밖이면 보내지 않는다', () async {
    final (client, adapter) = clientWith(
      () => ResponseBody.fromString('', 204),
    );
    const invalid = Err<void>(ApiError(null, 'invalid_request'));

    expect(
      await client.post(week: DateTime(2026, 12, 1), percent: 50),
      invalid,
    );
    expect(await client.post(week: monday, percent: -1), invalid);
    expect(await client.post(week: monday, percent: 101), invalid);
    expect(
      await client.fetchAverage(DateTime(2026, 12, 6)),
      const Err<int?>(ApiError(null, 'invalid_request')),
    );
    expect(adapter.requests, isEmpty);
  });

  test('평균을 정수로, 사람이 모자라면 null로 읽는다', () async {
    for (final average in [57, 0, 100, null]) {
      final (client, adapter) = clientWith(
        () => _json(200, {'week': '2026-11-30', 'average': average}),
      );

      expect(await client.fetchAverage(monday), Ok<int?>(average));
      final (request, _) = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.query, 'week=2026-11-30');
      expect(request.headers['X-Firebase-AppCheck'], 'app-check-synthetic');
    }
  });

  test('응답이 약속의 꼴이 아니면 invalid_response다', () async {
    for (final body in <Object>[
      {'week': '2026-11-30'},
      {'week': '2026-11-23', 'average': 57},
      {'week': '2026-11-30', 'average': 101},
      {'week': '2026-11-30', 'average': 57.5},
      {'week': '2026-11-30', 'average': '57'},
      [57],
    ]) {
      final (client, _) = clientWith(() => _json(200, body));
      expect(
        await client.fetchAverage(monday),
        const Err<int?>(ApiError(200, 'invalid_response')),
        reason: '$body',
      );
    }
  });

  test('서버 오류는 그대로 돌려준다', () async {
    final (client, _) = clientWith(
      () => _json(401, {
        'error': {'code': 'unauthorized'},
      }),
    );

    expect(
      await client.post(week: monday, percent: 57),
      const Err<void>(ApiError(401, 'unauthorized')),
    );
  });

  test('데모 모드면 보내기도 읽기도 하지 않는다', () async {
    final (client, adapter) = clientWith(
      () => _json(200, {'week': '2026-11-30', 'average': 57}),
      demo: true,
    );

    expect(
      await client.post(week: monday, percent: 57),
      const Err<void>(ApiError(null, 'demo')),
    );
    expect(
      await client.fetchAverage(monday),
      const Err<int?>(ApiError(null, 'demo')),
    );
    expect(adapter.requests, isEmpty);
  });
}

/// 요청과 그 JSON 본문(GET이면 null)을 기록하고 [_respond]가 만든 응답을 돌려주는 어댑터.
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this._respond);

  final ResponseBody Function() _respond;
  final requests = <(RequestOptions, Object?)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = await requestStream?.expand((chunk) => chunk).toList();
    requests.add((
      options,
      bytes == null ? null : jsonDecode(utf8.decode(bytes)),
    ));
    return _respond();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

// /v1/week-rate 클라이언트. docs/architecture.md '앱과 서버 사이 약속 (API)'의 주간 비율.
//
// 이번 주 돌아보기의 이용자 평균에 쓴다. 한 주의 지킨 마감 비율을 보내는 POST와 그 주의 이용자 평균을 읽는
// GET이 같은 경로이고, 둘 다 설치 토큰을 붙이지 않는다(`ServerTokenInterceptor`). POST에는 한 번만 쓰는 제한 사용
// App Check 토큰을 붙인다(서버가 쓴 토큰을 다시 받지 않음). 데모 모드에서는 둘 다 보내지 않는다(`ApiError(null,
// 'demo')`). 주가 월요일이 아니거나 비율이 0–100 밖이면 보내지 않고 `ApiError(null, 'invalid_request')`, 응답이
// 약속의 꼴이 아니면 `ApiError(200, 'invalid_response')`다.

import 'package:cnu_ai_assistant/data/api/server_api.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';

class WeekRateClient {
  WeekRateClient(this._api);

  static const String path = ServerTokenInterceptor.weekRatePath;

  final ServerApi _api;

  /// [week] 주(그 주 월요일)의 지킨 마감 비율 [percent]를 보낸다. 서버가 받으면(204) Ok다. 한 주를 한 번만
  /// 보내는 규칙은 부르는 쪽이 맡는다(서버는 같은 보고를 가려내지 못함).
  Future<Result<void>> post({
    required DateTime week,
    required int percent,
  }) async {
    final key = _weekKey(week);
    if (key == null || percent < 0 || percent > 100) {
      return const Err(ApiError(null, 'invalid_request'));
    }
    final body = {'week': key, 'percent': percent};
    return switch (await _api.postJson(path, body, limitedAppCheck: true)) {
      Ok() => const Ok(null),
      Err(:final error) => Err(error),
    };
  }

  /// [week] 주(그 주 월요일)의 이용자 평균(0–100). 보낸 사람이 서버가 정한 수보다 적으면 null이다.
  Future<Result<int?>> fetchAverage(DateTime week) async {
    final key = _weekKey(week);
    if (key == null) return const Err(ApiError(null, 'invalid_request'));
    return switch (await _api.getJson(path, query: {'week': key})) {
      Err(:final error) => Err(error),
      Ok(value: {'week': final String answered, 'average': final int? average})
          when answered == key &&
              (average == null || (average >= 0 && average <= 100)) =>
        Ok(average),
      Ok() => const Err(ApiError(200, 'invalid_response')),
    };
  }

  /// [week]의 `YYYY-MM-DD`. 월요일이 아니면 null이다.
  static String? _weekKey(DateTime week) {
    final key = isoDate(week);
    return tryParseIsoDate(key)?.weekday == DateTime.monday ? key : null;
  }
}

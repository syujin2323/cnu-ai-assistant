import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/data/api/week_rate_client.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 차례대로 [answers]를 돌려주는 클라이언트. 물은 횟수를 센다.
class _Answers implements WeekRateClient {
  _Answers(this.answers);

  final List<Result<int?>> answers;
  int asked = 0;

  @override
  Future<Result<int?>> fetchAverage(DateTime week) async => answers[asked++];

  @override
  Future<Result<void>> post({required DateTime week, required int percent}) =>
      throw UnimplementedError();
}

void main() {
  final monday = DateTime(2026, 11, 9);

  /// 화면을 한 번 열었다 닫은 것처럼 읽고 놓은 뒤, 읽은 값을 돌려준다.
  Future<int?> open(ProviderContainer container) async {
    final sub = container.listen(weekAverageProvider(monday), (_, _) {});
    final average = await container.read(weekAverageProvider(monday).future);
    sub.close();
    await container.pump();
    return average;
  }

  test('평균이 없거나 받지 못한 결과는 남기지 않고, 받은 평균은 남긴다', () async {
    final client = _Answers([
      const Ok(null),
      const Err(ApiError(null, null)),
      const Ok(57),
    ]);
    final container = ProviderContainer(
      overrides: [weekRateClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    expect(await open(container), isNull, reason: '보고가 적은 주');
    expect(await open(container), isNull, reason: '연결 실패');
    expect(await open(container), 57);
    expect(await open(container), 57);
    expect(client.asked, 3, reason: '받은 평균은 다시 묻지 않는다');
  });
}

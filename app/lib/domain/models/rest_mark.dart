/// 조기 완료 추천을 받아 비운 '쉬는 시간'. `rest_marks` 표의 한 행.
///
/// 그날(논리적 하루)이 끝날 때까지 자동 배치가 이 구간을 채우지 않는다. 사용자가 직접 놓는 것은 막지 않는다
/// (docs/decisions.md 2026-12-03 '조기 완료 추천 카드와 긴급 과업 재배치안을 둔다').
class RestMark {
  const RestMark({
    required this.id,
    required this.startAt,
    required this.endAt,
    required this.createdAt,
  });

  final int id;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime createdAt;
}

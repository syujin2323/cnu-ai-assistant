// 이번 주 돌아보기의 미루기 방지 슬라이드: 어떤 장을 어떤 순서로 두고 어느 장을 보일지(decisions.md 2026-12-09
// '이번 주 돌아보기를 기획 명세 2판대로 넓힌다'의 슬라이드). 각 장의 숫자는 그 장의 파일이 정한다.

import 'dart:math' as math;

/// 슬라이드 한 장의 종류. 순서는 기획 명세의 목록 순서이고, 무게가 같을 때 이 순서를 따른다. 메모리에만 쓴다.
enum WeekSlideKind {
  /// 주말 여유. 늘 보인다.
  weekend,

  /// 수면.
  sleep,

  /// 마감 전날 부담.
  eve,

  /// 지켜야 할 약속.
  promise,
}

/// 보일 장 하나와 순서를 정하는 무게([slideWeight]).
typedef SlideRank = ({WeekSlideKind kind, double weight});

/// 미루면 잃는 양을 그 장의 기준으로 나눈 비율(임시). 장마다 잃는 것의 단위가 달라 비율로 견준다. 기준이 0
/// 이하이면 0이고, 잃는 것이 없으면(음수 포함) 0이다.
double slideWeight({required int lostMin, required int baseMin}) =>
    baseMin <= 0 ? 0 : math.max(0, lostMin) / baseMin;

/// 보일 장의 순서: 무게가 큰 장부터, 같으면 [WeekSlideKind]의 순서.
List<WeekSlideKind> orderSlides(Iterable<SlideRank> slides) {
  final sorted = [...slides]
    ..sort((a, b) {
      final byWeight = b.weight.compareTo(a.weight);
      return byWeight != 0 ? byWeight : a.kind.index.compareTo(b.kind.index);
    });
  return [for (final slide in sorted) slide.kind];
}

/// 숫자가 바뀌어 장의 목록이 [before]에서 [after]로 바뀔 때 보일 장. 보던 장([current])이 남아 있으면 그대로
/// 두고, 빠졌으면 [before]에서 그 장이 있던 순번의 장(끝을 넘으면 마지막 장), [before]에도 없으면 첫 장이다.
/// 빠진 장이 다시 생겨도 그리로 옮기지 않는다(사용자가 넘겼을 때만 장을 바꿈). [after]는 비어 있지 않아야
/// 한다(주말 여유 장은 늘 있고, 그 장을 계산하지 못해 목록이 비면 부르는 쪽이 슬라이드 영역을 두지 않음).
WeekSlideKind resolveSlide({
  required List<WeekSlideKind> before,
  required List<WeekSlideKind> after,
  required WeekSlideKind? current,
}) {
  assert(after.isNotEmpty);
  if (current != null && after.contains(current)) return current;
  final position = current == null ? -1 : before.indexOf(current);
  return after[position.clamp(0, after.length - 1)];
}

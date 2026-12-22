// 02 홈 피드백 카드가 보일 것. docs/screens.md '02 홈'의 피드백 카드 표.
//
// 오늘(논리적 하루) 확정했던 블록(완료·놓침이 된 것 포함)만 보고, 표의 위에서부터 처음 맞는 하나를 고른다.
// 1·2번은 방금 한 답([HomeAnswer])으로 정하고, 그 블록의 상태가 답과 맞지 않게 바뀌었으면(되돌림, 다른 곳에서
// 바꿈) 그 답은 보지 않는다. 할 일을 찾지 못한 블록(숨긴 LMS 할 일 등)은 보지 않는다. 문구는 화면이 만든다.

import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';

/// 02 홈 피드백 카드에서 방금 한 답.
final class HomeAnswer {
  const HomeAnswer({required this.blockId, required this.did, this.slot});

  /// 답한 블록(`plan_blocks.id`).
  final int blockId;

  /// '했어요'·'끝냈어요'면 true, '못 했어요'면 false다.
  final bool did;

  /// '못 했어요' 뒤 [다시 놓기]가 놓을 자리(`retrySlot`). 없으면 null이다.
  final TimeSpan? slot;
}

/// 피드백 카드가 보일 것(표의 한 줄).
sealed class HomeFeedback {
  const HomeFeedback();
}

/// 1. 방금 '했어요'·'끝냈어요'로 끝낸 블록. [left]는 오늘 남은 확정 블록(시작 순서)이다.
final class FeedbackRecorded extends HomeFeedback {
  const FeedbackRecorded(this.block, {required this.left});

  final BlockItem block;
  final List<BlockItem> left;
}

/// 2. 방금 '못 했어요'로 답한 블록과 다시 놓을 자리(없으면 null).
final class FeedbackRetry extends HomeFeedback {
  const FeedbackRetry(this.block, {required this.slot});

  final BlockItem block;
  final TimeSpan? slot;
}

/// 3. 끝났는데 답하지 않은 블록(놓침이 된 것 포함). 가장 늦게 끝난 것이다.
final class FeedbackAsk extends HomeFeedback {
  const FeedbackAsk(this.block);

  final BlockItem block;
}

/// 4. 지금 하는 확정 블록.
final class FeedbackLive extends HomeFeedback {
  const FeedbackLive(this.block);

  final BlockItem block;
}

/// 5. 다음 확정 블록. [left]는 오늘 남은 확정 블록 수(이 블록 포함)다.
final class FeedbackNext extends HomeFeedback {
  const FeedbackNext(this.block, {required this.left});

  final BlockItem block;
  final int left;
}

/// [now]에 보일 피드백 카드. [blocks]는 오늘 시간표의 블록(`dayItems`, 제안·지운 블록 제외)이고, [answer]는
/// 방금 한 답이다. 답할 블록도 남은 블록도 없으면 null이다(카드를 보이지 않는다).
HomeFeedback? homeFeedback({
  required DateTime now,
  required List<BlockItem> blocks,
  HomeAnswer? answer,
}) {
  // 제안 블록은 아래 상태 조건(확정·완료·놓침)에 들지 않으므로 따로 거르지 않는다.
  final today = [
    for (final item in blocks)
      if (item.entry != null) item,
  ];
  final confirmed = [
    for (final item in today)
      if (item.block.status == PlanBlockStatus.confirmed) item,
  ];
  final left = [
    for (final item in confirmed)
      if (item.block.endAt.isAfter(now)) item,
  ]..sort(_byStart);

  if (answer != null) {
    final answered = today
        .where((item) => item.block.id == answer.blockId)
        .firstOrNull;
    final status = answered?.block.status;
    if (answered != null && answer.did && status == PlanBlockStatus.done) {
      return FeedbackRecorded(answered, left: left);
    }
    if (answered != null && !answer.did && status == PlanBlockStatus.missed) {
      return FeedbackRetry(answered, slot: answer.slot);
    }
  }

  final asks = [
    for (final item in today)
      if ((item.block.status == PlanBlockStatus.confirmed ||
              item.block.status == PlanBlockStatus.missed) &&
          item.block.answeredAt == null &&
          !item.block.endAt.isAfter(now))
        item,
  ];
  if (asks.isNotEmpty) {
    asks.sort((a, b) {
      final byEnd = b.block.endAt.compareTo(a.block.endAt);
      return byEnd != 0 ? byEnd : b.block.id.compareTo(a.block.id);
    });
    return FeedbackAsk(asks.first);
  }

  final live = [
    for (final item in left)
      if (!item.block.startAt.isAfter(now)) item,
  ];
  if (live.isNotEmpty) return FeedbackLive(live.first);
  if (left.isNotEmpty) return FeedbackNext(left.first, left: left.length);
  return null;
}

int _byStart(BlockItem a, BlockItem b) {
  final byStart = a.block.startAt.compareTo(b.block.startAt);
  return byStart != 0 ? byStart : a.block.id.compareTo(b.block.id);
}

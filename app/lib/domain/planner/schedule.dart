// 배치 엔진이 읽는 일정 묶음. 저장소가 폰 DB에서 읽어 한 번에 넘긴다.

import 'package:cnu_ai_assistant/domain/models/class_exception.dart';
import 'package:cnu_ai_assistant/domain/models/class_slot.dart';
import 'package:cnu_ai_assistant/domain/models/event.dart';
import 'package:cnu_ai_assistant/domain/models/fixed_block.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';

/// 배치 계산의 입력이 되는 일정. 계산하는 기간에 걸친 행을 넣는다.
final class Schedule {
  const Schedule({
    this.classSlots = const [],
    this.classExceptions = const [],
    this.fixedBlocks = const [],
    this.events = const [],
    this.planBlocks = const [],
  });

  final List<ClassSlot> classSlots;

  final List<ClassException> classExceptions;

  final List<FixedBlock> fixedBlocks;

  final List<Event> events;

  /// 모든 상태의 블록. 빈 시간 계산은 확정·완료 블록만 뺀다.
  final List<PlanBlock> planBlocks;

  /// 블록 [blockId]를 [to]로 옮긴 일정(저장하지 않는 미리 계산용, `PlanBlockRepository.move`와 같은 규칙). 제안
  /// 블록이면 그 자리를 지운 자리로 두고 [to]에 직접 정한 확정 블록(id -1)을 더하고, 확정 블록이면 시각을 바꿔
  /// 직접 정한 블록으로 둔다. 다른 상태이거나 없으면 그대로다.
  Schedule withBlockMoved(int blockId, TimeSpan to) {
    final block = planBlocks.where((b) => b.id == blockId).firstOrNull;
    if (block == null) return this;
    final List<PlanBlock> moved;
    switch (block.status) {
      case PlanBlockStatus.suggested:
        moved = [
          PlanBlock(
            id: block.id,
            taskId: block.taskId,
            startAt: block.startAt,
            endAt: block.endAt,
            status: PlanBlockStatus.dismissed,
            source: block.source,
            reason: block.reason,
            answeredAt: block.answeredAt,
            fromBriefing: block.fromBriefing,
          ),
          PlanBlock(
            id: -1,
            taskId: block.taskId,
            startAt: to.start,
            endAt: to.end,
            status: PlanBlockStatus.confirmed,
            source: BlockSource.manual,
          ),
        ];
      case PlanBlockStatus.confirmed:
        moved = [
          PlanBlock(
            id: block.id,
            taskId: block.taskId,
            startAt: to.start,
            endAt: to.end,
            status: PlanBlockStatus.confirmed,
            source: BlockSource.manual,
            answeredAt: block.answeredAt,
            fromBriefing: block.fromBriefing,
          ),
        ];
      case PlanBlockStatus.done ||
          PlanBlockStatus.missed ||
          PlanBlockStatus.dismissed:
        return this;
    }
    return Schedule(
      classSlots: classSlots,
      classExceptions: classExceptions,
      fixedBlocks: fixedBlocks,
      events: events,
      planBlocks: [
        for (final other in planBlocks)
          if (other.id != blockId) other,
        ...moved,
      ],
    );
  }
}

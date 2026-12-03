// 02 홈 끌어 옮기기 판정의 기준 테스트. docs/screens.md '02 홈'의 오늘 시간표.

import 'package:cnu_ai_assistant/domain/drag_move.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/day_availability.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int hour, [int minute = 0]) => DateTime(2026, 11, 16, hour, minute);

TimeSpan span(DateTime start, DateTime end) => TimeSpan(start, end);

/// 하루 창 09:00–18:00, 수업 13:00–14:00(앞뒤 여유 10분), 일정 15:00–15:30, 다른 블록 10:00–11:00, 이동
/// 12:30–12:50, 식사 12:00–12:30, 피할 시간 17:00–18:00.
final availability = DayAvailability(
  windows: [span(at(9), at(18))],
  free: [
    span(at(9), at(10)),
    span(at(11), at(12)),
    span(at(14, 10), at(15)),
    span(at(15, 30), at(17)),
  ],
  busy: [
    BusySpan(span(at(10), at(11)), BusyKind.planBlock, sourceId: 2),
    BusySpan(span(at(12), at(12, 30)), BusyKind.meal),
    BusySpan(span(at(12, 30), at(12, 50)), BusyKind.travel),
    BusySpan(span(at(12, 50), at(13)), BusyKind.classBuffer, sourceId: 1),
    BusySpan(span(at(13), at(14)), BusyKind.classTime, sourceId: 1),
    BusySpan(span(at(14), at(14, 10)), BusyKind.classBuffer, sourceId: 1),
    BusySpan(span(at(15), at(15, 30)), BusyKind.event, sourceId: 3),
    BusySpan(span(at(17), at(18)), BusyKind.blackout),
  ],
);

DragMoveRejection? check(
  DateTime start,
  int minutes, {
  DateTime? now,
  DateTime? due,
}) => checkDragMove(
  target: span(start, start.add(Duration(minutes: minutes))),
  now: now ?? at(8),
  dueAt: due,
  availability: availability,
);

PlanBlock block(int id, PlanBlockStatus status) => PlanBlock(
  id: id,
  taskId: 1,
  startAt: at(10),
  endAt: at(11),
  status: status,
  source: BlockSource.manual,
);

void main() {
  test('빈 시간에 통째로 들어가면 놓을 수 있다', () {
    expect(check(at(9), 60), isNull);
    expect(check(at(15, 30), 90), isNull);
    expect(check(at(14, 10), 50), isNull);
  });

  test('지난 시간, 마감 뒤, 하루 창 밖이면 그 이유다', () {
    expect(check(at(9), 30, now: at(9, 10)), DragMoveRejection.past);
    expect(check(at(15, 30), 60, due: at(16)), DragMoveRejection.afterDue);
    expect(check(at(8, 30), 60), DragMoveRejection.outsideWindow);
    expect(check(at(17, 30), 60), DragMoveRejection.outsideWindow);
  });

  test('겹친 것마다 이유가 다르고, 여럿이면 수업 → 고정 일정 → 일정 → 할 일 → 이동 → 식사 → 피할 시간 순서다', () {
    expect(check(at(13), 30), DragMoveRejection.classTime);
    // 수업 앞뒤 여유만 걸쳐도 수업이다.
    expect(check(at(14, 5), 30), DragMoveRejection.classTime);
    expect(check(at(14, 40), 30), DragMoveRejection.event);
    expect(check(at(9, 30), 60), DragMoveRejection.otherTask);
    expect(check(at(12, 30), 20), DragMoveRejection.travel);
    expect(check(at(11, 30), 60), DragMoveRejection.meal);
    expect(check(at(16, 30), 60), DragMoveRejection.blackout);
    // 식사·이동·수업 앞 여유에 걸치면 수업이 먼저다.
    expect(check(at(12), 60), DragMoveRejection.classTime);
  });

  test('놓을 시각은 5분 단위로 가장 가까운 시각에 맞춘다', () {
    expect(snapDragStart(at(16, 32)), at(16, 30));
    expect(snapDragStart(at(16, 33)), at(16, 35));
    expect(snapDragStart(DateTime(2026, 11, 16, 16, 2, 30)), at(16, 5));
    expect(
      snapDragStart(DateTime(2026, 11, 16, 23, 58)),
      DateTime(2026, 11, 17),
    );
  });

  test('끌 수 있는 것은 안 끝난 확정 블록뿐이다', () {
    expect(canDragBlock(block(1, PlanBlockStatus.confirmed)), isTrue);
    for (final status in [
      PlanBlockStatus.suggested,
      PlanBlockStatus.done,
      PlanBlockStatus.missed,
      PlanBlockStatus.dismissed,
    ]) {
      expect(canDragBlock(block(1, status)), isFalse, reason: status.name);
    }
  });

  test('끄는 블록만 뺀 일정으로 빈 시간을 본다', () {
    final schedule = Schedule(
      planBlocks: [
        block(1, PlanBlockStatus.confirmed),
        block(2, PlanBlockStatus.confirmed),
      ],
    );
    expect(withoutBlock(schedule, 1).planBlocks.map((block) => block.id), [2]);
  });
}

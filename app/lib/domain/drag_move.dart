// 02 홈 끌어 옮기기의 판정. docs/screens.md '02 홈'의 오늘 시간표.
//
// 안 끝난 확정 블록만 끌 수 있고, 놓을 시각은 5분 단위다. 놓을 자리는 배치 엔진과 같은 빈 시간(끄는 블록을 뺀
// [Schedule]로 다시 계산한 `dayAvailability`)에 통째로 들어가야 한다. 안 되면 이유 하나를 돌려주고, 화면은 그
// 이유를 보인 뒤 블록을 제자리로 돌린다. 이동·점심은 '이동·점심 시간 표시'를 꺼서 숨겨도 막는다(설정은 그리기만
// 바꿈). 이유 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/planner/day_availability.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';

/// 놓을 시각의 단위(분).
const int dragSnapMin = 5;

/// 끌어 놓을 수 없는 이유.
enum DragMoveRejection {
  /// 시작이 지금보다 앞이다.
  past,

  /// 끝이 할 일의 마감 뒤다.
  afterDue,

  /// 할 일을 놓는 시간(하루 창) 밖이다.
  outsideWindow,

  /// 수업이나 그 앞뒤 여유와 겹친다.
  classTime,

  /// 고정 일정이나 그 앞뒤 여유와 겹친다.
  fixedBlock,

  /// 일정과 겹친다.
  event,

  /// 다른 할 일 블록과 겹친다.
  otherTask,

  /// 이동 시간과 겹친다.
  travel,

  /// 식사로 비운 시간과 겹친다.
  meal,

  /// 피할 시간과 겹친다.
  blackout,
}

/// 끌 수 있는 블록: 안 끝난 확정 블록.
bool canDragBlock(PlanBlock block) => block.status == PlanBlockStatus.confirmed;

/// [start]를 [dragSnapMin]분 단위로 가장 가까운 시각에 맞춘다.
DateTime snapDragStart(DateTime start) {
  final midnight = DateTime(start.year, start.month, start.day);
  const unit = dragSnapMin * 60;
  final seconds = start.difference(midnight).inSeconds;
  return midnight.add(Duration(seconds: (seconds / unit).round() * unit));
}

/// 끄는 블록 [blockId]를 뺀 일정. 놓을 자리는 이 일정으로 다시 계산한 빈 시간으로 본다.
Schedule withoutBlock(Schedule schedule, int blockId) => Schedule(
  classSlots: schedule.classSlots,
  classExceptions: schedule.classExceptions,
  fixedBlocks: schedule.fixedBlocks,
  events: schedule.events,
  planBlocks: [
    for (final block in schedule.planBlocks)
      if (block.id != blockId) block,
  ],
);

/// [target]에 놓을 수 있으면 null, 아니면 그 이유다. [availability]는 끄는 블록을 뺀 일정([withoutBlock])으로
/// 계산한 그 논리적 하루의 빈 시간이고, [dueAt]은 할 일의 마감(없으면 null)이다. 이유가 여럿이면 지난 시간 →
/// 마감 뒤 → 하루 창 밖 → 겹친 것(수업, 고정 일정, 일정, 다른 할 일, 이동, 식사, 피할 시간 순서)이다.
DragMoveRejection? checkDragMove({
  required TimeSpan target,
  required DateTime now,
  required DateTime? dueAt,
  required DayAvailability availability,
}) {
  if (target.start.isBefore(now)) return DragMoveRejection.past;
  if (dueAt != null && target.end.isAfter(dueAt)) {
    return DragMoveRejection.afterDue;
  }
  if (!availability.windows.any((window) => _covers(window, target))) {
    return DragMoveRejection.outsideWindow;
  }
  if (availability.free.any((free) => _covers(free, target))) return null;
  final kinds = {
    for (final busy in availability.busy)
      if (_overlaps(busy.span, target)) busy.kind,
  };
  for (final (kind, rejection) in _busyOrder) {
    if (kinds.contains(kind)) return rejection;
  }
  // 빈 시간에 들지 않는데 겹친 바쁜 구간이 없으면 하루 창 조각 사이에 걸친 것이다.
  return DragMoveRejection.outsideWindow;
}

/// 바쁜 구간의 이유를 보이는 순서와 그 이유.
const List<(BusyKind, DragMoveRejection)> _busyOrder = [
  (BusyKind.classTime, DragMoveRejection.classTime),
  (BusyKind.classBuffer, DragMoveRejection.classTime),
  (BusyKind.fixedBlock, DragMoveRejection.fixedBlock),
  (BusyKind.fixedBuffer, DragMoveRejection.fixedBlock),
  (BusyKind.event, DragMoveRejection.event),
  (BusyKind.planBlock, DragMoveRejection.otherTask),
  (BusyKind.travel, DragMoveRejection.travel),
  (BusyKind.meal, DragMoveRejection.meal),
  (BusyKind.blackout, DragMoveRejection.blackout),
];

/// 놓지 못한 이유의 안내(디자인 전 임시 문구).
String dragMoveRejectionText(DragMoveRejection rejection) =>
    switch (rejection) {
      DragMoveRejection.past => '지난 시간에는 놓을 수 없어요',
      DragMoveRejection.afterDue => '마감 뒤에는 놓을 수 없어요',
      DragMoveRejection.outsideWindow => '할 일을 놓는 시간 밖이에요',
      DragMoveRejection.classTime => '수업 시간과 겹쳐요',
      DragMoveRejection.fixedBlock => '고정 일정과 겹쳐요',
      DragMoveRejection.event => '일정과 겹쳐요',
      DragMoveRejection.otherTask => '다른 할 일과 겹쳐요',
      DragMoveRejection.travel => '이동 시간과 겹쳐요',
      DragMoveRejection.meal => '식사 시간과 겹쳐요',
      DragMoveRejection.blackout => '피할 시간과 겹쳐요',
    };

bool _covers(TimeSpan outer, TimeSpan inner) =>
    !inner.start.isBefore(outer.start) && !inner.end.isAfter(outer.end);

bool _overlaps(TimeSpan a, TimeSpan b) =>
    a.start.isBefore(b.end) && b.start.isBefore(a.end);

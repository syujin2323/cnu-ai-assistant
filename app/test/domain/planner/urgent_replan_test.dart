import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/urgent_replan.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/urgent_card.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-12-09(수).
DateTime at(int day, int hour, [int minute = 0]) =>
    DateTime(2026, 12, day, hour, minute);

final when = DateTime(2026, 12, 1);
Rule rule(RuleKind kind, RuleParams params, int id) => Rule(
  id: id,
  kind: kind,
  params: params,
  active: true,
  source: EntrySource.manual,
  createdAt: when,
  updatedAt: when,
);

// 공부 가능한 시간대 09–23시, 점심 없음.
final config = PlannerConfig.from([
  rule(RuleKind.workWindow, const RuleParams(startMin: 540, endMin: 1380), 1),
  rule(
    RuleKind.meal,
    const RuleParams(startMin: 690, endMin: 810, minutes: 0),
    2,
  ),
]);

FixedBlock busy(int id, List<int> weekdays, int startMin, int endMin) =>
    FixedBlock(
      id: id,
      name: '막힘',
      weekdays: weekdays,
      startMin: startMin,
      endMin: endMin,
      bufferMin: 0,
      kind: FixedBlockKind.other,
      source: EntrySource.manual,
    );

TaskEntry task(int id, {required DateTime due, int estimate = 60}) => TaskEntry(
  task: Task(
    id: id,
    title: '과제 $id',
    kind: TaskKind.assignment,
    dueAt: due,
    dueTimeUnknown: false,
    estimateMin: estimate,
    status: TaskStatus.todo,
  ),
);

PlanBlock confirmed(
  int id,
  int taskId,
  DateTime start,
  int minutes, {
  BlockSource source = BlockSource.auto,
}) => PlanBlock(
  id: id,
  taskId: taskId,
  startAt: start,
  endAt: start.add(Duration(minutes: minutes)),
  status: PlanBlockStatus.confirmed,
  source: source,
);

Schedule scheduleOf(List<PlanBlock> blocks) => Schedule(
  classSlots: const [],
  classExceptions: const [],
  // 수요일은 09:00–18:30과 20:45–21:45가 막혀 있다.
  fixedBlocks: [
    busy(1, [3], 540, 1110),
    busy(2, [3], 1245, 1305),
  ],
  events: const [],
  planBlocks: blocks,
);

void main() {
  final urgent = task(1, due: at(9, 23), estimate: 180);
  final later = task(2, due: at(11, 23, 59), estimate: 120);

  UrgentPlan planFor(
    List<PlanBlock> blocks, {
    bool said = true,
    TaskEntry? entry,
  }) => urgentPlan(
    entry: entry ?? urgent,
    saidUrgent: said,
    schedule: scheduleOf(blocks),
    tasks: [urgent, later],
    config: config,
    now: at(9, 10),
    dayBoundaryMin: Defaults.dayBoundaryMin,
  );

  test('기획 검증 9번: 빈 자리만으로 30분이 모자라면 마감이 가장 늦은 확정 블록 하나를 옮겨 다 들어간다', () {
    final plan = planFor([confirmed(5, 2, at(9, 18, 30), 30)]) as Rearrangement;
    expect(plan.missingMin, 0);
    expect(plan.urgent.fold<int>(0, (sum, s) => sum + s.minutes), 180);
    // 마감 직전 15분(22:45 뒤)에는 놓지 않는다.
    expect(plan.urgent.every((s) => !s.end.isAfter(at(9, 22, 45))), isTrue);
    expect(plan.moves.single.block.id, 5);
    final to = plan.moves.single.to!;
    expect(to.minutes, 30);
    expect(to.start.isAfter(at(9, 23)), isTrue);
    expect(to.end.isBefore(at(11, 23, 59)), isTrue);

    final card = urgentCard(
      plan,
      urgent,
      tasks: [urgent, later],
      now: at(9, 10),
      dayBoundaryMin: Defaults.dayBoundaryMin,
    )!;
    expect(card.title, '과제 1을 넣으려면 1개를 옮겨야 해요');
    expect(card.lines.single.text, startsWith('과제 2 · 오늘 18:30 → 내일 '));
    expect(card.canApply, isTrue);
    expect(card.missing, isNull);
  });

  test('빈 자리만으로 들어가거나, 마감이 48시간보다 멀고 급하다고 하지 않았으면 긴급이 아니다', () {
    expect(
      planFor(const [], entry: task(1, due: at(9, 23), estimate: 60)),
      isA<NotUrgent>(),
    );
    expect(
      planFor(
        [confirmed(5, 2, at(9, 18, 30), 30)],
        said: false,
        entry: task(1, due: at(12, 23), estimate: 600),
      ),
      isA<NotUrgent>(),
    );
  });

  test('직접 놓은 확정 블록과 하는 중인 블록은 옮기지 않고, 옮길 것이 없으면 모자란 시간을 낸다', () {
    final plan = planFor([
      confirmed(5, 2, at(9, 18, 30), 30, source: BlockSource.manual),
    ]);
    expect(plan, isA<NoMovable>());
    expect((plan as NoMovable).missingMin, greaterThan(0));
    final card = urgentCard(
      plan,
      urgent,
      tasks: [urgent, later],
      now: at(9, 10),
      dayBoundaryMin: Defaults.dayBoundaryMin,
    )!;
    expect(card.title, '옮길 수 있는 블록이 없어요. 빈 시간에만 넣어 둘게요');
    expect(card.canApply, isFalse);
  });

  test('옮길 자리가 없으면 마감 넘김이다', () {
    // 블록의 할 일 마감이 오늘 23:00 뒤 곧바로라 옮길 자리가 없다.
    final tight = task(2, due: at(9, 23, 30), estimate: 30);
    final plan = urgentPlan(
      entry: urgent,
      saidUrgent: true,
      schedule: scheduleOf([confirmed(5, 2, at(9, 18, 30), 30)]),
      tasks: [urgent, tight],
      config: config,
      now: at(9, 10),
      dayBoundaryMin: Defaults.dayBoundaryMin,
    );
    final rearranged = plan as Rearrangement;
    expect(rearranged.moves.single.to, isNull);
    final card = urgentCard(
      plan,
      urgent,
      tasks: [urgent, tight],
      now: at(9, 10),
      dayBoundaryMin: Defaults.dayBoundaryMin,
    )!;
    expect(card.lines.single.overdue, isTrue);
    expect(card.lines.single.text, endsWith('→ 마감 넘김'));
  });

  test('필요 없어진 비움은 되돌린다', () {
    // 마감이 가장 늦은 블록부터 비우지만, 뒤의 블록 하나만 비워도 다 들어가면 앞의 비움은 되돌린다.
    final other = task(3, due: at(12, 23), estimate: 60);
    final plan = urgentPlan(
      entry: urgent,
      saidUrgent: true,
      schedule: scheduleOf([
        confirmed(6, 3, at(9, 22, 15), 30),
        confirmed(5, 2, at(9, 18, 30), 30),
      ]),
      tasks: [urgent, later, other],
      config: config,
      now: at(9, 10),
      dayBoundaryMin: Defaults.dayBoundaryMin,
    ) as Rearrangement;
    expect(plan.missingMin, 0);
    expect(plan.moves.length, lessThanOrEqualTo(2));
    expect(plan.urgent.fold<int>(0, (sum, s) => sum + s.minutes), 180);
  });
}

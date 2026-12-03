import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:cnu_ai_assistant/domain/recommend.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-12-08(화).
DateTime at(int day, int hour, [int minute = 0]) =>
    DateTime(2026, 12, day, hour, minute);

final config = PlannerConfig.from(const []);

TaskEntry task(
  int id, {
  DateTime? due,
  int estimate = 120,
  TaskKind kind = TaskKind.assignment,
}) => TaskEntry(
  task: Task(
    id: id,
    title: '과제 $id',
    kind: kind,
    dueAt: due,
    dueTimeUnknown: false,
    estimateMin: estimate,
    status: TaskStatus.todo,
  ),
);

PlanBlock block(
  int id,
  int taskId,
  DateTime start,
  int minutes, {
  PlanBlockStatus status = PlanBlockStatus.confirmed,
}) => PlanBlock(
  id: id,
  taskId: taskId,
  startAt: start,
  endAt: start.add(Duration(minutes: minutes)),
  status: status,
  source: BlockSource.auto,
);

PlanResult planWith(List<int> week, {List<int> ranked = const []}) =>
    PlanResult(
      blocks: const [],
      shortages: const [],
      ranked: ranked,
      week: WeekPlan(
        monday: DateTime(2026, 12, 7),
        entries: [
          for (final id in week)
            WeekEntry(
              taskId: id,
              quotaMin: 120,
              doneMin: 0,
              plannedMin: 120,
              required: false,
              pinned: false,
            ),
        ],
        availableMin: 600,
        overloadMin: 0,
      ),
    );

Recommendation? recommend({
  required List<TaskEntry> tasks,
  List<PlanBlock> blocks = const [],
  PlanResult? plan,
  DateTime? now,
  int shownToday = 0,
  List<TimeSpan> declined = const [],
}) => recommendNow(
  now: now ?? at(8, 20),
  // 다음 일정이 21:00에 시작한다.
  free: [TimeSpan(at(8, 18), at(8, 21))],
  blocks: blocks,
  plan: plan,
  tasks: tasks,
  config: config,
  finishedTaskId: 9,
  dayBoundaryMin: Defaults.dayBoundaryMin,
  shownToday: shownToday,
  declined: declined,
);

void main() {
  test('일찍 끝냈다는 것은 블록 끝보다 20분 이상 이르게 끝낸 것이다', () {
    expect(finishedEarly(at(8, 21), at(8, 20)), isTrue);
    expect(finishedEarly(at(8, 21), at(8, 20, 45)), isFalse);
  });

  test('기획 검증 8번: 다음 일정 15분 전까지 45분을 주간 리스트 1위에 권하고, 토요일 블록이 줄면 그 이점을 보인다', () {
    final result = recommend(
      tasks: [
        task(9),
        task(1, due: at(13, 23, 59)),
        task(2),
      ],
      blocks: [
        block(5, 1, at(12, 10), 60, status: PlanBlockStatus.suggested),
        block(6, 1, at(10, 15), 60, status: PlanBlockStatus.suggested),
      ],
      plan: planWith([1, 2]),
    )!;
    expect(result.taskId, 1);
    expect(result.span, TimeSpan(at(8, 20), at(8, 20, 45)));
    expect(result.title, '다음 일정까지 45분 남았어요. 과제 1 45분 할까요?');
    // 토요일(12일) 제안 블록의 끝 45분이 비어 쉬는 시간이 된다.
    expect(result.rest, TimeSpan(at(12, 10, 15), at(12, 11)));
    expect(result.reduceBlockId, isNull);
    expect(result.benefit, '토요일 블록 45분이 비어요');
  });

  test('줄일 확정 블록이 있으면 그 블록을 줄이고, 평일이고 마감이 72시간 안이면 마감 여유를 이점으로 보인다', () {
    final result = recommend(
      tasks: [task(1, due: at(10, 23, 59))],
      blocks: [block(7, 1, at(9, 15), 60), block(8, 1, at(10, 9), 90)],
      plan: planWith([1]),
    )!;
    expect(result.reduceBlockId, 8);
    expect(result.rest, TimeSpan(at(10, 9, 45), at(10, 10, 30)));
    expect(result.benefit, '마감 여유가 45분 늘어요');
  });

  test('줄어드는 블록이 있는 날이 그날 한도를 넘고 있었으면 그날 계획이 줄어든다고 보인다(Y-6 셋째)', () {
    // 목요일(10일) 확정 블록을 45분 줄인다. 마감이 72시간 밖이라 마감 여유 이점은 없다.
    Recommendation run({required int plannedMin}) => recommend(
      tasks: [task(1, due: at(20, 23, 59))],
      blocks: [block(8, 1, at(10, 9), 90)],
      plan: PlanResult(
        blocks: const [],
        shortages: const [],
        ranked: const [],
        week: planWith([1]).week,
        days: [
          DayLoad(
            date: DateTime(2026, 12, 10),
            plannedMin: plannedMin,
            limitMin: 240,
          ),
        ],
      ),
    )!;
    expect(run(plannedMin: 300).benefit, '목요일 계획이 45분 줄어요');
    expect(run(plannedMin: 240).benefit, isNull);
  });

  test('남은 시간보다 긴 일은 그만큼만 권하고, 후보는 주간 리스트 → 엔진 순서 → 마감 없는 일 순서다', () {
    final short = recommend(
      tasks: [task(3, estimate: 30)],
      plan: planWith(const [], ranked: [3]),
    )!;
    expect(short.span.minutes, 30);
    final noDue = recommend(tasks: [task(4)], plan: planWith(const []));
    expect(noDue!.taskId, 4);
  });

  test('25분이 안 되면 띄우지 않지만 영상·퀴즈는 10분부터다', () {
    final late = at(8, 20, 25);
    expect(recommend(tasks: [task(1)], now: late), isNull);
    final quiz = recommend(
      tasks: [task(1, kind: TaskKind.quiz, estimate: 30)],
      now: late,
    );
    expect(quiz!.span.minutes, 20);
  });

  test('하루 세 번이 넘었거나 괜찮아요를 누른 빈 시간이면 띄우지 않는다', () {
    expect(recommend(tasks: [task(1)], shownToday: 3), isNull);
    expect(
      recommend(tasks: [task(1)], declined: [TimeSpan(at(8, 19), at(8, 21))]),
      isNull,
    );
    expect(recommend(tasks: [task(9)]), isNull);
  });
}

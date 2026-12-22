import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/shortage.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 12, 7, 10);
final config = PlannerConfig.from(const []);

TaskEntry entry(
  int id, {
  required DateTime due,
  int estimate = 240,
  TaskLevel? importance,
  String? nightFrom,
  int? partialGoal,
  String? deferredUntil,
}) => TaskEntry(
  task: Task(
    id: id,
    title: '과제 $id',
    kind: TaskKind.assignment,
    dueAt: due,
    dueTimeUnknown: false,
    estimateMin: estimate,
    status: TaskStatus.todo,
    courseId: 1,
    importance: importance,
    nightWindowFrom: nightFrom,
    partialGoalMin: partialGoal,
    deferredUntil: deferredUntil,
  ),
);

BlockDraft suggestion(int taskId, DateTime start) => BlockDraft(
  taskId: taskId,
  startAt: start,
  endAt: start.add(const Duration(hours: 1)),
);

ShortageCard? card({
  required List<TaskEntry> tasks,
  List<Shortage>? shortages,
  List<int>? ranked,
  List<BlockDraft> suggestions = const [],
  List<PlanBlock> confirmed = const [],
  Set<int> asking = const {},
}) => shortageCard(
  shortages:
      shortages ??
      [Shortage(taskId: 1, missingMin: 90, dueAt: DateTime(2026, 12, 8, 23))],
  ranked: ranked ?? [for (final t in tasks) t.task.id],
  suggestions: suggestions,
  confirmed: confirmed,
  tasks: tasks,
  config: config,
  asking: asking,
  now: now,
  dayBoundaryMin: Defaults.dayBoundaryMin,
);

void main() {
  final due = DateTime(2026, 12, 8, 23);

  test('가장 급한 시간 부족 하나와 할 수 있는 선택지를 보인다', () {
    final result = card(
      tasks: [
        entry(1, due: due),
        entry(2, due: DateTime(2026, 12, 11, 23)),
      ],
      suggestions: [suggestion(2, DateTime(2026, 12, 8, 9))],
    )!;
    expect(result.taskId, 1);
    expect(result.title, '시간이 부족해요');
    expect(result.body, '과제 1 · 마감 전 빈 시간이 1시간 30분 모자라요');
    expect(result.options.map((o) => o.choice), [
      ShortageChoice.night,
      ShortageChoice.defer,
      ShortageChoice.partial,
    ]);
    expect(result.nightFrom, '2026-12-07');
    expect(result.deferTaskId, 2);
    expect(result.deferUntil, '2026-12-09');
    expect(result.partialGoalMin, 150);
    expect(result.options[1].detail, '과제 2를 이번 계획에서 빼요');
    expect(result.options[2].detail, '2시간 30분만 놓고 부분으로 표시해요');
  });

  test('이미 고른 선택지와 할 수 없는 선택지는 없다', () {
    final result = card(
      tasks: [entry(1, due: due, nightFrom: '2026-12-06', partialGoal: 60)],
    )!;
    expect(result.options, isEmpty);
    expect(result.deferTaskId, isNull);
    expect(result.partialGoalMin, isNull);
  });

  test('답하지 않은 끝난 블록이 있는 할 일은 건너뛰고 다음 부족을 보인다', () {
    final result = card(
      tasks: [
        entry(1, due: due),
        entry(3, due: DateTime(2026, 12, 9, 23)),
      ],
      shortages: [
        Shortage(taskId: 1, missingMin: 90, dueAt: due),
        Shortage(taskId: 3, missingMin: 30, dueAt: DateTime(2026, 12, 9, 23)),
      ],
      asking: {1},
    );
    expect(result!.taskId, 3);
    expect(
      card(
        tasks: [entry(1, due: due)],
        asking: {1},
      ),
      isNull,
    );
    expect(
      card(
        tasks: [entry(1, due: due)],
        shortages: const [],
      ),
      isNull,
    );
  });

  test('미룰 일은 마감이 더 늦은 일에서 중요도가 낮은 것, 그다음 덜 급한 것이다', () {
    final later = DateTime(2026, 12, 12, 23);
    final tasks = [
      entry(1, due: due),
      entry(2, due: later, importance: TaskLevel.high),
      entry(3, due: later),
      entry(4, due: later),
      entry(5, due: DateTime(2026, 12, 8, 12)),
      entry(
        6,
        due: later,
        importance: TaskLevel.low,
        deferredUntil: '2026-12-09',
      ),
    ];
    final suggestions = [
      for (final id in [2, 3, 4, 5, 6])
        suggestion(id, DateTime(2026, 12, 8, 9)),
    ];
    // 5는 마감이 더 이르고 6은 이미 뺐다. 2는 중요도가 높다. 3과 4는 엔진 순서가 뒤인 4를 뺀다.
    expect(
      card(
        tasks: tasks,
        suggestions: suggestions,
        ranked: [1, 5, 2, 3, 4, 6],
      )!.deferTaskId,
      4,
    );
    // 마감 뒤에 놓인 블록뿐이면 뺄 일이 없다.
    expect(
      card(
        tasks: [
          entry(1, due: due),
          entry(2, due: later),
        ],
        suggestions: [suggestion(2, DateTime(2026, 12, 10, 9))],
      )!.deferTaskId,
      isNull,
    );
  });
}

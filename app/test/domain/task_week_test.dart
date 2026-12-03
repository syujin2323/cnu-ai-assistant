// 03 할 일 '주간 할 일'의 기준 테스트. docs/screens.md '03 할 일'.

import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/task_week.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-11-16(월) 10:00.
final now = DateTime(2026, 11, 16, 10);

TaskEntry entry({DateTime? due, TaskStatus status = TaskStatus.todo}) =>
    TaskEntry(
      task: Task(
        id: 1,
        title: '할 일',
        kind: TaskKind.assignment,
        dueAt: due,
        dueTimeUnknown: false,
        status: status,
      ),
    );

bool weekly(TaskEntry entry, {DateTime? at}) => inWeeklyTasks(
  entry,
  now: at ?? now,
  dayBoundaryMin: Defaults.dayBoundaryMin,
);

void main() {
  test('오늘부터 7일 뒤까지 마감인 일과 마감이 48시간 안으로 지난 직접 만든 일이 든다', () {
    expect(weekly(entry(due: DateTime(2026, 11, 16, 23, 59))), isTrue);
    expect(weekly(entry(due: DateTime(2026, 11, 23, 23, 59))), isTrue);
    expect(weekly(entry(due: DateTime(2026, 11, 24, 9))), isFalse);
    expect(weekly(entry(due: DateTime(2026, 11, 15, 9))), isTrue);
    // 48시간 넘게 지난 일은 '지난 할 일'이다.
    expect(weekly(entry(due: DateTime(2026, 11, 10, 9))), isFalse);
  });

  test('마감이 없거나 남지 않은 일(끝냄·숨김)은 들지 않는다', () {
    expect(weekly(entry()), isFalse);
    expect(
      weekly(entry(due: DateTime(2026, 11, 17), status: TaskStatus.done)),
      isFalse,
    );
    expect(
      weekly(entry(due: DateTime(2026, 11, 17), status: TaskStatus.hidden)),
      isFalse,
    );
  });

  test('날은 마감 문구와 같이 센다(정확히 00:00이면 전날, 하루 경계 전 새벽도 오늘)', () {
    // 24:00 마감(다음 날 00:00)은 전날로 세므로 7일 뒤 24:00까지 든다.
    expect(weekly(entry(due: DateTime(2026, 11, 24))), isTrue);
    // 하루 경계(04:00) 전 새벽 02:00에는 논리적 오늘이 전날이다.
    expect(
      weekly(
        entry(due: DateTime(2026, 11, 23, 9)),
        at: DateTime(2026, 11, 16, 2),
      ),
      isFalse,
    );
  });

  group('이번 주에 끝낸 일', () {
    final monday = DateTime(2026, 11, 16);
    bool doneInWeek(TaskEntry entry) => isDoneInWeek(
      entry,
      monday: monday,
      dayBoundaryMin: Defaults.dayBoundaryMin,
    );
    TaskEntry doneAt(DateTime? at, {DateTime? due}) => TaskEntry(
      task: Task(
        id: 2,
        title: '끝낸 일',
        kind: TaskKind.assignment,
        dueAt: due,
        dueTimeUnknown: false,
        status: TaskStatus.done,
        completedAt: at,
      ),
    );

    test('끝낸 시각이 이번 주(월–일, 논리적 하루)인 일이 든다', () {
      expect(doneInWeek(doneAt(DateTime(2026, 11, 16, 9))), isTrue);
      expect(doneInWeek(doneAt(DateTime(2026, 11, 22, 23))), isTrue);
      expect(doneInWeek(doneAt(DateTime(2026, 11, 23, 9))), isFalse);
      expect(doneInWeek(doneAt(DateTime(2026, 11, 15, 12))), isFalse);
      // 하루 경계 전(월요일 새벽)은 일요일이다.
      expect(
        doneInWeek(
          doneAt(
            DateTime(
              2026,
              11,
              16,
            ).add(Duration(minutes: Defaults.dayBoundaryMin - 1)),
          ),
        ),
        Defaults.dayBoundaryMin == 0,
      );
    });

    test('끝낸 시각이 없으면 마감 날짜로 보고, 남은 일·숨긴 일은 들지 않는다', () {
      expect(
        doneInWeek(doneAt(null, due: DateTime(2026, 11, 18, 23, 59))),
        isTrue,
      );
      expect(
        doneInWeek(doneAt(null, due: DateTime(2026, 11, 25, 23, 59))),
        isFalse,
      );
      expect(doneInWeek(entry(due: DateTime(2026, 11, 18, 23, 59))), isFalse);
      expect(isListedDone(entry(status: TaskStatus.hidden)), isFalse);
    });
  });
}

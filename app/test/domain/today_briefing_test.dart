// '오늘의 브리핑' 시트의 네 줄 기준 테스트. docs/screens.md '오늘의 브리핑'.

import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/today_briefing.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-11-16(월) 10:00.
final now = DateTime(2026, 11, 16, 10);

TaskEntry entry(int id, {DateTime? due, TaskStatus status = TaskStatus.todo}) =>
    TaskEntry(
      task: Task(
        id: id,
        title: '할 일 $id',
        kind: TaskKind.assignment,
        dueAt: due,
        dueTimeUnknown: false,
        status: status,
      ),
    );

UrgentTask? urgent(List<TaskEntry> tasks) =>
    pickUrgentTask(tasks, now: now, dayBoundaryMin: Defaults.dayBoundaryMin);

void main() {
  group('가장 급한 일', () {
    test('남은 할 일 가운데 마감이 지금 뒤이고 가장 이른 것과 D-Day', () {
      final picked = urgent([
        entry(1, due: DateTime(2026, 11, 19, 23, 59)),
        entry(2, due: DateTime(2026, 11, 16, 23, 59)),
        entry(3, due: DateTime(2026, 11, 18, 9)),
      ]);
      expect(picked?.title, '할 일 2');
      expect(picked?.days, 0);

      expect(urgent([entry(1, due: DateTime(2026, 11, 19, 23, 59))])?.days, 3);
    });

    test('마감이 지났거나 없거나 끝낸·숨긴 할 일은 고르지 않는다', () {
      expect(
        urgent([
          entry(1, due: DateTime(2026, 11, 15, 23, 59)),
          entry(2),
          entry(3, due: DateTime(2026, 11, 17), status: TaskStatus.done),
          entry(4, due: DateTime(2026, 11, 17), status: TaskStatus.hidden),
        ]),
        isNull,
      );
    });

    test('마감이 같으면 id가 작은 것', () {
      final due = DateTime(2026, 11, 17, 9);
      expect(urgent([entry(5, due: due), entry(2, due: due)])?.title, '할 일 2');
    });
  });

  test('빈 시간은 지금 뒤만 세고, 걸쳐 있는 구간은 지금부터 센다', () {
    final free = [
      TimeSpan(DateTime(2026, 11, 16, 8), DateTime(2026, 11, 16, 9)),
      TimeSpan(DateTime(2026, 11, 16, 9, 30), DateTime(2026, 11, 16, 10, 30)),
      TimeSpan(DateTime(2026, 11, 16, 13), DateTime(2026, 11, 16, 14, 15)),
    ];
    expect(freeMinutesAfter(free, now), 30 + 75);
    expect(freeMinutesAfter(const [], now), 0);
  });

  test('남은 일정 수는 받은 값을, 다음 일정은 지금 뒤에 시작하는 첫 항목을 쓴다', () {
    final event = Event(
      id: 1,
      title: '동아리',
      startAt: DateTime(2026, 11, 16, 15),
      endAt: DateTime(2026, 11, 16, 16),
      allDay: false,
      source: EventSource.manual,
    );
    final briefing = todayBriefing(
      now: now,
      dayBoundaryMin: Defaults.dayBoundaryMin,
      eventsLeft: 2,
      items: [EventItem(TimeSpan(event.startAt, event.endAt), event: event)],
      free: const [],
      courseNames: const {},
      tasks: const [],
    );
    expect(briefing.eventsLeft, 2);
    expect(briefing.next?.title, '동아리');
    expect(briefing.next?.start, DateTime(2026, 11, 16, 15));
    expect(briefing.urgent, isNull);
    expect(briefing.freeLeftMin, 0);
  });
}

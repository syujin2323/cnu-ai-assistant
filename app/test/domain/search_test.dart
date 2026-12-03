// 검색 규칙의 기준 테스트. docs/screens.md '검색'.

import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/search.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-11-16(월) 10:00.
final now = DateTime(2026, 11, 16, 10);

TaskEntry task(
  int id,
  String title, {
  DateTime? due,
  TaskStatus status = TaskStatus.todo,
  String? course,
}) => TaskEntry(
  task: Task(
    id: id,
    title: title,
    kind: TaskKind.assignment,
    dueAt: due,
    dueTimeUnknown: false,
    status: status,
  ),
  course: course == null ? null : Course(id: 1, name: course),
);

Event event(int id, String title, DateTime start, {String? place}) => Event(
  id: id,
  title: title,
  startAt: start,
  endAt: start.add(const Duration(hours: 1)),
  allDay: false,
  place: place,
  source: EventSource.manual,
);

List<String> taskTitles(SearchResults found) => [
  for (final entry in found.tasks) entry.task.title,
];

List<String> eventTitles(SearchResults found) => [
  for (final event in found.events) event.title,
];

void main() {
  test('빈 검색어는 아무것도 찾지 않는다', () {
    final found = searchAll(
      '   ',
      tasks: [task(1, '과제')],
      events: [event(1, '과제 회의', now)],
      now: now,
    );
    expect(found.tasks, isEmpty);
    expect(found.events, isEmpty);
  });

  test('할 일은 제목과 과목 이름으로, 일정은 제목과 장소로 찾는다(대소문자·여러 칸 공백 무시)', () {
    final found = searchAll(
      '  os   과제 ',
      tasks: [
        task(1, 'OS 과제 1'),
        task(2, '보고서', course: 'os 과제반'),
        task(3, '다른 일'),
      ],
      events: [
        event(1, 'OS 과제 회의', now),
        event(2, '모임', now, place: 'os 과제실'),
        event(3, '점심', now),
      ],
      now: now,
    );
    expect(taskTitles(found), ['OS 과제 1', '보고서']);
    expect(eventTitles(found), ['OS 과제 회의', '모임']);
  });

  test('숨긴 할 일은 빼고, 남은 할 일을 마감 순으로 먼저, 끝낸 할 일을 뒤에 둔다', () {
    final found = searchAll(
      '과제',
      tasks: [
        task(1, '과제 끝', due: DateTime(2026, 11, 17), status: TaskStatus.done),
        task(2, '과제 마감 없음'),
        task(3, '과제 늦은 마감', due: DateTime(2026, 11, 20)),
        task(4, '과제 이른 마감', due: DateTime(2026, 11, 18)),
        task(5, '과제 숨김', status: TaskStatus.hidden),
      ],
      events: const [],
      now: now,
    );
    expect(taskTitles(found), ['과제 이른 마감', '과제 늦은 마감', '과제 마감 없음', '과제 끝']);
  });

  test('일정은 아직 안 끝난 것을 시작 순으로 먼저, 지난 것을 최근 것부터 뒤에 둔다', () {
    final found = searchAll(
      '스터디',
      tasks: const [],
      events: [
        event(1, '스터디 지난주', DateTime(2026, 11, 9, 19)),
        event(2, '스터디 다음 주', DateTime(2026, 11, 23, 19)),
        event(3, '스터디 어제', DateTime(2026, 11, 15, 19)),
        event(4, '스터디 오늘', DateTime(2026, 11, 16, 19)),
      ],
      now: now,
    );
    expect(eventTitles(found), ['스터디 오늘', '스터디 다음 주', '스터디 어제', '스터디 지난주']);
  });

  test('종류마다 정해진 수까지만 보인다', () {
    final found = searchAll(
      '과제',
      tasks: [for (var i = 0; i < searchLimit + 5; i++) task(i, '과제 $i')],
      events: const [],
      now: now,
    );
    expect(found.tasks, hasLength(searchLimit));
  });

  test('추천 검색어는 과목 이름을 가나다순으로 겹치지 않게 정해진 수까지', () {
    expect(searchSuggestions(['운영체제', '자료구조', ' 운영체제 ', '', '네트워크']), [
      '네트워크',
      '운영체제',
      '자료구조',
    ]);
    expect(
      searchSuggestions([for (var i = 0; i < 10; i++) '과목 $i']),
      hasLength(searchSuggestionLimit),
    );
  });
}

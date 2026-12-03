// 검색. docs/screens.md '검색'.
//
// 상단 바의 검색 버튼이 여는 화면에서 일정과 할 일을 찾는다. AI 없이 글자가 들어 있는지로만 찾고(대소문자와
// 띄어쓰기 여러 칸은 가리지 않음), 폰 DB에 있는 것만 본다.
// - 할 일: 제목이나 과목 이름에 든 것. 숨긴 할 일과 LMS에서 사라진 할 일은 뺀다. 남은 할 일을 마감이 이른
//   순서로(마감 없으면 뒤) 먼저, 끝낸 할 일을 그 뒤에 둔다.
// - 일정: 제목이나 장소에 든 것. 아직 끝나지 않은 일정을 시작이 이른 순서로 먼저, 지난 일정을 최근 것부터 그
//   뒤에 둔다.
// 종류마다 [searchLimit]개까지 보인다.

import 'package:cnu_ai_assistant/domain/models/event.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';

/// 종류마다 보이는 결과 수(임시).
const int searchLimit = 30;

/// 추천 검색어 수(임시).
const int searchSuggestionLimit = 6;

/// 검색 결과.
typedef SearchResults = ({List<TaskEntry> tasks, List<Event> events});

/// [query]로 [tasks]와 [events]를 찾는다. 검색어가 비면 결과도 비어 있다.
SearchResults searchAll(
  String query, {
  required List<TaskEntry> tasks,
  required List<Event> events,
  required DateTime now,
}) {
  final needle = normalizeQuery(query);
  if (needle.isEmpty) return (tasks: const [], events: const []);
  bool has(String? text) =>
      text != null && normalizeQuery(text).contains(needle);

  final foundTasks = [
    for (final entry in tasks)
      if (entry.task.status != TaskStatus.hidden &&
          !entry.isGone &&
          (has(entry.task.title) || has(_courseName(entry))))
        entry,
  ]..sort(_taskOrder);

  final foundEvents = [
    for (final event in events)
      if (has(event.title) || has(event.place)) event,
  ]..sort((a, b) => _eventOrder(a, b, now));

  return (
    tasks: foundTasks.take(searchLimit).toList(),
    events: foundEvents.take(searchLimit).toList(),
  );
}

/// 견주기 위한 검색어: 앞뒤 공백을 빼고, 공백 여러 칸을 한 칸으로, 영문은 소문자로.
String normalizeQuery(String text) =>
    text.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// 추천 검색어: 이번 학기 수업 과목 이름(가나다순, 겹치면 하나). [searchSuggestionLimit]개까지.
List<String> searchSuggestions(Iterable<String> courseNames) {
  final names = {
    for (final name in courseNames)
      if (name.trim().isNotEmpty) name.trim(),
  }.toList()..sort();
  return names.take(searchSuggestionLimit).toList();
}

String? _courseName(TaskEntry entry) =>
    entry.course?.name ?? entry.lmsItem?.courseName;

int _taskOrder(TaskEntry a, TaskEntry b) {
  if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
  final aDue = a.task.dueAt;
  final bDue = b.task.dueAt;
  if (aDue != null && bDue != null && aDue != bDue) {
    return aDue.compareTo(bDue);
  }
  if ((aDue == null) != (bDue == null)) return aDue == null ? 1 : -1;
  return a.task.id.compareTo(b.task.id);
}

int _eventOrder(Event a, Event b, DateTime now) {
  final aPast = !a.endAt.isAfter(now);
  final bPast = !b.endAt.isAfter(now);
  if (aPast != bPast) return aPast ? 1 : -1;
  final byStart = aPast
      ? b.startAt.compareTo(a.startAt)
      : a.startAt.compareTo(b.startAt);
  return byStart != 0 ? byStart : a.id.compareTo(b.id);
}

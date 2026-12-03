// AI 비서 에이전트의 할 일 도구를 카드로 바꾸는 규칙 테스트(domain/assistant/task_requests.dart). 기획 답변
// C-2(LMS 할 일), C-4(끝내기), C-6(필수 빼기), C-8(후보·찾지 못함).
//
// 지금은 2026-11-19(목) 10:30이고 하루 경계는 04:00이다.

import 'package:cnu_ai_assistant/domain/assistant/assistant_message.dart';
import 'package:cnu_ai_assistant/domain/assistant/task_requests.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 11, 19, 10, 30);
const _ds = Course(id: 1, name: '데이터구조');
const _la = Course(id: 2, name: '선형대수');

TaskEntry _entry(
  int id,
  String title, {
  String? lmsKey,
  TaskStatus status = TaskStatus.todo,
  Course? course,
  int? estimateMin,
}) => TaskEntry(
  task: Task(
    id: id,
    title: title,
    kind: TaskKind.assignment,
    dueAt: DateTime(2026, 11, 21, 23, 59),
    dueTimeUnknown: false,
    status: status,
    lmsKey: lmsKey,
    courseId: lmsKey == null ? course?.id : null,
    estimateMin: estimateMin,
    completedAt: status == TaskStatus.done ? _now : null,
  ),
  course: course,
);

final _tasks = [
  _entry(1, '과제 3', course: _la, estimateMin: 60),
  _entry(2, 'LMS 퀴즈', lmsKey: 'k', course: _ds),
  _entry(3, '끝낸 과제', status: TaskStatus.done),
  _entry(4, '숨긴 과제', lmsKey: 'h', status: TaskStatus.hidden),
];

final _week = WeekPlan(
  monday: DateTime(2026, 11, 16),
  entries: const [
    WeekEntry(
      taskId: 1,
      quotaMin: 90,
      doneMin: 30,
      plannedMin: 60,
      required: true,
      pinned: false,
    ),
  ],
  availableMin: 600,
  overloadMin: 0,
);

List<AssistantMessage> _run(String name, Map<String, Object?> input) {
  var id = 0;
  return taskRequestMessages(
    name,
    input,
    callId: 'toolu_1',
    tasks: _tasks,
    courses: const [_ds, _la],
    week: _week,
    now: _now,
    dayBoundaryMin: 240,
    nextId: () => ++id,
  );
}

String? _said(List<AssistantMessage> messages) => switch (messages) {
  [AssistantText(:final text)] => text,
  _ => null,
};

void main() {
  test('고치기는 바뀌는 칸만 줄로 적는다', () {
    final card =
        _run(AgentTaskTools.change, {
              'task_id': 1,
              'title': '',
              'due_date': '2026-11-22',
              'due_time': '18:00',
              'estimated_minutes': '120',
              'importance': 'high',
              'difficulty': '',
              'course': '',
              'kind': '',
            }).single
            as TaskRequestCard;
    expect(card.kind, TaskRequestKind.change);
    expect(card.change!.dueAt, DateTime(2026, 11, 22, 18));
    expect(card.change!.estimateMin, 120);
    expect(card.lines, hasLength(3));
    expect(card.lines[1], '예상 시간: 1시간 → 2시간');
    expect(card.lines[2], startsWith('중요도: '));
  });

  test('LMS 할 일의 제목·마감은 바꾸지 않고 말로 답한다(C-2), 예상 시간은 카드로 받는다', () {
    expect(
      _said(
        _run(AgentTaskTools.change, {'task_id': 2, 'due_date': '2026-11-22'}),
      ),
      lmsFieldsText,
    );
    final card =
        _run(AgentTaskTools.change, {
              'task_id': 2,
              'estimated_minutes': '30',
            }).single
            as TaskRequestCard;
    expect(card.lms, isTrue);
  });

  test('없는 할 일·숨긴 할 일은 제목을 알려 달라고 한다(C-8)', () {
    expect(_said(_run(AgentTaskTools.done, {'task_id': 99})), taskNotFoundText);
    expect(
      _said(_run(AgentTaskTools.remove, {'task_id': 4})),
      taskNotFoundText,
    );
  });

  test('끝내기는 말한 걸린 시간을 담고, 이미 끝낸 할 일은 말로 답한다(C-4)', () {
    final card =
        _run(AgentTaskTools.done, {
              'task_id': 1,
              'actual_minutes': '120',
            }).single
            as TaskRequestCard;
    expect(card.actualMin, 120);
    expect(card.lines.last, '걸린 시간 2시간');
    expect(
      _said(_run(AgentTaskTools.done, {'task_id': 3, 'actual_minutes': ''})),
      '이미 끝낸 할 일이에요.',
    );
  });

  test('LMS 할 일 지우기는 숨기기다', () {
    final card =
        _run(AgentTaskTools.remove, {'task_id': 2}).single as TaskRequestCard;
    expect(card.lms, isTrue);
    expect(card.lines.single, contains('숨기면'));
  });

  test('주간 리스트: 필수 할 일을 빼면 C-6 문구, 이미 있으면 넣지 않는다', () {
    final remove =
        _run(AgentTaskTools.weekList, {'task_id': 1, 'action': 'remove'}).single
            as TaskRequestCard;
    expect(remove.kind, TaskRequestKind.weekRemove);
    expect(remove.lines.single, requiredRemoveText);
    expect(remove.weekStart, '2026-11-16');
    expect(
      _said(_run(AgentTaskTools.weekList, {'task_id': 1, 'action': 'add'})),
      '이미 이번 주 할 일에 있어요.',
    );
    final add =
        _run(AgentTaskTools.weekList, {'task_id': 2, 'action': 'add'}).single
            as TaskRequestCard;
    expect(add.kind, TaskRequestKind.weekAdd);
  });

  test('후보 고르기는 폰에 있는 할 일만 3개까지 보인다', () {
    final card =
        _run(AgentTaskTools.choose, {
              'candidate_ids': [4, 1, 99, 2, 3],
              'question': '어떤 과제를 끝냈어요?',
            }).single
            as TaskPickCard;
    expect(card.callId, 'toolu_1');
    expect(card.options.map((o) => o.taskId), [1, 2, 3]);
    expect(card.options.first.sub, startsWith('선형대수 · '));
    expect(
      _said(
        _run(AgentTaskTools.choose, {
          'candidate_ids': [99],
          'question': '',
        }),
      ),
      taskNotFoundText,
    );
  });

  test('이번 주 할 일 목록은 분량과 한 시간을 적는다', () {
    final card =
        _run(AgentTaskTools.showWeekList, const {}).single as WeekListCard;
    expect(card.summary, '이번 주 할 일 1개 · 1시간 30분');
    expect(card.lines.single.sub, '이번 주 1시간 30분 · 30분 했어요');
    expect(card.lines.single.required, isTrue);
  });

  test('주간 빼기 카드는 미리 계산한 미루면 과부하 문구를 한 줄 더한다(M-6)', () {
    var id = 0;
    TaskRequestCard remove({String? overload}) =>
        taskRequestMessages(
              AgentTaskTools.weekList,
              const {'task_id': 1, 'action': 'remove'},
              callId: 'toolu_1',
              tasks: _tasks,
              courses: const [_ds, _la],
              week: _week,
              now: _now,
              dayBoundaryMin: 240,
              nextId: () => ++id,
              weekOverload: overload,
            ).single
            as TaskRequestCard;
    expect(remove().lines, [requiredRemoveText]);
    expect(remove(overload: '빼면 목요일 계획이 4시간 30분이 돼요.').lines, [
      requiredRemoveText,
      '빼면 목요일 계획이 4시간 30분이 돼요.',
    ]);
  });

  test('주간 넣기 카드는 미리 계산한 밀림을 C-5 문구로 적는다', () {
    var id = 0;
    final card =
        taskRequestMessages(
              AgentTaskTools.weekList,
              const {'task_id': 2, 'action': 'add'},
              callId: 'toolu_1',
              tasks: _tasks,
              courses: const [_ds, _la],
              week: _week,
              now: _now,
              dayBoundaryMin: 240,
              nextId: () => ++id,
              weekPushed: const [(taskId: 1, minutes: 60)],
            ).single
            as TaskRequestCard;
    expect(card.lines.single, 'LMS 퀴즈를 넣으면 과제 3 1시간이 다음 주로 밀려요');
    expect(weekAddPushedText('보고서', const []), '넣어도 다른 할 일은 다음 주로 밀리지 않아요');
    expect(
      weekAddPushedText('보고서', const [
        (title: '과제 A', minutes: 60),
        (title: '과제 B', minutes: 30),
        (title: '과제 C', minutes: 30),
      ]),
      '보고서를 넣으면 과제 A 1시간, 과제 B 30분 등이 다음 주로 밀려요',
    );
  });
}

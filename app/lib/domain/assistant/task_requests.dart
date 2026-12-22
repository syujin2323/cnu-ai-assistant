// AI 비서 에이전트의 할 일 도구를 06 카드로 바꾼다(기획 답변 C-2–C-8, docs/decisions.md 2026-12-03 'AI 비서
// 에이전트의 도구는 /v1/parse의 출력을 그대로 쓰는 propose 하나와 할 일 도구로 나눈다').
//
// 도구 입력은 서버가 빈 칸을 채우고 검증한 값이다(`functions/src/ai/agent/tools.ts`). 모델이 고른 할 일 id가 폰에
// 없거나, 숨긴 할 일이거나, 할 수 없는 일이면(LMS 할 일의 제목·마감 바꾸기, 이미 끝낸 할 일 끝내기) 카드 대신
// 짧은 말([AssistantText])로 답한다. 저장은 카드의 확인 버튼을 눌러야 한다.

import 'package:cnu_ai_assistant/domain/assistant/assistant_message.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/task_kind_text.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 할 일 도구 이름.
abstract final class AgentTaskTools {
  static const change = 'propose_task_change';
  static const done = 'propose_task_done';
  static const remove = 'propose_task_remove';
  static const weekList = 'propose_week_list';
  static const choose = 'choose_task';
  static const showWeekList = 'show_week_list';

  static const all = {change, done, remove, weekList, choose, showWeekList};
}

/// 할 일을 찾지 못했을 때의 말(답변 C-8).
const taskNotFoundText = '어떤 할 일인지 제목을 알려 주세요.';

/// LMS 할 일의 제목·마감·과목·종류를 바꾸려 할 때의 말(답변 C-2).
const lmsFieldsText = 'LMS에서 온 할 일이라 제목과 마감은 바꿀 수 없어요.';

/// 주간 리스트에서 필수 할 일을 뺄 때의 말(답변 C-6).
const requiredRemoveText = '이번 주 마감이라 빼면 마감 전에 할 자리가 없어요. 그래도 뺄까요?';

/// 주간 리스트 넣기 카드의 밀림 문구(기획 답변 C-5). [pushed]는 넣으면 이번 주에서 줄어드는 할 일과 분(큰 것부터,
/// `pushedByPin`)이고, 둘까지 적는다. 밀리는 것이 없으면 그렇다고 적는다.
String weekAddPushedText(
  String title,
  List<({String title, int minutes})> pushed,
) {
  if (pushed.isEmpty) return '넣어도 다른 할 일은 다음 주로 밀리지 않아요';
  final named = [
    for (final item in pushed.take(2))
      '${item.title} ${durationText(item.minutes)}',
  ].join(', ');
  final more = pushed.length > 2 ? ' 등' : '';
  return '${withJosa(title, Josa.eulReul)} 넣으면 '
      '${withJosa('$named$more', Josa.iGa)} 다음 주로 밀려요';
}

/// 할 일 도구 [name]·[input]을 06 메시지로 바꾼다. [callId]는 후보 고르기 카드가 결과를 보낼 때 쓴다. [weekPushed]는
/// 주간 넣기면 넣었을 때 밀리는 할 일이다(미리 계산하지 못했으면 null이고 일반 문구를 쓴다). [weekOverload]는 주간
/// 빼기면 뺐을 때의 미루면 과부하 문구(기획 답변 M-6, `deferOverloadText`)이고, 있으면 빼기 카드의 줄에 더한다.
List<AssistantMessage> taskRequestMessages(
  String name,
  Map<String, Object?> input, {
  required String callId,
  required List<TaskEntry> tasks,
  required List<Course> courses,
  required WeekPlan? week,
  required DateTime now,
  required int dayBoundaryMin,
  required int Function() nextId,
  List<({int taskId, int minutes})>? weekPushed,
  String? weekOverload,
}) {
  final byId = {
    for (final entry in tasks)
      if (entry.task.status != TaskStatus.hidden) entry.task.id: entry,
  };
  List<AssistantMessage> say(String text) => [AssistantText(nextId(), text)];
  String due(Task task) => dueText(
    task.dueAt,
    dueTimeUnknown: task.dueTimeUnknown,
    now: now,
    dayBoundaryMin: dayBoundaryMin,
    farAsDate: true,
  );
  final weekStart = isoDate(
    week?.monday ?? weekMonday(now, dayBoundaryMin: dayBoundaryMin),
  );
  final inWeek = {
    for (final entry in week?.entries ?? const <WeekEntry>[])
      entry.taskId: entry,
  };

  if (name == AgentTaskTools.showWeekList) {
    final entries = [
      for (final entry in week?.entries ?? const <WeekEntry>[])
        if (byId[entry.taskId] != null) entry,
    ];
    if (entries.isEmpty) return say('이번 주 할 일이 없어요.');
    final total = entries.fold(0, (sum, entry) => sum + entry.quotaMin);
    return [
      WeekListCard(
        nextId(),
        summary: '이번 주 할 일 ${entries.length}개 · ${durationText(total)}',
        lines: [
          for (final entry in entries)
            WeekListLine(
              title: byId[entry.taskId]!.task.title,
              sub: entry.doneMin > 0
                  ? '이번 주 ${durationText(entry.quotaMin)} · '
                        '${durationText(entry.doneMin)} 했어요'
                  : '이번 주 ${durationText(entry.quotaMin)}',
              required: entry.required,
            ),
        ],
      ),
    ];
  }

  if (name == AgentTaskTools.choose) {
    final ids = [
      for (final id in input['candidate_ids'] as List<Object?>? ?? const [])
        if (id is int && byId.containsKey(id)) id,
    ].take(3).toList();
    if (ids.isEmpty) return say(taskNotFoundText);
    final question = (input['question'] as String? ?? '').trim();
    return [
      TaskPickCard(
        nextId(),
        callId: callId,
        question: question.isEmpty ? '어떤 할 일인가요?' : question,
        options: [
          for (final id in ids)
            TaskPickOption(
              taskId: id,
              title: byId[id]!.task.title,
              sub: [?byId[id]!.course?.name, due(byId[id]!.task)].join(' · '),
            ),
        ],
      ),
    ];
  }

  final id = input['task_id'];
  final entry = id is int ? byId[id] : null;
  if (entry == null) return say(taskNotFoundText);
  final task = entry.task;
  final lms = task.lmsKey != null;
  TaskRequestCard card(
    TaskRequestKind kind,
    List<String> lines, {
    TaskChange? change,
    int? actualMin,
  }) => TaskRequestCard(
    nextId(),
    kind: kind,
    taskId: task.id,
    title: task.title,
    lines: lines,
    change: change,
    actualMin: actualMin,
    lms: lms,
    weekStart: weekStart,
  );

  switch (name) {
    case AgentTaskTools.change:
      final change = _changeOf(input, courses);
      if (change == null) return say('무엇을 바꿀지 알려 주세요.');
      if (lms && change.touchesLmsFields) return say(lmsFieldsText);
      final courseName = {for (final c in courses) c.id: c.name};
      final levels = taskLevelsOf(entry);
      final lines = [
        if (change.title case final title?) '제목: ${task.title} → $title',
        if (change.dueAt case final dueAt?)
          '마감: ${due(task)} → ${dueText(dueAt, dueTimeUnknown: change.dueTimeUnknown, now: now, dayBoundaryMin: dayBoundaryMin, farAsDate: true)}',
        if (change.estimateMin case final minutes?)
          '예상 시간: ${task.estimateMin == null ? '정하지 않음' : durationText(task.estimateMin!)} → ${durationText(minutes)}',
        if (change.importance case final level?)
          '중요도: ${taskLevelText(levels.importance)} → ${taskLevelText(level)}',
        if (change.difficulty case final level?)
          '난이도: ${levels.difficulty == null ? '없음' : taskLevelText(levels.difficulty!)} → ${taskLevelText(level)}',
        if (change.courseId case final courseId?)
          '과목: ${entry.course?.name ?? '없음'} → ${courseName[courseId]}',
        if (change.kind case final kind?)
          '종류: ${taskKindText(task.kind)} → ${taskKindText(kind)}',
      ];
      return [card(TaskRequestKind.change, lines, change: change)];
    case AgentTaskTools.done:
      if (entry.isDone) return say('이미 끝낸 할 일이에요.');
      final minutes = int.tryParse(input['actual_minutes'] as String? ?? '');
      return [
        card(TaskRequestKind.done, [
          '끝낸 것으로 적고, 아직 시작하지 않은 블록은 지워요',
          if (minutes != null && minutes > 0) '걸린 시간 ${durationText(minutes)}',
        ], actualMin: minutes != null && minutes > 0 ? minutes : null),
      ];
    case AgentTaskTools.remove:
      return [
        card(TaskRequestKind.remove, [
          lms
              ? '숨기면 할 일 목록과 계획에서 빠지고, LMS에서 다시 받아도 나타나지 않아요'
              : '지우면 이 할 일의 블록도 함께 지워요',
        ]),
      ];
    case AgentTaskTools.weekList:
      final add = input['action'] == 'add';
      final listed = inWeek[task.id];
      if (add && listed != null) return say('이미 이번 주 할 일에 있어요.');
      if (!add && listed == null) return say('이번 주 할 일에 없는 할 일이에요.');
      return [
        card(add ? TaskRequestKind.weekAdd : TaskRequestKind.weekRemove, [
          if (add && weekPushed != null)
            weekAddPushedText(task.title, [
              for (final item in weekPushed)
                if (byId[item.taskId] case final pushed?)
                  (title: pushed.task.title, minutes: item.minutes),
            ])
          else if (add)
            '이번 주 할 일에 넣고 먼저 놓아요. 그만큼 다른 할 일이 다음 주로 밀릴 수 있어요'
          else if (listed!.required)
            requiredRemoveText
          else
            '빼면 이번 주가 끝날 때까지 자동으로 다시 들어오지 않아요',
          if (!add && weekOverload != null) weekOverload,
        ]),
      ];
    default:
      return say(taskNotFoundText);
  }
}

/// 고치기 도구의 입력에서 바꿀 값. 바꿀 것이 없으면 null이다.
TaskChange? _changeOf(Map<String, Object?> input, List<Course> courses) {
  String text(String key) => (input[key] as String? ?? '').trim();
  final title = text('title');
  final dueDate = DateTime.tryParse(text('due_date'));
  final dueTime = RegExp(r'^(\d\d):(\d\d)$').firstMatch(text('due_time'));
  final minutes = int.tryParse(text('estimated_minutes'));
  final course = text('course');
  final courseId = course.isEmpty
      ? null
      : courses.where((c) => c.name == course).firstOrNull?.id;
  final kind = TaskKind.values.where((k) => k.name == text('kind')).firstOrNull;
  TaskLevel? level(String key) =>
      TaskLevel.values.where((l) => l.name == text(key)).firstOrNull;
  final dueAt = dueDate == null
      ? null
      : dueTime == null
      ? DateTime(dueDate.year, dueDate.month, dueDate.day, 23, 59)
      : DateTime(
          dueDate.year,
          dueDate.month,
          dueDate.day,
          int.parse(dueTime.group(1)!),
          int.parse(dueTime.group(2)!),
        );
  final change = TaskChange(
    title: title.isEmpty ? null : title,
    dueAt: dueAt,
    dueTimeUnknown: dueAt != null && dueTime == null,
    estimateMin: minutes != null && minutes > 0 ? minutes : null,
    importance: level('importance'),
    difficulty: level('difficulty'),
    courseId: courseId,
    kind: kind,
  );
  final empty =
      change.title == null &&
      change.dueAt == null &&
      change.estimateMin == null &&
      change.importance == null &&
      change.difficulty == null &&
      change.courseId == null &&
      change.kind == null;
  return empty ? null : change;
}

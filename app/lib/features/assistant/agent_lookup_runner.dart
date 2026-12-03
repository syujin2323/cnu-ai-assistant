// AI 비서 에이전트의 조회 도구를 폰 데이터로 실행한다(docs/decisions.md 2026-12-03 'AI 비서를 도구를 쓰는
// 에이전트로 바꾼다'). 결과의 꼴과 담는 것은 `domain/assistant/agent_lookups.dart`가 정한다.
//
// 날짜를 주지 않으면 오늘(논리적 하루)부터 본다. 일정은 조회 범위를 한 번에 읽는다. 모르는 도구나 읽지 못한
// 데이터는 오류를 던지지 않고 `{"error": ...}`를 결과로 돌려준다(모델이 글로 답하게).

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/data/api/agent_client.dart';
import 'package:cnu_ai_assistant/domain/assistant/agent_lookups.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 조회 도구 이름.
abstract final class AgentLookups {
  static const schedule = 'get_schedule';
  static const tasks = 'get_tasks';
  static const freeTime = 'find_free_time';

  static const all = {schedule, tasks, freeTime};
}

/// 조회 도구 [call]을 실행한 결과(JSON 값). 06에 가려진 화면의 provider는 멈춰 있어 값이 오래되었을 수 있으므로
/// 저장소에서 새로 읽는다.
Future<Object?> runAgentLookup(Ref ref, AgentToolCall call) async {
  if (!AgentLookups.all.contains(call.name)) {
    return {'error': 'unknown_tool'};
  }
  final settings = await ref.read(settingsRepositoryProvider).read();
  final rules = await ref.read(rulesRepositoryProvider).read();
  final tasks = await ref.read(taskRepositoryProvider).read();
  if (settings is! Ok<AppSettings> ||
      rules is! Ok<List<Rule>> ||
      tasks is! Ok<List<TaskEntry>>) {
    return {'error': 'not_ready'};
  }
  final boundary = settings.value.dayBoundaryMin;
  final config = PlannerConfig.from(rules.value);
  final now = ref.read(clockProvider).now();
  final today = logicalDate(now, dayBoundaryMin: boundary);
  final input = call.input;
  Future<Schedule?> scheduleOf(DateTime first, int days) async {
    final range = lookupRange(first, days, dayBoundaryMin: boundary);
    return switch (await ref
        .read(scheduleRepositoryProvider)
        .read(start: range.start, end: range.end)) {
      Ok(:final value) => value,
      Err() => null,
    };
  }

  if (call.name == AgentLookups.tasks) {
    final schedule = await scheduleOf(today, agentLookupMaxDays);
    return tasksLookup(
      tasks: tasks.value,
      blocks: schedule?.planBlocks ?? const [],
      week: ref.read(planControllerProvider)?.week,
      now: now,
      from: lookupDate(input['from']),
      to: lookupDate(input['to']),
      course: input['course'] as String?,
      includeDone: input['include_done'] == true,
    );
  }
  final from = lookupDate(input['from']) ?? today;
  final days = lookupDays(from, lookupDate(input['to']) ?? from);
  final schedule = await scheduleOf(days.first, days.length);
  if (schedule == null) return {'error': 'not_ready'};
  if (call.name == AgentLookups.freeTime) {
    final min = input['min_minutes'];
    return freeTimeLookup(
      days: days,
      schedule: schedule,
      config: config,
      dayBoundaryMin: boundary,
      now: now,
      minMinutes: min is int ? min : 0,
    );
  }
  final slots = switch (await ref.read(classSlotRepositoryProvider).read()) {
    Ok(:final value) => value,
    Err() => const <ClassSlotEntry>[],
  };
  return scheduleLookup(
    days: days,
    schedule: schedule,
    config: config,
    tasks: tasks.value,
    dayBoundaryMin: boundary,
    courseOfSlot: {for (final entry in slots) entry.slot.id: entry.course.name},
  );
}

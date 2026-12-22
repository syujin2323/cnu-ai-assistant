// 재계산 서비스. docs/architecture.md '도메인 기본값과 배치 엔진' 4–5단계.
//
// 폰 DB에서 이번 주 월요일부터 다음 주 일요일까지의 일정, 할 일·규칙·이번 주 고정과 하루 경계를 읽어 배치 엔진
// ([planRange])을 돌리고, 결과를 [PlanApplyRepository]로 쓴다(제안 바꿔 끼우기, 놓침 판정, 지운 블록 정리).
// 언제 돌릴지는 앱의 `PlanController`(`app/plan_controller.dart`)가 정한다. 같은 상태면 같은 계획이므로 다시
// 돌려도 바뀌는 것이 없다. 폰 DB를 읽거나 쓰지 못하면 [StorageError]를 담은 [Err]다.

import 'package:cnu_ai_assistant/data/repositories/home_notice_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/plan_apply_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/rest_mark_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/rules_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/schedule_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/task_repository.dart';
import 'package:cnu_ai_assistant/data/repositories/week_pin_repository.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/app_settings.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/home_notices.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/rule.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';

/// [PlanRecalculator.previewWeekPin]의 결과: 넣거나 빼기 전과 뒤의 주간 리스트와 날마다의 배치량.
typedef WeekPinPreview = ({
  WeekPlan before,
  WeekPlan after,
  List<DayLoad> beforeDays,
  List<DayLoad> afterDays,
});

/// 미리 계산의 배치 엔진 실행. [edit]로 일정을 바꾸거나 [pin]으로 이번 주 고정 하나를 더한다.
typedef _PreviewRun = PlanResult Function({
  Schedule Function(Schedule current)? edit,
  ({int taskId, bool include})? pin,
});

/// 재계산 한 번의 결과.
final class PlanRun {
  const PlanRun({
    required this.result,
    required this.changed,
    required this.nextWake,
  });

  /// 배치 엔진의 결과(시간 부족, 급한 순서).
  final PlanResult result;

  /// 폰 DB의 블록을 바꿨는지.
  final bool changed;

  /// 시간이 흘러 결과가 달라질 수 있는 가장 이른 때(확정 블록의 놓침 판정, 논리적 하루의 끝, 할 일이 마감 48시간
  /// 안에 드는 때, 그 밖에는 [PlanRecalculator.recheckEvery] 뒤). 그때 다시 돌린다.
  final DateTime nextWake;
}

/// 재계산 서비스.
class PlanRecalculator {
  PlanRecalculator({
    required this._schedule,
    required this._tasks,
    required this._rules,
    required this._settings,
    required this._apply,
    required this._clock,
    this._weekPins,
    this._notices,
    this._rests,
  });

  /// 다른 까닭이 없어도 다시 계산하는 간격(지난 제안을 지금 뒤로 옮기려고, 임시).
  static const recheckEvery = Duration(minutes: 15);

  final ScheduleRepository _schedule;
  final TaskRepository _tasks;
  final RulesRepository _rules;
  final SettingsRepository _settings;
  final PlanApplyRepository _apply;
  final Clock _clock;

  /// 이번 주에 넣거나 뺀 할 일. 없으면(테스트) 고정이 없다고 본다.
  final WeekPinRepository? _weekPins;

  /// 02 홈 알림 카드. 없으면(테스트) 카드를 만들지 않는다.
  final HomeNoticeRepository? _notices;

  /// 조기 완료 추천으로 비운 쉬는 시간. 없으면(테스트) 없다고 본다.
  final RestMarkRepository? _rests;

  /// 계산에 넣는 것(일정·할 일·규칙·이번 주 고정·쉬는 시간)을 읽는다.
  Future<
    Result<
      ({
        Schedule schedule,
        List<TaskEntry> tasks,
        List<Rule> rules,
        Map<int, bool> pins,
        List<TimeSpan> rests,
      })
    >
  >
  _inputs(DateTime now, int boundary) async {
    // 이번 주 월요일부터(이번 주에 한 블록) 다음 주 일요일까지(배치 지평) 읽는다.
    final monday = weekMonday(now, dayBoundaryMin: boundary);
    final afterNext = DateTime(monday.year, monday.month, monday.day + 14);
    final Schedule schedule;
    switch (await _schedule.read(
      start: logicalDayStart(monday, dayBoundaryMin: boundary),
      end: logicalDayStart(afterNext, dayBoundaryMin: boundary),
    )) {
      case Ok(:final value):
        schedule = value;
      case Err(:final error):
        return Err(error);
    }
    final List<TaskEntry> tasks;
    switch (await _tasks.read()) {
      case Ok(:final value):
        tasks = value;
      case Err(:final error):
        return Err(error);
    }
    final List<Rule> rules;
    switch (await _rules.read()) {
      case Ok(:final value):
        rules = value;
      case Err(:final error):
        return Err(error);
    }
    var pins = const <int, bool>{};
    if (_weekPins case final weekPins?) {
      switch (await weekPins.read(isoDate(monday))) {
        case Ok(:final value):
          pins = value;
        case Err(:final error):
          return Err(error);
      }
    }
    var rests = const <TimeSpan>[];
    if (_rests case final repository?) {
      switch (await repository.read()) {
        case Ok(:final value):
          rests = [
            for (final rest in value) TimeSpan(rest.startAt, rest.endAt),
          ];
        case Err(:final error):
          return Err(error);
      }
    }
    return Ok((
      schedule: schedule,
      tasks: tasks,
      rules: rules,
      pins: pins,
      rests: rests,
    ));
  }

  /// 저장하지 않는 미리 계산의 실행기. 지금 상태를 한 번 읽고, 일정을 바꾸거나([_PreviewRun]의 `edit`) 이번 주
  /// 고정 하나를 더해(`pin`) 배치 엔진을 돌리는 함수를 돌려준다.
  Future<Result<_PreviewRun>> _previewRunner() async {
    final now = _clock.now();
    final int boundary;
    switch (await _settings.read()) {
      case Ok(:final value):
        boundary = value.dayBoundaryMin;
      case Err(:final error):
        return Err(error);
    }
    switch (await _inputs(now, boundary)) {
      case Err(:final error):
        return Err(error);
      case Ok(:final value):
        final today = logicalDate(now, dayBoundaryMin: boundary);
        final config = PlannerConfig.from(value.rules);
        PlanResult run({
          Schedule Function(Schedule current)? edit,
          ({int taskId, bool include})? pin,
        }) => planRange(
          now: now,
          from: today,
          schedule: edit == null ? value.schedule : edit(value.schedule),
          tasks: value.tasks,
          config: config,
          dayBoundaryMin: boundary,
          weekPins: pin == null
              ? value.pins
              : {...value.pins, pin.taskId: pin.include},
          rests: value.rests,
        );
        return Ok(run);
    }
  }

  /// 이번 주 주간 리스트에 할 일 [taskId]를 넣거나([include] true) 뺐을 때를 저장하지 않고 미리 계산해, 지금과
  /// 그 뒤의 주간 리스트와 날마다의 배치량을 돌려준다. 넣기 확인 카드(03 할 일, 06 AI 비서)가 '{할 일} 1시간이
  /// 다음 주로 밀려요'(기획 답변 C-5)를 `pushedByPin`으로, 빼기 확인 카드가 미루면 과부하(M-6)를
  /// `deferOverloadText`로 만든다. 주간 리스트가 없으면(계산할 할 일이 없음) null이다.
  Future<Result<WeekPinPreview?>> previewWeekPin(
    int taskId,
    bool include,
  ) async {
    switch (await _previewRunner()) {
      case Err(:final error):
        return Err(error);
      case Ok(value: final run):
        final before = run();
        final after = run(pin: (taskId: taskId, include: include));
        final beforeWeek = before.week;
        final afterWeek = after.week;
        if (beforeWeek == null || afterWeek == null) return const Ok(null);
        return Ok((
          before: beforeWeek,
          after: afterWeek,
          beforeDays: before.days,
          afterDays: after.days,
        ));
    }
  }

  /// 블록 [blockId]를 [spans]의 자리마다 옮겼을 때를 저장하지 않고 미리 계산해(`Schedule.withBlockMoved`), 지금과
  /// 옮긴 뒤([spans] 순서)의 날마다 배치량을 돌려준다. 옮기기 시트의 미루면 과부하(기획 답변 M-6)를
  /// `deferOverloadText`로 만든다. 배치 엔진을 [spans] 수보다 한 번 더 돌린다. 수업 칸이 없어 계산하지 않으면
  /// null이다.
  Future<Result<({List<DayLoad> before, List<List<DayLoad>> after})?>>
  previewMoves(int blockId, List<TimeSpan> spans) async {
    switch (await _previewRunner()) {
      case Err(:final error):
        return Err(error);
      case Ok(value: final run):
        final before = run().days;
        if (before.isEmpty) return const Ok(null);
        return Ok((
          before: before,
          after: [
            for (final span in spans)
              run(edit: (schedule) => schedule.withBlockMoved(blockId, span))
                  .days,
          ],
        ));
    }
  }

  /// 지금 상태로 다시 계산해 쓴다.
  Future<Result<PlanRun>> recalculate() async {
    final now = _clock.now();
    final int boundary;
    final List<WeekRecord> records;
    switch (await _settings.read()) {
      case Ok(:final value):
        boundary = value.dayBoundaryMin;
        records = value.weekRecords;
      case Err(:final error):
        return Err(error);
    }
    final today = logicalDate(now, dayBoundaryMin: boundary);
    final Schedule schedule;
    final List<TaskEntry> tasks;
    final List<Rule> rules;
    final Map<int, bool> pins;
    final List<TimeSpan> rests;
    switch (await _inputs(now, boundary)) {
      case Ok(:final value):
        (:schedule, :tasks, :rules, :pins, :rests) = value;
      case Err(:final error):
        return Err(error);
    }
    final result = planRange(
      now: now,
      from: today,
      schedule: schedule,
      tasks: tasks,
      config: PlannerConfig.from(rules),
      dayBoundaryMin: boundary,
      weekPins: pins,
      rests: rests,
    );
    var scan = NoticeScan.empty;
    if (_notices case final notices?) {
      switch (await notices.readOpen()) {
        case Ok(:final value):
          scan = scanNotices(
            tasks: tasks,
            schedule: schedule,
            open: value,
            config: PlannerConfig.from(rules),
            now: now,
            dayBoundaryMin: boundary,
          );
        case Err(:final error):
          return Err(error);
      }
    }
    final bool changed;
    switch (await _apply.apply(
      suggestions: result.blocks,
      doneTaskIds: {
        for (final entry in tasks)
          if (entry.isDone) entry.task.id,
      },
      now: now,
      dayBoundaryMin: boundary,
      notices: scan,
    )) {
      case Ok(:final value):
        changed = value;
      case Err(:final error):
        return Err(error);
    }
    // 이번 주 분량과 한 시간을 기록해 둔다(03 주간 탭의 비교 문구, 기획 답변 M-1). 바뀐 것이 없으면 쓰지 않는다
    // (설정을 쓰면 다시 계산이 돌 수 있으므로).
    // 할 일이 없는 주(분량 0)는 적지 않는다(비교할 것이 없음).
    if (result.week case final week? when week.quotaMin > 0) {
      final updated = withWeekRecord(
        records,
        WeekRecord(
          monday: week.monday,
          quotaMin: week.quotaMin,
          doneMin: week.doneMin,
        ),
      );
      if (!_sameRecords(updated, records)) {
        if (await _settings.write(SettingKeys.weekRecords, updated) case Err(
          :final error,
        )) {
          return Err(error);
        }
      }
    }

    var nextWake = now.add(recheckEvery);
    final dayEnd = logicalDayEnd(today, dayBoundaryMin: boundary);
    if (dayEnd.isBefore(nextWake)) nextWake = dayEnd;
    for (final block in schedule.planBlocks) {
      if (block.status != PlanBlockStatus.confirmed) continue;
      final due = block.endAt.add(
        const Duration(minutes: Defaults.missedAfterMin),
      );
      if (due.isAfter(now) && due.isBefore(nextWake)) nextWake = due;
    }
    // 마감 48시간 안에 들면 긴급 완화 규칙으로 놓을 수 있게 되므로 그때 다시 계산한다.
    for (final entry in tasks) {
      final dueAt = entry.task.dueAt;
      if (dueAt == null || !entry.isRemaining) continue;
      final relax = dueAt.subtract(
        const Duration(hours: Defaults.urgentWindowHours),
      );
      if (relax.isAfter(now) && relax.isBefore(nextWake)) nextWake = relax;
    }
    return Ok(PlanRun(result: result, changed: changed, nextWake: nextWake));
  }
}

bool _sameRecords(List<WeekRecord> a, List<WeekRecord> b) =>
    a.length == b.length &&
    [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((same) => same);

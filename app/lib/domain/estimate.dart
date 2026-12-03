// 할 일의 예상 시간. docs/decisions.md 2026-12-03 '예상 시간은 말한 값, 내 규칙, 걸린 시간 기록, 기본표 순서로
// 정한다', '기획 답변에 없어 구현 전에 정한 것'.
//
// 위에서부터 값이 있는 것을 쓴다.
// 1. 사용자가 그 할 일에 말하거나 칩으로 고른 시간(`tasks.estimateMin`) × 보정 계수. '말한 값으로 두기'
//    (`estimateExact`)면 곱하지 않는다.
// 2. 내 규칙의 예상 시간(`estimate` 규칙, 과목·종류)
// 3. 같은 과목·같은 종류의 걸린 시간 기록(2건 이상)의 가운데 값
// 4. 종류 기본 시간([Defaults.estimateMinByKind]) × 난이도 배수. 배수는 제목 낱말이나 사용자가 정한 난이도에만
//    곱한다(종류 기본 난이도만으로는 곱하지 않음). 시험·토론은 기본 시간이 없어 null(자동으로 놓지 않음).
// 영상은 출석 인정 시간 → 영상 길이 → [Defaults.unknownVideoMin]이고 계수·기록·난이도에 넣지 않는다. 계산한 값
// (1번의 곱, 3·4번)은 10분 단위로 맞추고 10–600분으로 자른다. 사용자가 말한 값 그대로와 내 규칙(10–720분)은 자르지
// 않는다.
//
// 계수와 기록은 끝낸 할 일의 걸린 시간(`tasks.actualMin`)에서 [buildTaskSignals]가 그때그때 계산하고 따로 저장하지
// 않는다. 할 일 저장소가 목록을 읽을 때 부른다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/models/task_level_default.dart';
import 'package:cnu_ai_assistant/domain/models/task_signals.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';
import 'package:cnu_ai_assistant/domain/text/task_kind_text.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 계산한 예상 시간의 범위(분).
const int estimateFloorMin = 10;
const int estimateCeilMin = 600;

/// 보정 계수에 쓰는 최근 기록 수와 쓰기 시작하는 기록 수, 범위(× 10).
const int factorRecentCount = 10;
const int factorMinRecords = 3;
const int factorLowTenths = 8;
const int factorHighTenths = 20;

/// 걸린 시간 기록: 최근 몇 건, 며칠 안, 가운데 값에 쓰는 최소 건수, 튀는 값의 배수.
const int historyRecentCount = 5;
const int historyMaxAgeDays = 120;
const int historyMinRecords = 2;
const double historyOutlierLow = 0.25;
const double historyOutlierHigh = 4;

/// 기록으로 쓰는 가장 오래된 걸린 시간(일). 걸린 시간 기록은 폰에 1년 둔다.
const int tookKeepDays = 365;

/// 끝낸 할 일 하나의 걸린 시간 기록. 할 일 저장소가 `tasks`에서 만든다.
final class TookRecord {
  const TookRecord({
    required this.courseId,
    required this.kind,
    required this.saidMin,
    required this.actualMin,
    required this.at,
  });

  /// 그 할 일의 과목([Task.courseIdWith]). 개인 할 일은 null이다.
  final int? courseId;
  final TaskKind kind;

  /// 사용자가 말한 예상 시간(`estimateMin`, 계수를 곱하기 전). 말하지 않았으면 null이다.
  final int? saidMin;

  /// 걸린 시간(분).
  final int actualMin;

  /// 걸린 시간을 적은 때(`actualAt`, 1판 기록은 끝낸 시각). 모르면 null이고 가장 오래된 것으로 본다.
  final DateTime? at;
}

/// [task]가 걸린 시간 기록이면 그 기록. 걸린 시간이 없거나 영상·자료면 null이다.
TookRecord? tookRecordOf(Task task, {required int? courseId}) {
  final actual = task.actualMin;
  if (actual == null || actual <= 0) return null;
  if (task.kind == TaskKind.video || task.kind == TaskKind.material) {
    return null;
  }
  return TookRecord(
    courseId: courseId,
    kind: task.kind,
    saidMin: task.estimateMin,
    actualMin: actual,
    at: task.actualAt ?? task.completedAt,
  );
}

/// 목록 전체의 신호. [records]는 걸린 시간 기록, [now]는 지금이다(120일·1년을 셈).
TaskSignals buildTaskSignals({
  required List<TaskLevelDefault> levelDefaults,
  required Iterable<TookRecord> records,
  required DateTime now,
}) {
  final kept = [
    for (final record in records)
      if (record.at == null || now.difference(record.at!).inDays < tookKeepDays)
        record,
  ]..sort(_newestFirst);

  // 보정 계수: 사용자가 말한 할 일의 최근 10건, 걸린 시간 ÷ 말한 값의 가운데 값.
  final ratios = [
    for (final record in kept)
      if (record.saidMin case final said? when said > 0)
        record.actualMin / said,
  ].take(factorRecentCount).toList();
  var factorTenths = 10;
  if (ratios.length >= factorMinRecords) {
    factorTenths = (_median(ratios) * 10).round().clamp(
      factorLowTenths,
      factorHighTenths,
    );
  }

  // 과목·종류별 가운데 값: 120일 안의 최근 5건 → 가운데 값 → 튀는 값을 빼고 다시 가운데 값(2건 이상 남을 때).
  final byPair = <(int, TaskKind), List<int>>{};
  for (final record in kept) {
    final courseId = record.courseId;
    final at = record.at;
    if (courseId == null || at == null) continue;
    if (now.difference(at).inDays >= historyMaxAgeDays) continue;
    final list = byPair.putIfAbsent((courseId, record.kind), () => []);
    if (list.length < historyRecentCount) list.add(record.actualMin);
  }
  final history = <(int, TaskKind), PairHistory>{};
  for (final MapEntry(:key, :value) in byPair.entries) {
    if (value.length < historyMinRecords) continue;
    final first = _median(value.map((m) => m.toDouble()).toList());
    final kept = [
      for (final minutes in value)
        if (minutes >= first * historyOutlierLow &&
            minutes <= first * historyOutlierHigh)
          minutes,
    ];
    if (kept.length < historyMinRecords) continue;
    history[key] = PairHistory(
      minutes: _median(kept.map((m) => m.toDouble()).toList()).round(),
      count: kept.length,
    );
  }

  return TaskSignals(
    levelDefaults: levelDefaults,
    factorTenths: factorTenths,
    factorRecords: ratios.length,
    history: Map.unmodifiable(history),
  );
}

/// 예상 시간이 어디서 왔는지.
sealed class EstimateBasis {
  const EstimateBasis();
}

/// 사용자가 말한 값. [factorTenths]가 10이 아니면 곱했다.
final class SaidBasis extends EstimateBasis {
  const SaidBasis({
    required this.saidMin,
    required this.factorTenths,
    required this.exact,
  });

  final int saidMin;
  final int factorTenths;

  /// '말한 값으로 두기'를 골랐다.
  final bool exact;

  /// 계수를 곱했는지.
  bool get scaled => !exact && factorTenths != 10;
}

/// 내 규칙의 예상 시간.
final class RuleBasis extends EstimateBasis {
  const RuleBasis();
}

/// 같은 과목·종류의 걸린 시간 기록.
final class HistoryBasis extends EstimateBasis {
  const HistoryBasis(this.history);

  final PairHistory history;
}

/// 종류 기본 시간. [difficulty]는 곱한 난이도이고 곱하지 않았으면 null이다.
final class KindBasis extends EstimateBasis {
  const KindBasis({required this.baseMin, required this.difficulty});

  final int baseMin;
  final TaskLevel? difficulty;
}

/// 영상의 출석 인정 시간·영상 길이.
final class VideoBasis extends EstimateBasis {
  const VideoBasis();
}

/// 예상 시간과 그 출처.
final class Estimate {
  const Estimate(this.minutes, this.basis);

  final int minutes;
  final EstimateBasis basis;
}

/// [entry]의 예상 시간(이 파일 머리말의 순서). 자동으로 놓지 않는 할 일(예상 시간을 정하지 않은 시험·토론,
/// LMS 자료)이면 null이다. 한 만큼(`spentMin`)은 빼지 않는다.
Estimate? estimateOf(TaskEntry entry, PlannerConfig config) {
  final task = entry.task;
  if (task.kind == TaskKind.material) return null;
  if (task.kind == TaskKind.video) {
    final item = entry.lmsItem;
    return Estimate(
      item?.requiredMin ?? item?.videoMin ?? Defaults.unknownVideoMin,
      const VideoBasis(),
    );
  }
  final signals = entry.signals;
  if (task.estimateMin case final said?) {
    final basis = SaidBasis(
      saidMin: said,
      factorTenths: signals.factorTenths,
      exact: task.estimateExact,
    );
    return Estimate(
      basis.scaled ? _fit(said * signals.factorTenths / 10) : said,
      basis,
    );
  }
  final courseId = task.courseIdWith(entry.lmsItem);
  final rule = config.estimateMin(courseId: courseId, kind: task.kind);
  if (rule != null) return Estimate(rule, const RuleBasis());
  if (courseId != null) {
    if (signals.history[(courseId, task.kind)] case final history?) {
      return Estimate(_fit(history.minutes), HistoryBasis(history));
    }
  }
  final base = Defaults.estimateMinByKind[task.kind];
  if (base == null) return null;
  final levels = taskLevelsOf(entry);
  final difficulty = levels.difficultyFrom == LevelSource.kind
      ? null
      : levels.difficulty;
  final scale = switch (difficulty) {
    TaskLevel.low => 0.5,
    TaskLevel.high => 2.0,
    _ => 1.0,
  };
  return Estimate(
    _fit(base * scale),
    KindBasis(baseMin: base, difficulty: difficulty),
  );
}

/// 예상 시간이 어디서 왔는지 한 줄('말한 2시간 × 평소 1.3배', '내 규칙: 자료구조 과제 1시간 30분', '지난 자료구조
/// 과제 3번의 가운데 값 1시간 20분', '과제 · 난이도 보통 기본값 1시간'). 영상과 계수를 곱하지 않은 말한 값은 null이다.
String? estimateBasisText(TaskEntry entry, Estimate estimate) {
  final task = entry.task;
  final course = entry.course?.name ?? entry.lmsItem?.courseName;
  final kind = taskKindText(task.kind);
  final subject = course == null ? kind : '$course $kind';
  return switch (estimate.basis) {
    final SaidBasis said when said.scaled =>
      '말한 ${durationText(said.saidMin)} × 평소 '
          '${_tenthsText(said.factorTenths)}배',
    SaidBasis() => null,
    RuleBasis() => '내 규칙: $subject ${durationText(estimate.minutes)}',
    HistoryBasis(:final history) =>
      '지난 $subject ${history.count}번의 가운데 값 '
          '${durationText(history.minutes)}',
    KindBasis(:final difficulty) =>
      '$kind · 난이도 ${taskLevelText(difficulty ?? _kindDifficulty(task))} '
          '기본값 ${durationText(estimate.minutes)}',
    VideoBasis() => null,
  };
}

/// [entry]의 남은 작업 시간(분, 아직 끝나지 않은 확정 블록은 빼지 않음). 예상 시간([estimateOf])에 '남은 시간'
/// 조정분(`extraMin`)을 더하고 한 만큼(`spentMin`)을 뺀다(영상은 출석 인정 시간 전체). '부분 목표'를 골랐으면
/// 그만큼까지다. 자동으로 놓지 않는 할 일이면 null이다.
int? remainingFromEstimate(TaskEntry entry, PlannerConfig config) {
  final estimate = estimateOf(entry, config);
  if (estimate == null) return null;
  final task = entry.task;
  final remaining = task.kind == TaskKind.video
      ? estimate.minutes
      : estimate.minutes + (task.extraMin ?? 0) - (task.spentMin ?? 0);
  final goal = task.partialGoalMin;
  return goal == null ? remaining : math.min(remaining, goal);
}

TaskLevel _kindDifficulty(Task task) =>
    kindLevels(task.kind).difficulty ?? TaskLevel.normal;

/// 10분 단위로 맞추고 [estimateFloorMin]–[estimateCeilMin]으로 자른다.
int _fit(num minutes) =>
    ((minutes / 10).round() * 10).clamp(estimateFloorMin, estimateCeilMin);

String _tenthsText(int tenths) =>
    tenths % 10 == 0 ? '${tenths ~/ 10}' : '${tenths ~/ 10}.${tenths % 10}';

int _newestFirst(TookRecord a, TookRecord b) {
  final at = a.at;
  final bt = b.at;
  if (at == null && bt == null) return 0;
  if (at == null) return 1;
  if (bt == null) return -1;
  return bt.compareTo(at);
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
}

// 이번 주 돌아보기의 '마감 전날 부담' 슬라이드 숫자와 문구(decisions.md 2026-12-09 '이번 주 돌아보기를 기획 명세
// 2판대로 넓힌다'의 마감 전날 부담). 미루면 마감 전날 하루에 몰릴 시간과, 오늘부터 나눠 하면 하루에 할 시간을
// 견준다.

import 'dart:math' as math;

import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';

/// 마감 전날에 몰리는 부담.
///
/// - `days`: 오늘부터 마감 전날까지의 날 수(오늘이 1일째). 마감까지 남은 날([dueDayOffset])과 같다.
/// - `pileMin`: 미루면 전날 하루에 몰리는 시간(분). 그 마감일의 놓지 않은 시간의 합이다.
/// - `shareMin`: 나눠 하면 하루에 할 시간(분).
/// - `overflowMin`: 몰리는 시간이 하루 기준선([Defaults.eveLineMin])을 넘는 만큼(분, 넘지 않으면 0).
typedef EveLoad = ({int days, int pileMin, int shareMin, int overflowMin});

/// 마감까지 2일부터 [Defaults.eveMaxDays]일 남은 남은 일 가운데 놓지 않은 시간이 있는 일을 골라, 가장 이른
/// 마감일의 것들로 [EveLoad]를 만든다. 그런 일이 없으면 null이다(이 장을 보이지 않음).
///
/// 하루 분량은 몰리는 시간을 `days`로 나눠 10분 단위로 올리되 몰리는 시간을 넘지 않는다(5분이면 하루 5분).
/// [confirmedMinByTask]는 [sumConfirmedMinByTask]의 값이고, 놓지 않은 시간은 [unplacedMinOf]로 센다.
EveLoad? summarizeEve(
  List<TaskEntry> tasks, {
  required DateTime now,
  required int dayBoundaryMin,
  required Map<int, int> confirmedMinByTask,
  required PlannerConfig config,
}) {
  final candidates = tasks
      .where((entry) => entry.task.dueAt != null && entry.isRemaining)
      .map(
        (entry) => (
          days: dueDayOffset(
            entry.task.dueAt!,
            now: now,
            dayBoundaryMin: dayBoundaryMin,
          ),
          minutes: unplacedMinOf(
            entry,
            confirmedMinByTask: confirmedMinByTask,
            config: config,
          ),
        ),
      )
      .where(
        (candidate) =>
            candidate.days >= 2 &&
            candidate.days <= Defaults.eveMaxDays &&
            candidate.minutes > 0,
      )
      .toList();
  if (candidates.isEmpty) return null;
  final days = candidates.map((candidate) => candidate.days).reduce(math.min);
  final pileMin = candidates
      .where((candidate) => candidate.days == days)
      .fold(0, (sum, candidate) => sum + candidate.minutes);
  return (
    days: days,
    pileMin: pileMin,
    shareMin: math.min(pileMin, _roundUpToTen(pileMin / days)),
    overflowMin: math.max(0, pileMin - Defaults.eveLineMin),
  );
}

/// 오늘부터 마감 전날까지 날마다 할 시간(분). `postponeMin`은 미룰 때로 전날에만 몰리는 시간을 다 하고,
/// `splitMin`은 나눠 할 때로 날마다 하루 분량을 하되 몰리는 시간을 다 채운 날부터는 그만큼만 한다(5분을 사흘에
/// 나누면 5분, 0분, 0분).
List<({int postponeMin, int splitMin})> eveDays(EveLoad load) => List.generate(
  load.days,
  (day) => (
    postponeMin: day == load.days - 1 ? load.pileMin : 0,
    splitMin: (load.pileMin - load.shareMin * day).clamp(0, load.shareMin),
  ),
);

/// 마감 전날 부담의 두 줄(문구는 기획 명세 2판).
typedef EveCopy = ({String fact, String meaning});

/// [load]의 두 줄. 전날이 내일·모레면 '내일'·'모레'로, 그 밖에는 '{요일}요일에'로 쓴다. [today]는 오늘의 논리적
/// 날짜(`logicalDate`)다.
EveCopy eveCopy(EveLoad load, {required DateTime today}) {
  final eveOffset = load.days - 1;
  final eveDate = DateTime(today.year, today.month, today.day + eveOffset);
  final eve = switch (eveOffset) {
    1 => '내일',
    2 => '모레',
    _ => '${weekdayText(eveDate.weekday)}요일에',
  };
  final pile = withJosa(durationText(load.pileMin), Josa.eulReul);
  return (
    fact: '미루면 $eve $pile 몰아서 해요',
    // 길이 글([durationText])은 늘 '시간'·'분'으로 끝나 받침이 있다.
    meaning: '나눠 하면 하루 ${durationText(load.shareMin)}이면 끝나요',
  );
}

/// [minutes]를 10분 단위로 올린다.
int _roundUpToTen(double minutes) => (minutes / 10).ceil() * 10;

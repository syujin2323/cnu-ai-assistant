// 동기 부여 문구(기획 답변 12번, docs/decisions.md 2026-12-03 '동기 부여 문구는 미리 쓴 문장 틀에 앱이 계산한
// 숫자를 넣는다').
//
// AI를 쓰지 않는다. 미리 쓴 문장 틀(M-1, M-6)에 앱이 계산한 숫자를 넣고, 본인의 지난 기록끼리만 견준다(M-2).
// 말투는 해요체 40자 이내 한두 문장이고 느낌표·이모지, 평가하거나 재촉하는 말을 쓰지 않는다(M-13). 쓰지 않을
// 표현(N-5)은 [copyProblems]로 테스트에서 막는다.
//
// 뜨는 자리와 때(M-8)는 화면이 정한다: 비교 문구는 03 주간 탭 위에 그 주 처음 열 때 좋아졌을 때만 하루 한 번,
// 과부하 숫자는 옮기기 시트와 빼기 확인 카드에서 행동하기 전에 보인다. 비교 문구는 10 나의 '기록 비교 문구
// 보기'(기본 켬, M-14)로 끈다.
//
// 과부하 숫자는 하기 전과 한 뒤를 배치 엔진으로 다시 놓아 본 날마다 배치량(`PlanResult.days`)을 견줘 만든다
// ([deferOverloadText], `PlanRecalculator.previewMoves`·`previewWeekPin`). 엔진은 보통 할 일을 하루 한도
// 넘게 놓지 않으므로, 과부하가 되는 날은 확정·완료 블록이나 긴급 완화 대상이 한도를 넘긴 날이다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 한 주의 주간 리스트 기록(분량과 한 시간). `settings`의 `weekRecords`에 지난 주들까지 남긴다.
final class WeekRecord {
  const WeekRecord({
    required this.monday,
    required this.quotaMin,
    required this.doneMin,
  });

  /// `{"week": "YYYY-MM-DD", "quotaMin": n, "doneMin": n}`. 꼴이 틀리면 null이다.
  static WeekRecord? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final week = json['week'];
    final quota = json['quotaMin'];
    final done = json['doneMin'];
    if (week is! String || quota is! int || done is! int) return null;
    final monday = DateTime.tryParse(week);
    if (monday == null || week.length != 10 || quota < 0 || done < 0) {
      return null;
    }
    return WeekRecord(
      monday: DateTime(monday.year, monday.month, monday.day),
      quotaMin: quota,
      doneMin: done,
    );
  }

  /// 그 주 월요일(논리적 하루의 날짜).
  final DateTime monday;

  /// 그 주 주간 리스트 분량의 합(분).
  final int quotaMin;

  /// 그 주에 한 시간의 합(분, 할 일마다 분량까지만).
  final int doneMin;

  Map<String, Object?> toJson() => {
    'week':
        '${monday.year.toString().padLeft(4, '0')}-'
        '${monday.month.toString().padLeft(2, '0')}-'
        '${monday.day.toString().padLeft(2, '0')}',
    'quotaMin': quotaMin,
    'doneMin': doneMin,
  };

  @override
  bool operator ==(Object other) =>
      other is WeekRecord &&
      other.monday == monday &&
      other.quotaMin == quotaMin &&
      other.doneMin == doneMin;

  @override
  int get hashCode => Object.hash(monday, quotaMin, doneMin);
}

/// 남기는 주 수(이번 주와 지난 8주, M-1의 4주 + 4주).
const int weekRecordsKept = 9;

/// 견주는 주 수(M-1).
const int comparedWeeks = 4;

/// [records]에 이번 주 [record]를 넣거나 바꾼 목록(오래된 주부터, [weekRecordsKept]주까지).
List<WeekRecord> withWeekRecord(List<WeekRecord> records, WeekRecord record) {
  final kept = [
    for (final r in records)
      if (r.monday != record.monday) r,
    record,
  ]..sort((a, b) => a.monday.compareTo(b.monday));
  return kept.length > weekRecordsKept
      ? kept.sublist(kept.length - weekRecordsKept)
      : kept;
}

/// [from]부터 [until] 전까지 마감이 지난 할 일 가운데 마감까지 끝내지 못한 것의 수. 숨긴 할 일은 세지 않고,
/// LMS에서 제출로 끝난 할 일(끝낸 시각 없음)은 지킨 것으로 본다.
int missedDeadlines(
  List<TaskEntry> tasks, {
  required DateTime from,
  required DateTime until,
  required DateTime now,
}) {
  var missed = 0;
  for (final entry in tasks) {
    final task = entry.task;
    final due = task.dueAt;
    if (task.status == TaskStatus.hidden || due == null) continue;
    if (due.isBefore(from) || !due.isBefore(until) || due.isAfter(now)) {
      continue;
    }
    final completed = task.completedAt;
    final kept = entry.isDone && (completed == null || !completed.isAfter(due));
    if (!kept) missed++;
  }
  return missed;
}

/// 비교 문구(M-1). 이번 주 [thisMonday] 앞의 4주와 그 전 4주를 견줘 좋아졌을 때만 문장을 내고, 아니면 null이다.
/// 완료율(한 시간 ÷ 분량)이 1%p 이상 높아졌으면 완료율 문장, 아니면 놓친 마감이 그 전 4주에는 있었는데 최근
/// 4주에는 없을 때 그 문장이다. 기록이 한쪽이라도 없으면 null이다.
String? comparisonText({
  required List<WeekRecord> records,
  required DateTime thisMonday,
  required int missedRecent,
  required int missedBefore,
}) {
  final recentFrom = thisMonday.subtract(
    const Duration(days: 7 * comparedWeeks),
  );
  final beforeFrom = thisMonday.subtract(
    const Duration(days: 7 * comparedWeeks * 2),
  );
  int? rate(DateTime from, DateTime until) {
    var quota = 0;
    var done = 0;
    for (final record in records) {
      if (record.monday.isBefore(from) || !record.monday.isBefore(until)) {
        continue;
      }
      quota += record.quotaMin;
      done += record.doneMin < record.quotaMin
          ? record.doneMin
          : record.quotaMin;
    }
    return quota == 0 ? null : (done * 100 / quota).round();
  }

  final recent = rate(recentFrom, thisMonday);
  final before = rate(beforeFrom, recentFrom);
  if (recent == null || before == null) return null;
  if (recent - before >= 1) {
    return '지난 4주 동안 이번 주 할 일을 $recent% 끝냈어요. '
        '그 전 4주보다 ${recent - before}% 높아요.';
  }
  if (missedRecent == 0 && missedBefore > 0) {
    return '지난 4주 동안 놓친 마감이 없어요.';
  }
  return null;
}

/// 이번 주 진행 문구(M-1의 셋째 문장). [listed]는 이번 주 할 일의 수(끝낸 것 포함), [done]은 그 가운데 끝낸
/// 수다. 이번 주 할 일이 없거나 끝낸 것이 없으면 null이다(0개를 끝냈다고 말하지 않음, M-13).
String? weekProgressText({required int listed, required int done}) =>
    listed == 0 || done == 0 ? null : '이번 주 할 일 $listed개 가운데 $done개를 끝냈어요.';

/// 미루는 행동(기획 답변 M-4). 미루면 과부하 문구의 첫 말이 다르다.
enum DeferAction {
  /// 옮기기 시트로 옮기기('옮기면').
  move,

  /// 주간 리스트에서 빼기('빼면').
  remove,
}

/// 미루면 과부하 문구(M-6). 옮기거나 뺀 뒤 그날 놓인 시간([plannedAfterMin])이 그날 한도([limitMin])를 넘을
/// 때만 문장을 내고, 아니면 null이다. [day]는 그날의 날짜 말('내일', '목요일', `dayWord`)이다.
String? overloadText({
  required DeferAction action,
  required String day,
  required int plannedAfterMin,
  required int limitMin,
}) => plannedAfterMin <= limitMin
    ? null
    : '${action == DeferAction.move ? '옮기면' : '빼면'} $day 계획이 '
          '${durationText(plannedAfterMin)}이 돼요.';

/// 미루면 과부하가 되는 날(M-5·M-6). 하기 전([before])과 한 뒤([after], 배치 엔진이 다시 놓은 결과)를 견줘, 놓인
/// 시간이 늘어 그날 한도를 넘는 날 가운데 가장 이른 날이다. 이미 한도를 넘던 날도 더 늘면 든다. 없으면 null이다.
DayLoad? newOverload({
  required List<DayLoad> before,
  required List<DayLoad> after,
}) {
  final planned = {for (final day in before) day.date: day.plannedMin};
  for (final day in after) {
    if (!day.overloaded) continue;
    final was = planned[day.date];
    if (was != null && day.plannedMin <= was) continue;
    return day;
  }
  return null;
}

/// 하기 전([before])과 한 뒤([after])의 날마다 배치량으로 만든 미루면 과부하 문구(M-6, [newOverload]·
/// [overloadText]). 과부하가 되는 날이 없으면 null이다. [now]에는 `Clock.now`의 값을 넘긴다.
String? deferOverloadText({
  required DeferAction action,
  required List<DayLoad> before,
  required List<DayLoad> after,
  required DateTime now,
  required int dayBoundaryMin,
}) {
  final day = newOverload(before: before, after: after);
  if (day == null) return null;
  return overloadText(
    action: action,
    day: dayWord(
      logicalDayStart(day.date, dayBoundaryMin: dayBoundaryMin),
      now: now,
      dayBoundaryMin: dayBoundaryMin,
    ),
    plannedAfterMin: day.plannedMin,
    limitMin: day.limitMin,
  );
}

/// 고정 문구에 쓰지 않을 표현(기획 답변 M-13, N-5).
const forbiddenCopy = [
  '을 바탕으로',
  '를 바탕으로',
  '에 대해',
  '해당 ',
  '성공적으로',
  '진행하',
  '수행하',
  '확보하',
  '도움이 됩니다',
  '하시겠습니까',
  '꾸준한 노력',
  '열심히',
  '아쉽게도',
  '벌써',
  '겨우',
  '꼭 ',
  '!',
];

/// [text]가 고정 문구 규칙(M-13, N-5)에 어긋나는 까닭. 맞으면 빈 목록이다.
List<String> copyProblems(String text, {int maxLength = 40}) => [
  if (text.runes.length > maxLength) '$maxLength자 넘음(${text.runes.length}자)',
  for (final word in forbiddenCopy)
    if (text.contains(word)) "'$word'",
  if (RegExp(
    r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
    unicode: true,
  ).hasMatch(text))
    '이모지',
];

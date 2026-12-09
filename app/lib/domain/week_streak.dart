// 이번 주 돌아보기의 연속 달성(decisions.md 2026-12-09 '이번 주 돌아보기를 기획 명세 2판대로 넓힌다'의 연속 달성).
// 날마다의 진행은 02 홈 카드와 같은 규칙([countDayProgress])으로 센다. 기록은 저장하지 않고 화면을 그릴 때마다 센다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';

/// 연속 달성 원 하나가 보여 주는 그날의 상태.
enum StreakDay {
  /// 그날 센 할 일을 모두 끝냈다.
  done,

  /// 그날 센 할 일 가운데 못 끝낸 일이 있다.
  notDone,

  /// 그날 센 할 일이 없다. 연속 기록을 끊지 않고 건너뛴다.
  empty;

  /// 하루 진행([countDailyProgress]의 한 칸)이 보여 줄 상태.
  static StreakDay of(DayProgress progress) => progress.total == 0
      ? empty
      : progress.done == progress.total
      ? done
      : notDone;
}

/// 논리적 하루 [today]와 그 전 [pastDays]일의 진행([countDayProgress]). 오래된 날부터 오늘까지 `pastDays + 1`개다.
/// [today]는 시각을 0으로 둔 날짜([logicalDate])이고, LMS 제출처럼 끝낸 시각이 없는 일은 오늘만 끝낸 일로 센다.
List<DayProgress> countDailyProgress(
  Iterable<PlanBlock> blocks,
  List<TaskEntry> tasks, {
  required DateTime today,
  required int pastDays,
  required int dayBoundaryMin,
}) => List.generate(pastDays + 1, (index) {
  final day = DateTime(today.year, today.month, today.day - pastDays + index);
  return countDayProgress(
    blocks,
    tasks,
    dayStart: logicalDayStart(day, dayBoundaryMin: dayBoundaryMin),
    dayEnd: logicalDayEnd(day, dayBoundaryMin: dayBoundaryMin),
    today: index == pastDays,
  );
});

/// 연속 기록: [daily]([countDailyProgress], 마지막이 오늘)에서 어제부터 거꾸로, 센 할 일을 모두 끝낸 날이 며칠
/// 이어지는지. 센 할 일이 없는 날은 건너뛰고, 못 끝낸 날에서 멈춘다. 오늘은 아직 끝나지 않았으므로 세지 않는다.
int countStreak(List<DayProgress> daily) => daily.reversed
    .skip(1)
    .map(StreakDay.of)
    .where((day) => day != StreakDay.empty)
    .takeWhile((day) => day == StreakDay.done)
    .length;

typedef StreakCopy = ({String fact, String meaning});

/// 연속 달성 카드의 두 줄(기획 명세 2판의 표). [streak]은 [countStreak], [today]는 오늘 진행이다. 오늘 할 일을 다
/// 끝냈으면 오늘까지 넣어 세고(기록이 0일이어도 '1일 연속'), 오늘 센 할 일이 없으면 둘째 줄을 그렇게 쓴다(임시).
StreakCopy streakCopy({required int streak, required DayProgress today}) {
  final day = StreakDay.of(today);
  if (day == StreakDay.done) {
    return (
      fact: '${streak + 1}일 연속 오늘 할 일을 다 끝냈어요',
      meaning: '내일도 끝내면 ${streak + 2}일째예요',
    );
  }
  final fact = streak == 0
      ? '오늘 할 일을 다 끝내면 기록이 시작돼요'
      : '$streak일 연속 오늘 할 일을 다 끝냈어요';
  final meaning = switch ((day, streak)) {
    (StreakDay.empty, _) => '오늘 놓인 할 일이 없어요',
    (_, 0) => '남은 할 일은 ${today.total - today.done}개예요',
    _ => '오늘도 끝내면 ${streak + 1}일째예요',
  };
  return (fact: fact, meaning: meaning);
}

/// 연속 달성 원 아래 글자: 오늘은 '오늘', 다른 날은 요일 한 글자. [day]와 [today]는 날짜만 본다.
String streakDayText(DateTime day, {required DateTime today}) =>
    day.year == today.year && day.month == today.month && day.day == today.day
    ? '오늘'
    : weekdayText(day.weekday);

/// 연속 달성 원 하나: 그날의 날짜와 상태.
typedef StreakCircle = ({DateTime date, StreakDay day});

/// 연속 달성 카드: 두 줄과 최근 6일·오늘의 원 7개(오래된 날부터).
typedef WeekStreak = ({StreakCopy copy, List<StreakCircle> circles});

/// 연속 달성 원의 수(최근 6일과 오늘).
const int streakCircleCount = 7;

/// 연속 달성 카드. 오늘과 그 전 [Defaults.streakLookbackDays]일을 세어, 연속 기록은 그 범위까지만 센다. [blocks]는 그
/// 날들에 시작하는 블록이 모두 들어 있어야 한다(밖의 블록은 세지 않음).
WeekStreak summarizeStreak(
  Iterable<PlanBlock> blocks,
  List<TaskEntry> tasks, {
  required DateTime today,
  required int dayBoundaryMin,
}) {
  assert(Defaults.streakLookbackDays >= streakCircleCount - 1);
  final daily = countDailyProgress(
    blocks,
    tasks,
    today: today,
    pastDays: Defaults.streakLookbackDays,
    dayBoundaryMin: dayBoundaryMin,
  );
  final recent = daily.sublist(daily.length - streakCircleCount);
  return (
    copy: streakCopy(streak: countStreak(daily), today: daily.last),
    circles: [
      for (final (index, progress) in recent.indexed)
        (
          date: DateTime(
            today.year,
            today.month,
            today.day - (streakCircleCount - 1 - index),
          ),
          day: StreakDay.of(progress),
        ),
    ],
  );
}

/// 연속 달성 원 7개를 화면 읽기 프로그램이 읽는 글. 날마다 요일과 상태를 쓴다(오늘 못 끝낸 일은 '남음').
String streakCirclesLabel(List<StreakCircle> circles) {
  final today = circles.last.date;
  return [
    for (final (:date, :day) in circles)
      '${streakDayText(date, today: today)} ${switch (day) {
        StreakDay.done => '끝냄',
        StreakDay.notDone when date == today => '남음',
        StreakDay.notDone => '못 끝냄',
        StreakDay.empty => '할 일 없음',
      }}',
  ].join(', ');
}

// 이번 주 돌아보기의 연속 달성(decisions.md 2026-12-09 '이번 주 돌아보기를 기획 명세 2판대로 넓힌다'의 연속 달성).
// 날마다의 진행은 02 홈 카드와 같은 규칙([countDayProgress])으로 센다. 기록은 저장하지 않고 화면을 그릴 때마다 센다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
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

// 이번 주 돌아보기의 수면 슬라이드 숫자와 문구(decisions.md 2026-12-09의 수면). 잠은 재지 않고 평소 취침·기상
// (`Defaults`의 임시값)과 내일 일정으로만 짐작한다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';

/// 수면 슬라이드의 시각들. 모두 오늘 밤(논리적 오늘의 밤)과 내일 아침의 로컬 시각이다.
final class SleepNumbers {
  const SleepNumbers({
    required this.tomorrowMin,
    required this.usualBedAt,
    required this.lateBedAt,
    required this.nowBedAt,
    required this.wakeAt,
  });

  /// 내일 마감인 남은 일의 아직 놓지 않은 작업 시간(분).
  final int tomorrowMin;

  /// 평소 취침 시각.
  final DateTime usualBedAt;

  /// 미루면 자는 시각: 평소 취침과 지금 가운데 늦은 때에 [tomorrowMin]을 더한 때.
  final DateTime lateBedAt;

  /// 지금 하면 자는 시각: 평소 취침과 '지금(5분 단위로 올림)에 [tomorrowMin]을 더한 때' 가운데 늦은 때.
  final DateTime nowBedAt;

  /// 내일 일어나는 시각: 평소 기상과 내일 첫 항목 1시간 전 가운데 이른 때.
  final DateTime wakeAt;

  /// 미루면 자는 잠(분). 기상을 넘겨 자면 0이다.
  int get lateSleepMin => _sleepMin(lateBedAt);

  /// 지금 하면 자는 잠(분).
  int get nowSleepMin => _sleepMin(nowBedAt);

  /// 평소 잠(분, 평소 취침부터 기상까지). 슬라이드 순서를 정하는 기준이다.
  int get usualSleepMin => _sleepMin(usualBedAt);

  /// 미루면 잃는 잠(분). 슬라이드 순서를 정하는 잃는 양이다.
  int get lostSleepMin => nowSleepMin - lateSleepMin;

  int _sleepMin(DateTime bedAt) =>
      wakeAt.isAfter(bedAt) ? wakeAt.difference(bedAt).inMinutes : 0;
}

/// 수면 슬라이드의 숫자. 내일 마감인(24:00 오늘 마감은 빼고, [dueDayOffset]이 1) 남은 일의 놓지 않은 시간
/// ([unplacedMinOf])이 있고, 지금 하면 자는 시각이 미루면 자는 시각보다, 그리고 기상보다 이를 때만 있다.
/// 그 밖에는 null이다(지금 해도 더 일찍 자지 못하면 보일 까닭이 없음).
///
/// [confirmedMinByTask]는 [sumConfirmedMinByTask]의 값이다. [tomorrowFirstAt]은 내일 첫 항목의 시작
/// ([firstFixedItemAt])이고 없으면 null이다.
SleepNumbers? summarizeSleep(
  List<TaskEntry> tasks, {
  required DateTime now,
  required int dayBoundaryMin,
  required Map<int, int> confirmedMinByTask,
  required PlannerConfig config,
  required DateTime? tomorrowFirstAt,
}) {
  final tomorrowMin = tasks
      .where(
        (entry) =>
            entry.isRemaining &&
            entry.task.dueAt != null &&
            entry.task.dueAt!.isAfter(now) &&
            dueDayOffset(
                  entry.task.dueAt!,
                  now: now,
                  dayBoundaryMin: dayBoundaryMin,
                ) ==
                1,
      )
      .map(
        (entry) => unplacedMinOf(
          entry,
          confirmedMinByTask: confirmedMinByTask,
          config: config,
        ),
      )
      .fold(0, (sum, minutes) => sum + minutes);
  if (tomorrowMin <= 0) return null;

  final today = logicalDate(now, dayBoundaryMin: dayBoundaryMin);
  // 평소 취침이 하루 경계보다 이르면(자정 넘어 잠) 다음 달력 날짜의 시각이다.
  final usualBedAt = DateTime(
    today.year,
    today.month,
    today.day + (Defaults.bedtimeMin < dayBoundaryMin ? 1 : 0),
    0,
    Defaults.bedtimeMin,
  );
  final usualWakeAt = DateTime(
    today.year,
    today.month,
    today.day + 1,
    0,
    Defaults.wakeMin,
  );
  final work = Duration(minutes: tomorrowMin);
  final lateBedAt = _later(usualBedAt, now).add(work);
  final nowBedAt = _later(usualBedAt, _ceilToFiveMin(now).add(work));
  final wakeAt = switch (tomorrowFirstAt) {
    final first? => _earlier(
      usualWakeAt,
      first.subtract(const Duration(hours: 1)),
    ),
    null => usualWakeAt,
  };
  if (!nowBedAt.isBefore(lateBedAt) || !nowBedAt.isBefore(wakeAt)) return null;
  return SleepNumbers(
    tomorrowMin: tomorrowMin,
    usualBedAt: usualBedAt,
    lateBedAt: lateBedAt,
    nowBedAt: nowBedAt,
    wakeAt: wakeAt,
  );
}

/// 내일 첫 항목의 시작: 휴강하지 않은 수업, 시각이 있는 일정, 고정 일정 가운데 가장 이른 것. [items]는 내일의
/// [dayItems]이다(시작 순서, 종일 일정은 이미 빠져 있음). 할 일 블록·이동·식사는 보지 않는다. 없으면 null이다.
DateTime? firstFixedItemAt(List<DayItem> items) => items
    .where(
      (item) => switch (item) {
        ClassItem(:final cancelled) => !cancelled,
        EventItem() || FixedItem() => true,
        _ => false,
      },
    )
    .firstOrNull
    ?.span
    .start;

typedef SleepCopy = ({String fact, String meaning});

/// 수면 슬라이드의 두 줄. 미루면 기상을 넘겨 자게 되면 첫 줄은 '미루면 오늘 밤 잠을 못 자요'다(임시).
SleepCopy sleepCopy(SleepNumbers sleep) => (
  fact: sleep.lateBedAt.isBefore(sleep.wakeAt)
      ? '미루면 오늘 밤 ${_clockText(sleep.lateBedAt)}에 자요'
      : '미루면 오늘 밤 잠을 못 자요',
  meaning:
      '지금 ${durationText(sleep.tomorrowMin)}만 하면 '
      '${_clockText(sleep.nowBedAt)}에 잘 수 있어요',
);

/// 'HH:MM'(24시간제, 자정 뒤는 '00:30').
String _clockText(DateTime at) => hhmmText(at.hour * 60 + at.minute);

DateTime _later(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

DateTime _earlier(DateTime a, DateTime b) => a.isBefore(b) ? a : b;

/// 5분 단위로 올린 시각. 초가 있어도 올리고(22:00:30은 22:05), 이미 5분 단위면(초까지 0) 그대로다.
DateTime _ceilToFiveMin(DateTime at) {
  final floor = DateTime(
    at.year,
    at.month,
    at.day,
    at.hour,
    at.minute - at.minute % 5,
  );
  return floor == at ? at : floor.add(const Duration(minutes: 5));
}

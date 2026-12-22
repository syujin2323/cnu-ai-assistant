import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('주의 월요일은 논리적 하루로 센다', () {
    // 2026-11-16(월) 03:00은 하루 경계 04:00 전이라 일요일(11-15)이고, 그 주의 월요일은 11-09다.
    expect(
      weekMonday(DateTime(2026, 11, 16, 3), dayBoundaryMin: 240),
      DateTime(2026, 11, 9),
    );
    expect(
      weekMonday(DateTime(2026, 11, 16, 4), dayBoundaryMin: 240),
      DateTime(2026, 11, 16),
    );
    expect(
      weekMonday(DateTime(2026, 11, 22, 23), dayBoundaryMin: 240),
      DateTime(2026, 11, 16),
    );
  });

  test('남은 주 수는 이번 주를 포함한다', () {
    final monday = DateTime(2026, 11, 16);
    expect(weeksLeftUntil(DateTime(2026, 11, 20), monday: monday), 1);
    expect(weeksLeftUntil(DateTime(2026, 11, 27), monday: monday), 2);
    expect(weeksLeftUntil(DateTime(2026, 12, 7), monday: monday), 4);
  });

  group('이번 주 분량', () {
    test('마감이 이번 주면 남은 시간 전부이고 필수다', () {
      expect(
        weekQuota(
          remainingMin: 360,
          dueInWeek: true,
          weeksLeft: 1,
          futureAvailableMin: 0,
        ),
        const WeekQuota(quotaMin: 360, required: true),
      );
    });

    test('기획 검증 2번: 다음 주 금요일 마감 10시간은 다음 주 가용 시간이 넉넉하면 절반인 5시간이고 필수가 아니다', () {
      expect(
        weekQuota(
          remainingMin: 600,
          dueInWeek: false,
          weeksLeft: 2,
          futureAvailableMin: 1490,
        ),
        const WeekQuota(quotaMin: 300, required: false),
      );
    });

    test('기획 검증 11번: 다음 주 화 10:00 시험 공부 6시간은 R = 180분이라 필수이고 3시간이다', () {
      // 다음 주 월요일 가용 시간 360분의 절반만 다른 할 일 몫으로 남긴다.
      expect(
        weekQuota(
          remainingMin: 360,
          dueInWeek: false,
          weeksLeft: 2,
          futureAvailableMin: 360,
        ),
        const WeekQuota(quotaMin: 180, required: true),
      );
    });

    test('다음 주 월요일 오전 마감은 다음 주 가용 시간이 없어 전부 필수다', () {
      expect(
        weekQuota(
          remainingMin: 120,
          dueInWeek: false,
          weeksLeft: 2,
          futureAvailableMin: 0,
        ),
        const WeekQuota(quotaMin: 120, required: true),
      );
    });

    test('30분 단위로 올리고, 다음 주로 남는 양이 최소 조각보다 짧으면 전부 이번 주다', () {
      expect(
        weekQuota(
          remainingMin: 100,
          dueInWeek: false,
          weeksLeft: 3,
          futureAvailableMin: 5000,
        ).quotaMin,
        60,
      );
      expect(
        weekQuota(
          remainingMin: 70,
          dueInWeek: false,
          weeksLeft: 2,
          futureAvailableMin: 5000,
        ).quotaMin,
        70,
        reason: '35 → 60으로 올리면 남는 10분이 최소 조각(25분)보다 짧다',
      );
      expect(Defaults.minChunkMin, 25);
    });

    test('남은 시간이 없으면 0이다', () {
      expect(
        weekQuota(
          remainingMin: 0,
          dueInWeek: true,
          weeksLeft: 1,
          futureAvailableMin: 0,
        ),
        const WeekQuota(quotaMin: 0, required: false),
      );
    });
  });

  test('넣으면 이번 주에 덜 놓이는 할 일과 그 분을 큰 것부터 낸다', () {
    WeekEntry entry(int id, int planned) => WeekEntry(
      taskId: id,
      quotaMin: planned,
      doneMin: 0,
      plannedMin: planned,
      required: false,
      pinned: false,
    );
    WeekPlan planOf(List<WeekEntry> entries) => WeekPlan(
      monday: DateTime(2026, 11, 16),
      entries: entries,
      availableMin: 600,
      overloadMin: 0,
    );
    final before = planOf([entry(1, 120), entry(2, 90), entry(3, 60)]);
    final after = planOf([entry(9, 180), entry(1, 60), entry(3, 60)]);
    expect(pushedByPin(before, after, addedTaskId: 9), [
      (taskId: 2, minutes: 90),
      (taskId: 1, minutes: 60),
    ]);
  });
}

import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/week_streak.dart';
import 'package:flutter_test/flutter_test.dart';

/// 하루 경계 04:00. 오늘은 11월 20일이다.
const boundary = 240;
final today = DateTime(2026, 11, 20);
DateTime nov(int day, [int hour = 0]) => DateTime(2026, 11, day, hour);

TaskEntry entry(
  int id, {
  TaskStatus status = TaskStatus.todo,
  DateTime? completedAt,
  bool submitted = false,
}) => TaskEntry(
  task: Task(
    id: id,
    title: '할 일 $id',
    kind: TaskKind.assignment,
    dueTimeUnknown: false,
    status: status,
    completedAt: completedAt,
  ),
  lmsItem: submitted
      ? LmsItem(
          id: id,
          remoteKey: 'k$id',
          courseId: 1,
          courseName: '과목',
          title: '할 일 $id',
          kind: LmsItemKind.assignment,
          dueTimeUnknown: false,
          firstSeenAt: nov(17),
          lastSeenAt: nov(20),
          missCount: 0,
          submitted: true,
          contentHash: 'h',
        )
      : null,
);

PlanBlock block(int task, int day, int hour, PlanBlockStatus status) =>
    PlanBlock(
      id: task * 1000 + day * 24 + hour,
      taskId: task,
      startAt: nov(day, hour),
      endAt: nov(day, hour + 1),
      status: status,
      source: BlockSource.manual,
    );

/// 17일부터 오늘(20일)까지 날마다의 상태.
List<StreakDay> days(List<TaskEntry> tasks, List<PlanBlock> blocks) =>
    countDailyProgress(
      blocks,
      tasks,
      today: today,
      pastDays: 3,
      dayBoundaryMin: boundary,
    ).map(StreakDay.of).toList();

void main() {
  test('하루 진행으로 원의 상태를 정한다', () {
    expect(StreakDay.of((done: 0, total: 0)), StreakDay.empty);
    expect(StreakDay.of((done: 2, total: 2)), StreakDay.done);
    expect(StreakDay.of((done: 1, total: 2)), StreakDay.notDone);
  });

  group('날마다의 상태', () {
    test('블록 없이 일찍 끝낸 일은 끝낸 날에 끝낸 날로 센다', () {
      final early = entry(1, status: TaskStatus.done, completedAt: nov(18, 9));
      expect(days([early], const []), [
        StreakDay.empty,
        StreakDay.done,
        StreakDay.empty,
        StreakDay.empty,
      ]);
    });

    test('놓친 날은 못 끝낸 날이고, 끝낸 날은 놓친 블록이 있어도 끝낸 날이다', () {
      final late = entry(1, status: TaskStatus.done, completedAt: nov(19, 15));
      expect(
        days(
          [late],
          [
            block(1, 17, 9, PlanBlockStatus.missed),
            block(1, 19, 14, PlanBlockStatus.done),
          ],
        ),
        [StreakDay.notDone, StreakDay.empty, StreakDay.done, StreakDay.empty],
      );
      final sameDay = entry(
        1,
        status: TaskStatus.done,
        completedAt: nov(17, 20),
      );
      expect(
        days([sameDay], [block(1, 17, 9, PlanBlockStatus.missed)]).first,
        StreakDay.done,
      );
    });

    test('여러 날에 걸친 일은 그날 블록을 다 하면 그날은 끝낸 날이다', () {
      expect(
        days(
          [entry(1)],
          [
            block(1, 17, 9, PlanBlockStatus.done),
            block(1, 18, 9, PlanBlockStatus.missed),
            block(1, 20, 9, PlanBlockStatus.confirmed),
          ],
        ),
        [StreakDay.done, StreakDay.notDone, StreakDay.empty, StreakDay.notDone],
      );
    });

    test('하루 경계 전 새벽 블록은 전날에 속한다', () {
      expect(days([entry(1)], [block(1, 19, 2, PlanBlockStatus.missed)]), [
        StreakDay.empty,
        StreakDay.notDone,
        StreakDay.empty,
        StreakDay.empty,
      ]);
    });

    test('LMS 제출은 오늘만 끝낸 일로 보고, 지난 날은 블록으로만 센다', () {
      final submitted = entry(1, submitted: true);
      expect(
        days(
          [submitted],
          [
            block(1, 19, 9, PlanBlockStatus.missed),
            block(1, 20, 9, PlanBlockStatus.missed),
          ],
        ),
        [StreakDay.empty, StreakDay.empty, StreakDay.notDone, StreakDay.done],
      );
    });

    test('목록에 없는 할 일(숨긴 일)의 블록은 세지 않는다', () {
      expect(days(const [], [block(9, 19, 9, PlanBlockStatus.missed)]), [
        StreakDay.empty,
        StreakDay.empty,
        StreakDay.empty,
        StreakDay.empty,
      ]);
    });
  });

  group('연속 기록', () {
    const done = (done: 1, total: 1);
    const notDone = (done: 0, total: 1);
    const empty = (done: 0, total: 0);

    test('어제부터 거꾸로 세고, 빈 날은 건너뛰고, 못 끝낸 날에서 멈춘다', () {
      expect(countStreak([notDone, done, empty, done, notDone]), 2);
    });

    test('오늘은 세지 않고, 받은 날까지만 센다', () {
      expect(countStreak([done, done, done]), 2);
      expect(countStreak([notDone]), 0);
      expect(countStreak(const []), 0);
    });
  });

  group('연속 달성 문장', () {
    StreakCopy copy(int streak, int done, int total) =>
        streakCopy(streak: streak, today: (done: done, total: total));

    test('오늘 다 끝냈으면 오늘까지 넣어 센다', () {
      expect(copy(3, 2, 2), (
        fact: '4일 연속 오늘 할 일을 다 끝냈어요',
        meaning: '내일도 끝내면 5일째예요',
      ));
      expect(copy(0, 1, 1), (
        fact: '1일 연속 오늘 할 일을 다 끝냈어요',
        meaning: '내일도 끝내면 2일째예요',
      ));
    });

    test('오늘 남았으면 어제까지의 기록과 오늘 남은 수로 쓴다', () {
      expect(copy(3, 1, 2), (
        fact: '3일 연속 오늘 할 일을 다 끝냈어요',
        meaning: '오늘도 끝내면 4일째예요',
      ));
      expect(copy(0, 1, 3), (
        fact: '오늘 할 일을 다 끝내면 기록이 시작돼요',
        meaning: '남은 할 일은 2개예요',
      ));
    });

    test('오늘 센 할 일이 없으면 둘째 줄을 그렇게 쓴다', () {
      expect(copy(3, 0, 0).meaning, '오늘 놓인 할 일이 없어요');
      expect(copy(0, 0, 0).meaning, '오늘 놓인 할 일이 없어요');
    });

    test('문장은 문구 규칙(copyProblems)을 지킨다', () {
      for (final (streak, done, total) in [
        (56, 3, 3),
        (56, 0, 3),
        (0, 0, 9),
        (0, 0, 0),
      ]) {
        final (:fact, :meaning) = copy(streak, done, total);
        expect(copyProblems(fact), isEmpty, reason: fact);
        expect(copyProblems(meaning), isEmpty, reason: meaning);
      }
    });

    test('원 아래 글자는 오늘이면 오늘, 아니면 요일이다', () {
      expect(streakDayText(nov(20, 23), today: today), '오늘');
      expect(streakDayText(nov(16), today: today), '월');
    });
  });

  test('카드는 최근 6일과 오늘의 원을 날짜와 함께 두고, 세는 범위 안에서 기록을 센다', () {
    final streak = summarizeStreak(
      [
        for (var back = 1; back <= 60; back++)
          block(1, 20 - back, 9, PlanBlockStatus.done),
      ],
      [entry(1)],
      today: today,
      dayBoundaryMin: boundary,
    );
    expect(streak.circles.map((c) => c.date.day), [14, 15, 16, 17, 18, 19, 20]);
    expect(streak.circles.map((c) => c.day), [
      ...List.filled(6, StreakDay.done),
      StreakDay.empty,
    ]);
    expect(streak.copy.fact, '56일 연속 오늘 할 일을 다 끝냈어요');
    expect(
      streakCirclesLabel([
        (date: nov(18), day: StreakDay.notDone),
        (date: nov(19), day: StreakDay.empty),
        (date: today, day: StreakDay.notDone),
      ]),
      '수 못 끝냄, 목 할 일 없음, 오늘 남음',
    );
  });
}

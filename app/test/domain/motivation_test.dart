// 동기 부여 문구 테스트(domain/motivation.dart). 기획 답변 M-1(비교), M-6(미루면 과부하), M-13·N-5(말투와
// 쓰지 않을 표현).

import 'package:cnu_ai_assistant/domain/assistant/task_requests.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:flutter_test/flutter_test.dart';

final _thisMonday = DateTime(2026, 11, 16);

WeekRecord _week(int weeksAgo, int quota, int done) => WeekRecord(
  monday: _thisMonday.subtract(Duration(days: 7 * weeksAgo)),
  quotaMin: quota,
  doneMin: done,
);

void main() {
  group('비교 문구(M-1)', () {
    test('최근 4주 완료율이 그 전 4주보다 높으면 두 숫자를 적는다', () {
      final records = [
        for (var i = 5; i <= 8; i++) _week(i, 600, 432), // 72%
        for (var i = 1; i <= 4; i++) _week(i, 600, 492), // 82%
        _week(0, 600, 60), // 이번 주는 세지 않는다
      ];
      expect(
        comparisonText(
          records: records,
          thisMonday: _thisMonday,
          missedRecent: 1,
          missedBefore: 1,
        ),
        '지난 4주 동안 이번 주 할 일을 82% 끝냈어요. 그 전 4주보다 10% 높아요.',
      );
    });

    test('좋아지지 않았으면 놓친 마감이 없어졌을 때만 말하고, 아니면 띄우지 않는다', () {
      final flat = [_week(5, 600, 300), _week(1, 600, 300)];
      expect(
        comparisonText(
          records: flat,
          thisMonday: _thisMonday,
          missedRecent: 0,
          missedBefore: 2,
        ),
        '지난 4주 동안 놓친 마감이 없어요.',
      );
      expect(
        comparisonText(
          records: flat,
          thisMonday: _thisMonday,
          missedRecent: 0,
          missedBefore: 0,
        ),
        isNull,
      );
      // 그 전 기록이 없으면 견주지 않는다.
      expect(
        comparisonText(
          records: [_week(1, 600, 600)],
          thisMonday: _thisMonday,
          missedRecent: 0,
          missedBefore: 1,
        ),
        isNull,
      );
    });

    test('분량보다 많이 한 시간은 분량까지만 센다', () {
      final records = [_week(5, 100, 50), _week(1, 100, 300)];
      expect(
        comparisonText(
          records: records,
          thisMonday: _thisMonday,
          missedRecent: 0,
          missedBefore: 0,
        ),
        contains('100% 끝냈어요'),
      );
    });
  });

  test('기록은 같은 주를 바꾸고 9주까지 남긴다', () {
    var records = <WeekRecord>[];
    for (var i = 12; i >= 0; i--) {
      records = withWeekRecord(records, _week(i, 60, 0));
    }
    expect(records, hasLength(weekRecordsKept));
    expect(records.last.monday, _thisMonday);
    records = withWeekRecord(records, _week(0, 90, 30));
    expect(records, hasLength(weekRecordsKept));
    expect(records.last, _week(0, 90, 30));
    expect(WeekRecord.tryFromJson(records.last.toJson()), records.last);
    expect(WeekRecord.tryFromJson({'week': '2026-11-16'}), isNull);
  });

  test('놓친 마감은 마감까지 끝내지 못한 것만 세고, 숨긴 것·LMS 제출은 세지 않는다', () {
    final now = DateTime(2026, 11, 19, 12);
    TaskEntry entry(
      int id,
      DateTime due, {
      TaskStatus status = TaskStatus.todo,
      DateTime? completedAt,
    }) => TaskEntry(
      task: Task(
        id: id,
        title: 't$id',
        kind: TaskKind.assignment,
        dueAt: due,
        dueTimeUnknown: false,
        status: status,
        completedAt: completedAt,
      ),
    );
    final tasks = [
      entry(1, DateTime(2026, 11, 17, 23, 59)), // 놓침
      entry(
        2,
        DateTime(2026, 11, 17, 23, 59),
        status: TaskStatus.done,
        completedAt: DateTime(2026, 11, 18, 9),
      ), // 늦게 끝냄
      entry(
        3,
        DateTime(2026, 11, 17, 23, 59),
        status: TaskStatus.done,
        completedAt: DateTime(2026, 11, 17, 20),
      ), // 지킴
      entry(4, DateTime(2026, 11, 17, 23, 59), status: TaskStatus.hidden),
      entry(5, DateTime(2026, 11, 20, 23, 59)), // 아직 마감 전
    ];
    expect(
      missedDeadlines(
        tasks,
        from: DateTime(2026, 11, 16),
        until: DateTime(2026, 11, 23),
        now: now,
      ),
      2,
    );
  });

  group('미루면 과부하(M-5·M-6)', () {
    DayLoad day(int d, int planned, {int limit = 240}) => DayLoad(
      date: DateTime(2026, 11, d),
      plannedMin: planned,
      limitMin: limit,
    );

    test('한도를 넘을 때만 바뀌는 숫자를 말하고, 빼기는 첫 말이 다르다', () {
      expect(
        overloadText(
          action: DeferAction.move,
          day: '목요일',
          plannedAfterMin: 270,
          limitMin: 240,
        ),
        '옮기면 목요일 계획이 4시간 30분이 돼요.',
      );
      expect(
        overloadText(
          action: DeferAction.remove,
          day: '내일',
          plannedAfterMin: 300,
          limitMin: 240,
        ),
        '빼면 내일 계획이 5시간이 돼요.',
      );
      expect(
        overloadText(
          action: DeferAction.move,
          day: '목요일',
          plannedAfterMin: 240,
          limitMin: 240,
        ),
        isNull,
      );
    });

    test('놓인 시간이 늘어 한도를 넘는 날 가운데 가장 이른 날을 고른다', () {
      final before = [day(16, 200), day(17, 250), day(18, 230), day(19, 100)];
      // 17일은 이미 넘던 날이고 줄었다. 18일과 19일은 늘어 넘는다.
      final after = [day(16, 200), day(17, 245), day(18, 260), day(19, 300)];
      expect(newOverload(before: before, after: after), day(18, 260));
      // 이미 넘던 날도 더 늘면 든다.
      expect(newOverload(before: before, after: [day(17, 280)]), day(17, 280));
      // 한도를 넘지 않거나 늘지 않으면 없다.
      expect(newOverload(before: before, after: before), isNull);
      expect(
        newOverload(before: before, after: [day(16, 240), day(17, 250)]),
        isNull,
      );
    });

    test('문구의 날은 날짜 말이다(하루 경계 04:00)', () {
      // 2026-11-13(금) 09:00에서 11-16(월)은 3일 뒤라 '월요일', 11-14(토)는 '내일'이다.
      final now = DateTime(2026, 11, 13, 9);
      String? text(List<DayLoad> after) => deferOverloadText(
        action: DeferAction.move,
        before: [day(14, 200), day(16, 200)],
        after: after,
        now: now,
        dayBoundaryMin: 240,
      );
      expect(text([day(14, 200), day(16, 270)]), '옮기면 월요일 계획이 4시간 30분이 돼요.');
      expect(text([day(14, 250), day(16, 200)]), '옮기면 내일 계획이 4시간 10분이 돼요.');
      expect(text([day(14, 200), day(16, 240)]), isNull);
    });
  });

  test('이번 주 진행 문구(M-1 셋째 문장)는 끝낸 것이 있을 때만 쓴다', () {
    expect(weekProgressText(listed: 6, done: 4), '이번 주 할 일 6개 가운데 4개를 끝냈어요.');
    expect(weekProgressText(listed: 6, done: 0), isNull);
    expect(weekProgressText(listed: 0, done: 0), isNull);
  });

  test('고정 문구는 40자 이내이고 쓰지 않을 표현이 없다(M-13, N-5)', () {
    final motivation = [
      comparisonText(
        records: [_week(5, 100, 72), _week(1, 100, 82)],
        thisMonday: _thisMonday,
        missedRecent: 0,
        missedBefore: 0,
      )!,
      '지난 4주 동안 놓친 마감이 없어요.',
      weekProgressText(listed: 6, done: 4)!,
      overloadText(
        action: DeferAction.move,
        day: '다음 주 목요일',
        plannedAfterMin: 270,
        limitMin: 240,
      )!,
      overloadText(
        action: DeferAction.remove,
        day: '12월 31일 (목)',
        plannedAfterMin: 630,
        limitMin: 240,
      )!,
    ];
    for (final text in motivation.skip(1)) {
      expect(copyProblems(text), isEmpty, reason: text);
    }
    // 비교 문장은 두 문장이라 문장마다 40자 이내다.
    for (final sentence in motivation.first.split('. ')) {
      expect(copyProblems(sentence), isEmpty, reason: sentence);
    }
    // 06 AI 비서의 고정 답도 쓰지 않을 표현이 없다.
    for (final text in [taskNotFoundText, lmsFieldsText, requiredRemoveText]) {
      expect(copyProblems(text, maxLength: 80), isEmpty, reason: text);
    }
    expect(copyProblems('성공적으로 추가했습니다!'), hasLength(2));
  });
}

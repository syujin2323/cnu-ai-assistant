import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/motivation.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:cnu_ai_assistant/domain/week_eve.dart';
import 'package:flutter_test/flutter_test.dart';

/// 16일이 월요일이다. 지금은 수요일(18일) 10시.
DateTime nov(int day, [int hour = 0]) => DateTime(2026, 11, day, hour);

final now = nov(18, 10);

TaskEntry entry(
  int id, {
  required DateTime due,
  int? estimateMin,
  TaskStatus status = TaskStatus.todo,
}) => TaskEntry(
  task: Task(
    id: id,
    title: '할 일 $id',
    kind: TaskKind.assignment,
    dueAt: due,
    dueTimeUnknown: false,
    status: status,
    estimateMin: estimateMin,
  ),
);

EveLoad? summarize(
  List<TaskEntry> tasks, {
  DateTime? at,
  Map<int, int> confirmed = const {},
}) => summarizeEve(
  tasks,
  now: at ?? now,
  dayBoundaryMin: 240,
  confirmedMinByTask: confirmed,
  config: PlannerConfig.from(const []),
);

void main() {
  test('마감이 2–6일 남은 놓지 않은 일이 없으면 장이 없다', () {
    expect(summarize([]), isNull);
    expect(
      summarize(
        [
          entry(1, due: nov(19, 18), estimateMin: 120), // 내일 마감
          entry(2, due: nov(25, 18), estimateMin: 120), // 7일 뒤
          entry(3, due: nov(21, 18), estimateMin: 60),
          entry(4, due: nov(21, 18), estimateMin: 60, status: TaskStatus.done),
        ],
        confirmed: {3: 60},
      ),
      isNull,
      reason: '다 놓은 일과 끝낸 일은 몰리지 않는다',
    );
  });

  test('가장 이른 마감일의 일을 모아 하루 분량을 10분 단위로 올린다', () {
    final load = summarize(
      [
        entry(1, due: nov(22, 18), estimateMin: 250),
        entry(2, due: nov(22, 23), estimateMin: 200),
        entry(3, due: nov(24, 18), estimateMin: 600),
      ],
      confirmed: {2: 40},
    );
    // 일요일 마감: 오늘(수)부터 전날(토)까지 4일, 250 + 160 = 410분 → 102.5분 → 110분.
    expect(load, (days: 4, pileMin: 410, shareMin: 110, overflowMin: 230));
    expect(eveCopy(load!, today: nov(18)), (
      fact: '미루면 토요일에 6시간 50분을 몰아서 해요',
      meaning: '나눠 하면 하루 1시간 50분이면 끝나요',
    ));
  });

  test('예상 시간을 모르는 일은 세지 않는다', () {
    final exam = TaskEntry(
      task: Task(
        id: 1,
        title: '시험',
        kind: TaskKind.exam,
        dueAt: nov(20, 18),
        dueTimeUnknown: false,
        status: TaskStatus.todo,
      ),
    );
    expect(summarize([exam]), isNull);
    expect(
      summarize([exam, entry(2, due: nov(22, 18), estimateMin: 60)])?.days,
      4,
    );
  });

  test('하루 경계 전 새벽에는 어제를 오늘로 보고 전날을 내일로 쓴다', () {
    // 19일 02:00은 논리적으로 18일이라 20일 마감은 2일 남았고 전날(19일)은 내일이다.
    final load = summarize([
      entry(1, due: nov(20, 18), estimateMin: 120),
    ], at: nov(19, 2));
    expect(load, (days: 2, pileMin: 120, shareMin: 60, overflowMin: 0));
    expect(eveCopy(load!, today: nov(18)).fact, '미루면 내일 2시간을 몰아서 해요');
  });

  test('전날이 모레면 모레로 쓰고, 하루 분량은 몰리는 시간을 넘지 않는다', () {
    final load = summarize([entry(1, due: nov(21, 18), estimateMin: 5)]);
    expect(load, (days: 3, pileMin: 5, shareMin: 5, overflowMin: 0));

    final eve = summarize([entry(1, due: nov(21, 0), estimateMin: 30)]);
    expect(eve?.days, 2, reason: '00:00 마감은 그 전날 24:00');
    expect(eveCopy(eve!, today: nov(18)), (
      fact: '미루면 내일 30분을 몰아서 해요',
      meaning: '나눠 하면 하루 20분이면 끝나요',
    ));
    final day3 = summarize([entry(1, due: nov(21, 18), estimateMin: 30)]);
    expect(eveCopy(day3!, today: nov(18)).fact, '미루면 모레 30분을 몰아서 해요');
  });

  test('전날이 다음 달이어도 요일로 쓰고, 문구는 문구 규칙을 지킨다', () {
    // 28일(토) 10시에 12월 3일(목) 마감이면 5일 남았고 전날은 12월 2일(수)이다.
    final load = summarize([
      entry(1, due: DateTime(2026, 12, 3, 18), estimateMin: 200),
    ], at: nov(28, 10));
    expect(load, (days: 5, pileMin: 200, shareMin: 40, overflowMin: 20));
    final copy = eveCopy(load!, today: nov(28));
    expect(copy.fact, '미루면 수요일에 3시간 20분을 몰아서 해요');
    for (final text in [copy.fact, copy.meaning]) {
      expect(copyProblems(text), isEmpty, reason: text);
    }
  });

  test('날마다 할 시간: 미룰 때는 전날에 다, 나눠 하면 다 채울 때까지 하루 분량', () {
    expect(eveDays((days: 4, pileMin: 410, shareMin: 110, overflowMin: 230)), [
      (postponeMin: 0, splitMin: 110),
      (postponeMin: 0, splitMin: 110),
      (postponeMin: 0, splitMin: 110),
      (postponeMin: 410, splitMin: 80),
    ]);
    expect(
      eveDays((days: 3, pileMin: 5, shareMin: 5, overflowMin: 0))
          .map((day) => day.splitMin),
      [5, 0, 0],
    );
  });
}

import 'package:cnu_ai_assistant/domain/estimate.dart';
import 'package:cnu_ai_assistant/domain/models/course.dart';
import 'package:cnu_ai_assistant/domain/models/entry_source.dart';
import 'package:cnu_ai_assistant/domain/models/rule.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/models/task_signals.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 12, 3, 9);
final noRules = PlannerConfig.from(const []);

TookRecord took(
  int actual, {
  int? said,
  int? courseId = 1,
  TaskKind kind = TaskKind.assignment,
  int daysAgo = 1,
}) => TookRecord(
  courseId: courseId,
  kind: kind,
  saidMin: said,
  actualMin: actual,
  at: now.subtract(Duration(days: daysAgo)),
);

TaskEntry entry({
  String title = '3주차 과제',
  TaskKind kind = TaskKind.assignment,
  int? said,
  bool exact = false,
  int? courseId = 1,
  int? spent,
  int? extra,
  int? partial,
  TaskLevel? difficulty,
  TaskSignals signals = TaskSignals.none,
}) => TaskEntry(
  task: Task(
    id: 50,
    title: title,
    kind: kind,
    dueTimeUnknown: false,
    status: TaskStatus.todo,
    courseId: courseId,
    estimateMin: said,
    estimateExact: exact,
    spentMin: spent,
    extraMin: extra,
    partialGoalMin: partial,
    difficulty: difficulty,
    source: EntrySource.manual,
  ),
  course: courseId == null ? null : Course(id: courseId, name: '자료구조'),
  signals: signals,
);

TaskSignals signalsOf(List<TookRecord> records) =>
    buildTaskSignals(levelDefaults: const [], records: records, now: now);

void main() {
  group('보정 계수', () {
    test('기획 검증 5번: 말한 2시간 기록 다섯 건의 가운데 비율 1.3을 곱해 2시간 40분이다', () {
      final signals = signalsOf([
        for (final actual in [144, 156, 156, 180, 132]) took(actual, said: 120),
      ]);
      expect(signals.factorTenths, 13);
      expect(signals.factorRecords, 5);
      final task = entry(said: 120, signals: signals);
      final estimate = estimateOf(task, noRules)!;
      expect(estimate.minutes, 160);
      expect(estimateBasisText(task, estimate), '말한 2시간 × 평소 1.3배');
    });

    test('기록이 3건보다 적으면 1.0이다', () {
      final signals = signalsOf([took(240, said: 120), took(240, said: 120)]);
      expect(signals.factorTenths, 10);
      final task = entry(said: 120, signals: signals);
      final estimate = estimateOf(task, noRules)!;
      expect(estimate.minutes, 120);
      expect(estimateBasisText(task, estimate), isNull);
    });

    test('0.8–2.0으로 자르고 최근 10건만 본다', () {
      expect(
        signalsOf([for (var i = 0; i < 3; i++) took(600, said: 60)])
            .factorTenths,
        20,
      );
      expect(
        signalsOf([for (var i = 0; i < 3; i++) took(10, said: 60)])
            .factorTenths,
        8,
      );
      final signals = signalsOf([
        for (var i = 0; i < 10; i++) took(60, said: 60, daysAgo: i + 1),
        for (var i = 0; i < 5; i++) took(120, said: 60, daysAgo: 50 + i),
      ]);
      expect(signals.factorTenths, 10);
      expect(signals.factorRecords, 10);
    });

    test('말하지 않은 할 일과 1년 지난 기록은 계수에 넣지 않는다', () {
      final signals = signalsOf([
        for (var i = 0; i < 3; i++) took(120),
        for (var i = 0; i < 3; i++) took(120, said: 60, daysAgo: 400),
      ]);
      expect(signals.factorRecords, 0);
      expect(signals.factorTenths, 10);
    });

    test("'말한 값으로 두기'면 곱하지 않는다", () {
      final signals = signalsOf([
        for (var i = 0; i < 3; i++) took(90, said: 60),
      ]);
      final task = entry(said: 60, exact: true, signals: signals);
      expect(estimateOf(task, noRules)!.minutes, 60);
    });

    test('곱한 값은 10분 단위이고 600분을 넘지 않는다', () {
      final signals = signalsOf([
        for (var i = 0; i < 3; i++) took(200, said: 100),
      ]);
      expect(
        estimateOf(entry(said: 400, signals: signals), noRules)!.minutes,
        600,
      );
      expect(
        estimateOf(entry(said: 35, signals: signals), noRules)!.minutes,
        70,
      );
    });
  });

  group('순서', () {
    final rule = PlannerConfig.from([
      Rule(
        id: 1,
        kind: RuleKind.estimate,
        params: const RuleParams(
          courseId: 1,
          taskKind: TaskKind.assignment,
          minutes: 90,
        ),
        active: true,
        source: EntrySource.manual,
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    final history = signalsOf([took(80), took(70), took(100)]);

    test('말한 값 → 내 규칙 → 기록 → 기본표', () {
      expect(estimateOf(entry(said: 45, signals: history), rule)!.minutes, 45);

      final byRule = entry(signals: history);
      final ruled = estimateOf(byRule, rule)!;
      expect(ruled.minutes, 90);
      expect(ruled.basis, isA<RuleBasis>());
      expect(estimateBasisText(byRule, ruled), '내 규칙: 자료구조 과제 1시간 30분');

      final byHistory = entry(signals: history);
      final recorded = estimateOf(byHistory, noRules)!;
      expect(recorded.minutes, 80);
      expect(
        estimateBasisText(byHistory, recorded),
        '지난 자료구조 과제 3번의 가운데 값 1시간 20분',
      );

      final byKind = entry();
      final fallback = estimateOf(byKind, noRules)!;
      expect(fallback.minutes, 60);
      expect(estimateBasisText(byKind, fallback), '과제 · 난이도 보통 기본값 1시간');
    });

    test('기록은 같은 과목·종류의 120일 안 최근 5건이고, 튀는 값을 빼고 2건 이상일 때만 쓴다', () {
      expect(signalsOf([took(80)]).history, isEmpty);
      expect(signalsOf([took(80), took(80, daysAgo: 130)]).history, isEmpty);
      expect(signalsOf([took(80), took(80, courseId: 2)]).history, isEmpty);
      expect(signalsOf([took(80), took(80, courseId: null)]).history, isEmpty);
      // 가운데 값 80의 4배를 넘는 400은 뺀다.
      expect(signalsOf([took(60), took(80), took(100), took(400)]).history, {
        (1, TaskKind.assignment): const PairHistory(minutes: 80, count: 3),
      });
      // 최근 5건만: 오래된 600분 둘은 들지 않는다.
      expect(
        signalsOf([
          for (var i = 0; i < 5; i++) took(60, daysAgo: i + 1),
          took(600, daysAgo: 30),
          took(600, daysAgo: 31),
        ]).history[(1, TaskKind.assignment)],
        const PairHistory(minutes: 60, count: 5),
      );
    });

    test('기본표의 난이도 배수는 제목 낱말이나 사용자가 정한 난이도에만 곱한다', () {
      expect(estimateOf(entry(title: '설계 과제'), noRules)!.minutes, 120);
      expect(estimateOf(entry(title: '요약 정리'), noRules)!.minutes, 30);
      expect(
        estimateOf(entry(difficulty: TaskLevel.high), noRules)!.minutes,
        120,
      );
      // 퀴즈의 종류 기본 난이도는 낮음이지만 곱하지 않는다.
      expect(
        estimateOf(entry(kind: TaskKind.quiz, title: '퀴즈 3'), noRules)!.minutes,
        30,
      );
      final hard = entry(title: '설계 과제');
      expect(
        estimateBasisText(hard, estimateOf(hard, noRules)!),
        '과제 · 난이도 높음 기본값 2시간',
      );
    });

    test('시험·토론은 정하지 않으면 없고, 자료도 없다', () {
      expect(estimateOf(entry(kind: TaskKind.exam), noRules), isNull);
      expect(estimateOf(entry(kind: TaskKind.discussion), noRules), isNull);
      expect(estimateOf(entry(kind: TaskKind.material), noRules), isNull);
      expect(
        estimateOf(entry(kind: TaskKind.exam, said: 360), noRules)!.minutes,
        360,
      );
    });
  });

  group('남은 작업 시간', () {
    test('예상에 남은 시간 조정분을 더하고 한 만큼을 빼며 부분 목표로 자른다', () {
      expect(remainingFromEstimate(entry(said: 120, spent: 30), noRules), 90);
      expect(
        remainingFromEstimate(entry(said: 120, spent: 120, extra: 30), noRules),
        30,
      );
      expect(remainingFromEstimate(entry(said: 120, extra: -30), noRules), 90);
      expect(remainingFromEstimate(entry(said: 120, partial: 45), noRules), 45);
      expect(
        remainingFromEstimate(entry(kind: TaskKind.exam), noRules),
        isNull,
      );
    });
  });
}

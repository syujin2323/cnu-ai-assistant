import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/features/today/widgets/promise_slide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 16일이 월요일이다.
DateTime nov(int day, [int hour = 0]) => DateTime(2026, 11, day, hour);

/// 일정 [start]–[end]와 할 일 [taskTitle]이 [overlap]에서 겹치는 약속 그래프를 띄운다. 오늘은 16일이다. 폭은
/// 320pt 폰의 이번 주 돌아보기에서 그래프가 받는 192pt, 글자 배율은 2.0이다.
Future<void> _pump(
  WidgetTester tester, {
  required DateTime start,
  required DateTime end,
  bool allDay = false,
  required TimeSpan overlap,
  String taskTitle = '연결 리스트 구현',
}) async {
  final event = Event(
    id: 1,
    title: '동아리 모임',
    startAt: start,
    endAt: end,
    allDay: allDay,
    source: EventSource.manual,
  );
  final task = Task(
    id: 1,
    title: taskTitle,
    kind: TaskKind.assignment,
    dueAt: nov(22, 18),
    dueTimeUnknown: false,
    status: TaskStatus.todo,
    estimateMin: 150,
  );
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: 192,
                child: PromiseSlide(
                  promise: (
                    event: event,
                    task: TaskEntry(task: task),
                    eventDay: DateTime(start.year, start.month, start.day),
                    recommendDay: nov(16),
                    overlaps: [overlap],
                    overlapMin: overlap.minutes,
                    baseMin: 120,
                  ),
                  today: nov(16),
                  dayBoundaryMin: 240,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('시각 일정은 앞뒤 한 시간을 둔 시각 축이고 겹치는 시간과 두 제목을 쓴다', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      start: nov(19, 19),
      end: nov(19, 23),
      overlap: TimeSpan(nov(19, 21), nov(19, 23)),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('겹침 2시간'), findsOneWidget);
    expect(find.text('겹침 없음'), findsOneWidget);
    expect(find.text('동아리 모임'), findsOneWidget);
    expect(find.text('연결 리스트 구현'), findsOneWidget);
    // 자정에 끝나는 축은 24:00이다.
    expect([find.text('18:00'), find.text('24:00')], everyElement(findsOne));
    expect(
      find.bySemanticsLabel('18:00'),
      findsNothing,
      reason: '축 글자는 읽지 않는다',
    );
    semantics.dispose();
  });

  testWidgets('종일 일정은 날마다 한 칸이고 긴 제목은 한 줄로 줄인다', (tester) async {
    const long = '자료구조 연결 리스트 구현 과제 보고서와 발표 자료';
    await _pump(
      tester,
      start: nov(18),
      end: nov(20),
      allDay: true,
      overlap: TimeSpan(nov(18, 21), nov(18, 22)),
      taskTitle: long,
    );

    expect(tester.takeException(), isNull);
    expect([find.text('수'), find.text('목')], everyElement(findsOne));
    expect(find.text('금'), findsNothing);
    final title = tester.widget<Text>(find.text(long));
    expect((title.maxLines, title.overflow), (1, TextOverflow.ellipsis));
  });

  testWidgets('이미 시작한 여러 날 일정은 오늘부터 칸을 둔다', (tester) async {
    await _pump(
      tester,
      start: nov(15, 10),
      end: nov(17, 12),
      overlap: TimeSpan(nov(16, 21), nov(16, 22)),
    );

    expect(tester.takeException(), isNull);
    expect([find.text('오늘'), find.text('화')], everyElement(findsOne));
    expect(find.text('일'), findsNothing);
  });
}

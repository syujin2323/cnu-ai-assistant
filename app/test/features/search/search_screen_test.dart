// 검색 화면 테스트. docs/screens.md '상단 바'·'검색'.

import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/data/db/database.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/widgets/event_info_sheet.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/features/search/search_screen.dart';
import 'package:cnu_ai_assistant/features/tasks/widgets/task_sheet.dart';
import 'package:cnu_ai_assistant/features/today/today_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

DateTime at(int hour, [int minute = 0]) => DateTime(2026, 11, 16, hour, minute);

/// 과목 '자료구조'의 월요일 수업, 그 과목 과제, 개인 할 일, 일정 둘을 넣는다.
Future<void> seed(AppDatabase db) async {
  final courseId = await db
      .into(db.courses)
      .insert(CoursesCompanion.insert(name: '자료구조'));
  await db
      .into(db.classSlots)
      .insert(
        ClassSlotsCompanion.insert(
          courseId: courseId,
          weekday: DateTime.monday,
          startMin: 780,
          endMin: 840,
          online: false,
          source: SlotSource.manual,
        ),
      );
  await db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: '트리 구현 과제',
          kind: TaskKind.assignment,
          courseId: Value(courseId),
          dueAt: Value(DateTime(2026, 11, 20, 18)),
          dueTimeUnknown: false,
          status: TaskStatus.todo,
        ),
      );
  await db
      .into(db.tasks)
      .insert(
        TasksCompanion.insert(
          title: '세탁',
          kind: TaskKind.personal,
          dueTimeUnknown: false,
          status: TaskStatus.todo,
        ),
      );
  for (final (title, place, start) in [
    ('스터디', '도서관', at(19)),
    ('자료구조 스터디', null, DateTime(2026, 11, 18, 19)),
  ]) {
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            title: title,
            startAt: start,
            endAt: start.add(const Duration(hours: 1)),
            allDay: false,
            place: Value(place),
            source: EventSource.manual,
          ),
        );
  }
}

Future<TestApp> pumpSearch(WidgetTester tester) async {
  final app = await pumpTestApp(tester, now: at(11));
  await seed(app.db);
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip(AppStrings.openSearch));
  await tester.pumpAndSettle();
  return app;
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('상단 바의 검색 버튼은 검색 화면을 열고, 뒤로 가면 연 탭으로 돌아온다', (tester) async {
    final app = await pumpSearch(tester);

    expect(find.byType(SearchScreen), findsOneWidget);
    expect(app.router.state.uri.path, Routes.search);
    expect(find.text(SearchScreen.hint), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsNothing);
    expect(find.byType(TodayScreen), findsOneWidget);

    await app.dispose(tester);
  });

  testWidgets('검색어가 비면 과목 이름을 추천하고, 누르면 그 말로 찾는다', (tester) async {
    final app = await pumpSearch(tester);

    expect(find.text('추천 검색어'), findsOneWidget);
    await tester.tap(find.text('자료구조'));
    await tester.pumpAndSettle();

    // 과목 이름으로 과제를, 제목으로 일정을 찾는다.
    expect(find.text('할 일 1'), findsOneWidget);
    expect(find.text('트리 구현 과제'), findsOneWidget);
    expect(find.text('일정 1'), findsOneWidget);
    expect(find.text('자료구조 스터디'), findsOneWidget);
    expect(find.text('세탁'), findsNothing);

    await app.dispose(tester);
  });

  testWidgets('할 일을 누르면 할 일 시트, 일정을 누르면 일정 정보 시트를 연다', (tester) async {
    final app = await pumpSearch(tester);

    await type(tester, '세탁');
    // 검색 칸에도 같은 글자가 있으므로 결과 목록 안에서 찾는다.
    await tester.tap(
      find.descendant(of: find.byType(ListView), matching: find.text('세탁')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TaskSheet), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // 장소로도 찾는다.
    await type(tester, '도서관');
    expect(find.text('스터디'), findsOneWidget);
    await tester.tap(find.text('스터디'));
    await tester.pumpAndSettle();
    expect(find.byType(EventInfoSheet), findsOneWidget);

    await app.dispose(tester);
  });

  testWidgets('찾는 것이 없으면 알린다', (tester) async {
    final app = await pumpSearch(tester);

    await type(tester, '없는말');
    expect(find.text('찾는 일정이나 할 일이 없어요'), findsOneWidget);

    await app.dispose(tester);
  });
}

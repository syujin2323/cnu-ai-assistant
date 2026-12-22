// 08 월간의 달력. docs/screens.md '08 월간'.
//
// 이벤트만 보인다: 약속·행사 같은 일정, 종일 일정, 시험인 수업, 공휴일. 달의 주마다 일요일부터 토요일까지 칸을
// 만들고(기획안 시안), 날마다 일정 칩을, 공휴일에 붉은 날짜와 이름을 둔다. 같은 입력이면 늘 같은 결과다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/holidays.dart';
import 'package:cnu_ai_assistant/domain/models/class_exception.dart';
import 'package:cnu_ai_assistant/domain/models/event.dart';

/// 칸 안 일정 칩의 종류.
enum MonthChipKind { event, exam }

/// 칸 안 일정 칩 하나.
final class MonthChip {
  const MonthChip({required this.title, required this.kind});

  /// 일정 제목. 시험이면 '시험'.
  final String title;

  final MonthChipKind kind;

  @override
  bool operator ==(Object other) =>
      other is MonthChip && other.title == title && other.kind == kind;

  @override
  int get hashCode => Object.hash(title, kind);

  @override
  String toString() => 'MonthChip($title, ${kind.name})';
}

/// 달력의 한 칸.
final class MonthCell {
  const MonthCell({
    required this.date,
    required this.inMonth,
    required this.today,
    required this.selected,
    required this.chips,
    this.holiday,
  });

  /// 그날 0시.
  final DateTime date;

  /// 보는 달의 날이다(앞뒤 달의 날은 흐리게 씀).
  final bool inMonth;

  final bool today;
  final bool selected;

  /// 그날의 일정·종일 일정·시험. 종일 일정이 먼저이고 그다음은 시작 순서, 시험은 맨 뒤다.
  final List<MonthChip> chips;

  /// 일정·종일 일정·시험이 있다.
  bool get dot => chips.isNotEmpty;

  /// 공휴일 이름.
  final String? holiday;

  /// 날짜를 붉게 쓰는 날(일요일과 공휴일).
  bool get red => date.weekday == DateTime.sunday || holiday != null;
}

/// 08 월간의 달력.
final class MonthView {
  const MonthView({
    required this.month,
    required this.label,
    required this.weeks,
    required this.showToday,
  });

  /// 보는 달의 1일.
  final DateTime month;

  /// '2026년 11월'.
  final String label;

  /// 주마다 일곱 칸(일–토).
  final List<List<MonthCell>> weeks;

  /// 오늘이 든 달이 아니면 '오늘'을 둔다.
  final bool showToday;
}

/// 달력에 보이는 첫날([month]의 1일이 든 주의 일요일).
DateTime monthGridStart(DateTime month) {
  final first = DateTime(month.year, month.month);
  return DateTime(first.year, first.month, first.day - first.weekday % 7);
}

/// 달력에 보이는 마지막 날 다음 날([month]의 말일이 든 주의 토요일 다음 날 0시).
DateTime monthGridEnd(DateTime month) {
  final last = DateTime(month.year, month.month + 1, 0);
  return DateTime(last.year, last.month, last.day + (7 - last.weekday % 7));
}

/// [month](그 달의 아무 날)의 달력. [events]는 달력 범위의 일정, [exceptions]는 그 범위의 수업 예외다.
MonthView monthView({
  required DateTime month,
  required DateTime today,
  required DateTime selected,
  required List<Event> events,
  required List<ClassException> exceptions,
  required int dayBoundaryMin,
}) {
  final first = DateTime(month.year, month.month);
  final start = monthGridStart(first);
  final end = monthGridEnd(first);
  final byDay = <DateTime, List<(int, DateTime, MonthChip)>>{};
  void add(DateTime day, int order, DateTime start, MonthChip chip) =>
      (byDay[day] ??= []).add((order, start, chip));
  for (final event in events) {
    final chip = MonthChip(title: event.title, kind: MonthChipKind.event);
    if (event.allDay) {
      // 종일 일정의 끝은 마지막 날 다음 날 0시다.
      for (
        var day = DateTime(
          event.startAt.year,
          event.startAt.month,
          event.startAt.day,
        );
        day.isBefore(event.endAt);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        add(day, 0, event.startAt, chip);
      }
    } else {
      add(
        logicalDate(event.startAt, dayBoundaryMin: dayBoundaryMin),
        1,
        event.startAt,
        chip,
      );
    }
  }
  for (final exception in exceptions) {
    if (exception.kind != ClassExceptionKind.exam) continue;
    final day = DateTime.tryParse(exception.date);
    if (day == null) continue;
    final date = DateTime(day.year, day.month, day.day);
    add(date, 2, date, const MonthChip(title: '시험', kind: MonthChipKind.exam));
  }
  List<MonthChip> chipsOf(DateTime day) {
    final list = [...?byDay[day]]
      ..sort((a, b) {
        final order = a.$1.compareTo(b.$1);
        return order != 0 ? order : a.$2.compareTo(b.$2);
      });
    return [for (final (_, _, chip) in list) chip];
  }

  final weeks = <List<MonthCell>>[];
  for (
    var sunday = start;
    sunday.isBefore(end);
    sunday = DateTime(sunday.year, sunday.month, sunday.day + 7)
  ) {
    weeks.add([
      for (var i = 0; i < 7; i++)
        if (DateTime(sunday.year, sunday.month, sunday.day + i) case final d)
          MonthCell(
            date: d,
            inMonth: d.month == first.month,
            today: d == today,
            selected: d == selected,
            chips: chipsOf(d),
            holiday: holidayName(d),
          ),
    ]);
  }
  return MonthView(
    month: first,
    label: '${first.year}년 ${first.month}월',
    weeks: weeks,
    showToday: today.year != first.year || today.month != first.month,
  );
}

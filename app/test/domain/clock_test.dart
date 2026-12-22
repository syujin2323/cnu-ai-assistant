import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 기본 하루 경계(임시값 240 = 04:00). 기준 시각은 이 값에서 계산해 기본값이 바뀌어도 맞게 둔다.
  const boundary = Defaults.dayBoundaryMin;

  // 그날 0시에서 [minutes]분 지난 로컬 시각. 달력 계산이라 일광 절약 시간과 무관하다.
  DateTime minutesInto(int year, int month, int day, int minutes) =>
      DateTime(year, month, day, 0, minutes);

  group('logicalDate', () {
    test('하루 경계 1분 전은 전날이다', () {
      final at = minutesInto(2026, 10, 29, boundary - 1);
      expect(logicalDate(at, dayBoundaryMin: boundary), DateTime(2026, 10, 28));
    });

    test('하루 경계 정각부터는 그날이다', () {
      final at = minutesInto(2026, 10, 29, boundary);
      expect(logicalDate(at, dayBoundaryMin: boundary), DateTime(2026, 10, 29));
    });

    test('하루 경계 직전의 초·밀리초도 전날로 본다', () {
      final before = minutesInto(2026, 10, 29, boundary - 1);
      final at = before.copyWith(
        second: 59,
        millisecond: 999,
        microsecond: 999,
      );
      expect(logicalDate(at, dayBoundaryMin: boundary), DateTime(2026, 10, 28));
    });

    test('자정 직후 새벽은 전날의 연장이다', () {
      expect(
        logicalDate(DateTime(2026, 10, 29), dayBoundaryMin: boundary),
        DateTime(2026, 10, 28),
      );
    });

    test('밤 23:59는 그날이다', () {
      expect(
        logicalDate(DateTime(2026, 10, 29, 23, 59), dayBoundaryMin: boundary),
        DateTime(2026, 10, 29),
      );
    });

    test('달·해가 바뀌는 새벽과 윤년 2월 말도 전날로 넘긴다', () {
      expect(
        logicalDate(minutesInto(2026, 11, 1, 0), dayBoundaryMin: boundary),
        DateTime(2026, 10, 31),
      );
      expect(
        logicalDate(minutesInto(2027, 1, 1, 0), dayBoundaryMin: boundary),
        DateTime(2026, 12, 31),
      );
      expect(
        logicalDate(minutesInto(2028, 3, 1, 0), dayBoundaryMin: boundary),
        DateTime(2028, 2, 29),
      );
    });

    test('결과는 시각을 0으로 둔 로컬 날짜다', () {
      final result = logicalDate(
        DateTime(2026, 10, 29, 15, 42, 7, 8, 9),
        dayBoundaryMin: boundary,
      );
      expect(result, DateTime(2026, 10, 29));
      expect(result.isUtc, isFalse);
    });

    test('UTC로 받은 시각은 한국 시각으로 바꿔 계산한다', () {
      final noon = DateTime(2026, 10, 29, 12);
      expect(
        logicalDate(kstToUtc(noon), dayBoundaryMin: boundary),
        DateTime(2026, 10, 29),
      );
    });

    test('하루 경계가 0이면 달력 날짜와 같다', () {
      expect(
        logicalDate(DateTime(2026, 10, 29), dayBoundaryMin: 0),
        DateTime(2026, 10, 29),
      );
    });

    test('하루 경계가 하루 밖(0–1439 밖)이면 RangeError다', () {
      final at = DateTime(2026, 10, 29, 12);
      expect(() => logicalDate(at, dayBoundaryMin: -1), throwsRangeError);
      expect(() => logicalDate(at, dayBoundaryMin: 1440), throwsRangeError);
    });
  });

  group('logicalWeekStart', () {
    test('목요일이 속한 주는 그 주 월요일에 시작한다', () {
      // 2026-10-29는 목요일, 2026-10-26은 월요일이다.
      expect(
        logicalWeekStart(DateTime(2026, 10, 29, 12), dayBoundaryMin: boundary),
        DateTime(2026, 10, 26),
      );
    });

    test('월요일 하루 경계 전 새벽은 지난주에 속한다', () {
      final at = minutesInto(2026, 10, 26, boundary - 1);
      expect(
        logicalWeekStart(at, dayBoundaryMin: boundary),
        DateTime(2026, 10, 19),
      );
    });

    test('월요일 하루 경계부터는 그 주다', () {
      final at = minutesInto(2026, 10, 26, boundary);
      expect(
        logicalWeekStart(at, dayBoundaryMin: boundary),
        DateTime(2026, 10, 26),
      );
    });

    test('일요일 밤은 그 주 월요일에 시작한 주다', () {
      expect(
        logicalWeekStart(DateTime(2026, 11, 1, 23), dayBoundaryMin: boundary),
        DateTime(2026, 10, 26),
      );
    });
  });

  test('lastLogicalWeekStart는 논리적 주의 바로 앞 주 월요일이다', () {
    // 월요일 02:00은 하루 경계 전이라 아직 지난주이므로 그 앞 주다.
    expect(
      lastLogicalWeekStart(DateTime(2026, 10, 26, 2), dayBoundaryMin: boundary),
      DateTime(2026, 10, 12),
    );
    expect(
      lastLogicalWeekStart(DateTime(2026, 10, 26, 5), dayBoundaryMin: boundary),
      DateTime(2026, 10, 19),
    );
  });

  group('dayOffset', () {
    // 2026-10-12(월) 낮 12시.
    final now = DateTime(2026, 10, 12, 12);

    int offset(DateTime at, {DateTime? from}) =>
        dayOffset(at, now: from ?? now, dayBoundaryMin: boundary);

    test('오늘은 0, 내일은 1, 어제는 -1이고 시각은 보지 않는다', () {
      expect(offset(DateTime(2026, 10, 12, 9)), 0);
      expect(offset(DateTime(2026, 10, 12, 23, 59)), 0);
      expect(offset(DateTime(2026, 10, 13, 23, 59)), 1);
      expect(offset(DateTime(2026, 10, 11, 23, 59)), -1);
      expect(offset(DateTime(2026, 10, 5, 23, 59)), -7);
      expect(offset(DateTime(2026, 10, 19, 23, 59)), 7);
    });

    test('at의 하루 경계 전 새벽은 전날로 센다', () {
      expect(offset(minutesInto(2026, 10, 13, boundary - 1)), 0);
      expect(offset(minutesInto(2026, 10, 13, boundary)), 1);
      expect(offset(minutesInto(2026, 10, 12, boundary - 1)), -1);
    });

    test('now의 하루 경계 전 새벽도 전날로 센다', () {
      // 하루 경계 2시간 전(기본값이면 새벽 2시)의 논리적 오늘은 10월 12일이다.
      final dawn = minutesInto(2026, 10, 13, boundary - 120);
      expect(offset(DateTime(2026, 10, 13, 23, 59), from: dawn), 1);
      expect(offset(DateTime(2026, 10, 12, 23, 59), from: dawn), 0);
      final lastMinute = minutesInto(2026, 10, 13, boundary - 1);
      expect(offset(DateTime(2026, 10, 12, 23, 59), from: lastMinute), 0);
    });

    test('달·해가 바뀌어도 달력 일수로 센다', () {
      final newYearsEve = DateTime(2026, 12, 31, 12);
      expect(offset(DateTime(2027, 1, 2, 23, 59), from: newYearsEve), 2);
      expect(offset(DateTime(2026, 11, 1, 23, 59)), 20);
      expect(
        offset(DateTime(2026, 12, 31, 23, 59), from: DateTime(2027, 1, 1, 12)),
        -1,
      );
    });

    test('UTC로 받은 값도 한국 시각으로 바꿔 센다', () {
      // 앱의 로컬 값은 한국 시각이므로 그 순간의 UTC 값은 toUtc(기기 시간대)가 아니라 kstToUtc로 만든다.
      expect(offset(DateTime(2026, 10, 12, 23, 59), from: kstToUtc(now)), 0);
      expect(offset(kstToUtc(DateTime(2026, 10, 13, 23, 59))), 1);
    });

    test('하루 경계가 하루 밖(0–1439 밖)이면 RangeError다', () {
      expect(
        () => dayOffset(now, now: now, dayBoundaryMin: 1440),
        throwsRangeError,
      );
    });
  });

  group('isoDate', () {
    test('YYYY-MM-DD로 적고 한 자리 월·일은 0을 채운다', () {
      expect(isoDate(DateTime(2026, 3, 5)), '2026-03-05');
      expect(isoDate(DateTime(2026, 12, 31)), '2026-12-31');
    });

    test('시각은 보지 않는다', () {
      expect(isoDate(DateTime(2026, 10, 29, 23, 59, 59)), '2026-10-29');
    });

    test('logicalDate와 함께 쓰면 하루 경계 전 새벽은 전날 날짜가 된다', () {
      final at = minutesInto(2026, 10, 29, boundary - 1);
      expect(isoDate(logicalDate(at, dayBoundaryMin: boundary)), '2026-10-28');
      final after = minutesInto(2026, 10, 29, boundary);
      expect(
        isoDate(logicalDate(after, dayBoundaryMin: boundary)),
        '2026-10-29',
      );
    });
  });

  group('tryParseIsoDate', () {
    test('isoDate로 적은 날짜를 그날 0시로 되읽는다', () {
      final date = tryParseIsoDate('2026-10-29');
      expect(date, DateTime(2026, 10, 29));
      expect(isoDate(date!), '2026-10-29');
    });

    test('형식이 다르거나 없는 날짜면 null이다', () {
      for (final text in [
        '',
        '2026-1-5',
        '2026/10/29',
        '2026-10-29T00:00',
        '2026-02-30',
        '2026-13-01',
      ]) {
        expect(tryParseIsoDate(text), isNull, reason: text);
      }
    });
  });

  group('Clock', () {
    test('today는 지금이 속한 논리적 하루다', () {
      final clock = FixedClock(minutesInto(2026, 10, 29, boundary - 1));
      expect(clock.today(dayBoundaryMin: boundary), DateTime(2026, 10, 28));
    });

    test('기본 Clock은 기기 시간대와 관계없이 지금의 한국 시각을 로컬 값으로 준다', () {
      // docs/decisions.md 2026-11-14 '기기 시간대와 관계없이 한국 시각을 쓴다'. CI(UTC)와 개발 기기(KST)에서 함께 돈다.
      final before = DateTime.now().toUtc().add(const Duration(hours: 9));
      final now = const Clock().now();
      final after = DateTime.now().toUtc().add(const Duration(hours: 9));
      expect(now.isUtc, isFalse);
      DateTime asUtc(DateTime d) => DateTime.utc(
        d.year,
        d.month,
        d.day,
        d.hour,
        d.minute,
        d.second,
        d.millisecond,
        d.microsecond,
      );
      expect(asUtc(now).isBefore(asUtc(before)), isFalse);
      expect(asUtc(now).isAfter(asUtc(after)), isFalse);
    });
  });

  group('seoulWallClock·kstToUtc', () {
    test('실제 순간을 한국 시각의 로컬 값으로 바꾸고, 한국 시각을 그 순간의 UTC 값으로 되돌린다', () {
      final instant = DateTime.utc(2026, 10, 28, 23, 30, 15, 250, 7);
      final wall = seoulWallClock(instant);
      expect(wall.isUtc, isFalse);
      expect(wall, DateTime(2026, 10, 29, 8, 30, 15, 250, 7));
      expect(kstToUtc(wall), instant);
      expect(kstToUtc(wall).isUtc, isTrue);
      // UTC 값은 이미 순간이라 그대로 둔다.
      expect(kstToUtc(instant), same(instant));
    });

    test('날과 해를 넘는 시각도 바꾼다', () {
      expect(
        seoulWallClock(DateTime.utc(2026, 12, 31, 15)),
        DateTime(2027, 1, 1, 0),
      );
      expect(kstToUtc(DateTime(2027, 1, 1, 8)), DateTime.utc(2026, 12, 31, 23));
    });
  });

  group('UTC 값', () {
    // 오프셋을 붙여 읽은 값처럼 UTC로 들어온 순간도 한국 시각으로 본다. 08:00 KST = 전날 23:00 UTC.
    final eightKst = DateTime.utc(2026, 10, 28, 23);

    test('isoDate는 한국 시각의 날짜를 적는다', () {
      expect(isoDate(eightKst), '2026-10-29');
    });

    test('logicalDate·logicalWeekStart·dayOffset은 한국 시각으로 센다', () {
      expect(
        logicalDate(eightKst, dayBoundaryMin: boundary),
        DateTime(2026, 10, 29),
      );
      // 03:30 KST(= 18:30 UTC 전날)는 하루 경계 전이라 전날이다.
      expect(
        logicalDate(
          DateTime.utc(2026, 10, 28, 18, 30),
          dayBoundaryMin: boundary,
        ),
        DateTime(2026, 10, 28),
      );
      expect(
        logicalWeekStart(eightKst, dayBoundaryMin: boundary),
        DateTime(2026, 10, 26),
      );
      expect(
        dayOffset(
          eightKst,
          now: DateTime(2026, 10, 28, 12),
          dayBoundaryMin: boundary,
        ),
        1,
      );
    });
  });

  group('logicalDayStart·logicalDayEnd', () {
    test('그 날짜의 하루 경계부터 다음 날 하루 경계까지이고, 날짜의 시각은 보지 않는다', () {
      expect(
        logicalDayStart(DateTime(2026, 10, 31, 15), dayBoundaryMin: boundary),
        DateTime(2026, 10, 31, 4),
      );
      expect(
        logicalDayEnd(DateTime(2026, 10, 31, 15), dayBoundaryMin: boundary),
        DateTime(2026, 11, 1, 4),
      );
      expect(
        logicalDayEnd(DateTime(2026, 12, 31), dayBoundaryMin: 180),
        DateTime(2027, 1, 1, 3),
      );
      // 끝 시각은 다음 논리적 하루다.
      expect(
        logicalDate(
          logicalDayEnd(DateTime(2026, 10, 31), dayBoundaryMin: boundary),
          dayBoundaryMin: boundary,
        ),
        DateTime(2026, 11, 1),
      );
      expect(
        () => logicalDayStart(DateTime(2026, 10, 31), dayBoundaryMin: 1440),
        throwsRangeError,
      );
      expect(
        () => logicalDayEnd(DateTime(2026, 10, 31), dayBoundaryMin: -1),
        throwsRangeError,
      );
    });
  });
}

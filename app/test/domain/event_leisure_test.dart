// 일정이 여가인지 정하는 규칙 테스트.

import 'package:cnu_ai_assistant/domain/event_leisure.dart';
import 'package:cnu_ai_assistant/domain/models/event.dart';
import 'package:flutter_test/flutter_test.dart';

Event _event(String title, {bool? leisure}) => Event(
  id: 1,
  title: title,
  startAt: DateTime(2026, 11, 20, 18),
  endAt: DateTime(2026, 11, 20, 20),
  allDay: false,
  source: EventSource.manual,
  leisure: leisure,
);

void main() {
  test('고르지 않았으면 제목에 여가 낱말이 있을 때 여가다', () {
    expect(isLeisure(_event('동아리 정기 회의')), isTrue);
    expect(isLeisure(_event('고향 친구 약속')), isTrue);
    expect(isLeisure(_event('치과 예약')), isFalse);
  });

  test('고른 값이 있으면 제목 낱말보다 앞선다', () {
    expect(isLeisure(_event('치과 예약', leisure: true)), isTrue);
    expect(isLeisure(_event('동아리 정기 회의', leisure: false)), isFalse);
  });
}

import 'package:cnu_ai_assistant/domain/week_slides.dart';
import 'package:flutter_test/flutter_test.dart';

const weekend = WeekSlideKind.weekend;
const sleep = WeekSlideKind.sleep;
const eve = WeekSlideKind.eve;

void main() {
  test('무게는 잃는 양을 기준으로 나눈 비율이고, 기준이 없거나 잃는 것이 없으면 0이다', () {
    expect(slideWeight(lostMin: 300, baseMin: 1200), 0.25);
    expect(slideWeight(lostMin: 300, baseMin: 0), 0);
    expect(slideWeight(lostMin: -30, baseMin: 420), 0);
  });

  test('무게가 큰 장부터 두고, 같으면 명세 순서다', () {
    expect(
      orderSlides([
        (kind: weekend, weight: 0.2),
        (kind: sleep, weight: 0.5),
        (kind: eve, weight: 0.2),
      ]),
      [sleep, weekend, eve],
    );
    expect(orderSlides([(kind: eve, weight: 0), (kind: weekend, weight: 0)]), [
      weekend,
      eve,
    ]);
  });

  group('보일 장', () {
    test('보던 장이 남아 있으면 순서가 바뀌어도 그대로 둔다', () {
      expect(
        resolveSlide(
          before: [weekend, sleep, eve],
          after: [eve, sleep, weekend],
          current: sleep,
        ),
        sleep,
      );
    });

    test('보던 장이 빠지면 같은 순번의 장, 끝을 넘으면 마지막 장이다', () {
      expect(
        resolveSlide(
          before: [weekend, sleep, eve],
          after: [weekend, eve],
          current: sleep,
        ),
        eve,
      );
      expect(
        resolveSlide(
          before: [weekend, sleep, eve],
          after: [weekend, sleep],
          current: eve,
        ),
        sleep,
      );
    });

    test('보던 장이 없거나 앞 목록에도 없으면 첫 장이다', () {
      expect(
        resolveSlide(before: const [], after: [sleep, weekend], current: null),
        sleep,
      );
      expect(
        resolveSlide(before: [weekend], after: [sleep, weekend], current: eve),
        sleep,
      );
    });
  });
}

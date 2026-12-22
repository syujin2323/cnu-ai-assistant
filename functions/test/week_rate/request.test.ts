// /v1/week-rate 본문 검증과 받는 주 테스트. 값은 모두 합성 값이다.
import { describe, expect, it } from "vitest";

import {
  isAcceptedWeek,
  isWeekRateRequest,
} from "../../src/week_rate/request.js";

describe("isWeekRateRequest", () => {
  it("accepts a date and a whole percent, ignoring unknown fields", () => {
    expect(isWeekRateRequest({ week: "2026-12-07", percent: 0 })).toBe(true);
    expect(
      isWeekRateRequest({ week: "2026-12-07", percent: 100, later: true }),
    ).toBe(true);
  });

  it("rejects a body that does not match the schema", () => {
    const bodies: unknown[] = [
      { percent: 50 },
      { week: "2026-12-07" },
      { week: "2026-12-07", percent: 101 },
      { week: "2026-12-07", percent: 50.5 },
      { week: "2026-12-07", percent: "50" },
      { week: "2026-02-30", percent: 50 },
      { week: "2026-12-07T00:00", percent: 50 },
      null,
    ];
    for (const body of bodies) {
      expect(isWeekRateRequest(body), JSON.stringify(body)).toBe(false);
    }
  });
});

describe("isAcceptedWeek", () => {
  it("accepts Mondays from 21 days before today in Seoul up to today", () => {
    const now = new Date("2026-12-14T03:00:00Z"); // 2026-12-14(월) 12:00 KST
    const cases: [string, boolean][] = [
      ["2026-11-23", true], // 21일 전
      ["2026-12-14", true], // 오늘
      ["2026-11-16", false], // 28일 전
      ["2026-12-21", false], // 다음 주
      ["2026-12-08", false], // 화요일
    ];
    for (const [week, accepted] of cases) {
      expect(isAcceptedWeek(week, now), week).toBe(accepted);
    }
  });

  it("reads today on the Seoul calendar, not UTC", () => {
    // 2026-12-13 23:59 KST에는 12-14가 아직 오지 않았고, 00:00 KST(UTC로는 아직 12-13)에는 왔다.
    expect(isAcceptedWeek("2026-12-14", new Date("2026-12-13T14:59:00Z"))).toBe(
      false,
    );
    expect(isAcceptedWeek("2026-12-14", new Date("2026-12-13T15:00:00Z"))).toBe(
      true,
    );
  });
});

// GET /v1/week-rate(평균 읽기) 테스트. 앱 전체(요청 로그·오류 처리 포함)를 띄우고, 합계 읽기와 App Check 검증은
// 가짜로 바꾼다. 값은 모두 합성 값이다.
import { describe, expect, it } from "vitest";

import { createApp } from "../../src/app.js";
import type { AppCheckVerifier } from "../../src/http/app_check.js";
import type { RequestLogLine } from "../../src/http/request-log.js";
import { apiRoutes } from "../../src/routes.js";
import {
  averageOf,
  type WeekRateAverageConfig,
} from "../../src/week_rate/average.js";
import { totalsOf, type WeekRateTotals } from "../../src/week_rate/store.js";
import {
  unusedAgentDeps,
  unusedFeedbackDeps,
  unusedMetricsDeps,
  unusedParseDeps,
  unusedWeekRateDeps,
} from "../support/deps.js";
import { withServer } from "../support/server.js";

const NOW = new Date("2026-12-09T01:00:00Z"); // 2026-12-09(수) 10:00 KST
const WEEK = "2026-11-30"; // 지난주 월요일
const APP_CHECK = { "X-Firebase-AppCheck": "app-check-synthetic" };

async function get(
  options: {
    query?: string;
    totals?: WeekRateTotals;
    verifyAppCheck?: AppCheckVerifier;
    config?: Partial<WeekRateAverageConfig>;
    headers?: Record<string, string>;
  } = {},
) {
  const lines: RequestLogLine[] = [];
  const read: string[] = [];
  const app = createApp({
    log: (line) => lines.push(line),
    routes: apiRoutes({
      agent: unusedAgentDeps,
      parse: unusedParseDeps,
      metrics: unusedMetricsDeps,
      feedback: unusedFeedbackDeps,
      weekRate: unusedWeekRateDeps,
      weekRateAverage: {
        store: {
          totals: async (week) => {
            read.push(week);
            return options.totals ?? { users: 0, percentSum: 0 };
          },
        },
        verifyAppCheck: options.verifyAppCheck ?? (async () => true),
        config: () => ({
          minUsers: 20,
          enforceAppCheck: false,
          skipAppCheck: false,
          ...options.config,
        }),
        now: () => NOW,
      },
    }),
  });
  return withServer(app, async (base) => {
    const res = await fetch(
      `${base}/v1/week-rate?${options.query ?? `week=${WEEK}`}`,
      { headers: options.headers ?? APP_CHECK },
    );
    return {
      status: res.status,
      body: (await res.json()) as unknown,
      lines,
      read,
    };
  });
}

function errorCode(body: unknown): unknown {
  return (body as { error?: { code?: unknown } } | null)?.error?.code;
}

describe("averageOf", () => {
  it("answers only from the minimum number of reports", () => {
    expect(averageOf({ users: 19, percentSum: 1900 }, 20)).toBeNull();
    expect(averageOf({ users: 20, percentSum: 1300 }, 20)).toBe(65);
  });

  it("rounds half up and keeps the answer within 0–100", () => {
    expect(averageOf({ users: 2, percentSum: 129 }, 1)).toBe(65); // 64.5
    expect(averageOf({ users: 3, percentSum: 194 }, 1)).toBe(65); // 64.67
    expect(averageOf({ users: 1, percentSum: 250 }, 1)).toBe(100);
  });

  // WEEK_RATE_MIN_USERS를 0으로 잘못 두어도 보고가 없는 주를 0으로 나누지 않는다.
  it("never divides by zero", () => {
    expect(averageOf({ users: 0, percentSum: 0 }, 0)).toBeNull();
  });
});

describe("totalsOf", () => {
  it("reads a missing or damaged document as zero", () => {
    expect(totalsOf(undefined)).toEqual({ users: 0, percentSum: 0 });
    expect(totalsOf({ users: "3", percentSum: Number.NaN })).toEqual({
      users: 0,
      percentSum: 0,
    });
    expect(totalsOf({ users: 3, percentSum: 180 })).toEqual({
      users: 3,
      percentSum: 180,
    });
  });
});

describe("GET /v1/week-rate", () => {
  it("answers the week's average without an install token", async () => {
    const res = await get({ totals: { users: 40, percentSum: 2590 } });

    expect(res.status).toBe(200);
    expect(res.body).toEqual({ week: WEEK, average: 65 });
    expect(res.read).toEqual([WEEK]);
    expect(res.lines[0]).toMatchObject({ result: "ok", appCheck: "ok" });
  });

  it("answers null for a week with too few reports or none", async () => {
    for (const totals of [
      { users: 19, percentSum: 1520 },
      { users: 0, percentSum: 0 },
    ]) {
      const res = await get({ totals });
      expect(res.status, JSON.stringify(totals)).toBe(200);
      expect(res.body).toEqual({ week: WEEK, average: null });
    }
  });

  // 보내기(POST)와 달리 평균 읽기는 APP_CHECK_ENFORCE를 따른다.
  it("follows APP_CHECK_ENFORCE", async () => {
    const logged = await get({ verifyAppCheck: async () => false });
    expect(logged.status).toBe(200);
    expect(logged.lines[0]?.appCheck).toBe("invalid");

    const enforced = await get({
      verifyAppCheck: async () => false,
      config: { enforceAppCheck: true },
    });
    expect(enforced.status).toBe(401);
    expect(errorCode(enforced.body)).toBe("unauthorized");
    expect(enforced.read).toEqual([]);
  });

  it("rejects a query that does not name an accepted week", async () => {
    // 화요일, 21일보다 전, 다음 주, 달력에 없는 날, 같은 키 두 번, 키 없음. 주의 범위는 request.test.ts에서 본다.
    for (const query of [
      "week=2026-12-01",
      "week=2026-11-09",
      "week=2026-12-14",
      "week=2026-02-30",
      `week=${WEEK}&week=${WEEK}`,
      "",
    ]) {
      const res = await get({ query });
      expect(res.status, query).toBe(400);
      expect(errorCode(res.body)).toBe("invalid_request");
      expect(res.read).toEqual([]);
    }
  });
});

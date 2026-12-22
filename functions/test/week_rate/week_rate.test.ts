// POST /v1/week-rate 경로 테스트. 앱 전체(요청 로그·오류 처리 포함)를 띄우고, 합계 저장과 App Check 검증은
// 가짜로 바꾼다. 값은 모두 합성 값이다.
import { beforeEach, describe, expect, it, vi } from "vitest";

import { createApp } from "../../src/app.js";
import {
  adminAppCheckConsumingVerifier,
  type AppCheckVerifier,
} from "../../src/http/app_check.js";
import type { RequestLogLine } from "../../src/http/request-log.js";
import { apiRoutes } from "../../src/routes.js";
import type { WeekRateReport } from "../../src/week_rate/request.js";
import type { WeekRateDecision } from "../../src/week_rate/store.js";
import type {
  WeekRateConfig,
  WeekRateDeps,
} from "../../src/week_rate/week_rate.js";
import {
  unusedAgentDeps,
  unusedFeedbackDeps,
  unusedMetricsDeps,
  unusedParseDeps,
  unusedWeekRateAverageDeps,
} from "../support/deps.js";
import { withServer } from "../support/server.js";

// 한 번만 쓰는 토큰의 검증은 Admin SDK의 답(alreadyConsumed)만 바꿔 본다.
const verifyToken = vi.hoisted(() => vi.fn());
vi.mock("firebase-admin/app-check", () => ({
  getAppCheck: () => ({ verifyToken }),
}));

const NOW = new Date("2026-12-09T01:00:00Z"); // 2026-12-09(수) 10:00 KST
const APP_CHECK = { "X-Firebase-AppCheck": "app-check-synthetic" };
const BODY: WeekRateReport = { week: "2026-11-30", percent: 64 };

interface Harness {
  deps: WeekRateDeps;
  lines: RequestLogLine[];
  added: { report: WeekRateReport; now: Date; dailyLimit: number }[];
}

function harness(
  options: {
    verifyAppCheck?: AppCheckVerifier;
    config?: Partial<WeekRateConfig>;
    decision?: WeekRateDecision;
  } = {},
): Harness {
  const h: Harness = {
    lines: [],
    added: [],
    deps: undefined as unknown as WeekRateDeps,
  };
  h.deps = {
    store: {
      add: async (report, now, dailyLimit) => {
        const decision = options.decision ?? "ok";
        if (decision === "ok") h.added.push({ report, now, dailyLimit });
        return decision;
      },
    },
    verifyAppCheck: options.verifyAppCheck ?? (async () => true),
    config: () => ({
      dailyLimit: 5000,
      skipAppCheck: false,
      ...options.config,
    }),
    now: () => NOW,
  };
  return h;
}

async function post(
  h: Harness,
  body: unknown,
  headers: Record<string, string> = APP_CHECK,
) {
  const app = createApp({
    log: (line) => h.lines.push(line),
    routes: apiRoutes({
      agent: unusedAgentDeps,
      parse: unusedParseDeps,
      metrics: unusedMetricsDeps,
      feedback: unusedFeedbackDeps,
      weekRate: h.deps,
      weekRateAverage: unusedWeekRateAverageDeps,
    }),
  });
  return withServer(app, async (base) => {
    const res = await fetch(`${base}/v1/week-rate`, {
      method: "POST",
      headers: {
        "content-type": "application/json; charset=utf-8",
        ...headers,
      },
      body: JSON.stringify(body),
    });
    const text = await res.text();
    return {
      status: res.status,
      body: text === "" ? null : (JSON.parse(text) as unknown),
    };
  });
}

function errorCode(body: unknown): unknown {
  return (body as { error?: { code?: unknown } } | null)?.error?.code;
}

describe("POST /v1/week-rate", () => {
  beforeEach(() => verifyToken.mockReset());

  it("adds the rate to its week and answers 204 without an install token", async () => {
    const h = harness();

    const res = await post(h, { ...BODY, later: "ignored" });

    expect(res).toEqual({ status: 204, body: null });
    expect(h.added).toEqual([{ report: BODY, now: NOW, dailyLimit: 5000 }]);
    expect(h.lines[0]).toMatchObject({
      status: 204,
      result: "ok",
      appCheck: "ok",
    });
  });

  // 설정에는 강제를 끄는 값이 없다. APP_CHECK_ENFORCE가 false(기본)여도 이 경로는 늘 401이다.
  it("always rejects a failed App Check with 401, before reading the body", async () => {
    const cases = [
      { verify: async () => true, headers: {}, appCheck: "missing" },
      { verify: async () => false, headers: APP_CHECK, appCheck: "invalid" },
    ];
    for (const { verify, headers, appCheck } of cases) {
      const h = harness({ verifyAppCheck: verify });
      const res = await post(h, { week: "x" }, headers);
      expect(res.status, appCheck).toBe(401);
      expect(errorCode(res.body)).toBe("unauthorized");
      expect(h.added).toEqual([]);
      expect(h.lines[0]).toMatchObject({ result: "unauthorized", appCheck });
    }
  });

  it("consumes the token and rejects one already used", async () => {
    verifyToken
      .mockResolvedValueOnce({ alreadyConsumed: false })
      .mockResolvedValueOnce({ alreadyConsumed: true });
    const h = harness({ verifyAppCheck: adminAppCheckConsumingVerifier });

    expect((await post(h, BODY)).status).toBe(204);
    const replay = await post(h, BODY);

    expect(replay.status).toBe(401);
    expect(h.added).toHaveLength(1);
    expect(verifyToken).toHaveBeenCalledWith("app-check-synthetic", {
      consume: true,
    });
  });

  it("skips App Check in the emulator", async () => {
    const h = harness({
      verifyAppCheck: async () => false,
      config: { skipAppCheck: true },
    });

    const res = await post(h, BODY, {});

    expect(res.status).toBe(204);
    expect(h.lines[0]?.appCheck).toBeNull();
  });

  it("rejects a body off the schema or a week it does not accept", async () => {
    // 2026-12-01은 화요일이다. 주의 범위는 request.test.ts에서 본다.
    for (const body of [
      { ...BODY, percent: 101 },
      { ...BODY, week: "2026-12-01" },
    ]) {
      const h = harness();
      const res = await post(h, body);
      expect(res.status, JSON.stringify(body)).toBe(400);
      expect(errorCode(res.body)).toBe("invalid_request");
      expect(h.added).toEqual([]);
    }
  });

  it("answers 503 service_limit when the day's limit is reached", async () => {
    const h = harness({ decision: "service_limit" });

    const res = await post(h, BODY);

    expect(res.status).toBe(503);
    expect(errorCode(res.body)).toBe("service_limit");
    expect(h.added).toEqual([]);
  });
});

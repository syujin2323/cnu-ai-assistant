import { Timestamp, type Firestore } from "firebase-admin/firestore";
import { describe, expect, it } from "vitest";

import { usageExpireAt, type QuotaLimits } from "../../src/ai/quota.js";
import { createApp } from "../../src/app.js";
import { FirestoreFeedbackStore } from "../../src/feedback/store.js";
import type { RequestLogLine } from "../../src/http/request-log.js";
import { apiRoutes } from "../../src/routes.js";
import {
  unusedAgentDeps,
  unusedMetricsDeps,
  unusedParseDeps,
  unusedWeekRateAverageDeps,
  unusedWeekRateDeps,
} from "../support/deps.js";
import { withServer } from "../support/server.js";

type Ref = { path: string };
type Docs = Map<string, Record<string, unknown>>;

function fakeFirestore(docs: Docs) {
  return {
    collection: (name: string) => ({
      doc: (id: string): Ref => ({ path: `${name}/${id}` }),
    }),
    runTransaction: async <T>(
      fn: (tx: {
        getAll: (...refs: Ref[]) => Promise<unknown[]>;
        set: (ref: Ref, data: Record<string, unknown>) => void;
      }) => Promise<T>,
    ): Promise<T> => {
      const writes: Docs = new Map();
      const result = await fn({
        getAll: async (...refs) =>
          refs.map(({ path }) => ({
            exists: docs.has(path),
            data: () => docs.get(path),
          })),
        set: (ref, data) => writes.set(ref.path, data),
      });
      writes.forEach((data, path) => docs.set(path, data));
      return result;
    },
  };
}

const NOW = new Date("2026-11-30T01:00:00Z");
const TOKEN = "T".repeat(43);
const HEADERS = {
  "X-Firebase-AppCheck": "app-check-synthetic",
  "X-Install-Token": TOKEN,
};
const BODY = {
  id: "abcdefghijklmnopqrstuv",
  category: "bug",
  text: "합성 의견 문장입니다",
  appVersion: "0.1.0",
  platform: "ios",
};

async function post(
  body: unknown,
  options: {
    docs?: Docs;
    headers?: Record<string, string>;
    limits?: QuotaLimits;
    enforceAppCheck?: boolean;
  } = {},
) {
  const lines: RequestLogLine[] = [];
  const db = fakeFirestore(options.docs ?? new Map());
  const app = createApp({
    log: (line) => lines.push(line),
    routes: apiRoutes({
      agent: unusedAgentDeps,
      parse: unusedParseDeps,
      metrics: unusedMetricsDeps,
      feedback: {
        store: new FirestoreFeedbackStore(() => db as unknown as Firestore),
        verifyAppCheck: async () => false,
        config: () => ({
          limits: options.limits ?? { perInstall: 3, total: 300 },
          enforceAppCheck: options.enforceAppCheck ?? false,
          skipAppCheck: false,
        }),
        now: () => NOW,
      },
      weekRate: unusedWeekRateDeps,
      weekRateAverage: unusedWeekRateAverageDeps,
    }),
  });
  return withServer(app, async (base) => {
    const res = await fetch(`${base}/v1/feedback`, {
      method: "POST",
      headers: {
        "content-type": "application/json; charset=utf-8",
        ...(options.headers ?? HEADERS),
      },
      body: JSON.stringify(body),
    });
    const text = await res.text();
    const parsed = text === "" ? null : (JSON.parse(text) as unknown);
    const code = (parsed as { error?: { code?: unknown } } | null)?.error?.code;
    return { status: res.status, code, lines };
  });
}

describe("POST /v1/feedback", () => {
  it("stores the trimmed feedback for 90 days and counts the send", async () => {
    const docs: Docs = new Map();

    const res = await post(
      { ...BODY, text: `  ${BODY.text}  `, later: "ignored" },
      { docs },
    );

    const usage = {
      count: 1,
      expireAt: Timestamp.fromDate(usageExpireAt("2026-11-30")),
    };
    expect(res.status).toBe(204);
    expect(Object.fromEntries(docs)).toEqual({
      [`feedback/${BODY.id}`]: {
        category: "bug",
        text: BODY.text,
        appVersion: "0.1.0",
        platform: "ios",
        createdAt: Timestamp.fromDate(NOW),
        expireAt: Timestamp.fromDate(new Date("2027-02-28T01:00:00Z")),
      },
      "feedback_usage/2026-11-30": usage,
      [`feedback_usage/2026-11-30_${TOKEN}`]: usage,
    });
    expect(JSON.stringify(res.lines)).not.toContain(BODY.text);
  });

  it("answers a resend of a stored id without counting or overwriting", async () => {
    const docs: Docs = new Map();
    await post(BODY, { docs });

    const res = await post({ ...BODY, text: "다른 합성 문장" }, { docs });

    expect(res.status).toBe(204);
    expect(docs.get(`feedback/${BODY.id}`)?.text).toBe(BODY.text);
    expect(docs.get(`feedback_usage/2026-11-30_${TOKEN}`)?.count).toBe(1);
  });

  it("accepts 1000 code points including a multi-code-point emoji", async () => {
    const res = await post({ ...BODY, text: "👨‍👩‍👧" + "가".repeat(995) });

    expect(res.status).toBe(204);
  });

  it.each([
    ["a missing install token", { "X-Firebase-AppCheck": "synthetic" }, false],
    ["a failed App Check while enforced", HEADERS, true],
  ])("rejects %s with 401", async (_name, headers, enforceAppCheck) => {
    const docs: Docs = new Map();

    const res = await post(BODY, { docs, headers, enforceAppCheck });

    expect([res.status, res.code, docs.size]).toEqual([401, "unauthorized", 0]);
  });

  it.each([
    ["padded four characters", { text: "   abcd   " }],
    ["whitespace only", { text: "        " }],
    ["1001 code points", { text: "가".repeat(1001) }],
    ["a malformed id", { id: "short" }],
    ["a reserved document id", { id: "__aaaaaaaaaaaaaaaaaa__" }],
    ["an unknown category", { category: "praise" }],
    ["an unknown platform", { platform: "web" }],
    ["a malformed app version", { appVersion: "v1" }],
    ["a missing field", { platform: undefined }],
  ])("rejects %s with 400", async (_name, change) => {
    const docs: Docs = new Map();

    const res = await post({ ...BODY, ...change }, { docs });

    expect([res.status, res.code, docs.size]).toEqual([
      400,
      "invalid_request",
      0,
    ]);
  });

  it.each([
    ["install_limit", 429, { perInstall: 0, total: 300 }],
    ["service_limit", 503, { perInstall: 3, total: 0 }],
  ])("answers %s with %i and stores nothing", async (code, status, limits) => {
    const docs: Docs = new Map();

    const res = await post(BODY, { docs, limits });

    expect([res.status, res.code, docs.size]).toEqual([status, code, 0]);
  });
});

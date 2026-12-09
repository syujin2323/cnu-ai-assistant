// POST /v1/agent 경로 테스트. 앱 전체(요청 로그·오류 처리 포함)를 띄우고, 제공사·호출 한도·App Check 검증은
// 가짜로 바꾼다.
import { Ajv } from "ajv";
import { describe, expect, it } from "vitest";

import type { AgentConfig, AgentDeps } from "../../src/ai/agent/endpoint.js";
import {
  openState,
  sealState,
  stateKey,
  STATE_TTL_MS,
} from "../../src/ai/agent/state.js";
import { TOOLSET_VERSION } from "../../src/ai/agent/tools.js";
import {
  AgentInputError,
  type AgentStep,
  type AgentStepInput,
} from "../../src/ai/agent/types.js";
import { ProviderError } from "../../src/ai/provider.js";
import type { QuotaDecision } from "../../src/ai/quota.js";
import { createApp } from "../../src/app.js";
import type { RequestLogLine } from "../../src/http/request-log.js";
import { apiRoutes } from "../../src/routes.js";
import agentResponseSchema from "../../src/schema/agent_response.schema.json" with { type: "json" };
import {
  unusedFeedbackDeps,
  unusedMetricsDeps,
  unusedParseDeps,
  unusedWeekRateAverageDeps,
  unusedWeekRateDeps,
} from "../support/deps.js";
import { withServer } from "../support/server.js";

const INSTALL_TOKEN = "T".repeat(43);
const OTHER_TOKEN = "U".repeat(43);
const NOW = new Date("2026-10-12T01:30:00Z");
const KEY = stateKey("synthetic-secret-for-tests");
const USAGE = { inputTokens: 800, outputTokens: 150, cacheReadTokens: 3000 };
const CONTEXT = {
  today: "2026-10-12",
  weekday: "월",
  now: "10:30",
  courses: [{ name: "데이터구조" }],
};
const HISTORY = [
  { role: "user", content: [{ type: "text", text: "{}" }] },
  {
    role: "assistant",
    content: [{ type: "tool_use", id: "toolu_a", name: "get_tasks" }],
  },
];

const validResponse = new Ajv({ strict: false }).compile(agentResponseSchema);

interface Harness {
  deps: AgentDeps;
  lines: RequestLogLine[];
  steps: AgentStepInput[];
  quotaCalls: { token: string; countInstall: boolean | undefined }[];
}

function stepOf(input: AgentStepInput): AgentStep {
  return {
    history: [...input.history, { role: "assistant", content: [] }],
    text: "네, 필요하면 또 말해 주세요.",
    toolCalls: [],
    final: true,
    usage: USAGE,
  };
}

function harness(
  options: {
    step?: (input: AgentStepInput) => Promise<AgentStep>;
    quota?: QuotaDecision;
    config?: Partial<AgentConfig>;
  } = {},
): Harness {
  const h: Harness = {
    lines: [],
    steps: [],
    quotaCalls: [],
    deps: undefined as unknown as AgentDeps,
  };
  const step = options.step ?? (async (input) => stepOf(input));
  h.deps = {
    provider: () => ({
      step: async (input) => {
        h.steps.push(input);
        return step(input);
      },
    }),
    stateKey: () => KEY,
    quota: {
      take: async (token, _now, _limits, countInstall) => {
        h.quotaCalls.push({ token, countInstall });
        return options.quota ?? "ok";
      },
    },
    verifyAppCheck: async () => true,
    config: () => ({
      enabled: true,
      limits: { perInstall: 30, total: 400 },
      enforceAppCheck: false,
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
  path = "/v1/agent",
  token = INSTALL_TOKEN,
) {
  const app = createApp({
    log: (line) => h.lines.push(line),
    routes: apiRoutes({
      parse: unusedParseDeps,
      agent: h.deps,
      metrics: unusedMetricsDeps,
      feedback: unusedFeedbackDeps,
      weekRate: unusedWeekRateDeps,
      weekRateAverage: unusedWeekRateAverageDeps,
    }),
  });
  return withServer(app, async (base) => {
    const res = await fetch(`${base}${path}`, {
      method: "POST",
      headers: {
        "content-type": "application/json; charset=utf-8",
        "X-Install-Token": token,
        "X-Firebase-AppCheck": "app-check-synthetic",
      },
      body: JSON.stringify(body),
    });
    return { status: res.status, body: (await res.json()) as unknown };
  });
}

function errorCode(body: unknown): unknown {
  return (body as { error?: { code?: unknown } }).error?.code;
}

const SAY = { toolset: 1, results: [], text: "고마워", context: CONTEXT };

describe("POST /v1/agent", () => {
  it("스위치가 꺼져 있으면 없는 경로처럼 404이고 아무것도 부르지 않는다", async () => {
    const h = harness({ config: { enabled: false } });
    const res = await post(h, SAY);
    expect(res.status).toBe(404);
    expect(errorCode(res.body)).toBe("not_found");
    expect(h.quotaCalls).toEqual([]);
    expect(h.steps).toEqual([]);
  });

  it("새 말은 빈 대화로 시작하고, 설치별로 세며, 서명한 state를 돌려준다", async () => {
    const h = harness();
    const res = await post(h, SAY);

    expect(res.status).toBe(200);
    expect(validResponse(res.body)).toBe(true);
    const body = res.body as { state: string; text: string; final: boolean };
    expect(body.text).toBe("네, 필요하면 또 말해 주세요.");
    expect(body.final).toBe(true);
    expect(h.steps).toEqual([
      {
        history: [],
        turn: { results: [], text: "고마워", context: CONTEXT },
        toolset: 1,
      },
    ]);
    expect(h.quotaCalls).toEqual([
      { token: INSTALL_TOKEN, countInstall: true },
    ]);
    expect(openState(KEY, INSTALL_TOKEN, body.state, NOW)).toEqual({
      toolset: 1,
      history: [{ role: "assistant", content: [] }],
    });
    expect(h.lines).toEqual([
      expect.objectContaining({
        path: "/v1/agent",
        status: 200,
        result: "ok",
        inputTokens: 800,
      }),
    ]);
  });

  it("조회를 이어 가는 걸음은 state의 대화를 넘기고 전체만 센다", async () => {
    const h = harness();
    const state = sealState(KEY, INSTALL_TOKEN, 1, HISTORY, NOW);
    const res = await post(h, {
      state,
      toolset: 1,
      results: [{ id: "toolu_a", output: { tasks: [] } }],
    });

    expect(res.status).toBe(200);
    expect(h.steps[0]!.history).toEqual(HISTORY);
    expect(h.steps[0]!.turn).toEqual({
      results: [{ id: "toolu_a", output: { tasks: [] } }],
    });
    expect(h.quotaCalls).toEqual([
      { token: INSTALL_TOKEN, countInstall: false },
    ]);
  });

  it("앱이 아는 판과 대화를 시작한 판 가운데 낮은 판의 도구만 쓴다", async () => {
    const h = harness();
    await post(h, { ...SAY, toolset: 99 });
    expect(h.steps[0]!.toolset).toBe(TOOLSET_VERSION);
  });

  it("text와 context가 함께 오지 않거나 꼴이 틀리면 400이고 세지 않는다", async () => {
    for (const body of [
      { toolset: 1, results: [], text: "고마워" },
      { toolset: 1, results: [], context: CONTEXT },
      { toolset: 1, text: "고마워", context: CONTEXT },
      { ...SAY, text: "가".repeat(301) },
      { ...SAY, toolset: 0 },
    ]) {
      const h = harness();
      const res = await post(h, body);
      expect(res.status, JSON.stringify(body)).toBe(400);
      expect(errorCode(res.body)).toBe("invalid_request");
      expect(h.quotaCalls).toEqual([]);
    }
  });

  it("고친 state와 다른 설치의 state는 400 invalid_state, 지난 state는 409 state_expired다", async () => {
    const state = sealState(KEY, INSTALL_TOKEN, 1, HISTORY, NOW);
    const cases: [Record<string, unknown>, string, number, string][] = [
      [{ ...SAY, state: `${state}x` }, INSTALL_TOKEN, 400, "invalid_state"],
      [{ ...SAY, state }, OTHER_TOKEN, 400, "invalid_state"],
      [
        {
          ...SAY,
          state: sealState(
            KEY,
            INSTALL_TOKEN,
            1,
            HISTORY,
            new Date(NOW.getTime() - STATE_TTL_MS - 1),
          ),
        },
        INSTALL_TOKEN,
        409,
        "state_expired",
      ],
    ];
    for (const [body, token, status, code] of cases) {
      const h = harness();
      const res = await post(h, body, "/v1/agent", token);
      expect(res.status, code).toBe(status);
      expect(errorCode(res.body)).toBe(code);
      expect(h.quotaCalls).toEqual([]);
    }
  });

  it("대화와 맞지 않는 걸음은 400이고, 걸음이 너무 많으면 too_many_steps다", async () => {
    for (const [error, code] of [
      [new AgentInputError("missing_tool_result"), "invalid_request"],
      [new AgentInputError("too_many_steps"), "too_many_steps"],
    ] as const) {
      const h = harness({
        step: async () => {
          throw error;
        },
      });
      const res = await post(h, SAY);
      expect(res.status).toBe(400);
      expect(errorCode(res.body)).toBe(code);
    }
  });

  it("제공사 실패는 그 code의 503이다", async () => {
    const h = harness({
      step: async () => {
        throw new ProviderError("invalid_output", { usage: USAGE });
      },
    });
    const res = await post(h, SAY);
    expect(res.status).toBe(503);
    expect(errorCode(res.body)).toBe("invalid_output");
    expect(h.lines[0]).toEqual(
      expect.objectContaining({ result: "invalid_output", outputTokens: 150 }),
    );
  });

  it("한도에 걸리면 429·503이고 제공사를 부르지 않는다", async () => {
    for (const [decision, status] of [
      ["install_limit", 429],
      ["service_limit", 503],
    ] as const) {
      const h = harness({ quota: decision });
      const res = await post(h, SAY);
      expect(res.status).toBe(status);
      expect(errorCode(res.body)).toBe(decision);
      expect(h.steps).toEqual([]);
    }
  });

  it("설치 토큰이 없으면 401이다", async () => {
    const h = harness();
    const res = await post(h, SAY, "/v1/agent", "short");
    expect(res.status).toBe(401);
  });

  it("16KB를 넘는 본문도 /v1/agent는 받고 /v1/parse는 400이다", async () => {
    const big = {
      ...SAY,
      results: [],
      padding: "가".repeat(20 * 1024),
    };
    const h = harness();
    expect((await post(h, big)).status).toBe(200);
    const parse = await post(h, big, "/v1/parse");
    expect(parse.status).toBe(400);
    expect(errorCode(parse.body)).toBe("invalid_request");
  });
});

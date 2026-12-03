// POST /v1/agent: AI 비서 에이전트의 한 걸음(docs/architecture.md '앱과 서버 사이 약속 (API)').
//
// 순서: 스위치(AI_AGENT_ENABLED가 아니면 404 not_found, 앱은 /v1/parse를 씀) → 설치 토큰(401) → App Check →
// 요청 본문 검증(400) → state 확인(서명·설치가 틀리면 400 invalid_state, 30분이 지났으면 409 state_expired) →
// 걸음과 대화가 맞는지(400) → 호출 한도(학생이 새로 말한 걸음만 설치별로 세고, 모든 걸음을 전체로 셈. 429·503) →
// 제공사 호출(503). 대화는 저장하지 않고 서명한 state로 돌려준다. 요청 본문은 저장하거나 로그에 남기지 않는다.
import type { RequestHandler } from "express";

import {
  checkAppCheck,
  type AppCheckConfig,
  type AppCheckVerifier,
} from "../../http/app_check.js";
import { HttpError } from "../../http/errors.js";
import { noteError, noteUsage } from "../../http/request-log.js";
import { installTokenOf } from "../parse.js";
import { ProviderError } from "../provider.js";
import type { QuotaLimits, QuotaStore } from "../quota.js";
import { isAgentRequest } from "../validate.js";
import { openState, sealState, StateError } from "./state.js";
import { TOOLSET_VERSION } from "./tools.js";
import {
  AgentInputError,
  type AgentContext,
  type AgentHistory,
  type AgentProvider,
  type AgentToolCall,
  type ToolResult,
} from "./types.js";

export interface AgentConfig extends AppCheckConfig {
  limits: QuotaLimits;
  /** 서버 설정값 AI_AGENT_ENABLED. */
  enabled: boolean;
}

export interface AgentDeps {
  provider: () => AgentProvider;
  /** state 서명 키(state.ts stateKey). */
  stateKey: () => Buffer;
  quota: QuotaStore;
  verifyAppCheck: AppCheckVerifier;
  config: () => AgentConfig;
  now?: () => Date;
}

interface AgentRequestBody {
  state?: string;
  toolset: number;
  results: ToolResult[];
  text?: string;
  context?: AgentContext;
}

/** 응답 본문. 앱·서버 약속은 schema/agent_response.schema.json이다. */
export interface AgentResponseBody {
  state: string;
  text: string;
  toolCalls: AgentToolCall[];
  final: boolean;
}

export function agentHandler(deps: AgentDeps): RequestHandler {
  const now = deps.now ?? (() => new Date());
  return async (req, res) => {
    const config = deps.config();
    if (!config.enabled) {
      throw new HttpError(404, "not_found", "Not found.");
    }
    const installToken = installTokenOf(req);
    await checkAppCheck(req, res, deps.verifyAppCheck, config);
    if (!isAgentRequest(req.body)) {
      throw new HttpError(
        400,
        "invalid_request",
        "Request body does not match the schema.",
      );
    }
    const body = req.body as AgentRequestBody;
    const started = now();
    let history: AgentHistory = [];
    // 앱이 아는 판보다 새 도구는 내려 주지 않는다. 대화 도중에 앱이 바뀌어도 처음 판을 쓴다.
    let toolset = Math.min(body.toolset, TOOLSET_VERSION);
    if (body.state !== undefined) {
      try {
        const opened = openState(
          deps.stateKey(),
          installToken,
          body.state,
          started,
        );
        history = opened.history;
        toolset = Math.min(toolset, opened.toolset);
      } catch (error) {
        if (!(error instanceof StateError)) throw error;
        if (error.code === "state_expired") {
          throw new HttpError(409, "state_expired", "Conversation expired.");
        }
        throw new HttpError(400, "invalid_state", "State is not valid.");
      }
    }
    const turn = {
      results: body.results.map((r) => ({ id: r.id, output: r.output })),
      ...(body.text !== undefined
        ? {
            text: body.text,
            ...(body.context !== undefined
              ? {
                  context: {
                    today: body.context.today,
                    weekday: body.context.weekday,
                    now: body.context.now,
                    courses: body.context.courses.map((c) => ({
                      name: c.name,
                    })),
                  },
                }
              : {}),
          }
        : {}),
    };
    const startsSentence = body.text !== undefined;
    const decision = await deps.quota.take(
      installToken,
      started,
      config.limits,
      startsSentence,
    );
    if (decision === "install_limit") {
      throw new HttpError(
        429,
        "install_limit",
        "Daily AI limit for this install reached.",
      );
    }
    if (decision === "service_limit") {
      throw new HttpError(503, "service_limit", "Daily AI limit reached.");
    }
    try {
      const step = await deps.provider().step({ history, turn, toolset });
      noteUsage(res, step.usage);
      const response: AgentResponseBody = {
        state: sealState(
          deps.stateKey(),
          installToken,
          toolset,
          step.history,
          now(),
        ),
        text: step.text,
        toolCalls: step.toolCalls,
        final: step.final,
      };
      res.json(response);
    } catch (error) {
      if (error instanceof AgentInputError) {
        // 대화와 맞지 않는 요청. 걸음이 너무 많은 것만 따로 알리고 나머지는 앱의 잘못이라 invalid_request다.
        throw error.code === "too_many_steps"
          ? new HttpError(
              400,
              "too_many_steps",
              "Too many steps for one sentence.",
            )
          : new HttpError(
              400,
              "invalid_request",
              `Request does not fit the conversation: ${error.code}.`,
            );
      }
      if (!(error instanceof ProviderError)) throw error;
      if (error.usage !== undefined) noteUsage(res, error.usage);
      if (error.cause !== undefined) noteError(res, error.cause);
      throw new HttpError(503, error.code, "AI provider did not answer.");
    }
  };
}

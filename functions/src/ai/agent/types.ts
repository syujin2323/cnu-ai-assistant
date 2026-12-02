// AI 비서 에이전트의 한 걸음(docs/decisions.md 2026-12-03 'AI 비서를 도구를 쓰는 에이전트로 바꾼다').
//
// 루프는 폰이 돈다. 서버는 요청 한 번에 제공사를 한 번 부르고, 그때까지의 대화(제공사 메시지)를 [AgentHistory]로
// 돌려준다. /v1/agent는 이것을 서명한 state에 담아 앱에 주고 다음 요청에서 그대로 받는다(앱은 열어 보지 않음).
import type { TokenUsage } from "../../http/request-log.js";
import type { ParseResult } from "../types.js";

/** 새 문장을 말할 때 함께 보내는 앱의 상황. /v1/parse 요청의 같은 이름 필드와 같다. */
export interface AgentContext {
  /** 오늘 날짜(YYYY-MM-DD, 한국 시간). */
  today: string;
  /** 오늘 요일(월–일). */
  weekday: string;
  /** 지금 시각(HH:mm). */
  now: string;
  courses: { name: string }[];
}

/** 앞 응답의 도구 호출 하나에 대한 폰의 결과. */
export interface ToolResult {
  /** 그 도구 호출의 id. */
  id: string;
  /**
   * 조회 결과, 또는 제안·표시 도구면 학생이 한 일({ status: "saved" | "edited" | "cancelled" | "ignored" }). 조회와 함께
   * 부른 제안은 그 걸음에서 { status: "pending" }이다.
   */
  output: unknown;
}

/**
 * 한 걸음의 입력. 앞 응답에 도구 호출이 있으면 [results]가 그 호출마다 하나씩이다. 학생이 새로 말했으면 [text]와
 * [context]가 함께 온다. 제안·표시 도구의 결과가 빠졌으면 "ignored"로 채운다. 조회만 이어 가는 걸음에는 [text]가
 * 없고 앞 응답의 모든 호출에 결과가 있어야 한다.
 */
export interface AgentTurn {
  results: ToolResult[];
  text?: string;
  context?: AgentContext;
}

/** 제공사 메시지 목록. 서버만 만들고 읽는다(앱에는 서명한 state로만 감). */
export type AgentHistory = unknown[];

/** 모델이 부른 도구 하나. */
export interface AgentToolCall {
  id: string;
  name: string;
  input: Record<string, unknown>;
  /** propose면 input.result를 앱·서버 약속의 꼴(/v1/parse 응답)로 바꾼 것. */
  parse?: ParseResult;
}

export interface AgentStepInput {
  history: AgentHistory;
  turn: AgentTurn;
  /** 앱이 아는 도구 묶음 판(tools.ts TOOLSET_VERSION). */
  toolset: number;
}

export interface AgentStep {
  /** 이번 응답까지 더한 대화. */
  history: AgentHistory;
  /** 모델이 학생에게 한 말. 도구를 부른 응답이면 늘 빈 문자열이다(서버가 버림). */
  text: string;
  toolCalls: AgentToolCall[];
  /**
   * 조회 도구 호출이 없으면 true다. 이때 폰은 이 차례의 글과 카드를 보이고 학생의 다음 말을 기다린다. false면 폰은
   * 모든 호출에 결과를 붙여 바로 다음 걸음을 부른다. 같은 응답의 제안·표시 도구는 { status: "pending" }으로 답하고
   * 들고 있다가, 이 차례가 끝날 때 뒤 걸음의 제안과 함께 확인 카드 하나로 보인다(답변 C-8).
   */
  final: boolean;
  usage: TokenUsage;
}

/** 학생의 말 한 번에 부를 수 있는 걸음 수. 마지막 걸음에서는 도구를 쓰지 않고 말로 답하게 한다. */
export const AGENT_STEPS_PER_TURN = 4;

/** 제공사에 보내는 최근 대화 차례 수(지금 말 포함, 답변 C-11). */
export const AGENT_TURNS_SENT = 6;

/** 요청이 대화와 맞지 않을 때의 종류. /v1/agent에서 400이 된다. */
export type AgentInputErrorCode =
  | "missing_text"
  | "missing_context"
  | "unknown_tool_result"
  | "missing_tool_result"
  | "too_many_steps"
  | "invalid_history";

export class AgentInputError extends Error {
  readonly code: AgentInputErrorCode;

  constructor(code: AgentInputErrorCode) {
    super(code);
    this.name = "AgentInputError";
    this.code = code;
  }
}

/** 에이전트 한 걸음을 부르는 제공사 어댑터. 실패는 ProviderError나 AgentInputError로 던진다. */
export interface AgentProvider {
  step(input: AgentStepInput): Promise<AgentStep>;
}

// Claude 제공사 어댑터(docs/architecture.md '제공사 호출 규칙'). @anthropic-ai/sdk는 이 파일에서만 import한다.
//
// 모델은 Claude Sonnet 5.5다(docs/decisions.md 2026-11-15 'AI 모델은 Claude Sonnet 5.5로 시작한다'). 생각하기는
// between_tools로 끄고(Sonnet 5.5는 disabled를 400으로 거부), effort는 low, 출력은 구조화 출력으로 받는다. 거부에
// 대비해 서버 쪽 fallbacks("default")를 켠다. 제공사 요청에는 프롬프트와 호출 옵션만 보내고 설치 토큰·IP·기기
// 정보는 붙이지 않는다.
import Anthropic from "@anthropic-ai/sdk";
import type {
  BetaContentBlockParam,
  BetaMessage,
  BetaMessageParam,
  MessageCreateParamsNonStreaming,
} from "@anthropic-ai/sdk/resources/beta/messages/messages";

import type { TokenUsage } from "../http/request-log.js";
import {
  lenientSchema,
  normalizeToolInput,
  roleOf,
  toolsFor,
} from "./agent/tools.js";
import {
  AGENT_STEPS_PER_TURN,
  AGENT_TURNS_SENT,
  AgentInputError,
  type AgentContext,
  type AgentProvider,
  type AgentStep,
  type AgentStepInput,
  type AgentToolCall,
  type AgentTurn,
} from "./agent/types.js";
import { fromProviderOutput } from "./convert.js";
import { AGENT_SYSTEM_PROMPT } from "./prompts/agent.js";
import { PARSE_SYSTEM_PROMPT } from "./prompts/parse.js";
import {
  ProviderError,
  type AiProvider,
  type ParseOutcome,
} from "./provider.js";
import type { ParseInput } from "./types.js";
import {
  isParseResult,
  isProviderOutput,
  providerOutputSchema,
} from "./validate.js";

export const CLAUDE_MODEL = "claude-sonnet-5-5";

/** parse 응답의 최대 토큰. */
export const PARSE_MAX_TOKENS = 1024;

/** 제공사 호출 한 번의 시간 상한(밀리초). 넘으면 503 provider_error이고 다시 시도하지 않는다. */
export const PROVIDER_TIMEOUT_MS = 4000;

/** 서버 쪽 fallbacks의 베타 헤더. */
export const FALLBACK_BETA = "server-side-fallback-2026-07-01";

/** 메시지 하나를 만드는 함수. 실제로는 SDK의 client.beta.messages.create이고 테스트가 바꾼다. */
export type CreateMessage = (
  params: MessageCreateParamsNonStreaming,
  options?: { timeout?: number },
) => Promise<BetaMessage>;

/** 응답을 받을 때마다 부르는 함수. 평가 스크립트가 비용을 셀 때 쓴다. */
export type MessageObserver = (message: BetaMessage) => void;

/**
 * 에이전트 걸음 한 번의 시간 상한(밀리초). 조회 뒤의 걸음은 생각하기가 켜져 parse보다 길다. 앱은 학생의 말 한 번에
 * 8초를 넘기면 실패 안내를 보인다(답변 C-12).
 */
export const AGENT_TIMEOUT_MS = 7000;

/** user 메시지에 넣는 요일 표의 범위(오늘에서 며칠 전부터 며칠 뒤까지). */
export const CALENDAR_DAYS_BEFORE = 7;
export const CALENDAR_DAYS_AFTER = 42;

const DAY_MS = 24 * 60 * 60 * 1000;
const WEEKDAY_NAMES = ["일", "월", "화", "수", "목", "금", "토"] as const;

/**
 * [today](YYYY-MM-DD) 앞뒤 날짜마다 요일(월–일). 모델이 날짜에서 요일을 계산하다 틀리는 일이 있어(평가 세트),
 * 계산하지 않고 찾게 한다. 요청마다 달라 시스템 프롬프트가 아니라 user 메시지에 넣는다.
 */
export function calendarAround(today: string): Record<string, string> {
  const base = Date.parse(`${today}T00:00:00Z`);
  const calendar: Record<string, string> = {};
  for (
    let offset = -CALENDAR_DAYS_BEFORE;
    offset <= CALENDAR_DAYS_AFTER;
    offset++
  ) {
    const day = new Date(base + offset * DAY_MS);
    calendar[day.toISOString().slice(0, 10)] = WEEKDAY_NAMES[day.getUTCDay()]!;
  }
  return calendar;
}

/** /v1/parse 요청을 Claude 요청 본문으로 만든다. */
export function buildParseRequest(
  input: ParseInput,
): MessageCreateParamsNonStreaming {
  const user = {
    // 고쳐 말하기가 아닐 때의 본문은 예전과 같게 둔다(previous 키를 넣지 않음).
    ...(input.previous !== undefined && input.previous.length > 0
      ? {
          previous: input.previous,
          ...(input.question !== undefined ? { question: input.question } : {}),
        }
      : {}),
    text: input.text,
    today: input.today,
    weekday: input.weekday,
    now: input.now,
    courses: input.courses.map((course) => ({ name: course.name })),
    calendar: calendarAround(input.today),
  };
  return {
    model: CLAUDE_MODEL,
    max_tokens: PARSE_MAX_TOKENS,
    betas: [FALLBACK_BETA],
    fallbacks: "default",
    thinking: { type: "between_tools" },
    output_config: {
      effort: "low",
      format: { type: "json_schema", schema: providerOutputSchema },
    },
    system: [
      {
        type: "text",
        text: PARSE_SYSTEM_PROMPT,
        cache_control: { type: "ephemeral" },
      },
    ],
    messages: [{ role: "user", content: JSON.stringify(user) }],
  };
}

/** 에이전트 응답 한 번의 최대 토큰. */
export const AGENT_MAX_TOKENS = 2048;

/** 학생이 새로 말한 user 메시지의 본문(JSON 글 블록). */
export function agentUserText(text: string, context: AgentContext): string {
  return JSON.stringify({
    text,
    today: context.today,
    weekday: context.weekday,
    now: context.now,
    courses: context.courses.map((course) => ({ name: course.name })),
    calendar: calendarAround(context.today),
  });
}

function blocksOf(message: BetaMessageParam): BetaContentBlockParam[] {
  return typeof message.content === "string"
    ? [{ type: "text", text: message.content }]
    : (message.content as BetaContentBlockParam[]);
}

/** 학생이 새로 말한 user 메시지인지(글 블록이 있음). 도구 결과만 담은 user 메시지는 아니다. */
function startsTurn(message: BetaMessageParam): boolean {
  return (
    message.role === "user" &&
    blocksOf(message).some((block) => block.type === "text")
  );
}

/**
 * 새 문장을 시작할 때 이력을 줄인다. 최근 [AGENT_TURNS_SENT]차례(지금 말 포함)만 남기고, 남긴 첫 메시지의 도구
 * 결과(지운 응답의 호출에 대한 것)를 빼며, 끝난 차례의 생각 블록을 지운다. 생각 블록은 그 차례의 도구 루프 안에서만
 * 필요하고, 남겨 두면 앞을 잘라낸 대화에서 제공사의 이력 검사에 걸릴 수 있다.
 */
export function trimForNewTurn(
  messages: BetaMessageParam[],
): BetaMessageParam[] {
  const starts = messages.flatMap((message, index) =>
    startsTurn(message) ? [index] : [],
  );
  let kept = messages;
  if (starts.length > AGENT_TURNS_SENT) {
    kept = messages.slice(starts[starts.length - AGENT_TURNS_SENT]);
    const first = kept[0]!;
    kept = [
      {
        role: "user",
        content: blocksOf(first).filter(
          (block) => block.type !== "tool_result",
        ),
      },
      ...kept.slice(1),
    ];
  }
  const last = kept.length - 1;
  return kept.map((message, index) => {
    if (message.role !== "assistant" || index === last) return message;
    const blocks = blocksOf(message);
    const stripped = blocks.filter(
      (block) =>
        block.type !== "thinking" && block.type !== "redacted_thinking",
    );
    return stripped.length === 0 || stripped.length === blocks.length
      ? message
      : { role: "assistant", content: stripped };
  });
}

/** 마지막 assistant 메시지가 부른 도구의 id(답을 기다리는 호출). */
function pendingCalls(history: BetaMessageParam[]): string[] {
  const last = history.at(-1);
  if (last === undefined || last.role !== "assistant") return [];
  return blocksOf(last).flatMap((block) =>
    block.type === "tool_use" ? [block.id] : [],
  );
}

/** 이력에 [turn]을 더한 메시지 목록. 대화와 맞지 않으면 [AgentInputError]를 던진다. */
export function nextMessages(
  history: BetaMessageParam[],
  turn: AgentTurn,
): BetaMessageParam[] {
  if (history.length > 0 && history.at(-1)!.role !== "assistant") {
    throw new AgentInputError("invalid_history");
  }
  const pending = pendingCalls(history);
  const outputs = new Map(turn.results.map((r) => [r.id, r.output]));
  for (const id of outputs.keys()) {
    if (!pending.includes(id)) throw new AgentInputError("unknown_tool_result");
  }
  if (turn.text === undefined) {
    // 조회를 이어 가는 걸음. 모든 호출에 결과가 있어야 한다.
    if (pending.length === 0) throw new AgentInputError("missing_text");
    if (outputs.size !== pending.length) {
      throw new AgentInputError("missing_tool_result");
    }
  } else if (turn.context === undefined) {
    throw new AgentInputError("missing_context");
  }
  const blocks: BetaContentBlockParam[] = pending.map((id) => ({
    type: "tool_result",
    tool_use_id: id,
    content: JSON.stringify(outputs.get(id) ?? { status: "ignored" }),
  }));
  if (turn.text !== undefined) {
    blocks.push({
      type: "text",
      text: agentUserText(turn.text, turn.context!),
    });
  }
  const messages: BetaMessageParam[] = [
    ...history,
    { role: "user", content: blocks },
  ];
  return turn.text === undefined ? messages : trimForNewTurn(messages);
}

/** 지금 차례(마지막으로 학생이 말한 뒤)에 이미 부른 걸음 수. */
export function stepsInTurn(messages: BetaMessageParam[]): number {
  let steps = 0;
  for (let i = messages.length - 1; i >= 0; i--) {
    if (startsTurn(messages[i]!)) return steps;
    if (messages[i]!.role === "assistant") steps++;
  }
  return steps;
}

/** 지금 차례를 시작한 user 메시지의 상황(과목 이름 확인에 씀). */
function turnContextOf(messages: BetaMessageParam[]): AgentContext | null {
  for (let i = messages.length - 1; i >= 0; i--) {
    const message = messages[i]!;
    if (!startsTurn(message)) continue;
    const block = blocksOf(message).find((b) => b.type === "text");
    try {
      const parsed = JSON.parse(block!.type === "text" ? block!.text : "");
      return Array.isArray(parsed.courses) ? (parsed as AgentContext) : null;
    } catch {
      return null;
    }
  }
  return null;
}

/** 에이전트 한 걸음의 Claude 요청 본문. 마지막 걸음이면 도구를 쓰지 않게 한다. */
export function buildAgentRequest(
  messages: BetaMessageParam[],
  toolset: number,
): MessageCreateParamsNonStreaming {
  const lastStep = stepsInTurn(messages) >= AGENT_STEPS_PER_TURN - 1;
  return {
    model: CLAUDE_MODEL,
    max_tokens: AGENT_MAX_TOKENS,
    betas: [FALLBACK_BETA],
    fallbacks: "default",
    thinking: { type: "between_tools" },
    output_config: { effort: "low" },
    // 도구·시스템 프롬프트(아래 블록)와 지난 대화(자동 캐시, 마지막 블록까지)를 캐시한다.
    cache_control: { type: "ephemeral" },
    system: [
      {
        type: "text",
        text: AGENT_SYSTEM_PROMPT,
        cache_control: { type: "ephemeral" },
      },
    ],
    tools: toolsFor(toolset).map((tool) => ({
      name: tool.name,
      description: tool.description,
      input_schema: lenientSchema(tool.input_schema) as {
        type: "object";
        [key: string]: unknown;
      },
    })),
    tool_choice: lastStep ? { type: "none" } : { type: "auto" },
    messages,
  };
}

/** 응답의 토큰 사용량. 캐시에서 읽은 토큰이 없으면 0이다. */
export function usageOf(message: BetaMessage): TokenUsage {
  return {
    inputTokens: message.usage.input_tokens,
    outputTokens: message.usage.output_tokens,
    cacheReadTokens: message.usage.cache_read_input_tokens ?? 0,
  };
}

/** Claude로 문장을 해석하는 어댑터. */
export class ClaudeProvider implements AiProvider, AgentProvider {
  constructor(private readonly create: CreateMessage) {}

  /** 실제 SDK 클라이언트로 만든다. 시간 상한 4초, SDK의 다시 시도는 하지 않는다. */
  static withApiKey(apiKey: string, observe?: MessageObserver): ClaudeProvider {
    const client = new Anthropic({
      apiKey,
      timeout: PROVIDER_TIMEOUT_MS,
      maxRetries: 0,
    });
    return new ClaudeProvider(async (params, options) => {
      const message = await client.beta.messages.create(params, options);
      observe?.(message);
      return message;
    });
  }

  /**
   * SDK의 기본 자격 증명(ANTHROPIC_API_KEY, ANTHROPIC_AUTH_TOKEN, ant auth login 프로필 순)으로 만든다. 평가
   * 스크립트가 쓰고, 배포된 함수는 [withApiKey]로 Secret Manager의 키를 쓴다.
   */
  static fromEnvironment(observe?: MessageObserver): ClaudeProvider {
    const client = new Anthropic({
      timeout: PROVIDER_TIMEOUT_MS,
      maxRetries: 0,
    });
    return new ClaudeProvider(async (params, options) => {
      const message = await client.beta.messages.create(params, options);
      observe?.(message);
      return message;
    });
  }

  async parse(input: ParseInput): Promise<ParseOutcome> {
    let message: BetaMessage;
    try {
      message = await this.create(buildParseRequest(input));
    } catch (error) {
      throw new ProviderError("provider_error", { cause: error });
    }
    const usage = usageOf(message);
    if (message.stop_reason === "refusal") {
      throw new ProviderError("refusal", { usage });
    }
    if (message.stop_reason !== "end_turn") {
      // max_tokens 등. 출력이 끝나지 않아 스키마를 따른다고 볼 수 없다.
      throw new ProviderError("invalid_output", { usage });
    }
    const texts = message.content.filter((block) => block.type === "text");
    if (texts.length !== 1) {
      throw new ProviderError("invalid_output", { usage });
    }
    let output: unknown;
    try {
      output = JSON.parse(texts[0]!.text);
    } catch (error) {
      throw new ProviderError("invalid_output", { cause: error, usage });
    }
    if (!isProviderOutput(output)) {
      throw new ProviderError("invalid_output", { usage });
    }
    const courses = new Set(input.courses.map((course) => course.name));
    const result = fromProviderOutput(output, courses);
    if (!isParseResult(result)) {
      throw new ProviderError("invalid_output", { usage });
    }
    return { result, usage };
  }

  async step(input: AgentStepInput): Promise<AgentStep> {
    const history = input.history as BetaMessageParam[];
    const messages = nextMessages(history, input.turn);
    if (stepsInTurn(messages) >= AGENT_STEPS_PER_TURN) {
      throw new AgentInputError("too_many_steps");
    }
    let message: BetaMessage;
    try {
      message = await this.create(buildAgentRequest(messages, input.toolset), {
        timeout: AGENT_TIMEOUT_MS,
      });
    } catch (error) {
      throw new ProviderError("provider_error", { cause: error });
    }
    const usage = usageOf(message);
    if (message.stop_reason === "refusal") {
      throw new ProviderError("refusal", { usage });
    }
    if (
      message.stop_reason !== "end_turn" &&
      message.stop_reason !== "tool_use"
    ) {
      throw new ProviderError("invalid_output", { usage });
    }
    const courses = new Set(
      (turnContextOf(messages)?.courses ?? []).map((course) => course.name),
    );
    const known = new Set(toolsFor(input.toolset).map((tool) => tool.name));
    const texts: string[] = [];
    const toolCalls: AgentToolCall[] = [];
    for (const block of message.content) {
      if (block.type === "text") {
        texts.push(block.text);
      } else if (block.type === "tool_use") {
        if (!known.has(block.name)) {
          throw new ProviderError("invalid_output", { usage });
        }
        const call = toolCallOf(block.id, block.name, block.input, courses);
        if (call === null) throw new ProviderError("invalid_output", { usage });
        toolCalls.push(call);
      }
    }
    // 도구를 부른 응답의 글은 버린다. 모델이 해석 과정을 글로 쓰는 일이 있고(평가), 제안은 카드가 말한다.
    const text = toolCalls.length > 0 ? "" : texts.join("").trim();
    if (text.length === 0 && toolCalls.length === 0) {
      throw new ProviderError("invalid_output", { usage });
    }
    return {
      history: [
        ...messages,
        {
          role: "assistant",
          content: message.content as BetaContentBlockParam[],
        },
      ],
      text,
      toolCalls,
      final: toolCalls.every((call) => roleOf(call.name) !== "lookup"),
      usage,
    };
  }
}

/**
 * 응답의 도구 호출 하나. 빠진 키를 빈 값으로 채운 입력을 담고, propose면 result를 /v1/parse 응답 꼴로 바꿔
 * [AgentToolCall.parse]에 담는다. 입력이 그 도구의 스키마에 맞지 않으면 null이다.
 */
export function toolCallOf(
  id: string,
  name: string,
  input: unknown,
  courses: ReadonlySet<string>,
): AgentToolCall | null {
  const record = normalizeToolInput(name, input);
  if (record === null) return null;
  if (name !== "propose") return { id, name, input: record };
  if (!isProviderOutput(record.result)) return null;
  const parse = fromProviderOutput(record.result, courses);
  if (!isParseResult(parse)) return null;
  return { id, name, input: record, parse };
}

// AI 비서 에이전트 한 걸음(ClaudeProvider.step)과 도구·프롬프트 테스트. 네트워크 없이 SDK 호출을 가짜로 바꾼다.
import { Ajv } from "ajv";
import type {
  BetaMessage,
  BetaMessageParam,
  MessageCreateParamsNonStreaming,
} from "@anthropic-ai/sdk/resources/beta/messages/messages";
import { describe, expect, it } from "vitest";

import {
  AGENT_TOOLS,
  lenientSchema,
  normalizeToolInput,
  roleOf,
  toolsFor,
} from "../../src/ai/agent/tools.js";
import {
  AGENT_STEPS_PER_TURN,
  AGENT_TURNS_SENT,
  AgentInputError,
  type AgentContext,
  type AgentHistory,
  type AgentStep,
  type AgentTurn,
} from "../../src/ai/agent/types.js";
import {
  AGENT_MAX_TOKENS,
  AGENT_TIMEOUT_MS,
  buildAgentRequest,
  ClaudeProvider,
  CLAUDE_MODEL,
  FALLBACK_BETA,
  nextMessages,
  stepsInTurn,
  trimForNewTurn,
} from "../../src/ai/claude.js";
import { toProviderOutput } from "../../src/ai/convert.js";
import {
  AGENT_SYSTEM_PROMPT,
  ALL_KEYS_LINE,
  parsePromptSection,
} from "../../src/ai/prompts/agent.js";
import { ProviderError } from "../../src/ai/provider.js";
import { loadSamples, SAMPLE_COURSES } from "../support/samples.js";

const samples = loadSamples();

const CONTEXT: AgentContext = {
  today: "2026-10-12",
  weekday: "월",
  now: "10:30",
  courses: [...SAMPLE_COURSES].map((name) => ({ name })),
};

function say(text: string): AgentTurn {
  return { results: [], text, context: CONTEXT };
}

function message(content: unknown[], stopReason = "end_turn"): BetaMessage {
  return {
    id: "msg_synthetic",
    type: "message",
    role: "assistant",
    model: CLAUDE_MODEL,
    content,
    stop_reason: stopReason,
    stop_sequence: null,
    usage: {
      input_tokens: 800,
      output_tokens: 120,
      cache_read_input_tokens: 3000,
      cache_creation_input_tokens: 0,
    },
  } as unknown as BetaMessage;
}

const text = (value: string) => ({ type: "text", text: value });
const TASKS_IN = { from: "", to: "", course: "", include_done: false };
const TASKS_LINEAR = { ...TASKS_IN, course: "선형대수" };

const toolUse = (id: string, name: string, input: unknown) => ({
  type: "tool_use",
  id,
  name,
  input,
});

function proposeInput(sample: string) {
  return {
    result: toProviderOutput(samples.get(sample)!),
    importance: "",
    difficulty: "high",
    urgent: false,
  };
}

/** 응답을 차례로 돌려주는 가짜 제공사. */
function scripted(...responses: (BetaMessage | Error)[]) {
  const requests: MessageCreateParamsNonStreaming[] = [];
  const timeouts: (number | undefined)[] = [];
  const provider = new ClaudeProvider(async (params, options) => {
    requests.push(structuredClone(params));
    timeouts.push(options?.timeout);
    const next = responses.shift();
    if (next === undefined) throw new Error("no more responses");
    if (next instanceof Error) throw next;
    return next;
  });
  return { provider, requests, timeouts };
}

async function stepError(
  run: () => Promise<AgentStep>,
): Promise<ProviderError | AgentInputError> {
  try {
    await run();
  } catch (error) {
    if (error instanceof ProviderError || error instanceof AgentInputError) {
      return error;
    }
    throw error;
  }
  throw new Error("step did not fail");
}

describe("도구", () => {
  it("이름이 겹치지 않고 모두 엄격 스키마의 규칙(모든 필드 필수, 추가 필드 없음)을 따른다", () => {
    const names = AGENT_TOOLS.map((tool) => tool.name);
    expect(new Set(names).size).toBe(names.length);
    for (const tool of AGENT_TOOLS) {
      const schema = tool.input_schema as {
        type: string;
        additionalProperties: boolean;
        required: string[];
        properties: Record<string, unknown>;
      };
      expect(schema.type, tool.name).toBe("object");
      expect(schema.additionalProperties, tool.name).toBe(false);
      expect([...schema.required].sort(), tool.name).toEqual(
        Object.keys(schema.properties).sort(),
      );
    }
  });

  it("엄격 스키마로 바꿀 때를 생각해 받지 않는 키(maxItems, 1보다 큰 minItems)를 쓰지 않는다", () => {
    const json = JSON.stringify(AGENT_TOOLS.map((tool) => tool.input_schema));
    expect(json).not.toContain('"maxItems"');
    expect(json).not.toMatch(/"minItems":\s*([2-9]|\d{2,})/);
  });

  it("도구 입력 스키마는 모두 컴파일되고 propose는 parse 출력 예시를 받는다", () => {
    const ajv = new Ajv({ strict: false });
    for (const tool of AGENT_TOOLS) ajv.compile(tool.input_schema);
    const propose = ajv.compile(
      AGENT_TOOLS.find((tool) => tool.name === "propose")!.input_schema,
    );
    for (const [name, sample] of samples) {
      const input = {
        result: toProviderOutput(sample),
        importance: "",
        difficulty: "",
        urgent: false,
      };
      expect(propose(input), name).toBe(true);
    }
    expect(
      propose({ result: {}, importance: "", difficulty: "", urgent: false }),
    ).toBe(false);
  });

  it("빠진 키를 빈 값으로 채우고 완전한 스키마로 검증한다", () => {
    expect(normalizeToolInput("get_tasks", { course: "선형대수" })).toEqual({
      from: "",
      to: "",
      course: "선형대수",
      include_done: false,
    });
    // 정수 칸은 채우지 않는다.
    expect(normalizeToolInput("propose_task_done", {})).toBeNull();
    expect(normalizeToolInput("propose_task_done", { task_id: 7 })).toEqual({
      task_id: 7,
      actual_minutes: "",
    });
    // 모르는 키, 꼴이 다른 값, 모르는 도구는 거른다.
    expect(normalizeToolInput("get_tasks", { title: "과제" })).toBeNull();
    expect(normalizeToolInput("get_tasks", { from: 3 })).toBeNull();
    expect(normalizeToolInput("plan_week", {})).toBeNull();
  });

  it("propose는 intent만 쓴 result도 parse 출력의 빈 값으로 채운다", () => {
    const sample = samples.get("other")!;
    const filled = normalizeToolInput("propose", {
      result: { intent: "other" },
    });
    expect(filled).toEqual({
      result: toProviderOutput(sample),
      importance: "",
      difficulty: "",
      urgent: false,
    });
    const item = normalizeToolInput("propose", {
      result: {
        intent: "create_event",
        items: [{ kind: "event", title: "스터디", date: "2026-10-13" }],
      },
    })!;
    const items = (item.result as { items: Record<string, unknown>[] }).items;
    expect(items[0]!.start).toBe("");
    expect(items[0]!.repeat).toEqual({ freq: "", byDay: [] });
  });

  it("제공사에 보내는 꼴에는 required가 없다", () => {
    for (const tool of AGENT_TOOLS) {
      expect(JSON.stringify(lenientSchema(tool.input_schema))).not.toContain(
        '"required"',
      );
    }
  });

  it("판보다 새 도구는 내려 주지 않는다", () => {
    expect(toolsFor(0)).toEqual([]);
    expect(toolsFor(1).length).toBe(AGENT_TOOLS.length);
  });

  it("역할: 조회·제안·표시", () => {
    expect(roleOf("get_tasks")).toBe("lookup");
    expect(roleOf("propose_task_done")).toBe("propose");
    expect(roleOf("choose_task")).toBe("show");
    expect(roleOf("plan_week")).toBeUndefined();
  });
});

describe("프롬프트", () => {
  it("propose의 규칙은 parse 프롬프트의 절을 그대로 담는다", () => {
    const rules = parsePromptSection("# 출력의 공통 규칙", "# 되묻기");
    expect(rules).toContain("# 의도(intent)");
    expect(rules).toContain("# 규칙(set_rule)");
    expect(rules).not.toContain("# 되묻기");
    expect(AGENT_SYSTEM_PROMPT).toContain(
      rules.replace(/^# /gm, "## ").split("\n")[2]!,
    );
    expect(AGENT_SYSTEM_PROMPT).toContain("## 날짜");
  });

  it("모든 키를 쓰라는 parse의 줄을 빈 키를 빼라는 줄로 바꾼다", () => {
    expect(parsePromptSection("# 출력의 공통 규칙", "# 되묻기")).toContain(
      ALL_KEYS_LINE,
    );
    expect(AGENT_SYSTEM_PROMPT).not.toContain(ALL_KEYS_LINE);
    expect(AGENT_SYSTEM_PROMPT).toContain("키를 쓰지 않습니다");
  });

  it("답변 C-14·C-15의 말투와 못 하는 일의 답을 담는다", () => {
    expect(AGENT_SYSTEM_PROMPT).toContain("그건 아직 제가 못 해요.");
    expect(AGENT_SYSTEM_PROMPT).toContain("해요체로 한두 문장");
    expect(AGENT_SYSTEM_PROMPT).toContain(
      "LMS에서 온 할 일이라 제목과 마감은 바꿀 수 없어요.",
    );
    expect(AGENT_SYSTEM_PROMPT).not.toContain("챗봇");
  });

  it("없는 절을 자르려 하면 던진다", () => {
    expect(() => parsePromptSection("# 없는 절", "# 되묻기")).toThrow();
  });
});

describe("buildAgentRequest", () => {
  it("모델·도구·캐시·생각하기를 정해진 대로 보낸다", () => {
    const messages = nextMessages([], say("내일 3시 스터디"));
    const params = buildAgentRequest(messages, 1);
    expect(params.model).toBe(CLAUDE_MODEL);
    expect(params.max_tokens).toBe(AGENT_MAX_TOKENS);
    expect(params.betas).toEqual([FALLBACK_BETA]);
    expect(params.fallbacks).toBe("default");
    expect(params.thinking).toEqual({ type: "between_tools" });
    expect(params.output_config).toEqual({ effort: "low" });
    expect(params.cache_control).toEqual({ type: "ephemeral" });
    expect(params.system).toEqual([
      {
        type: "text",
        text: AGENT_SYSTEM_PROMPT,
        cache_control: { type: "ephemeral" },
      },
    ]);
    expect(params.tool_choice).toEqual({ type: "auto" });
    const tools = params.tools as { name: string; strict: boolean }[];
    expect(tools.map((tool) => tool.name)).toEqual(
      AGENT_TOOLS.map((tool) => tool.name),
    );
    // 엄격 도구는 쓰지 않고, 제공사에는 required를 뺀 꼴을 보낸다.
    expect(JSON.stringify(params.tools)).not.toContain('"required"');
    expect(JSON.stringify(params.tools)).not.toContain('"strict"');
  });

  it("첫 user 메시지는 문장·오늘·과목·요일 표를 담은 JSON 글 블록이다", () => {
    const [first] = nextMessages([], say("내일 3시 스터디"));
    const blocks = first!.content as { type: string; text: string }[];
    expect(blocks).toHaveLength(1);
    const body = JSON.parse(blocks[0]!.text);
    expect(body.text).toBe("내일 3시 스터디");
    expect(body.today).toBe("2026-10-12");
    expect(body.courses).toEqual(CONTEXT.courses);
    expect(body.calendar["2026-10-13"]).toBe("화");
  });

  it("학생의 말 한 번의 마지막 걸음에서는 도구를 쓰지 않게 한다", () => {
    let history: BetaMessageParam[] = nextMessages([], say("선대 과제 끝"));
    for (let step = 0; step < AGENT_STEPS_PER_TURN - 1; step++) {
      const id = `toolu_${step}`;
      history = nextMessages(
        [
          ...history,
          {
            role: "assistant",
            content: [toolUse(id, "get_tasks", {})] as never,
          },
        ],
        { results: [{ id, output: [] }] },
      );
    }
    expect(stepsInTurn(history)).toBe(AGENT_STEPS_PER_TURN - 1);
    expect(buildAgentRequest(history, 1).tool_choice).toEqual({
      type: "none",
    });
  });
});

describe("nextMessages", () => {
  const asked: BetaMessageParam[] = [
    ...nextMessages([], say("선대 과제 다 했어")),
    {
      role: "assistant",
      content: [toolUse("toolu_a", "get_tasks", TASKS_LINEAR)] as never,
    },
  ];

  it("조회 결과를 tool_result 블록으로 붙인다", () => {
    const messages = nextMessages(asked, {
      results: [{ id: "toolu_a", output: [{ id: 7, title: "과제" }] }],
    });
    expect(messages.at(-1)).toEqual({
      role: "user",
      content: [
        {
          type: "tool_result",
          tool_use_id: "toolu_a",
          content: JSON.stringify([{ id: 7, title: "과제" }]),
        },
      ],
    });
  });

  it("조회를 이어 가는데 결과가 빠졌거나 모르는 id면 던진다", () => {
    expect(() => nextMessages(asked, { results: [] })).toThrow(AgentInputError);
    expect(() =>
      nextMessages(asked, { results: [{ id: "toolu_x", output: 1 }] }),
    ).toThrow(/unknown_tool_result/);
  });

  it("새로 말하면 답하지 않은 제안은 ignored로 채우고 글 블록을 뒤에 둔다", () => {
    const proposed: BetaMessageParam[] = [
      ...asked,
      { role: "user", content: [] },
      {
        role: "assistant",
        content: [toolUse("toolu_b", "propose_task_done", {})] as never,
      },
    ];
    const messages = nextMessages(proposed, say("고마워"));
    const blocks = messages.at(-1)!.content as {
      type: string;
      content?: string;
    }[];
    expect(blocks.map((block) => block.type)).toEqual(["tool_result", "text"]);
    expect(blocks[0]!.content).toBe(JSON.stringify({ status: "ignored" }));
  });

  it("처음 걸음에 글이 없거나, 글에 상황이 없으면 던진다", () => {
    expect(() => nextMessages([], { results: [] })).toThrow(/missing_text/);
    expect(() => nextMessages([], { results: [], text: "안녕" })).toThrow(
      /missing_context/,
    );
  });

  it("이력이 user 메시지로 끝나면 던진다", () => {
    expect(() =>
      nextMessages(nextMessages([], say("안녕")), say("안녕")),
    ).toThrow(/invalid_history/);
  });
});

describe("trimForNewTurn", () => {
  function conversation(turns: number): BetaMessageParam[] {
    let history: BetaMessageParam[] = [];
    for (let turn = 0; turn < turns; turn++) {
      history = nextMessages(history, say(`문장 ${turn}`));
      history.push({
        role: "assistant",
        content: [
          { type: "thinking", thinking: "생각", signature: "sig" },
          toolUse(
            `toolu_${turn}`,
            "propose",
            proposeInput("create_task_course"),
          ),
        ] as never,
      });
    }
    return history;
  }

  it(`최근 ${AGENT_TURNS_SENT}차례만 남기고 남긴 첫 메시지의 도구 결과를 뺀다`, () => {
    const messages = nextMessages(conversation(8), say("문장 8"));
    const starts = messages.filter(
      (m) =>
        m.role === "user" &&
        (m.content as { type: string }[]).some((b) => b.type === "text"),
    );
    expect(starts).toHaveLength(AGENT_TURNS_SENT);
    const first = messages[0]!.content as { type: string; text: string }[];
    expect(first.map((block) => block.type)).toEqual(["text"]);
    expect(JSON.parse(first[0]!.text).text).toBe("문장 3");
    // 남긴 tool_result는 모두 바로 앞 assistant의 tool_use를 가리킨다.
    for (let i = 1; i < messages.length; i++) {
      const message = messages[i]!;
      if (message.role !== "user") continue;
      const previous = messages[i - 1]!.content as {
        type: string;
        id?: string;
      }[];
      for (const block of message.content as {
        type: string;
        tool_use_id?: string;
      }[]) {
        if (block.type !== "tool_result") continue;
        expect(previous.map((b) => b.id)).toContain(block.tool_use_id);
      }
    }
  });

  it("끝난 차례의 생각 블록을 지운다", () => {
    const messages = trimForNewTurn(nextMessages(conversation(2), say("다음")));
    for (const message of messages) {
      if (message.role !== "assistant") continue;
      const types = (message.content as { type: string }[]).map((b) => b.type);
      expect(types).not.toContain("thinking");
    }
  });

  it("조회를 이어 가는 걸음에서는 생각 블록을 두고 이력을 줄이지 않는다", () => {
    const history: AgentHistory = [
      ...nextMessages([], say("선대 과제 끝")),
      {
        role: "assistant",
        content: [
          { type: "thinking", thinking: "생각", signature: "sig" },
          toolUse("toolu_a", "get_tasks", {}),
        ],
      },
    ];
    const messages = nextMessages(history as BetaMessageParam[], {
      results: [{ id: "toolu_a", output: [] }],
    });
    expect(messages.slice(0, 2)).toEqual(history);
  });
});

describe("ClaudeProvider.step", () => {
  it("글만 답하면 final이고 이력에 응답을 더한다", async () => {
    const { provider, timeouts } = scripted(
      message([text("네, 필요하면 또 말해 주세요.")]),
    );
    const step = await provider.step({
      history: [],
      turn: say("고마워"),
      toolset: 1,
    });
    expect(step.text).toBe("네, 필요하면 또 말해 주세요.");
    expect(step.toolCalls).toEqual([]);
    expect(step.final).toBe(true);
    expect(step.history).toHaveLength(2);
    expect(step.usage).toEqual({
      inputTokens: 800,
      outputTokens: 120,
      cacheReadTokens: 3000,
    });
    expect(timeouts).toEqual([AGENT_TIMEOUT_MS]);
  });

  it("조회 도구를 부르면 final이 아니고, 결과를 받아 다음 걸음에서 제안한다", async () => {
    const { provider, requests } = scripted(
      message([toolUse("toolu_a", "get_tasks", TASKS_LINEAR)], "tool_use"),
      message(
        [
          toolUse("toolu_b", "propose_task_done", {
            task_id: 7,
            actual_minutes: "120",
          }),
        ],
        "tool_use",
      ),
    );
    const first = await provider.step({
      history: [],
      turn: say("선대 과제 다 했어, 두 시간 걸렸어"),
      toolset: 1,
    });
    expect(first.final).toBe(false);
    expect(first.toolCalls).toEqual([
      { id: "toolu_a", name: "get_tasks", input: TASKS_LINEAR },
    ]);
    const second = await provider.step({
      history: first.history,
      turn: { results: [{ id: "toolu_a", output: [{ id: 7 }] }] },
      toolset: 1,
    });
    expect(second.final).toBe(true);
    expect(second.toolCalls[0]!.input).toEqual({
      task_id: 7,
      actual_minutes: "120",
    });
    expect(requests[1]!.messages).toHaveLength(3);
  });

  it("propose의 result를 /v1/parse 응답 꼴로 바꿔 담는다", async () => {
    const { provider } = scripted(
      message(
        [
          toolUse("toolu_a", "propose", proposeInput("create_task_course")),
          toolUse("toolu_b", "propose", proposeInput("set_rule_travel")),
        ],
        "tool_use",
      ),
    );
    const step = await provider.step({
      history: [],
      turn: say("두 가지"),
      toolset: 1,
    });
    expect(step.final).toBe(true);
    expect(step.toolCalls.map((call) => call.parse)).toEqual([
      samples.get("create_task_course"),
      samples.get("set_rule_travel"),
    ]);
  });

  it("거부는 refusal, 모르는 도구·잘못된 result·빈 응답·잘린 응답은 invalid_output이다", async () => {
    const cases: [BetaMessage, string][] = [
      [message([], "refusal"), "refusal"],
      [message([toolUse("t", "plan_week", {})], "tool_use"), "invalid_output"],
      // 엄격 도구가 아닌 도구의 입력은 서버가 검증한다.
      [
        message([toolUse("t", "get_tasks", { from: 3 })], "tool_use"),
        "invalid_output",
      ],
      [
        message(
          [toolUse("t", "propose_task_done", { task_id: "7" })],
          "tool_use",
        ),
        "invalid_output",
      ],
      [
        message(
          [
            toolUse("t", "propose", {
              result: {},
              importance: "",
              difficulty: "",
              urgent: false,
            }),
          ],
          "tool_use",
        ),
        "invalid_output",
      ],
      [message([]), "invalid_output"],
      [message([text("자르")], "max_tokens"), "invalid_output"],
    ];
    for (const [response, code] of cases) {
      const { provider } = scripted(response);
      const error = await stepError(() =>
        provider.step({ history: [], turn: say("문장"), toolset: 1 }),
      );
      expect(error).toBeInstanceOf(ProviderError);
      expect((error as ProviderError).code).toBe(code);
    }
  });

  it("SDK 오류는 provider_error다", async () => {
    const { provider } = scripted(new Error("timeout"));
    const error = await stepError(() =>
      provider.step({ history: [], turn: say("문장"), toolset: 1 }),
    );
    expect((error as ProviderError).code).toBe("provider_error");
  });

  it(`학생의 말 한 번에 ${AGENT_STEPS_PER_TURN}걸음을 넘기면 제공사를 부르지 않고 던진다`, async () => {
    const lookups = Array.from({ length: AGENT_STEPS_PER_TURN }, (_, i) =>
      message([toolUse(`toolu_${i}`, "get_tasks", TASKS_IN)], "tool_use"),
    );
    const { provider, requests } = scripted(...lookups);
    let step = await provider.step({
      history: [],
      turn: say("문장"),
      toolset: 1,
    });
    for (let i = 1; i < AGENT_STEPS_PER_TURN; i++) {
      step = await provider.step({
        history: step.history,
        turn: { results: [{ id: `toolu_${i - 1}`, output: [] }] },
        toolset: 1,
      });
    }
    const error = await stepError(() =>
      provider.step({
        history: step.history,
        turn: {
          results: [{ id: `toolu_${AGENT_STEPS_PER_TURN - 1}`, output: [] }],
        },
        toolset: 1,
      }),
    );
    expect((error as AgentInputError).code).toBe("too_many_steps");
    expect(requests).toHaveLength(AGENT_STEPS_PER_TURN);
  });
});

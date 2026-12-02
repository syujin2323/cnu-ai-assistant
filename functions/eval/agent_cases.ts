// AI 비서 에이전트만 하는 요청의 평가(평가 2단계): npm run eval:agent [-- --fake]
//
// /v1/parse 세트(eval/cases.jsonl)로는 잴 수 없는 요청(할 일 끝내기·고치기·지우기, 주간 리스트 넣기·빼기, 이번 주
// 목록, 후보 고르기, LMS 할 일의 제목 바꾸기, 못 하는 요청, 조회 뒤 글 답)을 잰다. 사례마다 폰의 조회 결과를
// 미리 적어 두고(합성 데이터), 마지막 걸음에서 기대한 도구를 기대한 입력(적은 칸만 견줌)으로 불렀는지, 또는 글로
// 답했는지(적었으면 그 글에 든 말까지) 본다. 실제 API 요금이 든다(한 번에 약 0.3달러). 키와 가격 가정은
// eval/run.ts와 같다. --fake는 기대값을 그대로 돌려줘 채점 장치만 시험한다.
import { readFileSync } from "node:fs";
import { parseArgs } from "node:util";

import type { BetaMessage } from "@anthropic-ai/sdk/resources/beta/messages/messages";

import { roleOf } from "../src/ai/agent/tools.js";
import {
  AGENT_STEPS_PER_TURN,
  type AgentContext,
  type AgentProvider,
  type AgentStep,
} from "../src/ai/agent/types.js";
import { ClaudeProvider } from "../src/ai/claude.js";
import { ProviderError } from "../src/ai/provider.js";
import { p95 } from "./score.js";

/** 사례 하나. */
export interface AgentEvalCase {
  id: string;
  text: string;
  context: AgentContext;
  /** 조회 도구 이름 → 폰이 돌려줄 결과. */
  lookups: Record<string, unknown>;
  /** 기대: 도구(이름과 견줄 입력 칸) 또는 글 답(그 글에 들 말). */
  expect:
    | { tool: string; input: Record<string, unknown> }
    | { text: true; contains?: string; equals?: string };
}

export function loadAgentCases(
  url = new URL("./agent_cases.jsonl", import.meta.url),
): AgentEvalCase[] {
  return readFileSync(url, "utf8")
    .split("\n")
    .filter((line) => line.trim() !== "")
    .map((line) => JSON.parse(line) as AgentEvalCase);
}

/** 마지막 걸음이 기대와 맞는지. 맞지 않으면 그 까닭이다. */
export function judge(item: AgentEvalCase, last: AgentStep): string | null {
  const expect = item.expect;
  if ("tool" in expect) {
    const call = last.toolCalls.find((c) => c.name === expect.tool);
    if (call === undefined) {
      return `기대 ${expect.tool}, 받음 ${last.toolCalls.map((c) => c.name).join(",") || `글 "${last.text}"`}`;
    }
    for (const [key, value] of Object.entries(expect.input)) {
      if (JSON.stringify(call.input[key]) !== JSON.stringify(value)) {
        return `${expect.tool}.${key}: 기대 ${JSON.stringify(value)}, 받음 ${JSON.stringify(call.input[key])}`;
      }
    }
    return null;
  }
  if (last.toolCalls.length > 0) {
    return `기대 글 답, 받음 ${last.toolCalls.map((c) => c.name).join(",")}`;
  }
  if (expect.contains !== undefined && !last.text.includes(expect.contains)) {
    return `글에 "${expect.contains}" 없음: "${last.text}"`;
  }
  if (expect.equals !== undefined && last.text.trim() !== expect.equals) {
    return `글이 "${expect.equals}"와 다름: "${last.text}"`;
  }
  if (INTERNAL_FIELDS.test(last.text)) {
    return `글에 도구 결과의 id나 칸 이름이 보임: "${last.text}"`;
  }
  return null;
}

/** 학생에게 보이면 안 되는 도구 결과의 칸(id 숫자, lms·in_week_list 같은 칸 이름). */
export const INTERNAL_FIELDS = /\bid\b|\blms\b|in_week_list|next_block|task_id/;

/** 사례 하나를 돌린다(조회는 적어 둔 결과로 답함). */
export async function runAgentCase(
  provider: AgentProvider,
  item: AgentEvalCase,
): Promise<{ last: AgentStep; steps: number; ms: number }> {
  const started = performance.now();
  let step = await provider.step({
    history: [],
    turn: { results: [], text: item.text, context: item.context },
    toolset: 1,
  });
  let steps = 1;
  while (!step.final && steps < AGENT_STEPS_PER_TURN) {
    step = await provider.step({
      history: step.history,
      turn: {
        results: step.toolCalls.map((call) => ({
          id: call.id,
          output:
            roleOf(call.name) === "lookup"
              ? (item.lookups[call.name] ?? {})
              : { status: "pending" },
        })),
      },
      toolset: 1,
    });
    steps++;
  }
  return { last: step, steps, ms: performance.now() - started };
}

function fakeProvider(cases: readonly AgentEvalCase[]): AgentProvider {
  const byText = new Map(cases.map((c) => [c.text, c]));
  return {
    step: async ({ turn }): Promise<AgentStep> => {
      const expect = byText.get(turn.text ?? "")!.expect;
      return {
        history: [],
        text: "tool" in expect ? "" : `네. ${expect.contains ?? ""}`,
        toolCalls:
          "tool" in expect
            ? [{ id: "t", name: expect.tool, input: expect.input }]
            : [],
        final: true,
        usage: { inputTokens: 0, outputTokens: 0, cacheReadTokens: 0 },
      };
    },
  };
}

// 비용 계산에 쓰는 Claude Sonnet 5.5 가격(100만 토큰당 달러). 가정한 값이다(eval/run.ts와 같음).
const PRICE = { input: 3, cacheWrite: 3.75, cacheRead: 0.3, output: 15 };

async function main(): Promise<void> {
  const { values } = parseArgs({
    options: { fake: { type: "boolean", default: false } },
  });
  const cases = loadAgentCases();
  let spent = 0;
  const observe = (message: BetaMessage) => {
    const u = message.usage;
    spent +=
      (u.input_tokens * PRICE.input +
        (u.cache_creation_input_tokens ?? 0) * PRICE.cacheWrite +
        (u.cache_read_input_tokens ?? 0) * PRICE.cacheRead +
        u.output_tokens * PRICE.output) /
      1_000_000;
  };
  const key = process.env.LLM_API_KEY;
  const provider = values.fake
    ? fakeProvider(cases)
    : key
      ? ClaudeProvider.withApiKey(key, observe)
      : ClaudeProvider.fromEnvironment(observe);
  let passed = 0;
  const ms: number[] = [];
  for (const item of cases) {
    try {
      const { last, ms: took } = await runAgentCase(provider, item);
      ms.push(took);
      const miss = judge(item, last);
      if (miss === null) passed++;
      else console.log(`✗ ${item.id} "${item.text}"\n  ${miss}`);
    } catch (error) {
      console.log(
        `✗ ${item.id} 실패: ${error instanceof ProviderError ? error.code : error instanceof Error ? error.name : "Error"}`,
      );
    }
  }
  console.log(
    `\n에이전트 요청 정확도: ${((passed / cases.length) * 100).toFixed(1)}% (${passed}/${cases.length})`,
  );
  console.log(
    `말 한 번 p95: ${Math.round(p95(ms))}ms, 예상 비용 ${spent.toFixed(2)}달러(가정한 가격)`,
  );
  process.exitCode = passed === cases.length ? 0 : 1;
}

if (process.argv[1]?.endsWith("agent_cases.ts")) await main();

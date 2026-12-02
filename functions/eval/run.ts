// /v1/parse 평가 실행: npm run eval [-- --fake] [--agent] [--tag rule] [--limit 10] [--concurrency 4]
//
// 제공사 어댑터를 바로 부르므로 실제 API 요금이 든다. CI에서는 돌리지 않고, 프롬프트·스키마·모델을 바꾼 PR은
// 마지막 줄들을 PR 본문에 적는다(docs/architecture.md '제공사 호출 규칙'). 키는 LLM_API_KEY 환경 변수나
// Anthropic SDK의 기본 자격 증명(ANTHROPIC_API_KEY, `ant auth login` 등)에서 읽고, 어디에도 찍지 않는다. --fake는
// API를 부르지 않고 기대 응답을 그대로 돌려줘 채점 장치만 시험한다. --agent는 같은 세트를 AI 비서 에이전트로 돌린다
// (eval/agent.ts. 되물음에 답하는 사례는 뺌).
//
// 재기 전에 첫 사례를 한 번 불러 데운다(채점하지 않음). 새 스키마의 첫 호출은 구조화 출력의 문법을 컴파일하고
// 프롬프트 캐시도 비어 있어 느린데, 호출이 이어지는 배포된 서버는 보통 데워진 상태이기 때문이다.
import { parseArgs } from "node:util";

import type { BetaMessage } from "@anthropic-ai/sdk/resources/beta/messages/messages";

import type { AgentProvider, AgentStep } from "../src/ai/agent/types.js";
import { ClaudeProvider } from "../src/ai/claude.js";
import { toProviderOutput } from "../src/ai/convert.js";
import { ProviderError, type AiProvider } from "../src/ai/provider.js";
import type { ParseResult } from "../src/ai/types.js";
import { asParseResult, runAgent } from "./agent.js";
import { loadCases, type EvalCase } from "./cases.js";
import {
  p95,
  passes,
  reportLines,
  scoreCase,
  summarize,
  type CaseScore,
} from "./score.js";

/** 에이전트에서 조회를 거친 말의 응답 시간 기준(밀리초, 답변 C-12). 조회 없는 말은 parse와 같은 3초다. */
const AGENT_LOOKUP_P95_MS = 6000;

const { values } = parseArgs({
  options: {
    fake: { type: "boolean", default: false },
    agent: { type: "boolean", default: false },
    tag: { type: "string" },
    limit: { type: "string" },
    concurrency: { type: "string", default: "4" },
  },
});

// 비용 계산에 쓰는 Claude Sonnet 5.5 가격(100만 토큰당 달러). 가정한 값이라 실제 청구액은 콘솔에서 확인한다.
const PRICE = { input: 3, cacheWrite: 3.75, cacheRead: 0.3, output: 15 };
let spentUsd = 0;

function observe(message: BetaMessage): void {
  const usage = message.usage;
  spentUsd +=
    (usage.input_tokens * PRICE.input +
      (usage.cache_creation_input_tokens ?? 0) * PRICE.cacheWrite +
      (usage.cache_read_input_tokens ?? 0) * PRICE.cacheRead +
      usage.output_tokens * PRICE.output) /
    1_000_000;
}

function realProvider(): ClaudeProvider {
  const key = process.env.LLM_API_KEY;
  return key
    ? ClaudeProvider.withApiKey(key, observe)
    : ClaudeProvider.fromEnvironment(observe);
}

function providerFor(cases: readonly EvalCase[]): AiProvider {
  if (values.fake) {
    const byText = new Map(cases.map((c) => [c.request.text, c.expected]));
    return {
      parse: async (input) => ({
        result: byText.get(input.text)!,
        usage: { inputTokens: 0, outputTokens: 0, cacheReadTokens: 0 },
      }),
    };
  }
  return realProvider();
}

const NO_USAGE = { inputTokens: 0, outputTokens: 0, cacheReadTokens: 0 };

/** --agent --fake: 기대 응답을 에이전트가 낼 법한 도구 호출로 돌려준다. */
function fakeAgent(cases: readonly EvalCase[]): AgentProvider {
  const byText = new Map(cases.map((c) => [c.request.text, c.expected]));
  return {
    step: async ({ turn }): Promise<AgentStep> => {
      const expected = byText.get(turn.text ?? "");
      const step = (toolCalls: AgentStep["toolCalls"], text = "") => ({
        history: [],
        text,
        toolCalls,
        final: true,
        usage: NO_USAGE,
      });
      if (expected === undefined || expected.intent === "other") {
        return step([], "네.");
      }
      if (expected.needsClarification) {
        if (expected.clarification?.field === "target") {
          return step([], "어떤 일정인지 알려 주세요.");
        }
        const parse = { ...expected, needsClarification: false };
        const call = (id: string) => ({
          id,
          name: "propose",
          input: {},
          parse,
        });
        return step([call("a"), call("b")]);
      }
      if (
        expected.items.some((item) => item.kind === "task") &&
        (expected.intent === "update" || expected.intent === "delete")
      ) {
        return step([{ id: "t", name: "get_tasks", input: {} }]);
      }
      return step([
        {
          id: "p",
          name: "propose",
          input: { result: toProviderOutput(expected) },
          parse: expected,
        },
      ]);
    },
  };
}

interface CaseRun {
  item: EvalCase;
  actual: ParseResult | null;
  failure: string | null;
  ms: number;
  score: CaseScore;
  cacheRead: number;
  outputTokens: number;
  calls: number;
  /** 에이전트가 마지막 말에서 조회 도구를 거쳤는지. */
  lookedUp: boolean;
}

interface Solved {
  result: ParseResult;
  cacheRead: number;
  outputTokens: number;
  calls: number;
  skipDateTime: boolean;
  skipRule: boolean;
  lookedUp: boolean;
  /** 잰 시간(밀리초). 없으면 부른 앞뒤로 잰다. */
  ms?: number;
}

type Solve = (item: EvalCase) => Promise<Solved>;

function parseSolver(provider: AiProvider): Solve {
  return async (item) => {
    const outcome = await provider.parse(item.request);
    return {
      result: outcome.result,
      cacheRead: outcome.usage.cacheReadTokens,
      outputTokens: outcome.usage.outputTokens,
      calls: 1,
      skipDateTime: false,
      skipRule: false,
      lookedUp: false,
    };
  };
}

function agentSolver(provider: AgentProvider): Solve {
  return async (item) => {
    const run = await runAgent(provider, item.request);
    const answer = asParseResult(run, item.expected);
    return {
      result: answer.result,
      cacheRead: run.usage.cacheReadTokens,
      outputTokens: run.usage.outputTokens,
      calls: run.calls,
      skipDateTime: answer.skipDateTime,
      skipRule: answer.skipRule,
      lookedUp: run.steps.length > 1,
      ms: run.ms,
    };
  };
}

async function runCase(solve: Solve, item: EvalCase): Promise<CaseRun> {
  const started = performance.now();
  let solved: Solved | null = null;
  let failure: string | null = null;
  try {
    solved = await solve(item);
  } catch (error) {
    failure =
      error instanceof ProviderError
        ? `${error.code}${error.cause instanceof Error ? ` (${error.cause.name})` : ""}`
        : error instanceof Error
          ? `${error.name}: ${error.message}`
          : "Error";
  }
  const ms = solved?.ms ?? performance.now() - started;
  const score = scoreCase(item.expected, solved?.result ?? null);
  if (solved?.skipDateTime) score.dateTime = null;
  if (solved?.skipRule) score.rule = null;
  return {
    item,
    actual: solved?.result ?? null,
    failure,
    ms,
    score,
    cacheRead: solved?.cacheRead ?? 0,
    outputTokens: solved?.outputTokens ?? 0,
    calls: solved?.calls ?? 0,
    lookedUp: solved?.lookedUp ?? false,
  };
}

async function runAll(
  solve: Solve,
  cases: readonly EvalCase[],
  concurrency: number,
): Promise<CaseRun[]> {
  const runs: CaseRun[] = new Array(cases.length);
  let next = 0;
  const worker = async () => {
    while (next < cases.length) {
      const index = next++;
      runs[index] = await runCase(solve, cases[index]!);
    }
  };
  await Promise.all(Array.from({ length: concurrency }, worker));
  return runs;
}

function describeMiss(run: CaseRun): string | null {
  const misses = (["intent", "dateTime", "rule"] as const).filter(
    (key) => run.score[key] === false,
  );
  if (misses.length === 0) return null;
  const head = `✗ ${run.item.id} [${misses.join(", ")}] "${run.item.request.text}"`;
  if (run.failure !== null) return `${head}\n  실패: ${run.failure}`;
  return `${head}\n  기대: ${JSON.stringify(run.item.expected)}\n  응답: ${JSON.stringify(run.actual)}`;
}

async function main(): Promise<void> {
  let cases = loadCases();
  if (values.tag !== undefined) {
    cases = cases.filter((c) => (c.tags as string[]).includes(values.tag!));
  }
  if (values.limit !== undefined) {
    cases = cases.slice(0, Number(values.limit));
  }
  if (values.agent) {
    // 되물음에 답하는 사례는 에이전트의 흐름(두 요청을 한 번에 제안)과 달라 뺀다.
    cases = cases.filter((c) => c.request.question === undefined);
  }
  const concurrency = Math.max(1, Number(values.concurrency));
  const solve = values.agent
    ? agentSolver(values.fake ? fakeAgent(cases) : realProvider())
    : parseSolver(providerFor(cases));
  if (cases.length > 0) await runCase(solve, cases[0]!);
  const runs = await runAll(solve, cases, concurrency);
  for (const run of runs) {
    const miss = describeMiss(run);
    if (miss !== null) console.log(miss);
  }
  // 에이전트는 조회 없는 말만 3초 기준으로 재고, 조회를 거친 말은 6초 기준으로 따로 적는다(답변 C-12).
  const direct = values.agent ? runs.filter((run) => !run.lookedUp) : runs;
  const lookups = runs.filter((run) => run.lookedUp);
  const summary = {
    ...summarize(runs),
    p95Ms: Math.round(p95(direct.map((run) => run.ms))),
  };
  const lookupP95 = Math.round(p95(lookups.map((run) => run.ms)));
  const cached = runs.filter((run) => run.cacheRead > 0).length;
  const ms = runs.map((run) => run.ms).sort((a, b) => a - b);
  const median = ms.length === 0 ? 0 : ms[Math.ceil(ms.length / 2) - 1]!;
  const tokens = runs.reduce((sum, run) => sum + run.outputTokens, 0);
  const meanTokens = runs.length === 0 ? 0 : tokens / runs.length;
  console.log(
    `\n사례 ${runs.length}개, 캐시를 읽은 호출 ${cached}개, 호출 시간 중앙값 ${Math.round(median)}ms, 평균 출력 토큰 ${Math.round(meanTokens)}개`,
  );
  const calls = runs.reduce((sum, run) => sum + run.calls, 0);
  console.log(
    `제공사 호출 ${calls}번, 예상 비용 ${spentUsd.toFixed(2)}달러(데우기 포함, 가정한 가격)`,
  );
  for (const text of reportLines(summary)) console.log(text);
  const lookupOk = lookupP95 <= AGENT_LOOKUP_P95_MS;
  if (values.agent) {
    console.log(
      `(위 p95는 조회 없는 말 ${direct.length}개) 조회를 거친 말 ${lookups.length}개의 p95: ${lookupP95}ms, 기준 ${AGENT_LOOKUP_P95_MS}ms ${lookupOk ? "통과" : "미달"}`,
    );
  }
  process.exitCode = passes(summary) && lookupOk ? 0 : 1;
}

await main();

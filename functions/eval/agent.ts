// AI 비서 에이전트 평가 1단계(npm run eval -- --agent): /v1/parse 평가 세트를 에이전트로 돌려 같은 채점기로 맨다.
//
// 사례마다 빈 대화에서 시작해 학생의 말을 보내고, 조회 도구는 빈 결과로 답해 루프를 끝까지 돈다(폰 데이터가 없는
// 평가라 조회 결과가 비어 있음). 앞 문장(previous)이 있으면 그 문장들을 먼저 같은 방식으로 보내고 그때의 제안은
// 'ignored'로 둔다(학생이 카드를 누르지 않고 이어 말함). 되물음에 답하는 사례(question)는 에이전트가 두 요청을 한 번에
// 제안하므로 흐름이 달라 뺀다. 에이전트의 응답은 아래 규칙으로 /v1/parse 응답 꼴로 바꿔 채점한다.
// - propose 하나: 그 result.
// - propose 둘 이상: 첫 propose의 의도와 needsClarification true(parse는 되묻고, 에이전트는 모두 제안함).
// - 제안 없이 글만: 기대가 대상을 몰라 되묻는 것이면 같은 의도의 되묻기, 아니면 other.
// - 할 일 도구(get_tasks로 시작): 기대가 할 일을 바꾸거나 지우는 것이면 그 의도. 조회 결과가 비어 대상을 못 찾으므로
//   날짜·시각은 매기지 않는다.
// - 그 밖의 도구(show_week_list 등): other.
import type { AgentProvider, AgentStep } from "../src/ai/agent/types.js";
import { roleOf } from "../src/ai/agent/tools.js";
import { AGENT_STEPS_PER_TURN } from "../src/ai/agent/types.js";
import type { TokenUsage } from "../src/http/request-log.js";
import type { ParseInput, ParseResult } from "../src/ai/types.js";

/** 사례 하나를 에이전트로 돌린 결과. */
export interface AgentRun {
  /** 마지막 말에 대한 걸음들(앞 문장의 걸음은 뺌). */
  steps: AgentStep[];
  /** 모든 걸음(앞 문장 포함)의 토큰 사용량 합. */
  usage: TokenUsage;
  /** 모든 걸음의 제공사 호출 수. */
  calls: number;
  /** 마지막 말의 걸음들에 걸린 시간(밀리초, 폰의 조회 시간은 뺌). */
  ms: number;
}

/** 조회 도구에 돌려줄 빈 결과. */
function emptyLookup(name: string): unknown {
  switch (name) {
    case "get_schedule":
      return { days: [] };
    case "get_tasks":
      return { tasks: [] };
    case "find_free_time":
      return { free: [] };
    default:
      return {};
  }
}

function addUsage(a: TokenUsage, b: TokenUsage): TokenUsage {
  return {
    inputTokens: a.inputTokens + b.inputTokens,
    outputTokens: a.outputTokens + b.outputTokens,
    cacheReadTokens: a.cacheReadTokens + b.cacheReadTokens,
  };
}

/** 말 하나를 보내고 final이 될 때까지 조회 결과를 돌려준다. */
async function say(
  provider: AgentProvider,
  history: unknown[],
  text: string,
  input: ParseInput,
): Promise<AgentStep[]> {
  const steps: AgentStep[] = [];
  let step = await provider.step({
    history,
    turn: {
      // 앞 걸음의 제안은 학생이 누르지 않았다(ignored, 서버가 채움).
      results: [],
      text,
      context: {
        today: input.today,
        weekday: input.weekday,
        now: input.now,
        courses: input.courses,
      },
    },
    toolset: 1,
  });
  steps.push(step);
  while (!step.final && steps.length < AGENT_STEPS_PER_TURN) {
    step = await provider.step({
      history: step.history,
      turn: {
        results: step.toolCalls.map((call) => ({
          id: call.id,
          output:
            roleOf(call.name) === "lookup"
              ? emptyLookup(call.name)
              : { status: "skipped" },
        })),
      },
      toolset: 1,
    });
    steps.push(step);
  }
  return steps;
}

/** 평가 사례 하나(요청)를 에이전트로 돌린다. */
export async function runAgent(
  provider: AgentProvider,
  input: ParseInput,
): Promise<AgentRun> {
  let history: unknown[] = [];
  let all: AgentStep[] = [];
  let last: AgentStep[] = [];
  let ms = 0;
  for (const text of [...(input.previous ?? []), input.text]) {
    const started = performance.now();
    last = await say(provider, history, text, input);
    ms = performance.now() - started;
    all = [...all, ...last];
    history = last.at(-1)!.history;
  }
  return {
    steps: last,
    usage: all.reduce((sum, step) => addUsage(sum, step.usage), {
      inputTokens: 0,
      outputTokens: 0,
      cacheReadTokens: 0,
    }),
    calls: all.length,
    ms,
  };
}

const TASK_TOOLS = new Set([
  "propose_task_change",
  "propose_task_done",
  "propose_task_remove",
  "propose_week_list",
  "choose_task",
]);

function bare(intent: ParseResult["intent"], clarify: boolean): ParseResult {
  return {
    intent,
    items: [],
    queryType: null,
    queryFrom: null,
    queryTo: null,
    queryCourse: null,
    rules: [],
    unsupportedRule: null,
    needsClarification: clarify,
    clarification: null,
  } as unknown as ParseResult;
}

/** 채점할 응답과, 날짜·시각을 매기지 않을지. */
export interface AgentAnswer {
  result: ParseResult;
  skipDateTime: boolean;
}

/** 에이전트 응답을 채점할 /v1/parse 응답 꼴로 바꾼다(파일 머리 주석의 규칙). */
export function asParseResult(
  run: AgentRun,
  expected: ParseResult,
): AgentAnswer {
  const answer = (result: ParseResult, skipDateTime = false) => ({
    result,
    skipDateTime,
  });
  const final = run.steps.at(-1)!;
  const calls = run.steps.flatMap((step) => step.toolCalls);
  const proposals = final.toolCalls.filter((call) => call.name === "propose");
  if (proposals.length === 1) return answer(proposals[0]!.parse!);
  if (proposals.length > 1) {
    return answer(bare(proposals[0]!.parse!.intent, true));
  }
  const editsTask =
    (expected.intent === "update" || expected.intent === "delete") &&
    expected.items.some((item) => item.kind === "task");
  const lookedUpTasks = calls.some((call) => call.name === "get_tasks");
  if (
    editsTask &&
    (lookedUpTasks || final.toolCalls.some((c) => TASK_TOOLS.has(c.name)))
  ) {
    return answer(bare(expected.intent, false), true);
  }
  if (final.toolCalls.length === 0 && final.text.length > 0) {
    if (
      expected.needsClarification &&
      expected.clarification?.field === "target"
    ) {
      return answer(bare(expected.intent, true));
    }
  }
  return answer(bare("other", false));
}

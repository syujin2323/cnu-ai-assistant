// 테스트용: 그 테스트가 보지 않는 경로의 의존성. 불리면 테스트가 실패하도록 던진다.
import type { AgentDeps } from "../../src/ai/agent/endpoint.js";
import type { ParseDeps } from "../../src/ai/parse.js";
import type { FeedbackDeps } from "../../src/feedback/feedback.js";
import type { MetricsDeps } from "../../src/metrics/metrics.js";
import type { WeekRateAverageDeps } from "../../src/week_rate/average.js";
import type { WeekRateDeps } from "../../src/week_rate/week_rate.js";

function unused(name: string): never {
  throw new Error(`${name} should not be called in this test`);
}

export const unusedParseDeps: ParseDeps = {
  provider: () => unused("provider"),
  quota: { take: async () => unused("quota") },
  verifyAppCheck: async () => unused("verifyAppCheck"),
  config: () => unused("config"),
};

export const unusedMetricsDeps: MetricsDeps = {
  store: { add: async () => unused("store") },
  verifyAppCheck: async () => unused("verifyAppCheck"),
  config: () => unused("config"),
};

export const unusedFeedbackDeps: FeedbackDeps = {
  store: { submit: async () => unused("store") },
  verifyAppCheck: async () => unused("verifyAppCheck"),
  config: () => unused("config"),
};

export const unusedAgentDeps: AgentDeps = {
  provider: () => unused("provider"),
  stateKey: () => unused("stateKey"),
  quota: { take: async () => unused("quota") },
  verifyAppCheck: async () => unused("verifyAppCheck"),
  config: () => unused("config"),
};

export const unusedWeekRateDeps: WeekRateDeps = {
  store: { add: async () => unused("store") },
  verifyAppCheck: async () => unused("verifyAppCheck"),
  config: () => unused("config"),
};

export const unusedWeekRateAverageDeps: WeekRateAverageDeps = {
  store: { totals: async () => unused("store") },
  verifyAppCheck: async () => unused("verifyAppCheck"),
  config: () => unused("config"),
};

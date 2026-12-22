// /v1/... 경로. 경로 하나가 파일 하나이고(src/ai/parse.ts 등) 여기서 붙인다(docs/architecture.md
// '앱과 서버 사이 약속 (API)'). 경로를 더하면 그 문서의 경로 표도 같은 PR에서 고친다.
import { Router } from "express";

import { agentHandler, type AgentDeps } from "./ai/agent/endpoint.js";
import { parseHandler, type ParseDeps } from "./ai/parse.js";
import { feedbackHandler, type FeedbackDeps } from "./feedback/feedback.js";
import { metricsHandler, type MetricsDeps } from "./metrics/metrics.js";
import {
  weekRateAverageHandler,
  type WeekRateAverageDeps,
} from "./week_rate/average.js";
import { weekRateHandler, type WeekRateDeps } from "./week_rate/week_rate.js";

export interface ApiDeps {
  parse: ParseDeps;
  agent: AgentDeps;
  metrics: MetricsDeps;
  feedback: FeedbackDeps;
  weekRate: WeekRateDeps;
  weekRateAverage: WeekRateAverageDeps;
}

/** API 경로를 붙인 라우터. */
export function apiRoutes(deps: ApiDeps): Router {
  const router = Router();
  router.post("/v1/parse", parseHandler(deps.parse));
  router.post("/v1/agent", agentHandler(deps.agent));
  router.post("/v1/metrics", metricsHandler(deps.metrics));
  router.post("/v1/feedback", feedbackHandler(deps.feedback));
  router.post("/v1/week-rate", weekRateHandler(deps.weekRate));
  router.get("/v1/week-rate", weekRateAverageHandler(deps.weekRateAverage));
  return router;
}

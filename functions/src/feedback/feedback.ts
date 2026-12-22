// POST /v1/feedback: 의견 보내기. 글은 개인정보라 FeedbackStore로만 저장하고 로그에 남기지 않는다.
import type { RequestHandler } from "express";

import { installTokenOf } from "../ai/parse.js";
import type { QuotaLimits } from "../ai/quota.js";
import {
  checkAppCheck,
  type AppCheckConfig,
  type AppCheckVerifier,
} from "../http/app_check.js";
import { HttpError } from "../http/errors.js";
import type { FeedbackStore } from "./store.js";
import { isFeedbackRequest, normalizeSubmission } from "./submission.js";

export interface FeedbackConfig extends AppCheckConfig {
  limits: QuotaLimits;
}

export interface FeedbackDeps {
  store: FeedbackStore;
  verifyAppCheck: AppCheckVerifier;
  config: () => FeedbackConfig;
  now?: () => Date;
}

export function feedbackHandler(deps: FeedbackDeps): RequestHandler {
  const now = deps.now ?? (() => new Date());
  return async (req, res) => {
    const config = deps.config();
    const installToken = installTokenOf(req);
    await checkAppCheck(req, res, deps.verifyAppCheck, config);
    const submission = isFeedbackRequest(req.body)
      ? normalizeSubmission(req.body)
      : null;
    if (submission === null) {
      throw new HttpError(400, "invalid_request", "Request body is invalid.");
    }
    const decision = await deps.store.submit(
      installToken,
      submission,
      now(),
      config.limits,
    );
    if (decision === "install_limit") {
      throw new HttpError(
        429,
        "install_limit",
        "Daily feedback limit for this install reached.",
      );
    }
    if (decision === "service_limit") {
      throw new HttpError(
        503,
        "service_limit",
        "Daily feedback limit reached.",
      );
    }
    res.status(204).end();
  };
}

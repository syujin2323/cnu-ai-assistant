// POST /v1/week-rate: 한 주에 한 번 보내는 지난주의 지킨 마감 비율(docs/architecture.md '앱과 서버 사이 약속 (API)'의
// 주간 비율).
//
// 순서: App Check(늘 강제, 실패면 401) → 본문 검증과 받는 주(400) → 서비스 전체 하루 상한(503) → 그 주의 합계에
// 더하기 → 204(본문 없음). 모든 사용자가 보는 평균이 되므로, 다른 경로와 달리 APP_CHECK_ENFORCE를 따르지 않고
// 검증한 앱의 보고만 받는다. 배포에서는 토큰을 한 번만 받는 검증기(adminAppCheckConsumingVerifier)를 쓴다. 설치 토큰은 받지도 검사하지도 않고, 개별 요청과 본문은 저장하거나 로그에 남기지 않는다.
import type { RequestHandler } from "express";

import { checkAppCheck, type AppCheckVerifier } from "../http/app_check.js";
import { HttpError } from "../http/errors.js";
import { isAcceptedWeek, isWeekRateRequest, weekRateOf } from "./request.js";
import type { WeekRateStore } from "./store.js";

/** 요청마다 읽는 설정. App Check는 늘 강제하므로 끄는 값을 두지 않는다. */
export interface WeekRateConfig {
  /** 서비스 전체 하루 보고 상한(WEEK_RATE_DAILY_LIMIT_TOTAL). */
  dailyLimit: number;
  /** 에뮬레이터에서는 App Check 검증을 건너뛴다. */
  skipAppCheck: boolean;
}

export interface WeekRateDeps {
  store: WeekRateStore;
  verifyAppCheck: AppCheckVerifier;
  config: () => WeekRateConfig;
  now?: () => Date;
}

export function weekRateHandler(deps: WeekRateDeps): RequestHandler {
  const nowOf = deps.now ?? (() => new Date());
  return async (req, res) => {
    const config = deps.config();
    await checkAppCheck(req, res, deps.verifyAppCheck, {
      enforceAppCheck: true,
      skipAppCheck: config.skipAppCheck,
    });
    const now = nowOf();
    if (!isWeekRateRequest(req.body) || !isAcceptedWeek(req.body.week, now)) {
      throw new HttpError(
        400,
        "invalid_request",
        "Request body does not match the schema.",
      );
    }
    const decision = await deps.store.add(
      weekRateOf(req.body),
      now,
      config.dailyLimit,
    );
    if (decision === "service_limit") {
      throw new HttpError(
        503,
        "service_limit",
        "Daily week rate limit reached.",
      );
    }
    res.status(204).end();
  };
}

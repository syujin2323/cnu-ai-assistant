// GET /v1/week-rate?week=YYYY-MM-DD: 그 주의 이용자 평균(docs/architecture.md '앱과 서버 사이 약속 (API)'의 주간 비율).
//
// 순서: App Check(기록, APP_CHECK_ENFORCE면 실패를 401) → 쿼리 검증과 받는 주(400) → 그 주의 합계 읽기 → 200
// `{week, average}`. 보내기(POST)와 달리 합계를 바꾸지 않으므로 App Check는 다른 경로처럼 설정값을 따르고 토큰을
// 쓴 것으로 적지 않는다. 설치 토큰은 받지도 검사하지도 않는다.
import type { RequestHandler } from "express";

import {
  checkAppCheck,
  type AppCheckConfig,
  type AppCheckVerifier,
} from "../http/app_check.js";
import { HttpError } from "../http/errors.js";
import { isAcceptedWeek, isWeekRateQuery } from "./request.js";
import type { WeekRateTotals, WeekRateTotalsReader } from "./store.js";

/** 요청마다 읽는 설정. */
export interface WeekRateAverageConfig extends AppCheckConfig {
  /** 평균을 주는 최소 보고 수(WEEK_RATE_MIN_USERS). 이보다 적은 주는 average가 null이다. */
  minUsers: number;
}

export interface WeekRateAverageDeps {
  store: WeekRateTotalsReader;
  verifyAppCheck: AppCheckVerifier;
  config: () => WeekRateAverageConfig;
  now?: () => Date;
}

/** 응답 본문. average는 0–100 정수이거나, 보고가 [WeekRateAverageConfig.minUsers]보다 적으면 null이다. */
export interface WeekRateAverageResponse {
  week: string;
  average: number | null;
}

/**
 * 합계에서 평균을 낸다. 보고 수가 [minUsers]보다 적으면 null이다(적은 수의 평균은 몇 사람의 비율을 드러낼 수
 * 있음). [minUsers]가 0 이하로 잘못 들어와도 보고가 없는 주는 나누지 않고 null이다. 비율 하나하나가 0–100이라
 * 평균도 그 안이지만, 합계 문서가 어긋났을 때 응답의 꼴을 지키려고 0–100으로 자른다.
 */
export function averageOf(
  totals: WeekRateTotals,
  minUsers: number,
): number | null {
  if (totals.users < Math.max(minUsers, 1)) return null;
  const average = Math.round(totals.percentSum / totals.users);
  return Math.min(100, Math.max(0, average));
}

export function weekRateAverageHandler(
  deps: WeekRateAverageDeps,
): RequestHandler {
  const nowOf = deps.now ?? (() => new Date());
  return async (req, res) => {
    const config = deps.config();
    await checkAppCheck(req, res, deps.verifyAppCheck, config);
    if (
      !isWeekRateQuery(req.query) ||
      !isAcceptedWeek(req.query.week, nowOf())
    ) {
      throw new HttpError(
        400,
        "invalid_request",
        "Query does not name an accepted week.",
      );
    }
    const week = req.query.week;
    const body: WeekRateAverageResponse = {
      week,
      average: averageOf(await deps.store.totals(week), config.minUsers),
    };
    res.status(200).json(body);
  };
}

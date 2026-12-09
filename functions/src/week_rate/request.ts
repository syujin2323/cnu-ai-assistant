// /v1/week-rate 본문, 평균 읽기의 쿼리, 받는 주(docs/architecture.md '앱과 서버 사이 약속 (API)'의 주간 비율).
//
// 폰은 지난주(월–일)에 마감인 할 일 가운데 지킨 비율 하나만 보낸다. 주는 그 주 월요일의 날짜로 말하고, 어느 주를
// 받을지는 보내기와 평균 읽기가 같은 규칙(isAcceptedWeek)으로 정한다.
import { Ajv } from "ajv";
import addFormatsModule from "ajv-formats";

import { seoulDate } from "../ai/quota.js";
import weekRateRequestSchema from "./week_rate_request.schema.json" with { type: "json" };

// ajv-formats는 CommonJS 모듈이라 플러그인 함수가 default에 있다(src/ai/validate.ts와 같음).
const addFormats = addFormatsModule.default;

const ajv = new Ajv({ strict: true, allErrors: false });
addFormats(ajv, ["date"]);
const validateRequest = ajv.compile(weekRateRequestSchema);
// 평균 읽기의 쿼리는 키 하나라 스키마 파일을 따로 두지 않는다. week는 본문의 week와 같은 꼴이다.
const validateQuery = ajv.compile({
  type: "object",
  required: ["week"],
  properties: { week: weekRateRequestSchema.properties.week },
});

/** 폰이 보내는 한 주의 비율. 모르는 필드는 버린다. */
export interface WeekRateReport {
  /** 그 주 월요일(YYYY-MM-DD). 합계 문서의 키다. */
  week: string;
  /** 그 주에 마감인 할 일 가운데 지킨 것의 비율(0–100, 반올림한 정수). */
  percent: number;
}

/** 받는 주의 범위: 서버의 오늘(한국 달력 날짜)에서 이만큼 전부터 오늘까지의 월요일. */
const WEEK_MAX_AGE_DAYS = 21;

const DAY_MS = 24 * 60 * 60 * 1000;

/** 본문이 요청 스키마를 따르는지. 모르는 필드는 따지지 않는다. */
export function isWeekRateRequest(body: unknown): body is WeekRateReport {
  return validateRequest(body);
}

/** 평균 읽기의 쿼리(`?week=YYYY-MM-DD`)가 꼴을 따르는지. 같은 키를 두 번 주면(배열) 아니다. */
export function isWeekRateQuery(query: unknown): query is { week: string } {
  return validateQuery(query);
}

/** 검증한 본문에서 아는 필드만 꺼낸다. */
export function weekRateOf(body: WeekRateReport): WeekRateReport {
  return { week: body.week, percent: body.percent };
}

/**
 * [week]가 받는 주인지: 월요일이고 서버의 오늘에서 21일 전부터 오늘까지다. 지난주 월요일은 오늘에서 7–13일 전이라
 * 앱이 한 주쯤 늦게 보내도 받는다. [week]는 달력에 있는 날짜(스키마의 format date)여야 한다.
 */
export function isAcceptedWeek(week: string, now: Date): boolean {
  if (new Date(`${week}T00:00:00Z`).getUTCDay() !== 1) return false;
  const earliest = seoulDate(
    new Date(now.getTime() - WEEK_MAX_AGE_DAYS * DAY_MS),
  );
  return earliest <= week && week <= seoulDate(now);
}

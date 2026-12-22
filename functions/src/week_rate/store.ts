// 주마다 모은 비율의 합계와 하루 받은 수(docs/architecture.md '앱과 서버 사이 약속 (API)'의 주간 비율과 Firestore
// 컬렉션).
//
// 합계는 비공개 컬렉션 week_rates의 `<주 월요일>`이고 보고마다 보낸 수(users)와 비율 합(percentSum)에 더하기만 한다.
// 설치 토큰을 받지 않으므로 누가 보냈는지는 남지 않고, 합계에는 개인을 가리키는 값이 없어 지우는 기한을 두지 않는다.
// 하루 받은 수는 week_rate_usage의 `<YYYY-MM-DD>`(서비스 전체)에 세고 이틀 뒤 TTL로 지운다. 평균 읽기는 합계 문서
// 하나만 읽는다.
import {
  FieldValue,
  Timestamp,
  type Firestore,
} from "firebase-admin/firestore";

import { countOf, seoulDate, usageExpireAt } from "../ai/quota.js";
import type { WeekRateReport } from "./request.js";

export const WEEK_RATE_COLLECTION = "week_rates";
export const WEEK_RATE_USAGE_COLLECTION = "week_rate_usage";

/** 보고를 더했으면 ok, 그날 서비스 전체 상한에 걸려 더하지 않았으면 service_limit. */
export type WeekRateDecision = "ok" | "service_limit";

export interface WeekRateStore {
  /** [now]의 날짜에 받은 수가 [dailyLimit]보다 적으면 보고 하나를 그 주의 합계에 더한다. */
  add(
    report: WeekRateReport,
    now: Date,
    dailyLimit: number,
  ): Promise<WeekRateDecision>;
}

/** 한 주의 합계. 문서가 없거나 필드가 숫자가 아니면 그 값은 0이다. */
export interface WeekRateTotals {
  /** 받은 보고 수. */
  users: number;
  /** 받은 비율의 합. */
  percentSum: number;
}

export interface WeekRateTotalsReader {
  /** [week](그 주 월요일)의 합계를 읽는다. */
  totals(week: string): Promise<WeekRateTotals>;
}

/** 합계 문서의 값에서 합계를 꺼낸다. 문서가 없으면(undefined) 둘 다 0이다. */
export function totalsOf(data: unknown): WeekRateTotals {
  const fields = (typeof data === "object" && data !== null ? data : {}) as {
    users?: unknown;
    percentSum?: unknown;
  };
  return {
    users: finiteOrZero(fields.users),
    percentSum: finiteOrZero(fields.percentSum),
  };
}

function finiteOrZero(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value) ? value : 0;
}

/**
 * Firestore의 week_rates에 더하고 읽는 합계. 더할 때는 하루 받은 수와 합계를 트랜잭션 하나로 쓰고, 읽을 때는 합계
 * 문서 하나만 읽는다.
 */
export class FirestoreWeekRateStore
  implements WeekRateStore, WeekRateTotalsReader
{
  constructor(private readonly db: () => Firestore) {}

  async add(
    report: WeekRateReport,
    now: Date,
    dailyLimit: number,
  ): Promise<WeekRateDecision> {
    const db = this.db();
    const day = seoulDate(now);
    const usageRef = db.collection(WEEK_RATE_USAGE_COLLECTION).doc(day);
    const weekRef = db.collection(WEEK_RATE_COLLECTION).doc(report.week);
    return db.runTransaction(async (tx) => {
      const [usage] = await tx.getAll(usageRef);
      const count = countOf(usage?.data());
      if (count >= dailyLimit) return "service_limit";
      tx.set(usageRef, {
        count: count + 1,
        expireAt: Timestamp.fromDate(usageExpireAt(day)),
      });
      tx.set(
        weekRef,
        {
          users: FieldValue.increment(1),
          percentSum: FieldValue.increment(report.percent),
        },
        { merge: true },
      );
      return "ok";
    });
  }

  async totals(week: string): Promise<WeekRateTotals> {
    const snapshot = await this.db()
      .collection(WEEK_RATE_COLLECTION)
      .doc(week)
      .get();
    return totalsOf(snapshot.data());
  }
}

// 설치 토큰은 날짜별 횟수 문서의 이름에만 쓰고 의견 문서에는 넣지 않는다. 의견은 90일 뒤 TTL로 지운다.
import { Timestamp, type Firestore } from "firebase-admin/firestore";

import {
  countOf,
  decideQuota,
  seoulDate,
  usageExpireAt,
  type QuotaDecision,
  type QuotaLimits,
} from "../ai/quota.js";
import type { FeedbackSubmission } from "./submission.js";

export const FEEDBACK_COLLECTION = "feedback";
export const FEEDBACK_USAGE_COLLECTION = "feedback_usage";
export const FEEDBACK_KEEP_DAYS = 90;

const DAY_MS = 24 * 60 * 60 * 1000;

export function calculateFeedbackExpiry(sentAt: Date): Date {
  return new Date(sentAt.getTime() + FEEDBACK_KEEP_DAYS * DAY_MS);
}

export interface FeedbackStore {
  submit(
    installToken: string,
    submission: FeedbackSubmission,
    now: Date,
    limits: QuotaLimits,
  ): Promise<QuotaDecision>;
}

export class FirestoreFeedbackStore implements FeedbackStore {
  constructor(private readonly db: () => Firestore) {}

  async submit(
    installToken: string,
    submission: FeedbackSubmission,
    now: Date,
    limits: QuotaLimits,
  ): Promise<QuotaDecision> {
    const db = this.db();
    const day = seoulDate(now);
    const usage = db.collection(FEEDBACK_USAGE_COLLECTION);
    const totalRef = usage.doc(day);
    const installRef = usage.doc(`${day}_${installToken}`);
    const feedbackRef = db.collection(FEEDBACK_COLLECTION).doc(submission.id);
    return db.runTransaction(async (tx) => {
      const [total, install, stored] = await tx.getAll(
        totalRef,
        installRef,
        feedbackRef,
      );
      if (stored?.exists === true) return "ok";
      const totalCount = countOf(total?.data());
      const installCount = countOf(install?.data());
      const decision = decideQuota(installCount, totalCount, limits);
      if (decision !== "ok") return decision;
      const usageExpiry = Timestamp.fromDate(usageExpireAt(day));
      tx.set(totalRef, { count: totalCount + 1, expireAt: usageExpiry });
      tx.set(installRef, { count: installCount + 1, expireAt: usageExpiry });
      tx.set(feedbackRef, {
        category: submission.category,
        text: submission.text,
        appVersion: submission.appVersion,
        platform: submission.platform,
        createdAt: Timestamp.fromDate(now),
        expireAt: Timestamp.fromDate(calculateFeedbackExpiry(now)),
      });
      return decision;
    });
  }
}

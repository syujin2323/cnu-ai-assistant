// 주간 비율 합계 저장 테스트. Firestore는 트랜잭션의 읽기와 쓰기만 흉내 내는 가짜로 바꾼다.
import {
  FieldValue,
  Timestamp,
  type Firestore,
} from "firebase-admin/firestore";
import { describe, expect, it } from "vitest";

import { usageExpireAt } from "../../src/ai/quota.js";
import { FirestoreWeekRateStore } from "../../src/week_rate/store.js";

type Ref = { path: string };
interface Write {
  path: string;
  data: Record<string, unknown>;
  options: unknown;
}

/** 문서 [docs]를 읽고 쓴 것을 [writes]에 남기는 가짜. */
function fakeFirestore(docs: Record<string, Record<string, unknown>>) {
  const writes: Write[] = [];
  const tx = {
    getAll: async (...refs: Ref[]) =>
      refs.map(({ path }) => ({ data: () => docs[path] })),
    set: (ref: Ref, data: Record<string, unknown>, options?: unknown) =>
      writes.push({ path: ref.path, data, options }),
  };
  const db = {
    collection: (name: string) => ({
      doc: (id: string): Ref => ({ path: `${name}/${id}` }),
    }),
    runTransaction: <T>(fn: (t: typeof tx) => Promise<T>) => fn(tx),
  };
  return { db: db as unknown as Firestore, writes };
}

const NOW = new Date("2026-12-09T01:00:00Z"); // 2026-12-09 10:00 KST
const REPORT = { week: "2026-11-30", percent: 64 };

describe("FirestoreWeekRateStore", () => {
  it("counts the day and adds the report to its week in one transaction", async () => {
    const { db, writes } = fakeFirestore({
      "week_rate_usage/2026-12-09": { count: 4 },
    });

    const decision = await new FirestoreWeekRateStore(() => db).add(
      REPORT,
      NOW,
      5000,
    );

    expect(decision).toBe("ok");
    const [usage, week] = writes;
    expect(usage).toEqual({
      path: "week_rate_usage/2026-12-09",
      data: {
        count: 5,
        expireAt: Timestamp.fromDate(usageExpireAt("2026-12-09")),
      },
      options: undefined,
    });
    expect(week?.path).toBe("week_rates/2026-11-30");
    expect(week?.options).toEqual({ merge: true });
    expect(Object.keys(week?.data ?? {}).sort()).toEqual([
      "percentSum",
      "users",
    ]);
    const users = week?.data.users as FieldValue;
    const percentSum = week?.data.percentSum as FieldValue;
    expect(users.isEqual(FieldValue.increment(1))).toBe(true);
    expect(percentSum.isEqual(FieldValue.increment(64))).toBe(true);
  });

  it("writes nothing once the day reaches the limit", async () => {
    const { db, writes } = fakeFirestore({
      "week_rate_usage/2026-12-09": { count: 3 },
    });

    const decision = await new FirestoreWeekRateStore(() => db).add(
      REPORT,
      NOW,
      3,
    );

    expect(decision).toBe("service_limit");
    expect(writes).toEqual([]);
  });
});

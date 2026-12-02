// /v1/agent의 서명한 state 테스트.
import { describe, expect, it } from "vitest";

import {
  openState,
  sealState,
  StateError,
  stateKey,
  STATE_TTL_MS,
} from "../../src/ai/agent/state.js";

const KEY = stateKey("synthetic-secret-for-tests");
const INSTALL = "A".repeat(43);
const OTHER_INSTALL = "B".repeat(43);
const NOW = new Date("2026-10-12T01:30:00Z");
const HISTORY = [
  { role: "user", content: [{ type: "text", text: "{}" }] },
  { role: "assistant", content: [{ type: "text", text: "네." }] },
];

function codeOf(run: () => unknown): string {
  try {
    run();
  } catch (error) {
    expect(error).toBeInstanceOf(StateError);
    return (error as StateError).code;
  }
  throw new Error("did not throw");
}

describe("state", () => {
  it("봉한 state를 열면 대화와 도구 묶음 판이 그대로 나온다", () => {
    const state = sealState(KEY, INSTALL, 1, HISTORY, NOW);
    expect(openState(KEY, INSTALL, state, NOW)).toEqual({
      toolset: 1,
      history: HISTORY,
    });
  });

  it("같은 비밀값이면 키가 같고 다른 비밀값이면 다르다", () => {
    expect(stateKey("synthetic-secret-for-tests").equals(KEY)).toBe(true);
    expect(stateKey("another-synthetic-secret").equals(KEY)).toBe(false);
  });

  it("고친 state, 다른 키, 다른 설치, 꼴이 틀린 문자열은 state_invalid다", () => {
    const state = sealState(KEY, INSTALL, 1, HISTORY, NOW);
    const [body, mac] = state.split(".") as [string, string];
    const forged = Buffer.from(
      Buffer.from(body, "base64url")
        .toString("utf8")
        .replace('"toolset":1', '"toolset":9'),
    ).toString("base64url");
    expect(codeOf(() => openState(KEY, INSTALL, `${forged}.${mac}`, NOW))).toBe(
      "state_invalid",
    );
    expect(
      codeOf(() => openState(stateKey("other"), INSTALL, state, NOW)),
    ).toBe("state_invalid");
    expect(codeOf(() => openState(KEY, OTHER_INSTALL, state, NOW))).toBe(
      "state_invalid",
    );
    for (const bad of ["", "abc", "a.b.c", `${body}.`, `.${mac}`]) {
      expect(
        codeOf(() => openState(KEY, INSTALL, bad, NOW)),
        bad,
      ).toBe("state_invalid");
    }
  });

  it(`마지막 걸음에서 ${STATE_TTL_MS / 60000}분이 지나면 state_expired다`, () => {
    const state = sealState(KEY, INSTALL, 1, HISTORY, NOW);
    const edge = new Date(NOW.getTime() + STATE_TTL_MS);
    expect(openState(KEY, INSTALL, state, edge).toolset).toBe(1);
    const late = new Date(NOW.getTime() + STATE_TTL_MS + 1);
    expect(codeOf(() => openState(KEY, INSTALL, state, late))).toBe(
      "state_expired",
    );
  });
});

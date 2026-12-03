// /v1/agent의 state: 대화(제공사 메시지)를 서버가 서명해 앱에 맡기는 문자열(docs/decisions.md 2026-12-03 'AI 비서를
// 도구를 쓰는 에이전트로 바꾼다').
//
// 서버는 대화를 저장하지 않는다. 걸음마다 대화를 state로 돌려주고 다음 요청에서 그대로 받아 서명을 확인한다. 앱은
// state를 열어 보지 않고 06 AI 비서 화면이 닫히면 버린다. 서명 키는 LLM_API_KEY에서 HKDF로 뽑아 비밀값을 하나 더
// 두지 않는다(키를 바꾸면 그때까지의 대화가 모두 state_invalid가 되어 새로 시작함). state는 그 설치에만 쓸 수 있고
// (설치 토큰의 해시를 담음) 마지막 걸음에서 30분이 지나면 state_expired다.
import { createHash, createHmac, hkdfSync, timingSafeEqual } from "node:crypto";

import type { AgentHistory } from "./types.js";

/** state 꼴의 판. 꼴을 바꾸면 올리고, 다른 판은 state_invalid로 본다. */
export const STATE_VERSION = 1;

/** 마지막 걸음 뒤 state를 받아 주는 시간(밀리초). */
export const STATE_TTL_MS = 30 * 60 * 1000;

const HKDF_SALT = "cnu-planner";
const HKDF_INFO = "agent-state-v1";

export type StateErrorCode = "state_invalid" | "state_expired";

export class StateError extends Error {
  readonly code: StateErrorCode;

  constructor(code: StateErrorCode) {
    super(code);
    this.name = "StateError";
    this.code = code;
  }
}

interface StatePayload {
  v: number;
  /** 설치 토큰의 SHA-256(base64url 앞 22자). */
  install: string;
  /** 만료 시각(밀리초). */
  exp: number;
  toolset: number;
  history: AgentHistory;
}

/** 서명 키. [secret]은 LLM_API_KEY다. */
export function stateKey(secret: string): Buffer {
  return Buffer.from(hkdfSync("sha256", secret, HKDF_SALT, HKDF_INFO, 32));
}

function installHash(installToken: string): string {
  return createHash("sha256")
    .update(installToken)
    .digest("base64url")
    .slice(0, 22);
}

function sign(key: Buffer, body: string): Buffer {
  return createHmac("sha256", key).update(body).digest();
}

/** 대화를 서명한 state 문자열. */
export function sealState(
  key: Buffer,
  installToken: string,
  toolset: number,
  history: AgentHistory,
  now: Date,
): string {
  const payload: StatePayload = {
    v: STATE_VERSION,
    install: installHash(installToken),
    exp: now.getTime() + STATE_TTL_MS,
    toolset,
    history,
  };
  const body = Buffer.from(JSON.stringify(payload)).toString("base64url");
  return `${body}.${sign(key, body).toString("base64url")}`;
}

/** state를 열어 대화와 도구 묶음 판을 꺼낸다. 서명·설치·판이 맞지 않거나 지났으면 [StateError]를 던진다. */
export function openState(
  key: Buffer,
  installToken: string,
  state: string,
  now: Date,
): { toolset: number; history: AgentHistory } {
  const dot = state.indexOf(".");
  if (dot <= 0 || dot !== state.lastIndexOf(".")) {
    throw new StateError("state_invalid");
  }
  const body = state.slice(0, dot);
  const given = Buffer.from(state.slice(dot + 1), "base64url");
  const expected = sign(key, body);
  if (given.length !== expected.length || !timingSafeEqual(given, expected)) {
    throw new StateError("state_invalid");
  }
  let payload: StatePayload;
  try {
    payload = JSON.parse(Buffer.from(body, "base64url").toString("utf8"));
  } catch {
    throw new StateError("state_invalid");
  }
  if (
    payload.v !== STATE_VERSION ||
    payload.install !== installHash(installToken) ||
    !Array.isArray(payload.history) ||
    typeof payload.toolset !== "number"
  ) {
    throw new StateError("state_invalid");
  }
  if (typeof payload.exp !== "number" || now.getTime() > payload.exp) {
    throw new StateError("state_expired");
  }
  return { toolset: payload.toolset, history: payload.history };
}

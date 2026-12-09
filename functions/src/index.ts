// Cloud Functions 진입점(docs/architecture.md '한눈에 보기'의 서버, '앱과 서버 사이 약속 (API)').
//
// 모든 함수는 서울 리전(asia-northeast3)에 둔다. 지정하지 않으면 us-central1에 배포된다. /v1/... 경로는 모두
// HTTPS 함수 api 하나에 붙은 Express 앱이 받는다. 호출형(onCall)과 Hosting 리라이트는 쓰지 않는다. 서버 신호
// 푸시는 예약 함수 syncSignal이 보낸다.
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { setGlobalOptions } from "firebase-functions";
import { onRequest } from "firebase-functions/https";
import { onSchedule } from "firebase-functions/scheduler";

import type { AgentDeps } from "./ai/agent/endpoint.js";
import { stateKey } from "./ai/agent/state.js";
import { ClaudeProvider } from "./ai/claude.js";
import type { ParseDeps } from "./ai/parse.js";
import { FirestoreQuotaStore } from "./ai/quota.js";
import { createApp } from "./app.js";
import type { FeedbackDeps } from "./feedback/feedback.js";
import { FirestoreFeedbackStore } from "./feedback/store.js";
import {
  adminAppCheckConsumingVerifier,
  adminAppCheckVerifier,
} from "./http/app_check.js";
import type { MetricsDeps } from "./metrics/metrics.js";
import { FirestoreMetricsStore } from "./metrics/store.js";
import {
  aiAgentEnabled,
  aiDailyLimitPerInstall,
  aiDailyLimitTotal,
  appCheckEnforce,
  feedbackDailyLimitPerInstall,
  feedbackDailyLimitTotal,
  llmApiKey,
  syncSignalEnabled,
  weekRateDailyLimitTotal,
  weekRateMinUsers,
} from "./params.js";
import {
  runSyncSignal,
  SYNC_SIGNAL_SCHEDULE,
  type SyncSignalDeps,
  writeSyncSignalLog,
} from "./push/sync_signal.js";
import { apiRoutes } from "./routes.js";
import type { WeekRateAverageDeps } from "./week_rate/average.js";
import { FirestoreWeekRateStore } from "./week_rate/store.js";
import type { WeekRateDeps } from "./week_rate/week_rate.js";

setGlobalOptions({ region: "asia-northeast3" });
initializeApp();

/** 에뮬레이터가 켜는 환경 변수. 에뮬레이터에서는 App Check 검증을 건너뛴다(docs/architecture.md '실행 방법'). */
function isEmulator(): boolean {
  return process.env.FUNCTIONS_EMULATOR === "true";
}

/** 제공사 클라이언트. 비밀값은 요청을 처리할 때 처음 읽고, 인스턴스가 사는 동안 연결을 다시 쓴다. */
let claude: ClaudeProvider | undefined;

const parseDeps: ParseDeps = {
  provider: () => (claude ??= ClaudeProvider.withApiKey(llmApiKey.value())),
  quota: new FirestoreQuotaStore(() => getFirestore()),
  verifyAppCheck: adminAppCheckVerifier,
  config: () => ({
    limits: {
      perInstall: aiDailyLimitPerInstall.value(),
      total: aiDailyLimitTotal.value(),
    },
    enforceAppCheck: appCheckEnforce.value(),
    skipAppCheck: isEmulator(),
  }),
};

/** state 서명 키. 비밀값에서 처음 쓸 때 한 번 뽑는다. */
let agentStateKey: Buffer | undefined;

const agentDeps: AgentDeps = {
  provider: () => (claude ??= ClaudeProvider.withApiKey(llmApiKey.value())),
  stateKey: () => (agentStateKey ??= stateKey(llmApiKey.value())),
  quota: parseDeps.quota,
  verifyAppCheck: adminAppCheckVerifier,
  config: () => ({
    enabled: aiAgentEnabled.value(),
    limits: {
      perInstall: aiDailyLimitPerInstall.value(),
      total: aiDailyLimitTotal.value(),
    },
    enforceAppCheck: appCheckEnforce.value(),
    skipAppCheck: isEmulator(),
  }),
};

const metricsDeps: MetricsDeps = {
  store: new FirestoreMetricsStore(() => getFirestore()),
  verifyAppCheck: adminAppCheckVerifier,
  config: () => ({
    enforceAppCheck: appCheckEnforce.value(),
    skipAppCheck: isEmulator(),
  }),
};

const feedbackDeps: FeedbackDeps = {
  store: new FirestoreFeedbackStore(() => getFirestore()),
  verifyAppCheck: adminAppCheckVerifier,
  config: () => ({
    limits: {
      perInstall: feedbackDailyLimitPerInstall.value(),
      total: feedbackDailyLimitTotal.value(),
    },
    enforceAppCheck: appCheckEnforce.value(),
    skipAppCheck: isEmulator(),
  }),
};

/** /v1/week-rate의 합계. 보내기(POST)와 평균 읽기(GET)가 함께 쓴다. */
const weekRateStore = new FirestoreWeekRateStore(() => getFirestore());

/**
 * /v1/week-rate POST. App Check는 APP_CHECK_ENFORCE와 관계없이 늘 강제하므로 그 값을 읽지 않고, 같은 토큰을 다시
 * 쓰지 못하게 토큰을 쓴 것으로 적으며 검증한다.
 */
const weekRateDeps: WeekRateDeps = {
  store: weekRateStore,
  verifyAppCheck: adminAppCheckConsumingVerifier,
  config: () => ({
    dailyLimit: weekRateDailyLimitTotal.value(),
    skipAppCheck: isEmulator(),
  }),
};

/** /v1/week-rate GET(평균 읽기). 합계를 바꾸지 않으므로 App Check는 다른 경로처럼 APP_CHECK_ENFORCE를 따른다. */
const weekRateAverageDeps: WeekRateAverageDeps = {
  store: weekRateStore,
  verifyAppCheck: adminAppCheckVerifier,
  config: () => ({
    minUsers: weekRateMinUsers.value(),
    enforceAppCheck: appCheckEnforce.value(),
    skipAppCheck: isEmulator(),
  }),
};

/** API 함수. 비밀값은 쓰는 것만 묶는다. */
export const api = onRequest(
  {
    timeoutSeconds: 15,
    memory: "256MiB",
    minInstances: 0,
    concurrency: 80,
    cors: false,
    secrets: [llmApiKey],
  },
  createApp({
    routes: apiRoutes({
      parse: parseDeps,
      agent: agentDeps,
      metrics: metricsDeps,
      feedback: feedbackDeps,
      weekRate: weekRateDeps,
      weekRateAverage: weekRateAverageDeps,
    }),
  }),
);

const syncSignalDeps: SyncSignalDeps = {
  send: (message) => getMessaging().send(message),
  enabled: () => syncSignalEnabled.value(),
  log: writeSyncSignalLog,
};

/** 서버 신호 푸시. 15분마다 토픽 하나에 무음 푸시를 보낸다. 놓친 신호는 다시 보내지 않는다. */
export const syncSignal = onSchedule(
  {
    schedule: SYNC_SIGNAL_SCHEDULE,
    timeZone: "Asia/Seoul",
    retryCount: 0,
    timeoutSeconds: 30,
    memory: "256MiB",
    maxInstances: 1,
  },
  (event) => runSyncSignal(syncSignalDeps, event.scheduleTime),
);

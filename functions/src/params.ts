// Functions 설정값과 비밀값(docs/architecture.md '환경 변수').
//
// 설정값의 원본은 여기의 기본값이고, 바꿀 때는 기본값을 고치는 PR로 한다. 다른 값을 잠깐 쓸 때만
// functions/.env(커밋하지 않음)에 적고, 이름과 기본값은 functions/.env.example에 적는다.
// 비밀값은 쓰는 함수의 secrets 옵션에 묶고 `firebase functions:secrets:set <이름>`으로 Secret Manager에 넣는다.
// 값은 핸들러 안에서 .value()로 읽는다. 모듈 최상위에서 읽으면 배포가 실패한다.
import {
  defineBoolean,
  defineInt,
  defineSecret,
} from "firebase-functions/params";

/** 설치당 하루 AI 호출 한도(모든 AI 경로 합계). 넘으면 429 install_limit. */
export const aiDailyLimitPerInstall = defineInt("AI_DAILY_LIMIT_PER_INSTALL", {
  default: 30,
});

/** 서비스 전체 하루 AI 호출 상한. 넘으면 503 service_limit. 월 API 예산에 맞춘 시작값이다. */
export const aiDailyLimitTotal = defineInt("AI_DAILY_LIMIT_TOTAL", {
  default: 400,
});

/** 설치당 하루 의견 보내기 횟수. 넘으면 429 install_limit. */
export const feedbackDailyLimitPerInstall = defineInt(
  "FEEDBACK_DAILY_LIMIT_PER_INSTALL",
  { default: 3 },
);

/** 서비스 전체 하루 의견 보내기 상한. 넘으면 503 service_limit. */
export const feedbackDailyLimitTotal = defineInt("FEEDBACK_DAILY_LIMIT_TOTAL", {
  default: 300,
});

/** 서비스 전체 하루 주간 비율 보고 상한. 넘으면 503 service_limit. 남용을 막는 임시값이다. */
export const weekRateDailyLimitTotal = defineInt(
  "WEEK_RATE_DAILY_LIMIT_TOTAL",
  { default: 5000 },
);

/**
 * 주간 비율 평균을 주는 최소 보고 수. 이보다 적게 받은 주는 평균 대신 null을 준다(몇 사람의 비율이 드러나지 않게).
 * 임시값이다.
 */
export const weekRateMinUsers = defineInt("WEEK_RATE_MIN_USERS", {
  default: 20,
});

/**
 * true면 App Check 검증 실패를 401로 거부하고, false면 로그의 appCheck 필드에만 남긴다. /v1/week-rate POST는 이 값과
 * 관계없이 늘 강제한다.
 */
export const appCheckEnforce = defineBoolean("APP_CHECK_ENFORCE", {
  default: false,
});

/**
 * false면 서버 신호 푸시(예약 함수 syncSignal)를 보내지 않는다. 구독한 앱이 없는 토픽에 보내도 해가 없어 켜 둔다.
 */
export const syncSignalEnabled = defineBoolean("SYNC_SIGNAL_ENABLED", {
  default: true,
});

/**
 * true면 /v1/agent(AI 비서 에이전트)를 받는다. false면 404이고 앱은 /v1/parse로 동작한다. 평가를 통과하고 앱 쪽
 * Remote Config agent_open과 함께 켠다.
 */
export const aiAgentEnabled = defineBoolean("AI_AGENT_ENABLED", {
  default: false,
});

/** AI 게이트웨이의 제공사 API 키. 모델을 바꿔도 이름은 그대로 둔다. state 서명 키도 이것에서 뽑는다. */
export const llmApiKey = defineSecret("LLM_API_KEY");

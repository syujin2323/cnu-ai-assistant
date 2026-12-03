// AI 사용 동의 문구의 판(docs/screens.md 'AI 사용 동의', docs/decisions.md 2026-12-03 'AI 비서를 도구를 쓰는
// 에이전트로 바꾼다').
//
// 1판은 /v1/parse가 보내는 것(쓴 문장, 과목 이름, 오늘 날짜·요일·지금 시각)을 적은 문구이고, 2판은 AI 비서
// 에이전트(/v1/agent)가 더 보내는 것(할 일의 제목·마감·과목·종류·계획한 시간, 일정의 제목·시각)까지 적은 문구다.
// 보이는 문구는 실제로 보내는 대로 고른다: 에이전트가 열려 있으면(Remote Config `agent_open`) 2판이다.

import 'package:cnu_ai_assistant/domain/models/app_settings.dart';

/// 동의 문구의 판.
abstract final class AiConsentVersions {
  /// /v1/parse의 문구.
  static const parse = 1;

  /// AI 비서 에이전트의 문구.
  static const agent = 2;
}

/// 지금 보이고 동의를 적을 문구의 판.
int aiConsentVersionFor({required bool agentOpen}) =>
    agentOpen ? AiConsentVersions.agent : AiConsentVersions.parse;

/// AI를 켠 사람이 지금 문구에 다시 동의해야 하는지. 에이전트가 열린 뒤 1판에 동의한 사람이다(판을 적기 전의
/// 동의도 1판으로 본다).
bool needsAiReconsent(AppSettings settings, {required bool agentOpen}) =>
    settings.aiEnabled &&
    agentOpen &&
    (settings.aiConsentVersion ?? AiConsentVersions.parse) <
        AiConsentVersions.agent;

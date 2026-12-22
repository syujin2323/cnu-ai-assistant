// AI 사용 동의 문구의 판 테스트(domain/ai_consent.dart).

import 'package:cnu_ai_assistant/domain/ai_consent.dart';
import 'package:cnu_ai_assistant/domain/models/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('에이전트가 열려 있으면 2판, 아니면 1판에 동의를 적는다', () {
    expect(aiConsentVersionFor(agentOpen: true), AiConsentVersions.agent);
    expect(aiConsentVersionFor(agentOpen: false), AiConsentVersions.parse);
  });

  test('에이전트가 열린 뒤 1판(판이 없는 예전 동의 포함)에 동의한 사람만 다시 묻는다', () {
    final on = AppSettings.defaults.copyWith(aiEnabled: true);
    expect(needsAiReconsent(on, agentOpen: true), isTrue);
    expect(
      needsAiReconsent(on.copyWith(aiConsentVersion: 1), agentOpen: true),
      isTrue,
    );
    expect(
      needsAiReconsent(on.copyWith(aiConsentVersion: 2), agentOpen: true),
      isFalse,
    );
    // 에이전트가 닫혀 있으면 지금 문구(1판)가 맞다.
    expect(needsAiReconsent(on, agentOpen: false), isFalse);
    // AI를 끈 사람은 다시 묻지 않고 켤 때 묻는다.
    expect(needsAiReconsent(AppSettings.defaults, agentOpen: true), isFalse);
  });
}

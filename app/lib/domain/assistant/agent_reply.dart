// AI 비서 에이전트의 답을 06 대화로 옮기는 규칙(docs/decisions.md 2026-12-03 'AI 비서를 도구를 쓰는 에이전트로
// 바꾼다', 'AI 비서 에이전트의 도구는 /v1/parse의 출력을 그대로 쓰는 propose 하나와 할 일 도구로 나눈다').
//
// - 모델이 글로 한 말은 [AssistantText] 한 줄이다.
// - `propose`는 서버가 함께 준 /v1/parse 응답으로 지금 카드(일정·할 일·수업 변경·바꾸기·지우기·규칙·질문 답)를
//   만든다. 한 차례에 제안이 여럿이면 카드가 차례로 붙는다.
// - 학생이 카드에서 한 일은 다음 말과 함께 그 도구 호출의 결과로 보낸다([agentOutcomeOf]).

import 'package:cnu_ai_assistant/domain/assistant/assistant_message.dart';

/// 조회 도구(폰이 바로 답하고 다음 걸음을 부름).
const agentLookupTools = {'get_schedule', 'get_tasks', 'find_free_time'};

/// 학생의 말 한 번에 에이전트를 기다리는 시간(밀리초). 넘으면 응답 없음으로 본다(답변 C-12의 8초).
const int agentTurnTimeoutMs = 8000;

/// 한 도구 호출에서 나온 카드들에 학생이 한 일. 하나라도 저장했으면 saved, 모두 그대로 두기로 했으면
/// cancelled, 답 카드만 보였으면 shown, 그 밖에는 ignored(누르지 않고 새로 말함)다.
Map<String, String> agentOutcomeOf(Iterable<AssistantMessage> cards) {
  final statuses = [for (final card in cards) ?_statusOf(card)];
  if (statuses.contains(CardStatus.saved)) return const {'status': 'saved'};
  if (statuses.isNotEmpty &&
      statuses.every((status) => status == CardStatus.declined)) {
    return const {'status': 'cancelled'};
  }
  if (cards.isNotEmpty && cards.every((card) => card is AnswerCard)) {
    return const {'status': 'shown'};
  }
  return const {'status': 'ignored'};
}

CardStatus? _statusOf(AssistantMessage card) => switch (card) {
  EventCard(:final status) ||
  TaskCard(:final status) ||
  ExceptionCard(:final status) ||
  ChangeCard(:final status) ||
  RuleCard(:final status) ||
  RuleRemoveCard(:final status) => status,
  _ => null,
};

/// 지금 06이 카드로 보이지 못하는 도구(할 일 고치기·끝내기·지우기, 주간 리스트, 후보 고르기)의 안내. 할 일은
/// 03 할 일에서 바꾸라는 지금 안내를 쓴다(할 일 카드는 뒤 PR).
List<AssistantMessage> agentFallbackCards({required int Function() nextId}) => [
  InfoCard(nextId(), InfoKind.taskChange),
];

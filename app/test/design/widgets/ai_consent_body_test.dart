// AI 사용 동의 문구 테스트. docs/screens.md 'AI 사용 동의', 기획 답변 C-10(2판).

import 'package:cnu_ai_assistant/design/widgets/ai_consent_body.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<String> _textOf(WidgetTester tester, {required bool agent}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: AiConsentBody(agent: agent)),
      ),
    ),
  );
  return tester
      .widgetList<Text>(find.byType(Text))
      .map((text) => text.data ?? '')
      .join('\n');
}

void main() {
  testWidgets('1판은 /v1/parse가 보내는 것만 적는다', (tester) async {
    final text = await _textOf(tester, agent: false);
    expect(text, contains('AI 비서에 쓴 문장, 과목 이름, 오늘 날짜·요일·지금 시각'));
    expect(text, isNot(contains('할 일의 제목')));
  });

  testWidgets('2판은 에이전트가 보내는 항목, 보내지 않는 항목, 받는 곳, 보유 기간을 적는다', (tester) async {
    final text = await _textOf(tester, agent: true);
    for (final part in [
      '할 일의 제목·마감·과목·종류·계획한 시간, 일정의 제목·시각',
      '장소, 메모, 걸린 시간 기록, 난이도·중요도, 내 규칙, LMS 계정 정보',
      'Anthropic(미국)',
      '30일 안에 자동으로 지워요',
      '동의하지 않아도 AI 비서를 뺀 모든 기능을 쓸 수 있어요',
    ]) {
      expect(text, contains(part));
    }
    // 화면 문구는 '챗봇'이 아니라 'AI 비서'다(docs/decisions.md 2026-12-03).
    expect(text, isNot(contains('챗봇')));
  });
}

// AI 사용 동의 문구. docs/screens.md 'AI 사용 동의'.
//
// 14 온보딩 4단계, AI가 꺼진 상태에서 AI 기능(06 AI 비서, 12 '말로 정하기', 07 켜기)을 쓰려 할 때, 10 나 ›
// AI 켜기가 같은 내용을 보인다(버튼은 쓰는 쪽이 둔다). 실제로 보내는 항목만 적는다(07 알림 감지 조각은 그
// 기능이 들어가는 빌드(스토어 공개 뒤)부터). [agent]면 AI 비서 에이전트가 보내는 항목까지 적은 2판이고
// (domain/ai_consent.dart), 기획 답변 C-10의 문구를 'AI 비서'로 바꿔 쓰며 받는 곳과 보유 기간은 공개 처리방침
// 4항과 같게 적는다. 1판은 보관 일수와 학습하지 않는다는 약속을 쓰지 않는다.

import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// AI 사용 동의 문구.
class AiConsentBody extends StatelessWidget {
  const AiConsentBody({super.key, this.agent = false});

  /// AI 비서 에이전트의 2판 문구를 보일지.
  final bool agent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget section(String title, List<String> lines) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.body.copyWith(
              fontWeight: AppText.semibold,
              color: colors.ink,
            ),
          ),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s8),
              child: Text(
                line,
                style: AppText.body.copyWith(color: colors.ink2),
              ),
            ),
        ],
      ),
    );
    if (agent) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          section('보내는 항목', const [
            'AI 비서에 쓴 문장, 과목 이름, 오늘 날짜·요일·지금 시각',
            'AI 비서가 찾아보는 할 일의 제목·마감·과목·종류·계획한 시간, 일정의 제목·시각',
          ]),
          section('보내지 않는 항목', const [
            '장소, 메모, 걸린 시간 기록, 난이도·중요도, 내 규칙, LMS 계정 정보',
          ]),
          section('받는 곳', const [
            'Anthropic(미국). 앱 서버(서울 리전)를 거쳐 가고, 앱 서버는 이 내용을 저장하거나 로그에 남기지 않아요.',
          ]),
          section('보내는 때와 방법', const [
            'AI 비서에 말을 쓸 때와 AI 비서가 일정·할 일을 찾아볼 때마다, 암호화된 연결로 보내요.',
          ]),
          section('이용 목적', const ['AI 비서의 답과 제안 만들기']),
          section('보유 기간', const [
            'Anthropic은 받은 내용을 30일 안에 자동으로 지워요. 이용 정책 위반으로 분류된 내용은 더 오래 보관될 수 있고, AI 모델 학습에는 쓰지 않아요.',
          ]),
          section('알아 둘 것', const [
            '동의하기 전에는 아무것도 보내지 않아요.',
            '하루에 쓸 수 있는 횟수가 정해져 있어요.',
            '동의하지 않아도 AI 비서를 뺀 모든 기능을 쓸 수 있어요. 동의는 ‘나’ 탭 › AI에서 언제든 거둘 수 있고, 거두면 AI 비서를 쓸 수 없어요.',
          ]),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section('보내는 것', const ['AI 비서에 쓴 문장, 과목 이름, 오늘 날짜·요일·지금 시각을 보내요.']),
        section('가는 곳', const [
          '앱 서버(서울 리전)를 거쳐 해외 AI 제공사로 가요. 앱은 이 내용을 일정·할 일·규칙으로 바꾸고 질문을 읽는 데 써요.',
          '앱 서버는 문장을 저장하거나 로그에 남기지 않아요.',
        ]),
        section('알아 둘 것', const [
          '동의하기 전에는 아무것도 보내지 않아요.',
          '하루에 쓸 수 있는 횟수가 정해져 있어요.',
          '동의하지 않아도 일정·할 일은 직접 넣을 수 있고, ‘나’ 탭 › AI에서 언제든 바꿀 수 있어요.',
        ]),
      ],
    );
  }
}

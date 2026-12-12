// AI 사용 동의 시트. docs/screens.md 'AI 사용 동의'.
//
// AI가 꺼진 상태에서 AI를 켜려 할 때(10 나 › AI 사용. 06 AI 비서·12 '말로 정하기'·07 켜기도 같은 시트를 쓴다)
// 공용 문구 [AiConsentBody]로 묻는다. 동의를 적는 것(`settings`의 `aiEnabled` true와 `aiConsentAt`)은 부르는
// 쪽이 한다. '동의 문구 다시 보기'는 버튼 하나로 같은 문구를 보인다. 06 AI 비서는 먼저 쓴 문장을 '동의하면
// 보낼 문장'으로 함께 보이고 동의하면 그 문장을 보낸다(screens.md 'AI 사용 동의'). 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/ai_consent_body.dart';
import 'package:cnu_ai_assistant/design/widgets/app_sheet.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:material_ui/material_ui.dart';

/// AI 사용 동의를 묻는다. [동의하고 켜기]면 true, [동의하지 않음]이나 닫으면 false다. [pendingText]가 있으면
/// '동의하면 보낼 문장'으로 보인다(06 AI 비서에서 AI가 꺼진 채 문장을 보냈을 때).
///
/// [agent]면 AI 비서 에이전트의 2판 문구를 보인다. [again]이면 예전 문구에 동의한 사람에게 새 문구로 다시 묻는
/// 것이라 머리말이 다르다.
Future<bool> showAiConsentSheet(
  BuildContext context,
  MotionLevel motion, {
  String? pendingText,
  bool agent = false,
  bool again = false,
}) async =>
    await showAppSheet<bool>(
      context: context,
      motion: motion,
      builder: (context) => _AiConsentSheet(
        ask: true,
        pendingText: pendingText,
        agent: agent,
        again: again,
      ),
    ) ??
    false;

/// 동의 문구를 다시 보인다. [consentedOn]이 있으면 제목 아래에 '{날짜}에 동의했어요'를 둔다.
Future<void> showAiConsentReview(
  BuildContext context,
  MotionLevel motion, {
  String? consentedOn,
  bool agent = false,
}) => showAppSheet<void>(
  context: context,
  motion: motion,
  builder: (context) =>
      _AiConsentSheet(ask: false, consentedOn: consentedOn, agent: agent),
);

class _AiConsentSheet extends StatelessWidget {
  const _AiConsentSheet({
    required this.ask,
    this.consentedOn,
    this.pendingText,
    this.agent = false,
    this.again = false,
  });

  /// 2판 문구(AI 비서 에이전트).
  final bool agent;

  /// 예전 문구에 동의한 사람에게 다시 묻는지.
  final bool again;

  /// 동의를 묻는지(아니면 다시 보기).
  final bool ask;

  /// 다시 보기에서 동의한 날('11월 18일').
  final String? consentedOn;

  /// 동의하면 보낼 문장.
  final String? pendingText;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final lead = ask && again
        ? 'AI 비서가 이제 일정·할 일을 찾아보고 답해요. 그래서 보내는 항목이 늘었어요. 계속 쓰려면 다시 동의해 주세요.'
        : ask && agent
        ? 'AI 비서에 말을 쓰면 답을 만들려고 아래 정보가 미국에 있는 AI 서비스 제공사로 가요. 이 정보는 답을 만드는 데만 써요.'
        : ask
        ? 'AI 비서에게 말로 일정·할 일·규칙을 넣을 때 쓰는 기능이에요. 쓰려면 동의가 필요해요.'
        : consentedOn == null
        ? null
        : '$consentedOn에 동의했어요';
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s4,
        AppSpace.screen,
        AppSpace.s20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: KeepAllText(
              ask && agent
                  ? 'AI 비서 이용을 위한 개인정보 국외 이전 동의'
                  : ask
                  ? 'AI를 쓸까요?'
                  : 'AI에 보내는 것',
              style: AppText.title,
            ),
          ),
          if (lead != null) ...[
            const SizedBox(height: AppSpace.s4),
            KeepAllText(
              lead,
              style: AppText.small.copyWith(color: colors.muted),
            ),
          ],
          if (pendingText case final text?) ...[
            const SizedBox(height: AppSpace.s16),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s16,
                vertical: AppSpace.s12,
              ),
              decoration: BoxDecoration(
                color: colors.tint,
                borderRadius: BorderRadius.circular(AppRadius.notice),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '동의하면 보낼 문장',
                    style: AppText.caption.copyWith(
                      color: colors.muted,
                      fontWeight: AppText.semibold,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Text(text, style: AppText.body.copyWith(color: colors.ink)),
                ],
              ),
            ),
          ],
          AiConsentBody(agent: agent),
          const SizedBox(height: AppSpace.s24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(ask ? true : null),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text(ask ? '동의하고 켜기' : '확인'),
          ),
          if (ask) ...[
            const SizedBox(height: AppSpace.s8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSize.minTouch),
              ),
              child: const Text('동의하지 않음'),
            ),
          ],
        ],
      ),
    );
  }
}

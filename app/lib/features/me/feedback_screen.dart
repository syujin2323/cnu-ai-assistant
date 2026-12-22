import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/motion/layer_route.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/app_toast.dart';
import 'package:cnu_ai_assistant/design/widgets/form_parts.dart';
import 'package:cnu_ai_assistant/domain/feedback.dart';
import 'package:cnu_ai_assistant/features/me/feedback_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const _categoryLabels = {
  FeedbackCategory.bug: '오류',
  FeedbackCategory.idea: '제안',
  FeedbackCategory.other: '기타',
};

Future<void> openFeedbackScreen(BuildContext context, WidgetRef ref) {
  ref.read(feedbackControllerProvider.notifier).resetStatus();
  return Navigator.of(context, rootNavigator: true).push(
    layerRoute<void>(
      builder: (_) => const FeedbackScreen(),
      motion: MotionScope.of(context),
    ),
  );
}

class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  late final TextEditingController _text = TextEditingController(
    text: ref.read(feedbackControllerProvider).draft.text,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final status = await ref.read(feedbackControllerProvider.notifier).send();
    if (status != FeedbackSendStatus.sent || !mounted) return;
    ref.read(toastControllerProvider.notifier).show('의견을 보냈어요. 고마워요');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final form = ref.watch(feedbackControllerProvider);
    final controller = ref.read(feedbackControllerProvider.notifier);
    final limited = isFeedbackLimitReached(
      form,
      ref.watch(clockProvider).now(),
    );
    final sending = form.status == FeedbackSendStatus.sending;
    return PopScope(
      canPop: !sending,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s4),
                  child: IconButton(
                    tooltip: '닫기',
                    onPressed: sending
                        ? null
                        : () => Navigator.of(context).maybePop(),
                    icon: AppIcon(
                      AppIconName.close,
                      size: 22,
                      color: colors.ink2,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen,
                    AppSpace.s4,
                    AppSpace.screen,
                    AppSpace.s24,
                  ),
                  children: [
                    Semantics(
                      header: true,
                      child: const Text('의견 보내기', style: AppText.heading),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      '보내 주신 글은 모두 읽고 앱을 고칠 때 써요',
                      style: AppText.small.copyWith(color: colors.muted),
                    ),
                    const FormLabel('종류', trailing: '선택'),
                    Wrap(
                      spacing: AppSpace.s8,
                      runSpacing: AppSpace.s8,
                      children: [
                        for (final MapEntry(key: category, value: label)
                            in _categoryLabels.entries)
                          ChoiceChipButton(
                            label: label,
                            selected: form.draft.category == category,
                            onTap: sending
                                ? null
                                : () => controller.toggleCategory(category),
                          ),
                      ],
                    ),
                    const FormLabel('내용'),
                    TextField(
                      controller: _text,
                      enabled: !sending,
                      minLines: 6,
                      maxLines: 12,
                      keyboardType: TextInputType.multiline,
                      decoration: formInputDecoration(
                        context,
                        hint: '예: 시간표를 불러올 때 수업 하나가 빠져요',
                      ),
                      onChanged: controller.editText,
                    ),
                    _LengthRow(draft: form.draft),
                    const FormNote(
                      '쓴 글, 고른 종류, 앱 버전, 기기 종류(Android·iPhone)를 보내요. '
                      '학번이나 이름은 보내지 않고, 90일이 지나면 지워요. '
                      '하루 ${FeedbackLimits.sendsPerDay}번까지 보낼 수 있어요. '
                      '글에 연락처나 학번은 적지 말아 주세요. 답장이 필요하면 문의 메일로 보내 주세요.',
                    ),
                  ],
                ),
              ),
              ToastAnchor(
                child: ColoredBox(
                  color: colors.bg,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.screen,
                      AppSpace.s8,
                      AppSpace.screen,
                      AppSpace.s12 + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _StatusLine(
                          limited: limited,
                          failed: form.status == FeedbackSendStatus.failed,
                        ),
                        FilledButton(
                          onPressed:
                              form.draft.isSendable && !sending && !limited
                              ? _send
                              : null,
                          child: Text(sending ? '보내는 중이에요' : '보내기'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LengthRow extends StatelessWidget {
  const _LengthRow({required this.draft});

  final FeedbackDraft draft;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final range = FeedbackLimits.textLengthRange;
    final hint = draft.isTooLong
        ? '${range.high}자를 넘었어요'
        : draft.textLength < range.low
        ? '${range.low}자 이상 써 주세요'
        : '';
    final color = draft.isTooLong ? colors.alert : colors.muted;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s4),
      child: Row(
        children: [
          Expanded(
            child: Text(hint, style: AppText.caption.copyWith(color: color)),
          ),
          Text(
            '${draft.textLength}/${range.high}',
            style: AppText.caption.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.limited, required this.failed});

  final bool limited;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final text = limited
        ? '오늘은 더 보낼 수 없어요. 내일 다시 보내 주세요'
        : failed
        ? '보내지 못했어요. 쓴 글은 그대로예요'
        : null;
    if (text == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s8),
        child: Text(
          text,
          style: AppText.small.copyWith(color: AppColors.of(context).alert),
        ),
      ),
    );
  }
}

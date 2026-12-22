// 06 AI 비서 에이전트의 할 일 카드: 할 일 고치기·끝내기·지우기·주간 리스트 넣기·빼기, 후보 고르기, 이번 주 할 일
// 목록. docs/screens.md '06 AI 비서'의 에이전트, 기획 답변 C-2–C-8.

import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/assistant/assistant_message.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/assistant/assistant_controller.dart';
import 'package:cnu_ai_assistant/features/assistant/widgets/card_parts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 끝내기 카드의 걸린 시간 칩(분, 임시값. 03 할 일의 '얼마나 걸렸어요?'와 같은 값).
const _tookChips = [30, 60, 90, 120, 180];

/// 할 일 요청 카드.
class TaskRequestCardView extends ConsumerWidget {
  const TaskRequestCardView({super.key, required this.card});

  final TaskRequestCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final controller = ref.read(assistantControllerProvider.notifier);
    final saving = card.status == CardStatus.saving;
    final pending = card.status == CardStatus.pending;
    final (kicker, action, done) = switch (card.kind) {
      TaskRequestKind.change => ('할 일 · 고치기', '바꾸기', '바꿨어요'),
      TaskRequestKind.done => ('할 일 · 끝내기', '끝내기', '끝냈어요'),
      TaskRequestKind.remove =>
        card.lms ? ('할 일 · 숨기기', '숨기기', '숨겼어요') : ('할 일 · 지우기', '지우기', '지웠어요'),
      TaskRequestKind.weekAdd => ('이번 주 할 일 · 넣기', '넣기', '넣었어요 · 바로 다시 계산했어요'),
      TaskRequestKind.weekRemove => (
        '이번 주 할 일 · 빼기',
        '빼기',
        '뺐어요 · 바로 다시 계산했어요',
      ),
    };
    final destructive =
        card.kind == TaskRequestKind.remove ||
        card.kind == TaskRequestKind.weekRemove;
    return AssistantCardFrame(
      icon: switch (card.kind) {
        TaskRequestKind.done => AppIconName.check,
        TaskRequestKind.remove => AppIconName.close,
        _ => AppIconName.tasks,
      },
      kicker: kicker,
      children: [
        CardTitle(card.title),
        for (final line in card.lines)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s4),
            child: Text(
              line,
              style: AppText.small.copyWith(color: colors.ink2),
            ),
          ),
        if (card.kind == TaskRequestKind.done && pending)
          CardDetailRow(
            label: '걸린 시간',
            child: Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: [
                for (final minutes in {
                  ..._tookChips,
                  ?card.actualMin,
                }.toList()..sort())
                  ChoiceChip(
                    label: Text(durationText(minutes)),
                    selected: minutes == card.actualMin,
                    onSelected: (on) => controller.setTaskRequestActual(
                      card.id,
                      on ? minutes : null,
                    ),
                  ),
              ],
            ),
          ),
        switch (card.status) {
          CardStatus.pending || CardStatus.saving => CardActions(
            primary: FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: colors.alert,
                      foregroundColor: colors.onStrong,
                    )
                  : null,
              onPressed: saving
                  ? null
                  : () => controller.applyTaskRequest(card.id),
              child: Text(action),
            ),
            secondary: OutlinedButton(
              onPressed: saving ? null : () => controller.skipCard(card.id),
              child: const Text('그대로 두기'),
            ),
          ),
          CardStatus.saved => CardDone(text: done),
          CardStatus.declined => const CardSkipped('그대로 뒀어요'),
        },
      ],
    );
  }
}

/// 할 일 후보를 고르는 카드. 고르면 고른 것만 남고 AI 비서가 이어서 답한다.
class TaskPickCardView extends ConsumerWidget {
  const TaskPickCardView({
    super.key,
    required this.card,
    required this.ruleMode,
  });

  final TaskPickCard card;
  final bool ruleMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(assistantControllerProvider.notifier);
    final picked = card.picked;
    return AssistantCardFrame(
      icon: AppIconName.tasks,
      kicker: '할 일 · 고르기',
      children: [
        CardTitle(card.question),
        if (picked == null) ...[
          const SizedBox(height: AppSpace.s8),
          for (final (index, option) in card.options.indexed)
            CardOptionRow(
              label: option.title,
              sub: option.sub,
              onTap: () =>
                  controller.pickTask(card.id, index, ruleMode: ruleMode),
            ),
        ] else
          CardDone(text: card.options[picked].title),
      ],
    );
  }
}

/// 이번 주 할 일 목록 답 카드.
class WeekListCardView extends StatelessWidget {
  const WeekListCardView({super.key, required this.card});

  final WeekListCard card;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AssistantCardFrame(
      icon: AppIconName.tasks,
      kicker: '이번 주 할 일',
      children: [
        CardTitle(card.summary),
        for (final line in card.lines)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.required ? '${line.title} · 필수' : line.title,
                  style: AppText.body.copyWith(color: colors.ink),
                ),
                Text(
                  line.sub,
                  style: AppText.small.copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

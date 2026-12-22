// 02 홈 알림 카드. docs/screens.md '02 홈'의 알림 카드 표, `domain/home_notice_card.dart`.
//
// 보일 것은 [NoticeCard]이고, 모양은 피드백 카드(머리말 줄, 제목, 한 줄, 버튼 줄)를 따른다. 칩은 카드 안에 편다:
// 제출 확인은 처음부터, '아직이에요'와 세 번 못 함의 [부분 목표]는 누르면 편다. 칩 옆 '직접 입력'은 분을 받고, 걸린
// 시간이 5분 미만이거나 예상의 5배·12시간을 넘으면 '{길이}이 맞나요?'로 한 번 묻는다(`tookNeedsConfirm`). 버튼과
// 칩은 콜백으로 알리고 저장은 `home_notice_actions.dart`가 한다. 머리말과 칩 위 물음은 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/motion/press.dart';
import 'package:cnu_ai_assistant/design/motion/rise.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/home_notice_card.dart';
import 'package:cnu_ai_assistant/domain/models/home_notice.dart';
import 'package:cnu_ai_assistant/domain/task_took.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/today/home_notice_actions.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 02 홈 알림 카드.
class NoticeCardView extends StatefulWidget {
  const NoticeCardView({
    super.key,
    required this.card,
    required this.onAction,
    required this.onMinutes,
    this.partialChoices = const [],
    this.estimate,
  });

  final NoticeCard card;

  /// 칩을 펴지 않는 버튼을 눌렀을 때.
  final ValueChanged<NoticeAction> onAction;

  /// 칩이나 직접 입력으로 분을 골랐을 때.
  final void Function(NoticeMinutes kind, int minutes) onMinutes;

  /// 세 번 못 함 [부분 목표]의 칩(분). 비면 그 버튼을 두지 않는다.
  final List<int> partialChoices;

  /// 그 할 일의 예상 시간(분). 걸린 시간 직접 입력을 확인할 때 쓴다.
  final int? estimate;

  @override
  State<NoticeCardView> createState() => _NoticeCardViewState();
}

class _NoticeCardViewState extends State<NoticeCardView> {
  /// 편 칩(제출 확인은 처음부터 편다).
  NoticeMinutes? _open;

  /// 직접 입력 칸을 열었는지.
  bool _typing = false;

  /// 한 번 더 확인할 직접 입력 값(분).
  int? _confirm;

  final _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.card.notice.kind == HomeNoticeKind.submitted) {
      _open = NoticeMinutes.took;
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _toggle(NoticeMinutes kind) => setState(() {
    _open = _open == kind ? null : kind;
    _typing = false;
    _confirm = null;
    _input.clear();
  });

  void _pick(int minutes) => widget.onMinutes(_open!, minutes);

  void _submitTyped() {
    final minutes = int.tryParse(_input.text.trim());
    if (minutes == null || minutes <= 0) return;
    if (_open == NoticeMinutes.took &&
        tookNeedsConfirm(minutes, estimate: widget.estimate)) {
      setState(() => _confirm = minutes);
      return;
    }
    _pick(minutes);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final card = widget.card;
    final (icon, kicker) = _head(card.notice.kind);
    final buttons = <Widget>[
      for (final (action, label) in card.actions)
        if (action != NoticeAction.partial || widget.partialChoices.isNotEmpty)
          _button(
            action,
            label,
            // 첫 버튼이 주 버튼이다. [건너뛰기]는 하나뿐이어도 주 버튼이 아니다.
            primary:
                action == card.actions.first.$1 && action != NoticeAction.skip,
          ),
    ];
    return Rise(
      key: ValueKey('notice-${card.notice.id}'),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s16,
            AppSpace.s12,
            AppSpace.s16,
            AppSpace.s16,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: colors.edge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIcon(icon, size: 15, color: colors.accent),
                  const SizedBox(width: AppSpace.s4 + 2),
                  Expanded(
                    child: Text(
                      kicker,
                      style: AppText.caption.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
              KeepAllText(card.title, style: AppText.title),
              if (card.body case final body?) ...[
                const SizedBox(height: 2),
                KeepAllText(
                  body,
                  style: AppText.small.copyWith(color: colors.ink2),
                ),
              ],
              if (_open case final open?) ...[
                const SizedBox(height: AppSpace.s12),
                _chips(open),
              ],
              if (buttons.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s12),
                Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s8,
                  children: buttons,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(NoticeAction action, String label, {required bool primary}) {
    final VoidCallback onPressed = switch (action) {
      NoticeAction.notYet => () => _toggle(NoticeMinutes.extra),
      NoticeAction.partial => () => _toggle(NoticeMinutes.partial),
      _ => () => widget.onAction(action),
    };
    return primary
        ? FilledButton(onPressed: onPressed, child: Text(label))
        : OutlinedButton(onPressed: onPressed, child: Text(label));
  }

  /// 편 칩과 직접 입력.
  Widget _chips(NoticeMinutes open) {
    final colors = AppColors.of(context);
    final confirm = _confirm;
    if (confirm != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${withJosa(tookText(confirm), Josa.iGa)} 맞나요?',
            style: AppText.body.copyWith(fontWeight: AppText.semibold),
          ),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              FilledButton(
                onPressed: () => _pick(confirm),
                child: const Text('맞아요'),
              ),
              OutlinedButton(
                onPressed: () => setState(() => _confirm = null),
                child: const Text('다시 입력'),
              ),
            ],
          ),
        ],
      );
    }
    final values = switch (open) {
      NoticeMinutes.extra || NoticeMinutes.took => widget.card.chips,
      NoticeMinutes.partial => widget.partialChoices,
    };
    final question = switch (open) {
      NoticeMinutes.extra => '얼마나 더 걸릴까요?',
      NoticeMinutes.took => null,
      NoticeMinutes.partial => '얼마만큼만 놓을까요?',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (question != null) ...[
          Text(question, style: AppText.small.copyWith(color: colors.ink2)),
          const SizedBox(height: AppSpace.s8),
        ],
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final minutes in values)
              _Chip(
                label: open == NoticeMinutes.took && minutes >= tookLongMin
                    ? '3시간 이상'
                    : durationText(minutes),
                onTap: () => _pick(minutes),
              ),
            if (open != NoticeMinutes.partial)
              _Chip(
                label: '직접 입력',
                onTap: () => setState(() => _typing = !_typing),
              ),
          ],
        ),
        if (_typing) ...[
          const SizedBox(height: AppSpace.s8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    hintText: '분',
                    suffixText: '분',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _submitTyped(),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              FilledButton(onPressed: _submitTyped, child: const Text('저장')),
            ],
          ),
        ],
      ],
    );
  }
}

/// 카드 종류의 아이콘과 머리말.
(AppIconName, String) _head(HomeNoticeKind kind) => switch (kind) {
  HomeNoticeKind.eventOverlap => (AppIconName.warning, '일정이 겹쳐요'),
  HomeNoticeKind.dueEarlier => (AppIconName.clock, '마감이 바뀌었어요'),
  HomeNoticeKind.askDone => (AppIconName.checkSquare, '할 일 확인'),
  HomeNoticeKind.submitted => (AppIconName.check, 'LMS 제출 확인'),
  HomeNoticeKind.lmsGone => (AppIconName.info, 'LMS 변경'),
  HomeNoticeKind.missedThrice => (AppIconName.hourglass, '계획 바꾸기'),
  HomeNoticeKind.unknown => (AppIconName.info, '알림'),
};

/// 시간 칩 하나.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      child: Press(
        child: Material(
          color: colors.surface,
          shape: StadiumBorder(side: BorderSide(color: colors.edge)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSize.minTouch,
                minWidth: 64,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: AppText.body.copyWith(
                      fontSize: 14,
                      fontWeight: AppText.semibold,
                      color: colors.accent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

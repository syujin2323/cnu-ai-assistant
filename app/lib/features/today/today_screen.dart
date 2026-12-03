// 02 홈(오늘 탭 `/today`). docs/screens.md '02 홈'.
//
// 위에서부터 머리(날짜와 '{지금} · 남은 일정 N개 · 할 일 N개', 오른쪽에 01 계획을 여는 [계획]), 다시 로그인 칩,
// 피드백 카드, 오늘 시간표다. [계획]은 01 계획을 push로 열어 닫으면 이 화면으로 돌아온다(docs/decisions.md
// 2026-11-19 ''아침 브리핑'을 '계획'으로 부르고 02 홈에서도 연다').
// 시간표에는 확정한 할 일만 있고(제안은 보이지 않음), 지난 일정은 '지난 일정 N개 보기'로 접으며 '일간 보기 ›'가
// 09 일간을 연다. 블록의 체크는 블록 완료를 켜고 끈다. 블록을 누르면 근거 시트(그 [옮기기]는 옮기기 시트), 수업·
// 일정·고정 일정을 누르면 일정 정보 시트, 빈 시간 카드와 피드백 카드의 [빈 시간에 할 일 놓기]를 누르면 빈 시간에
// 놓기 시트를 연다. 시간 부족·빈 시간 없음 카드와 끌어 옮기기는 그 카드 PR(W8, S3)에서 붙인다.
// 화면을 떠나면(다른 탭이나 전체 화면이 덮음) 피드백 카드의 방금 한 답과 그 되돌리기 기록을 버린다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/motion/press.dart';
import 'package:cnu_ai_assistant/design/motion/rise.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/day_timeline.dart';
import 'package:cnu_ai_assistant/design/widgets/day_timeline_layout.dart';
import 'package:cnu_ai_assistant/design/widgets/lms_status_line.dart';
import 'package:cnu_ai_assistant/domain/home_feedback.dart';
import 'package:cnu_ai_assistant/domain/lms_status.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/lms_connect/lms_actions.dart';
import 'package:cnu_ai_assistant/features/today/block_actions.dart';
import 'package:cnu_ai_assistant/features/today/event_info_actions.dart';
import 'package:cnu_ai_assistant/features/today/free_slot_actions.dart';
import 'package:cnu_ai_assistant/domain/home_notice_card.dart';
import 'package:cnu_ai_assistant/domain/task_took.dart';
import 'package:cnu_ai_assistant/features/today/home_notice_actions.dart';
import 'package:cnu_ai_assistant/features/today/home_notice_controller.dart';
import 'package:cnu_ai_assistant/domain/models/home_notice.dart';
import 'package:cnu_ai_assistant/domain/recommend.dart';
import 'package:cnu_ai_assistant/features/today/recommend_actions.dart';
import 'package:cnu_ai_assistant/features/today/recommend_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/recommend_card.dart';
import 'package:cnu_ai_assistant/features/today/today_controller.dart';
import 'package:cnu_ai_assistant/features/today/urgent_actions.dart';
import 'package:cnu_ai_assistant/features/today/urgent_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/urgent_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/feedback_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/notice_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_review_card.dart';
import 'package:cnu_ai_assistant/features/lms_connect/lms_system_band_slot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 02 홈.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  /// 지난 일정을 펼쳤는지.
  bool _showPast = false;

  /// 이 화면이 보이는지(다른 탭이나 덮는 전체 화면이면 false).
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    // 전에 있던 02 홈에서 한 답은 이 화면의 것이 아니다(그 화면을 떠난 것).
    _leaveLater();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 하단 탭의 다른 가지로 가거나 전체 화면이 이 화면을 덮으면 그 아래 화면의 티커가 꺼진다. 그때를 화면을
    // 떠난 것으로 본다(시트는 덮어도 티커가 남으므로 떠난 것이 아님).
    final visible = TickerMode.valuesOf(context).enabled;
    if (_visible && !visible) _leaveLater();
    _visible = visible;
  }

  /// 피드백 카드의 방금 한 답을 버린다. 위젯 생명 주기 안에서는 provider를 바꿀 수 없으므로 그 뒤에 한다.
  void _leaveLater() => Future.microtask(() {
    if (mounted) ref.read(homeAnswerProvider.notifier).leave();
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final home = ref.watch(todayHomeProvider);
    final answer = ref.watch(homeAnswerProvider)?.answer;
    final status = ref.watch(lmsStatusProvider);
    final value = home.value;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: value == null
            ? (home.hasError
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.screen),
                        child: Text(
                          '오늘 일정을 불러오지 못했어요',
                          style: AppText.body.copyWith(color: colors.muted),
                        ),
                      ),
                    )
                  : const SizedBox.shrink())
            : _content(context, value, answer, status),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    TodayHome home,
    HomeAnswer? answer,
    LmsStatus? status,
  ) {
    final colors = AppColors.of(context);
    final answers = ref.read(homeAnswerProvider.notifier);
    final layout = layoutDayTimeline(
      day: home.date,
      items: home.items,
      free: home.free,
      now: home.now,
      today: true,
      windowEndMin: home.windowEndMin,
      dayBoundaryMin: home.dayBoundaryMin,
      showPast: _showPast,
      showTravelMeal: home.showTravelMeal,
    );
    final pastCount = layout.pastCount;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s16,
        AppSpace.screen,
        MediaQuery.paddingOf(context).bottom + AppSpace.s24,
      ),
      children: [
        Rise(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        monthDayText(home.date, today: home.date),
                        style: AppText.heading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      homeSummaryText(
                        now: home.now,
                        events: home.eventsLeft,
                        tasks: home.tasksLeft,
                      ),
                      style: AppText.small.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s12),
              const _PlanButton(),
            ],
          ),
        ),
        if (status != null && status.kind == LmsStatusKind.reloginNeeded) ...[
          const SizedBox(height: AppSpace.s8),
          Align(
            alignment: Alignment.centerLeft,
            child: LmsReloginChip(
              status: status,
              onTap: () => openRelogin(context, ref),
            ),
          ),
        ],
        const LmsSystemBandSlot(),
        const SizedBox(height: AppSpace.s12),
        const Rise(delay: Duration(milliseconds: 100), child: WeekReviewCard()),
        const SizedBox(height: AppSpace.s12),
        Rise(
          delay: const Duration(milliseconds: 150),
          // 긴급 과업 재배치안은 방금 넣은 할 일에 대한 답을 기다리므로 다른 카드보다 먼저 보인다.
          child: switch (ref.watch(urgentProvider)) {
            final UrgentState urgent => UrgentCardView(
              card: urgent.card,
              onApply: () => applyUrgent(ref),
              onCancel: ref.read(urgentProvider.notifier).cancel,
            ),
            null => _topCardView(context, home, answer, answers),
          },
        ),
        const SizedBox(height: AppSpace.s8),
        Semantics(
          container: true,
          label: '오늘 일정',
          explicitChildNodes: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 두 링크가 한 줄에 들어가지 않으면(글자를 키운 경우) '일간 보기'가 다음 줄로 내려간다. 지난 일정이
              // 없을 때도 '일간 보기'가 오른쪽에 오도록 빈 자리를 앞에 둔다.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (pastCount > 0 || _showPast)
                    _TextLink(
                      icon: AppIconName.chevronUp,
                      iconTurns: _showPast ? 0 : 0.5,
                      text: _showPast ? '지난 일정 접기' : '지난 일정 $pastCount개 보기',
                      onTap: () => setState(() => _showPast = !_showPast),
                      leading: true,
                    )
                  else
                    const SizedBox.shrink(),
                  _TextLink(
                    icon: AppIconName.chevronRight,
                    text: '일간 보기',
                    onTap: () => context.go(Routes.day(home.date)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s12),
              DayTimeline(
                layout: layout,
                day: home.date,
                now: home.now,
                dayBoundaryMin: home.dayBoundaryMin,
                courseNames: home.courseNames,
                onItemTap: (item) => openEventInfoSheet(context, ref, item),
                onBlockTap: (item) => openBlockSheet(context, ref, item.block),
                onBlockCheck: answers.toggleBlock,
                onFreeTap: (gap) => openFreeSlotSheet(context, ref, gap),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 맨 위 카드 자리(알림 카드·조기 완료 추천·피드백 카드 가운데 하나).
  Widget _topCardView(
    BuildContext context,
    TodayHome home,
    HomeAnswer? answer,
    HomeAnswerController answers,
  ) => switch (_topCard(
    homeTopCard(
      feedback: homeFeedback(
        now: home.now,
        blocks: home.blocks,
        free: home.free,
        answer: answer,
      ),
      notices: ref.watch(homeNoticesProvider).value ?? const [],
      tasks: ref.watch(taskEntriesProvider).value ?? const [],
      now: home.now,
      dayBoundaryMin: home.dayBoundaryMin,
    ),
    ref.watch(recommendProvider),
  )) {
    (_, final Recommendation card) => RecommendCardView(
      card: card,
      onAccept: () => acceptRecommendation(ref),
      onDecline: ref.read(recommendProvider.notifier).decline,
    ),
    (final NoticeCard card, _) => _noticeCard(context, card),
    (FeedbackTopCard(:final feedback), _) => FeedbackCard(
      feedback: feedback,
      now: home.now,
      dayBoundaryMin: home.dayBoundaryMin,
      actions: FeedbackActions(
        onDid: (block) => answers.answer(block, did: true),
        onDidNot: (block) => answers.answer(block, did: false),
        onUndo: answers.undo,
        onRetry: answers.retry,
        onSkipRetry: answers.skipRetry,
        onDismiss: answers.dismiss,
        onPlace: (gap) => openFreeSlotSheet(context, ref, gap),
      ),
    ),
  };

  /// 맨 위 카드와, 그 자리에 대신 보일 조기 완료 추천. 추천은 '다 끝났어요?' 다음, 제출 확인 앞이다(일정 겹침·마감
  /// 앞당김·피드백 카드 1–3번·다 끝났어요?가 먼저). 추천을 보이지 않으면 둘째 값이 null이다.
  (HomeTopCard, Recommendation?) _topCard(
    HomeTopCard top,
    Recommendation? recommend,
  ) {
    if (recommend == null) return (top, null);
    final first = switch (top) {
      NoticeCard(:final notice) => switch (notice.kind) {
        HomeNoticeKind.submitted ||
        HomeNoticeKind.lmsGone ||
        HomeNoticeKind.missedThrice ||
        HomeNoticeKind.unknown => true,
        _ => false,
      },
      FeedbackTopCard(:final feedback) =>
        feedback is! FeedbackRecorded &&
            feedback is! FeedbackRetry &&
            feedback is! FeedbackAsk,
    };
    return (top, first ? recommend : null);
  }

  /// 02 홈 알림 카드. 버튼과 칩은 `home_notice_actions.dart`가 저장한다.
  Widget _noticeCard(BuildContext context, NoticeCard card) {
    final entry = ref
        .watch(taskEntriesProvider)
        .value
        ?.where((entry) => entry.task.id == card.notice.taskId)
        .firstOrNull;
    final config = ref.watch(plannerConfigProvider);
    return NoticeCardView(
      key: ValueKey('notice-${card.notice.id}'),
      card: card,
      partialChoices: entry == null || config == null
          ? const []
          : partialGoalChoices(entry, config),
      estimate: entry == null || config == null
          ? null
          : tookEstimate(entry, config),
      onAction: (action) => runNoticeAction(context, ref, card, action),
      onMinutes: (kind, minutes) =>
          answerNoticeMinutes(ref, card, kind, minutes),
    );
  }
}

/// 시간표 위의 작은 글자 링크('지난 일정 N개 보기', '일간 보기 ›').
class _TextLink extends StatelessWidget {
  const _TextLink({
    required this.icon,
    required this.text,
    required this.onTap,
    this.leading = false,
    this.iconTurns = 0,
  });

  final AppIconName icon;
  final String text;
  final VoidCallback onTap;

  /// 아이콘을 글자 앞에 둔다(아니면 뒤).
  final bool leading;

  /// 아이콘을 돌리는 정도(바퀴).
  final double iconTurns;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final glyph = RotationTransition(
      turns: AlwaysStoppedAnimation(iconTurns),
      child: AppIcon(icon, size: 14, color: colors.muted),
    );
    return Press(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.input),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.minTouch),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading) ...[glyph, const SizedBox(width: 6)],
                Text(text, style: AppText.small.copyWith(color: colors.muted)),
                if (!leading) ...[const SizedBox(width: 2), glyph],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 머리 오른쪽의 [계획]. 01 계획을 열어 오늘 할 일을 고르거나 더한다.
class _PlanButton extends StatelessWidget {
  const _PlanButton();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Press(
      child: TextButton.icon(
        onPressed: () => context.push(Routes.briefing),
        style: TextButton.styleFrom(
          backgroundColor: colors.tint,
          foregroundColor: colors.accent,
          minimumSize: const Size(0, AppSize.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          shape: const StadiumBorder(),
        ),
        icon: AppIcon(AppIconName.checkSquare, size: 18, color: colors.accent),
        label: Text(
          '계획',
          style: AppText.small.copyWith(fontWeight: AppText.semibold),
        ),
      ),
    );
  }
}

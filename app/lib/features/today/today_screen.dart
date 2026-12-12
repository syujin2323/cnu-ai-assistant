// 02 홈(데일리 탭 `/today`). docs/screens.md '02 홈'.
//
// 위에서부터 다시 로그인 칩, LMS 상태 띠, 시간 부족 카드, 이번 주 카드, 맨 위 카드(피드백 카드·알림 카드 등, 보일
// 것이 없으면 두지 않음), 오늘 시간표다. 오늘 날짜와 브리핑 버튼은 맨 위 상단 바([TabTopBar])에 있다
// (docs/screens.md '상단 바').
// 시간표에는 확정한 할 일만 있고(제안은 보이지 않음), 지난 일정은 '지난 일정 N개 보기'로 접으며 '일간 보기 ›'가
// 09 일간을 연다. 블록의 체크는 블록 완료를 켜고 끈다. 블록을 누르면 근거 시트(그 [옮기기]는 옮기기 시트), 수업·
// 일정·고정 일정을 누르면 일정 정보 시트, 빈 시간 카드를 누르면 빈 시간에 놓기 시트를 연다. 안 끝난 확정 블록은
// 길게 눌러 끌어 옮긴다(`dropDraggedBlock`). 빈 시간 없음 카드는 그 카드 PR(S3)에서 붙인다.
// 화면을 떠나면(다른 탭이나 전체 화면이 덮음) 피드백 카드의 방금 한 답과 그 되돌리기 기록을 버린다.
// 확정을 되돌리지 않아 알림 권한을 물을 차례면(`app/notification_permission.dart`) 이 화면이 보일 때 안내 시트를 띄운다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/notification_permission.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/router.dart';
import 'package:cnu_ai_assistant/app/tab_top_bar.dart';
import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/motion/press.dart';
import 'package:cnu_ai_assistant/design/motion/rise.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/day_timeline.dart';
import 'package:cnu_ai_assistant/design/widgets/day_timeline_layout.dart';
import 'package:cnu_ai_assistant/design/widgets/lms_status_line.dart';
import 'package:cnu_ai_assistant/domain/home_feedback.dart';
import 'package:cnu_ai_assistant/domain/home_notice_card.dart';
import 'package:cnu_ai_assistant/domain/lms_status.dart';
import 'package:cnu_ai_assistant/domain/models/home_notice.dart';
import 'package:cnu_ai_assistant/domain/recommend.dart';
import 'package:cnu_ai_assistant/domain/task_took.dart';
import 'package:cnu_ai_assistant/features/lms_connect/lms_actions.dart';
import 'package:cnu_ai_assistant/features/lms_connect/lms_system_band_slot.dart';
import 'package:cnu_ai_assistant/features/today/block_actions.dart';
import 'package:cnu_ai_assistant/features/today/event_info_actions.dart';
import 'package:cnu_ai_assistant/features/today/free_slot_actions.dart';
import 'package:cnu_ai_assistant/features/today/home_notice_actions.dart';
import 'package:cnu_ai_assistant/features/today/home_notice_controller.dart';
import 'package:cnu_ai_assistant/features/today/notification_permission_sheet.dart';
import 'package:cnu_ai_assistant/features/today/recommend_actions.dart';
import 'package:cnu_ai_assistant/features/today/recommend_controller.dart';
import 'package:cnu_ai_assistant/features/today/shortage_actions.dart';
import 'package:cnu_ai_assistant/features/today/shortage_controller.dart';
import 'package:cnu_ai_assistant/features/today/today_controller.dart';
import 'package:cnu_ai_assistant/features/today/urgent_actions.dart';
import 'package:cnu_ai_assistant/features/today/urgent_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/urgent_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/feedback_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/notice_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/recommend_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/shortage_card.dart';
import 'package:cnu_ai_assistant/features/today/widgets/week_review_card.dart';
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
    _askLater();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 하단 탭의 다른 가지로 가거나 전체 화면이 이 화면을 덮으면 그 아래 화면의 티커가 꺼진다. 그때를 화면을
    // 떠난 것으로 본다(시트는 덮어도 티커가 남으므로 떠난 것이 아님).
    final visible = TickerMode.valuesOf(context).enabled;
    if (_visible && !visible) _leaveLater();
    if (!_visible && visible) _askLater();
    _visible = visible;
  }

  /// 피드백 카드의 방금 한 답을 버린다. 위젯 생명 주기 안에서는 provider를 바꿀 수 없으므로 그 뒤에 한다.
  void _leaveLater() => Future.microtask(() {
    if (mounted) ref.read(homeAnswerProvider.notifier).leave();
  });

  /// 알림 권한을 물을 차례면 안내 시트를 띄운다. 이 화면이 보이고 위에 시트·전체 화면이 없고 토스트가 보이지 않을
  /// 때만 묻고(`homeReadyToAsk`), 아니면 토스트가 닫히거나 위의 시트가 닫히거나 다음에 이 화면이 보일 때 다시 본다.
  /// 위젯 생명 주기 안에서는 provider를 바꿀 수 없으므로 그 뒤에 한다.
  void _askLater() => Future.microtask(() {
    if (!mounted || !_visible || !ref.read(notificationPermissionAskProvider)) {
      return;
    }
    if (!homeReadyToAsk(context, ref)) return;
    unawaited(askNotificationPermission(context, ref));
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(notificationPermissionAskProvider, (_, due) {
      if (due) _askLater();
    });
    ref.listen(toastControllerProvider, (previous, next) {
      if (previous?.visible == true && next?.visible != true) _askLater();
    });
    final colors = AppColors.of(context);
    final home = ref.watch(todayHomeProvider);
    final answer = ref.watch(homeAnswerProvider)?.answer;
    final status = ref.watch(lmsStatusProvider);
    final value = home.value;
    return Scaffold(
      body: TabScreenBody(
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
    // 긴급 과업 재배치안은 방금 넣은 할 일에 대한 답을 기다리므로 다른 카드보다 먼저 보인다.
    final top = switch (ref.watch(urgentProvider)) {
      final UrgentState urgent => UrgentCardView(
        card: urgent.card,
        onApply: () => applyUrgent(ref),
        onCancel: ref.read(urgentProvider.notifier).cancel,
      ),
      null => _topCardView(context, home, answer, answers),
    };
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s4,
        AppSpace.screen,
        MediaQuery.paddingOf(context).bottom + AppSpace.s24,
      ),
      children: [
        if (status != null && status.kind == LmsStatusKind.reloginNeeded) ...[
          const SizedBox(height: AppSpace.s12),
          Align(
            alignment: Alignment.centerLeft,
            child: LmsReloginChip(
              status: status,
              onTap: () => openRelogin(context, ref),
            ),
          ),
        ],
        const LmsSystemBandSlot(),
        if (ref.watch(shortageCardProvider) case final shortage?) ...[
          const SizedBox(height: AppSpace.s12),
          ShortageCardView(
            card: shortage,
            onOpen: () => openShortageSheet(context, ref, shortage),
          ),
        ],
        const SizedBox(height: AppSpace.s12),
        const Rise(delay: Duration(milliseconds: 100), child: WeekReviewCard()),
        const SizedBox(height: AppSpace.s12),
        if (top != null) ...[
          Rise(delay: const Duration(milliseconds: 150), child: top),
          const SizedBox(height: AppSpace.s8),
        ],
        // 위 카드들이 생기고 사라져도 시간표가 다시 만들어지지 않도록(카드마다 rise가 다시 돌지 않게) 열쇠를 둔다.
        Semantics(
          key: const ValueKey('today-timeline'),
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
                onBlockDrop: (item, start) =>
                    dropDraggedBlock(ref, item, day: home.date, start: start),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 맨 위 카드 자리(알림 카드·조기 완료 추천·피드백 카드 가운데 하나). 보일 카드가 없으면 null이다.
  Widget? _topCardView(
    BuildContext context,
    TodayHome home,
    HomeAnswer? answer,
    HomeAnswerController answers,
  ) => switch (_topCard(
    homeTopCard(
      feedback: homeFeedback(
        now: home.now,
        blocks: home.blocks,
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
      ),
    ),
    (null, null) => null,
  };

  /// 맨 위 카드와, 그 자리에 대신 보일 조기 완료 추천. 추천은 '다 끝났어요?' 다음, 제출 확인 앞이다(일정 겹침·마감
  /// 앞당김·피드백 카드 1–3번·다 끝났어요?가 먼저). 맨 위 카드가 없으면 추천만 보인다. 추천을 보이지 않으면 둘째
  /// 값이 null이다.
  (HomeTopCard?, Recommendation?) _topCard(
    HomeTopCard? top,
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
      null => true,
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

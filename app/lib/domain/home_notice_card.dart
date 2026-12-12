// 02 홈 맨 위 카드 고르기와 알림 카드의 문구. docs/screens.md '02 홈', docs/decisions.md 2026-12-03 '실행 결과를
// 다섯 가지로 받고 …', '기획 답변에 없어 구현 전에 정한 것'(카드 순서).
//
// 02 홈은 카드를 하나만 보인다. 여러 카드가 함께 맞으면 일정 겹침 → 마감 앞당김 → 지금 피드백 카드의 1–3번(방금 한
// 답, 끝났는데 답 없음) → 다 끝났어요? → (조기 완료 추천, 추천 PR) → 제출 확인 → LMS에서 사라짐 → 세 번 못 함 → 지금
// 피드백 카드의 4–5번 순서이고, 어느 것도 맞지 않으면 카드를 보이지 않는다. 02 홈(`features/today/today_screen.dart`)이
// 부른다. 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/domain/home_feedback.dart';
import 'package:cnu_ai_assistant/domain/models/home_notice.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/task_took.dart';

/// 알림 카드의 버튼.
enum NoticeAction {
  /// 옮기기(일정 겹침·마감 앞당김): 화면은 그 할 일의 옮기기 시트나 빈 시간에 놓기 시트를 연다.
  move,

  /// 그대로 두기·괜찮아요·확인: 카드만 닫는다(`HomeNoticeRepository.resolve`).
  dismiss,

  /// 네, 끝났어요: `TaskRepository.complete`를 거쳐 '얼마나 걸렸어요?'로 간다.
  done,

  /// 아직이에요: '얼마나 더 걸릴까요?' 칩([NoticeCard.chips])을 보이고 고르면 `TaskRepository.addExtraMin`.
  notYet,

  /// 걸린 시간 건너뛰기: 카드만 닫는다.
  skip,

  /// 예상 시간 줄이기: 할 일 시트의 예상 시간 칩을 연다.
  shrink,

  /// 부분 목표: `TaskRepository.setPartialGoal`.
  partial,
}

/// 02 홈 맨 위 카드.
sealed class HomeTopCard {
  const HomeTopCard();
}

/// 지금의 피드백 카드(`home_feedback.dart`).
final class FeedbackTopCard extends HomeTopCard {
  const FeedbackTopCard(this.feedback);

  final HomeFeedback feedback;
}

/// 알림 카드.
final class NoticeCard extends HomeTopCard {
  const NoticeCard({
    required this.notice,
    required this.title,
    this.body,
    required this.actions,
    this.chips = const [],
  });

  final HomeNotice notice;

  /// 첫 줄.
  final String title;

  /// 둘째 줄(없으면 null).
  final String? body;

  /// 버튼(왼쪽부터)과 그 글.
  final List<(NoticeAction, String)> actions;

  /// 시간 칩(분): 제출 확인의 걸린 시간, '아직이에요' 뒤의 남은 시간. 화면은 칩 옆에 직접 입력을 둔다.
  final List<int> chips;
}

/// '얼마나 더 걸릴까요?'의 칩(분, 기획 답변 T-14).
const List<int> extraMinChoices = [30, 60, 120];

/// 제출 확인의 걸린 시간 칩(분, 03 할 일의 '얼마나 걸렸어요?'와 같음).
const List<int> submittedTookChoices = [30, 60, 120, tookLongMin];

/// 02 홈 맨 위에 보일 카드. [feedback]은 지금의 피드백 카드(없으면 null), [notices]는 닫지 않은 알림, [tasks]는
/// 할 일 목록이다. 할 일을 찾지 못한 알림은 보이지 않는다. 보일 카드가 없으면 null이다.
HomeTopCard? homeTopCard({
  required HomeFeedback? feedback,
  required List<HomeNotice> notices,
  required List<TaskEntry> tasks,
  required DateTime now,
  required int dayBoundaryMin,
}) {
  final byId = {for (final entry in tasks) entry.task.id: entry};
  NoticeCard? first(HomeNoticeKind kind) {
    for (final notice in notices) {
      if (notice.kind != kind) continue;
      final entry = byId[notice.taskId];
      if (entry == null) continue;
      return _card(notice, entry, now: now, dayBoundaryMin: dayBoundaryMin);
    }
    return null;
  }

  final feedbackCard = feedback == null ? null : FeedbackTopCard(feedback);
  final urgentFeedback =
      feedback is FeedbackRecorded ||
      feedback is FeedbackRetry ||
      feedback is FeedbackAsk;
  return first(HomeNoticeKind.eventOverlap) ??
      first(HomeNoticeKind.dueEarlier) ??
      (urgentFeedback ? feedbackCard : null) ??
      first(HomeNoticeKind.askDone) ??
      first(HomeNoticeKind.submitted) ??
      first(HomeNoticeKind.lmsGone) ??
      first(HomeNoticeKind.missedThrice) ??
      feedbackCard;
}

NoticeCard _card(
  HomeNotice notice,
  TaskEntry entry, {
  required DateTime now,
  required int dayBoundaryMin,
}) {
  final title = entry.task.title;
  String when() {
    final start = notice.startAt;
    final end = notice.endAt;
    if (start == null || end == null) return '';
    final from = start.hour * 60 + start.minute;
    final minutes = end.difference(start).inMinutes;
    return '${dayWord(start, now: now, dayBoundaryMin: dayBoundaryMin)} '
        '${timeRangeText(from, from + minutes)}';
  }

  return switch (notice.kind) {
    HomeNoticeKind.eventOverlap => NoticeCard(
      notice: notice,
      title:
          '${notice.title ?? '새 일정'} 때문에 '
          '${withJosa('$title 블록', Josa.iGa)} 겹쳐요. 옮길까요?',
      body: '${when()} 블록은 빼 두었어요',
      actions: const [
        (NoticeAction.move, '옮기기'),
        (NoticeAction.dismiss, '괜찮아요'),
      ],
    ),
    HomeNoticeKind.dueEarlier => NoticeCard(
      notice: notice,
      title: '마감이 앞당겨졌어요. ${when()} $title 블록을 옮길까요?',
      actions: const [
        (NoticeAction.move, '옮기기'),
        (NoticeAction.dismiss, '그대로 두기'),
      ],
    ),
    HomeNoticeKind.askDone => NoticeCard(
      notice: notice,
      title: '$title 다 끝났어요?',
      body: '예상한 시간만큼 했어요',
      actions: const [
        (NoticeAction.done, '네, 끝났어요'),
        (NoticeAction.notYet, '아직이에요'),
      ],
      chips: extraMinChoices,
    ),
    HomeNoticeKind.submitted => NoticeCard(
      notice: notice,
      title: '$title 제출했네요. 얼마나 걸렸어요?',
      actions: const [(NoticeAction.skip, '건너뛰기')],
      chips: submittedTookChoices,
    ),
    HomeNoticeKind.lmsGone => NoticeCard(
      notice: notice,
      title: 'LMS에서 ${withJosa(title, Josa.iGa)} 사라져서 일정에서 뺐어요',
      actions: const [(NoticeAction.dismiss, '확인')],
    ),
    HomeNoticeKind.missedThrice => NoticeCard(
      notice: notice,
      title:
          '${withJosa(title, Josa.eunNeun)} 예상 시간을 줄이거나 '
          '부분 목표로 바꿀 수 있어요',
      actions: const [
        (NoticeAction.shrink, '줄이기'),
        (NoticeAction.partial, '부분 목표'),
        (NoticeAction.dismiss, '그대로'),
      ],
    ),
    HomeNoticeKind.unknown => NoticeCard(
      notice: notice,
      title: title,
      actions: const [(NoticeAction.dismiss, '확인')],
    ),
  };
}

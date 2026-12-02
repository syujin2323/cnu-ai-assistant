// 02 홈 알림 카드를 만들 일 찾기. docs/decisions.md 2026-12-03 '실행 결과를 다섯 가지로 받고 LMS 변화와 일정 겹침을
// 02 홈 카드로 알린다', '기획 답변에 없어 구현 전에 정한 것'.
//
// 재계산(`data/plan_recalculator.dart`)이 돌 때마다 지금 상태에서 아래를 찾고, 재계산 저장소가 한 트랜잭션에서 쓴다.
// 같은 일에는 카드를 한 번만 만든다(열쇠가 같으면 넣지 않음).
// - 일정 겹침: 시작 전인 확정 블록이 종일이 아닌 일정과 겹치면 그 블록을 빼고(다음 재계산이 다시 제안) 알린다.
// - 마감 앞당김: 시작 전인 확정 블록이 그 할 일의 마감 뒤에 끝나면 알린다(블록은 그대로).
// - LMS 제출 확인: LMS가 제출·출석 인정을 알려 준 할 일(마감이 7일 안으로 지났거나 앞으로)의 시작 전 확정 블록을
//   빼고 걸린 시간을 한 번 묻는다(영상과 이미 걸린 시간을 적은 할 일은 묻지 않음).
// - LMS에서 사라짐: 사라진 할 일에 시작 전 확정 블록이 있었으면 빼고 한 번 알린다.
// - 다 끝났어요?: 예상 시간만큼 했는데(남은 작업 0 이하) 끝내지 않은 할 일에 묻는다. 그 논리적 하루가 끝나도 답이
//   없으면 30분을 더하고 닫는다.
// - 세 번 못 함: 같은 할 일의 놓친 블록이 셋이면 한 번 알린다.
// AI를 부르지 않는다. 사용자의 동작이 아니라 되돌리기 기록을 남기지 않는다.

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/models/home_notice.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/plan_range.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';

/// '다 끝났어요?'에 그날 답이 없을 때 더하는 남은 시간(분).
const int askDoneDefaultExtraMin = 30;

/// LMS 제출 확인을 묻는 마감의 범위(일): 마감이 이만큼 전보다 뒤인 할 일만 묻는다(업데이트 직후 옛 제출을 한꺼번에
/// 묻지 않게).
const int submittedAskDays = 7;

/// 세 번 못 함을 알리는 놓친 블록 수.
const int missedNoticeCount = 3;

/// 새로 만들 알림 카드.
final class NoticeDraft {
  const NoticeDraft({
    required this.key,
    required this.kind,
    required this.taskId,
    this.blockId,
    this.startAt,
    this.endAt,
    this.title,
  });

  final String key;
  final HomeNoticeKind kind;
  final int taskId;
  final int? blockId;
  final DateTime? startAt;
  final DateTime? endAt;
  final String? title;

  @override
  String toString() => 'NoticeDraft($key)';
}

/// 재계산이 쓸 것.
final class NoticeScan {
  const NoticeScan({
    this.notices = const [],
    this.dropBlockIds = const {},
    this.extraMin = const {},
    this.resolveIds = const {},
  });

  static const empty = NoticeScan();

  /// 새로 만들 알림(이미 같은 열쇠가 있으면 저장소가 넣지 않음).
  final List<NoticeDraft> notices;

  /// 뺄 확정 블록(`plan_blocks.id`).
  final Set<int> dropBlockIds;

  /// 할 일마다 더할 남은 시간(분, `tasks.extraMin`).
  final Map<int, int> extraMin;

  /// 저절로 닫을 알림(`home_notices.id`).
  final Set<int> resolveIds;

  bool get isEmpty =>
      notices.isEmpty &&
      dropBlockIds.isEmpty &&
      extraMin.isEmpty &&
      resolveIds.isEmpty;
}

/// 지금 상태에서 알릴 일을 찾는다. [open]은 아직 닫지 않은 알림, [schedule]은 재계산이 읽은 일정이다.
NoticeScan scanNotices({
  required List<TaskEntry> tasks,
  required Schedule schedule,
  required List<HomeNotice> open,
  required PlannerConfig config,
  required DateTime now,
  required int dayBoundaryMin,
}) {
  final notices = <NoticeDraft>[];
  final drop = <int>{};
  final extra = <int, int>{};
  final resolve = <int>{};
  final byId = {for (final entry in tasks) entry.task.id: entry};

  List<PlanBlock> upcoming(int taskId) => [
    for (final block in schedule.planBlocks)
      if (block.taskId == taskId &&
          block.status == PlanBlockStatus.confirmed &&
          block.startAt.isAfter(now))
        block,
  ];

  // 일정 겹침.
  final events = [
    for (final event in schedule.events)
      if (!event.allDay) (event.title, TimeSpan(event.startAt, event.endAt)),
  ];
  for (final block in schedule.planBlocks) {
    if (block.status != PlanBlockStatus.confirmed ||
        !block.startAt.isAfter(now)) {
      continue;
    }
    final span = TimeSpan(block.startAt, block.endAt);
    for (final (title, event) in events) {
      if (event.intersection(span) == null) continue;
      drop.add(block.id);
      notices.add(
        NoticeDraft(
          key: 'overlap:${block.id}',
          kind: HomeNoticeKind.eventOverlap,
          taskId: block.taskId,
          blockId: block.id,
          startAt: block.startAt,
          endAt: block.endAt,
          title: title,
        ),
      );
      break;
    }
  }

  for (final entry in tasks) {
    final task = entry.task;
    final id = task.id;
    final dueAt = task.dueAt;

    // 마감 앞당김.
    if (entry.isRemaining && dueAt != null) {
      for (final block in upcoming(id)) {
        if (drop.contains(block.id) || !block.endAt.isAfter(dueAt)) continue;
        notices.add(
          NoticeDraft(
            key: 'due:${block.id}:${encodeKey(dueAt)}',
            kind: HomeNoticeKind.dueEarlier,
            taskId: id,
            blockId: block.id,
            startAt: block.startAt,
            endAt: block.endAt,
          ),
        );
      }
    }

    // LMS 제출 확인.
    final lmsDone =
        entry.lmsItem?.submitted == true ||
        entry.lmsItem?.officiallyDone == true;
    if (lmsDone && task.status == TaskStatus.todo) {
      final blocks = upcoming(id);
      drop.addAll(blocks.map((b) => b.id));
      final recent =
          dueAt == null ||
          dueAt.isAfter(now.subtract(const Duration(days: submittedAskDays)));
      if (recent && task.actualMin == null && task.kind != TaskKind.video) {
        notices.add(
          NoticeDraft(
            key: 'submitted:$id',
            kind: HomeNoticeKind.submitted,
            taskId: id,
          ),
        );
      }
    }

    // LMS에서 사라짐.
    if (entry.isGone) {
      final blocks = upcoming(id);
      if (blocks.isNotEmpty) {
        drop.addAll(blocks.map((b) => b.id));
        notices.add(
          NoticeDraft(
            key: 'gone:$id',
            kind: HomeNoticeKind.lmsGone,
            taskId: id,
          ),
        );
      }
    }

    // 다 끝났어요?
    if (entry.isRemaining && task.kind != TaskKind.video) {
      final left = remainingWorkMin(entry, config);
      if (left != null && left <= 0) {
        notices.add(
          NoticeDraft(
            key: 'done:$id:${task.spentMin ?? 0}:${task.extraMin ?? 0}',
            kind: HomeNoticeKind.askDone,
            taskId: id,
          ),
        );
      }
    }

    // 세 번 못 함.
    if (entry.isRemaining) {
      final missed = schedule.planBlocks
          .where((b) => b.taskId == id && b.status == PlanBlockStatus.missed)
          .length;
      if (missed >= missedNoticeCount) {
        notices.add(
          NoticeDraft(
            key: 'missed3:$id',
            kind: HomeNoticeKind.missedThrice,
            taskId: id,
          ),
        );
      }
    }
  }

  // '다 끝났어요?'에 그날 답이 없으면 남은 시간 30분을 더하고 닫는다. 끝났거나 사라진 할 일의 것은 그냥 닫는다.
  final today = logicalDayStart(
    logicalDate(now, dayBoundaryMin: dayBoundaryMin),
    dayBoundaryMin: dayBoundaryMin,
  );
  for (final notice in open) {
    if (notice.kind != HomeNoticeKind.askDone) continue;
    final entry = byId[notice.taskId];
    if (entry == null || !entry.isRemaining) {
      resolve.add(notice.id);
      continue;
    }
    if (notice.createdAt.isBefore(today)) {
      resolve.add(notice.id);
      extra.update(
        notice.taskId,
        (m) => m + askDoneDefaultExtraMin,
        ifAbsent: () => askDoneDefaultExtraMin,
      );
    }
  }

  // 이미 연 알림의 열쇠는 다시 만들지 않는다(닫은 것도 열쇠가 남아 저장소가 넣지 않음).
  final openKeys = {for (final notice in open) notice.key};
  return NoticeScan(
    notices: [
      for (final draft in notices)
        if (!openKeys.contains(draft.key)) draft,
    ],
    dropBlockIds: drop,
    extraMin: extra,
    resolveIds: resolve,
  );
}

/// 열쇠에 넣는 시각(분까지).
String encodeKey(DateTime at) =>
    '${isoDate(at)}T${at.hour.toString().padLeft(2, '0')}'
    '${at.minute.toString().padLeft(2, '0')}';

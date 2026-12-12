// 예약 알림의 값과 알림 계획. docs/architecture.md '알림', docs/screens.md '18 알림'.
//
// 알림 계획([planNotifications])은 지금 시각, 하루 경계, 알림 설정, 일정, 남은 할 일로 앞으로
// [Defaults.notifyHorizonDays]일(논리적 하루) 동안 보낼 알림을 정하는 순수 함수다. 보낸 기록을 두지 않고 계산할
// 때마다 처음부터 다시 정하므로 같은 입력이면 늘 같은 목록과 같은 id를 낸다. `platform/notifications.dart`가
// 예약한다. 알림은 제목 줄 없이 [PlannedNotification.body] 하나로 보인다.

import 'dart:convert';

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 알림 종류. OS 설정에 보이는 알림 채널을 고른다(마감 24시간 전·3시간 전은 '마감 임박' 채널 하나).
enum NotificationKind {
  /// 아침 브리핑.
  briefing,

  /// 확정 블록의 할 일 시작.
  taskStart,

  /// 마감 24시간 전.
  due24h,

  /// 마감 3시간 전.
  due3h,
}

/// 예약할 알림 한 건.
final class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.kind,
    required this.at,
    required this.body,
    this.route,
  });

  /// 알림 id. 같은 id로 다시 예약하면 앞의 예약을 덮어쓴다.
  final int id;

  final NotificationKind kind;

  /// 보내는 시각. 앱의 다른 시각처럼 한국 시각의 벽시계 값이다(`domain/clock.dart`).
  final DateTime at;

  /// 문구. 묶은 알림은 줄바꿈으로 잇는다.
  final String body;

  /// 누르면 열 go_router 경로. null이면 누르면 앱을 열 때와 같다(아침 브리핑).
  final String? route;
}

/// 알림 계획의 결과.
final class NotificationPlan {
  const NotificationPlan({required this.upcoming, required this.todayIds});

  static const empty = NotificationPlan(upcoming: [], todayIds: {});

  /// 지금 예약할 알림. 시각 순이고 [Defaults.iosScheduledNotificationLimit]개까지다.
  final List<PlannedNotification> upcoming;

  /// 오늘(논리적 하루)이 끝나기 전의 계획에 든 알림 id. 이미 지난 것도 든다. 알림 센터에 떠 있는 알림 가운데 여기에
  /// 없는 것(끝낸 할 일, 지운 블록)을 거둔다.
  final Set<int> todayIds;
}

/// 알림 설정. 실제 DB `settings`의 `notify*` 키 값이다.
final class NotificationSettings {
  const NotificationSettings({this.enabled = true, this.taskStart = true});

  /// 알림 전체. 끄면 아무 알림도 보내지 않는다.
  final bool enabled;

  /// 할 일 시작 알림.
  final bool taskStart;
}

/// 알림 열쇠 [key]의 id: FNV-1a(32비트) 해시를 31비트로 줄인 값. Dart의 `hashCode`는 실행마다 같다는 보장이
/// 없어 쓰지 않는다.
int notificationId(String key) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(key)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

/// 오늘(논리적 하루)의 시작부터 [Defaults.notifyHorizonDays]일 동안의 알림을 계획한다.
///
/// [schedule]의 블록에는 남은 할 일의 지난 블록도 넣는다(마감 24시간 전의 조건이 지난 블록까지 본다). 할 일
/// 시작은 [todayRoute]를, 마감 임박은 [taskRoute]가 만든 경로를 연다.
NotificationPlan planNotifications({
  required DateTime now,
  required int dayBoundaryMin,
  required NotificationSettings settings,
  required Schedule schedule,
  required List<TaskEntry> tasks,
  required String todayRoute,
  required String Function(int taskId) taskRoute,
}) {
  if (!settings.enabled) return NotificationPlan.empty;
  final today = logicalDate(now, dayBoundaryMin: dayBoundaryMin);
  final from = logicalDayStart(today, dayBoundaryMin: dayBoundaryMin);
  final until = logicalDayEnd(
    DateTime(
      today.year,
      today.month,
      today.day + Defaults.notifyHorizonDays - 1,
    ),
    dayBoundaryMin: dayBoundaryMin,
  );

  // 같은 알림(같은 열쇠)은 한 번만 넣는다.
  final candidates = <String, _Candidate>{};
  void add(_Candidate candidate) {
    if (!candidate.at.isBefore(from) && candidate.at.isBefore(until)) {
      candidates.putIfAbsent(candidate.key, () => candidate);
    }
  }

  final taskById = {for (final entry in tasks) entry.task.id: entry};
  if (settings.taskStart) {
    for (final block in schedule.planBlocks) {
      final entry = taskById[block.taskId];
      if (block.status != PlanBlockStatus.confirmed ||
          entry == null ||
          !entry.isRemaining) {
        continue;
      }
      add(
        _Candidate(
          NotificationKind.taskStart,
          'task_start:${block.id}',
          block.startAt.subtract(
            const Duration(minutes: Defaults.taskStartLeadMin),
          ),
          entry: entry,
          block: block,
          route: todayRoute,
        ),
      );
    }
  }
  // 할 일마다 시간을 잡은 블록(확정·완료·놓친 블록, 지난 것 포함)의 가장 이른 시작.
  final firstTimedStart = <int, DateTime>{};
  for (final block in schedule.planBlocks) {
    if (!_countsAsTimed(block.status)) continue;
    final first = firstTimedStart[block.taskId];
    if (first == null || block.startAt.isBefore(first)) {
      firstTimedStart[block.taskId] = block.startAt;
    }
  }
  for (final entry in tasks) {
    final due = entry.task.dueAt;
    if (!entry.isRemaining || due == null || entry.task.dueTimeUnknown) {
      continue;
    }
    _Candidate dueCandidate(NotificationKind kind, String prefix, int lead) =>
        _Candidate(
          kind,
          '$prefix:${entry.task.id}',
          due.subtract(Duration(minutes: lead)),
          entry: entry,
          route: taskRoute(entry.task.id),
        );
    add(dueCandidate(NotificationKind.due3h, 'due3', Defaults.due3hLeadMin));
    final first = firstTimedStart[entry.task.id];
    if (first == null || !first.isBefore(due)) {
      add(
        dueCandidate(NotificationKind.due24h, 'due24', Defaults.due24hLeadMin),
      );
    }
  }

  return _bundled(
    candidates.values,
    now: now,
    todayEnd: logicalDayEnd(today, dayBoundaryMin: dayBoundaryMin),
    until: until,
    dayBoundaryMin: dayBoundaryMin,
  );
}

/// 첫 시각부터 5분 안의 후보를 하나로 묶는다. 시각은 묶음의 첫 시각이고, 우선순위가 가장 높은 후보가 첫 줄과
/// 경로를 정한다. 첫 시각이 지금보다 늦은 묶음만 가까운 순으로 예약한다.
NotificationPlan _bundled(
  Iterable<_Candidate> candidates, {
  required DateTime now,
  required DateTime todayEnd,
  required DateTime until,
  required int dayBoundaryMin,
}) {
  final sorted = candidates.toList()..sort((a, b) => a.at.compareTo(b.at));
  final upcoming = <PlannedNotification>[];
  final todayIds = <int>{};
  for (var i = 0; i < sorted.length;) {
    final at = sorted[i].at;
    final end = at.add(const Duration(minutes: Defaults.notifyBundleWindowMin));
    final bundle = [
      for (; i < sorted.length && sorted[i].at.isBefore(end); i++) sorted[i],
    ]..sort(_byRank);
    final head = bundle.first;
    final id = notificationId(head.key);
    if (at.isBefore(todayEnd)) todayIds.add(id);
    if (!at.isAfter(now) ||
        !at.isBefore(until) ||
        upcoming.length == Defaults.iosScheduledNotificationLimit) {
      continue;
    }
    upcoming.add(
      PlannedNotification(
        id: id,
        kind: head.kind,
        at: at,
        body: [
          for (final candidate in bundle) candidate.body(at, dayBoundaryMin),
        ].join('\n'),
        route: head.route,
      ),
    );
  }
  return NotificationPlan(upcoming: upcoming, todayIds: todayIds);
}

/// 마감 24시간 전의 조건이 시간을 잡았다고 보는 블록 상태.
bool _countsAsTimed(PlanBlockStatus status) => switch (status) {
  PlanBlockStatus.confirmed ||
  PlanBlockStatus.done ||
  PlanBlockStatus.missed => true,
  PlanBlockStatus.suggested || PlanBlockStatus.dismissed => false,
};

/// 우선순위가 높은 것(마감 3시간 전, 할 일 시작, 마감 24시간 전, 아침 브리핑 순), 같으면 이른 것, 그다음 열쇠 순.
int _byRank(_Candidate a, _Candidate b) {
  for (final order in [
    a.rank.compareTo(b.rank),
    a.at.compareTo(b.at),
    a.key.compareTo(b.key),
  ]) {
    if (order != 0) return order;
  }
  return 0;
}

/// 계획 중인 알림 하나.
final class _Candidate {
  _Candidate(
    this.kind,
    this.key,
    this.at, {
    this.entry,
    this.block,
    this.route,
  });

  final NotificationKind kind;

  /// 알림 열쇠(`task_start:<블록 id>`, `due24:<할 일 id>`, `due3:<할 일 id>`).
  final String key;

  final DateTime at;

  final TaskEntry? entry;

  /// 할 일 시작의 확정 블록.
  final PlanBlock? block;

  final String? route;

  /// 우선순위. 작을수록 높다.
  int get rank => switch (kind) {
    NotificationKind.due3h => 0,
    NotificationKind.taskStart => 1,
    NotificationKind.due24h => 2,
    NotificationKind.briefing => 3,
  };

  /// [sentAt]에 보낼 때의 문구.
  String body(DateTime sentAt, int dayBoundaryMin) {
    final title = entry!.task.title;
    switch (kind) {
      case NotificationKind.briefing:
        throw StateError('No briefing candidates');
      case NotificationKind.taskStart:
        final block = this.block!;
        final lead = block.startAt.difference(sentAt).inMinutes;
        final length = block.endAt.difference(block.startAt).inMinutes;
        return '${durationText(lead)} 뒤 ${withJosa(title, Josa.eulReul)} '
            '시작해요. ${durationText(length)} 잡아 뒀어요.';
      case NotificationKind.due24h:
        final due = entry!.task.dueAt!;
        final day = dayWordOn(
          dueDateOf(due),
          today: logicalDate(sentAt, dayBoundaryMin: dayBoundaryMin),
        );
        final minute = due.hour * 60 + due.minute;
        final time = hhmmText(minute == 0 ? 24 * 60 : minute);
        return '$title 마감이 ${withJosa('$day $time', Josa.ieyoYeyo)}. '
            '아직 시간을 안 잡았어요.';
      case NotificationKind.due3h:
        final left = remainingText(
          entry!.task.dueAt!.difference(sentAt).inMinutes,
        );
        return '$title 마감까지 $left 남았어요.';
    }
  }
}

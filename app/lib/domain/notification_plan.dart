// 예약 알림의 값과 알림 계획. docs/architecture.md '알림', docs/screens.md '18 알림'.
//
// 알림 계획([planNotifications])은 지금 시각, 하루 경계, 알림 설정, 일정, 남은 할 일로 앞으로
// [Defaults.notifyHorizonDays]일(논리적 하루) 동안 보낼 알림을 정하는 순수 함수다. 보낸 기록을 두지 않고 계산할
// 때마다 처음부터 다시 정하므로 같은 입력이면 늘 같은 목록과 같은 id를 낸다. `platform/notifications.dart`가
// 예약한다. 알림은 제목 줄 없이 [PlannedNotification.body] 하나로 보인다.

import 'dart:convert';

import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/app_settings.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/day_availability.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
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

  /// 오늘(논리적 하루)의 계획에 든 알림 id. 이미 지난 것도 들고, 다음 논리적 하루의 것이라도 이미 보낸 것(하루
  /// 경계 전에 보내는 아침 브리핑)도 든다. 알림 센터에 떠 있는 알림 가운데 여기에 없는 것(끝낸 할 일, 지운 블록)을
  /// 거둔다.
  final Set<int> todayIds;
}

/// 알림 설정. 실제 DB `settings`의 `notify*` 키 값이고, 기본값은 [Defaults]의 임시값이다.
final class NotificationSettings {
  const NotificationSettings({
    this.enabled = true,
    this.wakeMin = Defaults.wakeMin,
    this.bedMin = Defaults.bedtimeMin,
    this.briefing = true,
    this.taskStart = true,
    this.dailyCap = Defaults.notifyCap,
  });

  /// `settings` 표의 알림 설정 키(`notify*`)로 만든다.
  NotificationSettings.of(AppSettings settings)
    : this(
        enabled: settings.notifyEnabled,
        wakeMin: settings.notifyWakeMin,
        bedMin: settings.notifyBedMin,
        briefing: settings.notifyBriefing,
        taskStart: settings.notifyTaskStart,
        dailyCap: settings.notifyDailyCap,
      );

  /// 알림 전체. 끄면 아무 알림도 보내지 않는다.
  final bool enabled;

  /// 평소 기상 시각(자정 기준 분). 방해 금지가 끝나고, 아침 브리핑은 이 시각에서 정한다.
  final int wakeMin;

  /// 평소 취침 시각(자정 기준 분). 방해 금지가 시작한다.
  final int bedMin;

  /// 아침 브리핑.
  final bool briefing;

  /// 할 일 시작 알림.
  final bool taskStart;

  /// 논리적 하루에 보내는 할 일 시작·마감 임박 알림 수.
  final int dailyCap;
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

/// 오늘(논리적 하루)부터 [Defaults.notifyHorizonDays]일 동안의 알림을 계획한다. 차례는 docs/architecture.md
/// '알림'의 1–7번이다.
///
/// [schedule]의 블록에는 남은 할 일의 지난 블록도 넣는다(마감 24시간 전의 조건이 지난 블록까지 본다).
/// [courseNames]는 아침 브리핑의 첫 일정이 수업일 때 쓰는 과목명이다. 할 일 시작은 [todayRoute]를, 마감 임박은
/// [taskRoute]가 만든 경로를 연다.
NotificationPlan planNotifications({
  required DateTime now,
  required int dayBoundaryMin,
  required NotificationSettings settings,
  required Schedule schedule,
  required List<TaskEntry> tasks,
  required Map<int, String> courseNames,
  required String todayRoute,
  required String Function(int taskId) taskRoute,
}) {
  if (!settings.enabled) return NotificationPlan.empty;
  final quiet = _QuietHours(settings);
  final today = logicalDate(now, dayBoundaryMin: dayBoundaryMin);
  DateTime dayAt(int offset) =>
      DateTime(today.year, today.month, today.day + offset);
  // 어제 밤 방해 금지에 걸린 후보가 오늘 아침 브리핑에 합쳐지도록 어제(논리적 하루)부터 만든다. 어제의 다른
  // 후보는 지난 시각이라 예약하지 않는다.
  final from = logicalDayStart(dayAt(-1), dayBoundaryMin: dayBoundaryMin);
  final until = logicalDayEnd(
    dayAt(Defaults.notifyHorizonDays - 1),
    dayBoundaryMin: dayBoundaryMin,
  );
  final noAvailability = DayAvailability(
    windows: const [],
    free: const [],
    busy: const [],
  );
  final itemsByDay = {
    for (var offset = -1; offset <= Defaults.notifyHorizonDays; offset++)
      dayAt(offset): dayItems(
        dayAt(offset),
        schedule: schedule,
        availability: noAvailability,
        tasks: tasks,
        dayBoundaryMin: dayBoundaryMin,
      ),
  };

  // 1. 후보. 같은 알림(같은 열쇠)은 한 번만 넣는다.
  final candidates = <String, _Candidate>{};
  void add(_Candidate candidate) {
    if (!candidate.at.isBefore(from) && candidate.at.isBefore(until)) {
      candidates.putIfAbsent(candidate.key, () => candidate);
    }
  }

  // 논리적 하루 D의 아침 브리핑은 D의 날짜에 기상 시각을 붙인 시각에서 정한다. 기상 시각이 하루 경계보다
  // 이르면 D가 시작하기 조금 전이지만 D를 알린다.
  final briefings = <DateTime, _Candidate>{};
  if (settings.briefing) {
    for (var offset = 0; offset < Defaults.notifyHorizonDays; offset++) {
      final day = dayAt(offset);
      final briefing = _briefing(
        day,
        itemsByDay[day]!,
        wakeAt: quiet.wakeOn(day),
        courseNames: courseNames,
      );
      if (briefing == null) continue;
      briefings[day] = briefing;
      add(briefing);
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

  // 2. 수업(휴강·녹화 강의 제외)·시각이 있는 일정 중인 후보는 끝나는 시각으로 옮긴다. 마감 3시간 전은 옮기지
  // 않고 고정 일정은 보지 않는다.
  final holds = mergeSpans([
    for (final items in itemsByDay.values)
      for (final item in items)
        if (item is EventItem ||
            (item is ClassItem && !item.cancelled && !item.slot.recorded))
          item.span,
  ]);
  void hold(_Candidate candidate) {
    if (candidate.kind == NotificationKind.due3h) return;
    for (final span in holds) {
      if (span.contains(candidate.at)) {
        candidate.at = span.end;
        return;
      }
    }
  }

  candidates.values.forEach(hold);

  // 3. 방해 금지. 옮겨져 방해 금지에 걸리거나 그 논리적 하루를 벗어난 아침 브리핑은 버린다.
  briefings.removeWhere((day, briefing) {
    final gone =
        quiet.contains(briefing.at) ||
        !briefing.at.isBefore(
          logicalDayEnd(day, dayBoundaryMin: dayBoundaryMin),
        );
    if (gone) candidates.remove(briefing.key);
    return gone;
  });
  // 걸린 후보는 그 방해 금지가 끝나는 기상 시각의 아침 브리핑에 합치고, 그 브리핑이 없으면 기상 시각으로 옮겨
  // 다시 2번을 따르며, 그래서 다시 방해 금지에 걸리면 버린다. 합치거나 옮긴 후보는 그 브리핑의 논리적 하루로 센다.
  final requieted = <_Candidate>{};
  for (final candidate in candidates.values) {
    if (candidate.kind == NotificationKind.briefing ||
        !quiet.contains(candidate.at)) {
      continue;
    }
    final wakeAt = quiet.wakeAfter(candidate.at);
    final day = DateTime(wakeAt.year, wakeAt.month, wakeAt.day);
    candidate.day = day;
    final briefing = briefings[day];
    if (briefing != null) {
      candidate.at = briefing.at;
    } else {
      candidate.at = wakeAt;
      hold(candidate);
      if (quiet.contains(candidate.at)) requieted.add(candidate);
    }
  }
  // 보내는 시각에 뜻이 없어진 후보(블록이 끝난 할 일 시작, 마감이 지난 마감 임박)는 버린다.
  candidates.removeWhere(
    (_, candidate) => candidate.stale || requieted.contains(candidate),
  );

  // 4. 같은 할 일의 후보가 60분 안에 둘 이상이면 우선순위가 높은 것(같으면 이른 것)만 남긴다.
  final ranked = candidates.values.toList()..sort(_byRank);
  final kept = <_Candidate>[];
  for (final candidate in ranked) {
    final taskId = candidate.taskId;
    if (taskId == null ||
        !kept.any(
          (other) =>
              other.taskId == taskId &&
              other.at.difference(candidate.at).abs() <
                  const Duration(minutes: Defaults.notifyPerTaskGapMin),
        )) {
      kept.add(candidate);
    }
  }

  // 5. 논리적 하루마다 할 일 알림을 우선순위 순(같으면 이른 것)으로 하루 상한까지 남긴다. 지난 후보도 세고
  // 아침 브리핑은 세지 않는다.
  final perDay = <DateTime, int>{};
  final capped = <_Candidate>[];
  for (final candidate in kept) {
    if (candidate.kind != NotificationKind.briefing) {
      final day = candidate.dayWith(dayBoundaryMin);
      final count = perDay[day] = (perDay[day] ?? 0) + 1;
      if (count > settings.dailyCap) continue;
    }
    capped.add(candidate);
  }

  return _bundled(
    capped,
    now: now,
    today: today,
    until: until,
    dayBoundaryMin: dayBoundaryMin,
  );
}

/// 6. 첫 시각부터 5분 안의 후보를 하나로 묶는다. 시각은 묶음의 첫 시각이고, 아침 브리핑이 든 묶음은 브리핑이,
/// 아니면 우선순위가 가장 높은 후보가 첫 줄과 경로를 정한다. 7. 첫 시각이 지금보다 늦은 묶음만 가까운 순으로
/// 예약한다. 첫 시각이 지난 묶음은 이미 보낸 것으로 보고 통째로 뺀다.
NotificationPlan _bundled(
  Iterable<_Candidate> candidates, {
  required DateTime now,
  required DateTime today,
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
    final head = bundle.last.kind == NotificationKind.briefing
        ? bundle.last
        : bundle.first;
    final id = notificationId(head.key);
    // 오늘의 알림과, 다음 논리적 하루의 것이지만 이미 보낸 알림(하루 경계 전의 아침 브리핑).
    final day = head.dayWith(dayBoundaryMin);
    if (day == today || (day.isAfter(today) && !at.isAfter(now))) {
      todayIds.add(id);
    }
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
          head.body(at, dayBoundaryMin),
          for (final other in bundle)
            if (other != head) other.body(at, dayBoundaryMin),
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

/// 논리적 하루 [day]의 아침 브리핑. 오늘 수업(휴강·녹화 강의 제외)·시각이 있는 일정·남은 할 일의 확정 블록이
/// 없으면 null이다. 기상 15분 뒤에 보내고, 첫 일정이 그 1시간 안이면 첫 일정 1시간 전이되 기상 시각보다
/// 이르지 않다.
_Candidate? _briefing(
  DateTime day,
  List<DayItem> items, {
  required DateTime wakeAt,
  required Map<int, String> courseNames,
}) {
  var classes = 0;
  var events = 0;
  final taskIds = <int>{};
  ({DateTime start, String name})? first;
  for (final item in items) {
    final String name;
    switch (item) {
      case ClassItem(:final slot, :final cancelled)
          when !cancelled && !slot.recorded:
        classes++;
        name = courseNames[slot.courseId] ?? '수업';
      case EventItem(:final event):
        events++;
        name = event.title;
      case BlockItem(:final block, :final entry?)
          when block.status == PlanBlockStatus.confirmed && entry.isRemaining:
        taskIds.add(block.taskId);
        name = entry.task.title;
      default:
        continue;
    }
    first ??= (start: item.span.start, name: name);
  }
  if (first == null) return null;
  var at = wakeAt.add(const Duration(minutes: Defaults.briefingAfterWakeMin));
  const lead = Duration(minutes: Defaults.briefingFirstItemLeadMin);
  if (first.start.isBefore(at.add(lead))) {
    final early = first.start.subtract(lead);
    at = early.isBefore(wakeAt) ? wakeAt : early;
  }
  final counts = [
    if (classes > 0) '수업 $classes개',
    if (events > 0) '일정 $events개',
    if (taskIds.isNotEmpty) '할 일 ${taskIds.length}개',
  ].join(', ');
  final firstAt = hhmmText(first.start.hour * 60 + first.start.minute);
  return _Candidate(
    NotificationKind.briefing,
    'briefing:${isoDate(day)}',
    at,
    day: day,
    briefingBody:
        '오늘 $counts예요. 첫 일정은 ${withJosa('$firstAt ${first.name}', Josa.ieyoYeyo)}.',
  );
}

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

/// 계획 중인 알림 하나. [at]은 보류·방해 금지를 따라 옮긴다.
final class _Candidate {
  _Candidate(
    this.kind,
    this.key,
    this.at, {
    this.entry,
    this.block,
    this.route,
    this.day,
    this.briefingBody,
  });

  final NotificationKind kind;

  /// 알림 열쇠(`briefing:<날짜>`, `task_start:<블록 id>`, `due24:<할 일 id>`, `due3:<할 일 id>`).
  final String key;

  DateTime at;

  final TaskEntry? entry;

  /// 할 일 시작의 확정 블록.
  final PlanBlock? block;

  final String? route;

  /// 아침 브리핑과, 그 브리핑에 합치거나 그 기상 시각으로 옮긴 후보의 논리적 하루. 하루 상한과 문구의 날짜 말이
  /// 이 날을 쓴다.
  DateTime? day;

  /// 아침 브리핑의 문구.
  final String? briefingBody;

  int? get taskId => entry?.task.id;

  /// 상한과 오늘 id에 세는 논리적 하루.
  DateTime dayWith(int dayBoundaryMin) =>
      day ?? logicalDate(at, dayBoundaryMin: dayBoundaryMin);

  /// [at]에 보내면 뜻이 없는지: 블록이 끝난 할 일 시작, 마감이 지난 마감 임박.
  bool get stale => switch (kind) {
    NotificationKind.briefing => false,
    NotificationKind.taskStart => !block!.endAt.isAfter(at),
    NotificationKind.due24h ||
    NotificationKind.due3h => !entry!.task.dueAt!.isAfter(at),
  };

  /// 우선순위. 작을수록 높다.
  int get rank => switch (kind) {
    NotificationKind.due3h => 0,
    NotificationKind.taskStart => 1,
    NotificationKind.due24h => 2,
    NotificationKind.briefing => 3,
  };

  /// [sentAt]에 보낼 때의 문구.
  String body(DateTime sentAt, int dayBoundaryMin) {
    final title = entry?.task.title ?? '';
    switch (kind) {
      case NotificationKind.briefing:
        return briefingBody!;
      case NotificationKind.taskStart:
        // 옮겨져 블록 시작 뒤에 보내면 '지금'이라 쓴다.
        final block = this.block!;
        final lead = block.startAt.difference(sentAt).inMinutes;
        final when = lead > 0 ? '${durationText(lead)} 뒤' : '지금';
        final length = block.endAt.difference(block.startAt).inMinutes;
        return '$when ${withJosa(title, Josa.eulReul)} 시작해요. '
            '${durationText(length)} 잡아 뒀어요.';
      case NotificationKind.due24h:
        final due = entry!.task.dueAt!;
        final dueDay = dayWordOn(
          dueDateOf(due),
          today: day ?? logicalDate(sentAt, dayBoundaryMin: dayBoundaryMin),
        );
        final minute = due.hour * 60 + due.minute;
        final time = hhmmText(minute == 0 ? 24 * 60 : minute);
        return '$title 마감이 ${withJosa('$dueDay $time', Josa.ieyoYeyo)}. '
            '아직 시간을 안 잡았어요.';
      case NotificationKind.due3h:
        final left = remainingText(
          entry!.task.dueAt!.difference(sentAt).inMinutes,
        );
        return '$title 마감까지 $left 남았어요.';
    }
  }
}

/// 방해 금지(평소 취침 시각부터 기상 시각까지).
final class _QuietHours {
  _QuietHours(NotificationSettings settings)
    : bedMin = settings.bedMin % _minutesPerDay,
      wakeMin = settings.wakeMin % _minutesPerDay;

  final int bedMin;
  final int wakeMin;

  bool contains(DateTime at) {
    final minute = at.hour * 60 + at.minute;
    if (bedMin > wakeMin) return minute >= bedMin || minute < wakeMin;
    return minute >= bedMin && minute < wakeMin;
  }

  /// [at] 뒤의 첫 기상 시각(방해 금지가 끝나는 시각).
  DateTime wakeAfter(DateTime at) {
    final sameDay = wakeOn(at);
    return sameDay.isAfter(at)
        ? sameDay
        : DateTime(at.year, at.month, at.day + 1, 0, wakeMin);
  }

  /// 날짜 [date]의 기상 시각.
  DateTime wakeOn(DateTime date) =>
      DateTime(date.year, date.month, date.day, 0, wakeMin);
}

const int _minutesPerDay = 24 * 60;

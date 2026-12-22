import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/home_feedback.dart';
import 'package:cnu_ai_assistant/domain/home_notice_card.dart';
import 'package:cnu_ai_assistant/domain/home_notices.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-12-07(월) 10:00.
final now = DateTime(2026, 12, 7, 10);
final config = PlannerConfig.from(const []);

TaskEntry task(
  int id, {
  DateTime? due,
  int? estimate = 60,
  int? spent,
  int? actual,
  TaskKind kind = TaskKind.assignment,
  bool? submitted,
  int missCount = 0,
}) {
  final key = submitted != null || missCount > 0 ? 'k$id' : null;
  return TaskEntry(
    task: Task(
      id: id,
      title: '과제 $id',
      kind: kind,
      dueAt: due,
      dueTimeUnknown: false,
      estimateMin: estimate,
      spentMin: spent,
      actualMin: actual,
      status: TaskStatus.todo,
      lmsKey: key,
    ),
    lmsItem: key == null
        ? null
        : LmsItem(
            id: id,
            remoteKey: key,
            courseId: 1,
            courseName: '자료구조',
            title: '과제 $id',
            kind: LmsItemKind.assignment,
            dueAt: due,
            dueTimeUnknown: false,
            submitted: submitted,
            firstSeenAt: now,
            lastSeenAt: now,
            missCount: missCount,
            contentHash: 'h',
          ),
  );
}

PlanBlock block(
  int id,
  int taskId,
  DateTime start, {
  int minutes = 60,
  PlanBlockStatus status = PlanBlockStatus.confirmed,
}) => PlanBlock(
  id: id,
  taskId: taskId,
  startAt: start,
  endAt: start.add(Duration(minutes: minutes)),
  status: status,
  source: BlockSource.auto,
);

Schedule schedule({
  List<PlanBlock> blocks = const [],
  List<Event> events = const [],
}) => Schedule(
  classSlots: const [],
  classExceptions: const [],
  fixedBlocks: const [],
  events: events,
  planBlocks: blocks,
);

NoticeScan scan(
  List<TaskEntry> tasks, {
  Schedule? on,
  List<HomeNotice> open = const [],
  DateTime? at,
}) => scanNotices(
  tasks: tasks,
  schedule: on ?? schedule(),
  open: open,
  config: config,
  now: at ?? now,
  dayBoundaryMin: Defaults.dayBoundaryMin,
);

HomeNotice notice(
  int id,
  HomeNoticeKind kind,
  int taskId, {
  String? key,
  DateTime? createdAt,
}) => HomeNotice(
  id: id,
  key: key ?? '${kind.name}:$taskId',
  kind: kind,
  taskId: taskId,
  createdAt: createdAt ?? now,
);

void main() {
  group('찾기', () {
    test('시작 전 확정 블록이 일정과 겹치면 빼고 알린다', () {
      final result = scan(
        [task(1, due: DateTime(2026, 12, 10, 23))],
        on: schedule(
          blocks: [block(5, 1, DateTime(2026, 12, 8, 15))],
          events: [
            Event(
              id: 1,
              title: '동아리 회의',
              startAt: DateTime(2026, 12, 8, 15, 30),
              endAt: DateTime(2026, 12, 8, 17),
              allDay: false,
              source: EventSource.manual,
            ),
          ],
        ),
      );
      expect(result.dropBlockIds, {5});
      final draft = result.notices.single;
      expect(draft.kind, HomeNoticeKind.eventOverlap);
      expect(draft.title, '동아리 회의');
      expect(draft.startAt, DateTime(2026, 12, 8, 15));
    });

    test('확정 블록이 마감 뒤에 끝나면 마감 앞당김을 알리고 블록은 둔다', () {
      final result = scan([
        task(1, due: DateTime(2026, 12, 8, 12)),
      ], on: schedule(blocks: [block(5, 1, DateTime(2026, 12, 8, 15))]));
      expect(result.dropBlockIds, isEmpty);
      expect(result.notices.single.kind, HomeNoticeKind.dueEarlier);
      expect(result.notices.single.blockId, 5);
    });

    test(
      'LMS 제출을 확인하면 시작 전 확정 블록을 빼고 걸린 시간을 한 번 묻는다(오래된 마감·이미 적은 할 일은 묻지 않음)',
      () {
        final result = scan([
          task(1, due: DateTime(2026, 12, 8, 23), submitted: true),
          task(2, due: DateTime(2026, 11, 20, 23), submitted: true),
          task(3, due: DateTime(2026, 12, 8, 23), submitted: true, actual: 90),
        ], on: schedule(blocks: [block(5, 1, DateTime(2026, 12, 8, 9))]));
        expect(result.dropBlockIds, {5});
        expect(result.notices.map((n) => n.key), ['submitted:1']);
      },
    );

    test('LMS에서 사라진 할 일에 확정 블록이 있었으면 빼고 알린다', () {
      final gone = task(
        1,
        due: DateTime(2026, 12, 9, 23),
        missCount: Defaults.lmsGoneMissCount,
      );
      final result = scan([
        gone,
      ], on: schedule(blocks: [block(5, 1, DateTime(2026, 12, 8, 9))]));
      expect(result.dropBlockIds, {5});
      expect(result.notices.single.kind, HomeNoticeKind.lmsGone);
      expect(scan([gone]).notices, isEmpty);
    });

    test('예상만큼 했는데 끝내지 않았으면 다 끝났어요?를 묻고, 그날 답이 없으면 다음 날 30분을 더하고 닫는다', () {
      final result = scan([task(1, spent: 60)]);
      expect(result.notices.single.kind, HomeNoticeKind.askDone);
      expect(scan([task(1, spent: 30)]).notices, isEmpty);

      final open = [
        notice(
          7,
          HomeNoticeKind.askDone,
          1,
          key: result.notices.single.key,
          createdAt: DateTime(2026, 12, 6, 20),
        ),
      ];
      final next = scan([task(1, spent: 60)], open: open);
      expect(next.notices, isEmpty);
      expect(next.resolveIds, {7});
      expect(next.extraMin, {1: 30});
      // 같은 날이면 그대로 둔다.
      final sameDay = scan(
        [task(1, spent: 60)],
        open: [notice(7, HomeNoticeKind.askDone, 1, createdAt: now)],
      );
      expect(sameDay.resolveIds, isEmpty);
    });

    test('같은 할 일을 세 번 못 했으면 한 번 알린다', () {
      final missed = [
        for (var i = 0; i < 3; i++)
          block(
            i + 1,
            1,
            DateTime(2026, 12, 7 - i, 9),
            status: PlanBlockStatus.missed,
          ),
      ];
      final result = scan([
        task(1, due: DateTime(2026, 12, 12, 23)),
      ], on: schedule(blocks: missed));
      expect(result.notices.single.kind, HomeNoticeKind.missedThrice);
    });

    test('이미 연 카드의 열쇠는 다시 만들지 않는다', () {
      final result = scan(
        [task(1, spent: 60)],
        open: [notice(1, HomeNoticeKind.askDone, 1, key: 'done:1:60:0')],
      );
      expect(result.notices, isEmpty);
    });
  });

  group('맨 위 카드', () {
    final tasks = [task(1), task(2)];
    final b = block(8, 2, DateTime(2026, 12, 7, 15));
    // 알림보다 뒤에 보이는 피드백(4–5번).
    final next = FeedbackNext(
      BlockItem(TimeSpan(b.startAt, b.endAt), block: b, entry: tasks.last),
      left: 1,
    );

    HomeTopCard? top(List<HomeNotice> notices, {HomeFeedback? feedback}) =>
        homeTopCard(
          feedback: feedback,
          notices: notices,
          tasks: tasks,
          now: now,
          dayBoundaryMin: Defaults.dayBoundaryMin,
        );

    test('일정 겹침과 마감 앞당김이 가장 먼저이고, 알림이 없으면 피드백 카드다', () {
      final overlap = HomeNotice(
        id: 3,
        key: 'overlap:9',
        kind: HomeNoticeKind.eventOverlap,
        taskId: 1,
        blockId: 9,
        startAt: DateTime(2026, 12, 8, 15),
        endAt: DateTime(2026, 12, 8, 16),
        title: '회의',
        createdAt: now,
      );
      final card =
          top([notice(1, HomeNoticeKind.submitted, 2), overlap]) as NoticeCard;
      expect(card.notice.kind, HomeNoticeKind.eventOverlap);
      expect(card.title, '회의 때문에 과제 1 블록이 겹쳐요. 옮길까요?');
      expect(card.body, '내일 15:00–16:00 블록은 빼 두었어요');
      expect(top(const [], feedback: next), isA<FeedbackTopCard>());
      // 알림도 피드백도 없으면 카드를 보이지 않는다.
      expect(top(const []), isNull);
    });

    test('방금 한 답·끝났는데 답 없음은 다 끝났어요?보다 먼저이고, 그 밖의 피드백은 알림보다 뒤다', () {
      final askDone = notice(1, HomeNoticeKind.askDone, 1);
      final b = block(
        9,
        1,
        DateTime(2026, 12, 7, 8),
        status: PlanBlockStatus.done,
      );
      final answered = FeedbackRecorded(
        BlockItem(TimeSpan(b.startAt, b.endAt), block: b, entry: tasks.first),
        left: const [],
      );
      expect(top([askDone], feedback: answered), isA<FeedbackTopCard>());
      final card = top([askDone], feedback: next) as NoticeCard;
      expect(card.title, '과제 1 다 끝났어요?');
      expect(card.actions.map((a) => a.$2), ['네, 끝났어요', '아직이에요']);
      expect(card.chips, [30, 60, 120]);
    });

    test('제출 확인 → 사라짐 → 세 번 못 함 순서이고 문구는 조사를 맞춘다', () {
      final card = top([
        notice(1, HomeNoticeKind.missedThrice, 1),
        notice(2, HomeNoticeKind.lmsGone, 2),
      ]) as NoticeCard;
      expect(card.title, 'LMS에서 과제 2가 사라져서 일정에서 뺐어요');
      final missed =
          top([notice(1, HomeNoticeKind.missedThrice, 1)]) as NoticeCard;
      expect(missed.title, '과제 1은 예상 시간을 줄이거나 부분 목표로 바꿀 수 있어요');
      final submitted =
          top([notice(1, HomeNoticeKind.submitted, 2)]) as NoticeCard;
      expect(submitted.title, '과제 2 제출했네요. 얼마나 걸렸어요?');
      expect(submitted.chips, [30, 60, 120, 240]);
    });

    test('할 일을 찾지 못한 알림은 보이지 않는다', () {
      expect(
        top([notice(1, HomeNoticeKind.lmsGone, 99)], feedback: next),
        isA<FeedbackTopCard>(),
      );
    });
  });
}

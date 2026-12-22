// AI 비서 에이전트의 조회 도구 결과 테스트(domain/assistant/agent_lookups.dart).
//
// 지금은 2026-11-19(목) 10:30이고 하루 경계는 04:00, 하루 창은 기본값이다.

import 'package:cnu_ai_assistant/domain/assistant/agent_lookups.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/domain/planner/schedule.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:cnu_ai_assistant/domain/rules.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 11, 19, 10, 30);
const _boundary = 240;
final _config = PlannerConfig.from(const []);
final _today = DateTime(2026, 11, 19);

const _ds = Course(id: 1, name: '데이터구조');
const _la = Course(id: 2, name: '선형대수');

TaskEntry _entry(
  int id,
  String title, {
  DateTime? due,
  bool dueTimeUnknown = false,
  TaskStatus status = TaskStatus.todo,
  Course? course,
  String? lmsKey,
}) => TaskEntry(
  task: Task(
    id: id,
    title: title,
    kind: TaskKind.assignment,
    dueAt: due,
    dueTimeUnknown: dueTimeUnknown,
    status: status,
    lmsKey: lmsKey,
    completedAt: status == TaskStatus.done ? _now : null,
  ),
  course: course,
);

PlanBlock _block(
  int id,
  int taskId,
  DateTime start,
  DateTime end, {
  PlanBlockStatus status = PlanBlockStatus.confirmed,
}) => PlanBlock(
  id: id,
  taskId: taskId,
  startAt: start,
  endAt: end,
  status: status,
  source: BlockSource.auto,
);

void main() {
  group('lookupDate·lookupDays', () {
    test('YYYY-MM-DD만 날짜로 읽는다', () {
      expect(lookupDate('2026-11-20'), DateTime(2026, 11, 20));
      expect(lookupDate(''), isNull);
      expect(lookupDate('2026-11-20T10:00'), isNull);
      expect(lookupDate(3), isNull);
    });

    test('그날 포함 14일까지이고 거꾸로면 하루다', () {
      expect(lookupDays(_today, DateTime(2026, 11, 21)), [
        DateTime(2026, 11, 19),
        DateTime(2026, 11, 20),
        DateTime(2026, 11, 21),
      ]);
      expect(lookupDays(_today, DateTime(2026, 12, 31)), hasLength(14));
      expect(lookupDays(_today, DateTime(2026, 11, 1)), [_today]);
    });
  });

  group('tasksLookup', () {
    final tasks = [
      _entry(1, '과제 3', due: DateTime(2026, 11, 21, 23, 59), course: _la),
      _entry(
        2,
        '퀴즈',
        due: DateTime(2026, 11, 20),
        dueTimeUnknown: true,
        course: _ds,
        lmsKey: 'k',
      ),
      _entry(3, '독서', course: null),
      _entry(
        4,
        '끝낸 과제',
        due: DateTime(2026, 11, 20, 12),
        status: TaskStatus.done,
      ),
      _entry(
        5,
        '숨긴 과제',
        due: DateTime(2026, 11, 20, 12),
        status: TaskStatus.hidden,
      ),
    ];
    final week = WeekPlan(
      monday: DateTime(2026, 11, 16),
      entries: const [
        WeekEntry(
          taskId: 1,
          quotaMin: 60,
          doneMin: 0,
          plannedMin: 60,
          required: true,
          pinned: false,
        ),
      ],
      availableMin: 600,
      overloadMin: 0,
    );
    final blocks = [
      _block(10, 1, DateTime(2026, 11, 19, 9), DateTime(2026, 11, 19, 10)),
      _block(11, 1, DateTime(2026, 11, 20, 14), DateTime(2026, 11, 20, 15)),
      _block(
        12,
        1,
        DateTime(2026, 11, 19, 18),
        DateTime(2026, 11, 19, 19),
        status: PlanBlockStatus.suggested,
      ),
    ];

    test('숨긴 것과 끝낸 것을 빼고 마감 순서(마감 없는 것은 뒤)로 동의한 칸만 담는다', () {
      final result = tasksLookup(
        tasks: tasks,
        blocks: blocks,
        week: week,
        now: _now,
      );
      expect(result, {
        'tasks': [
          {
            'id': 2,
            'title': '퀴즈',
            'kind': 'assignment',
            'course': '데이터구조',
            'due': '2026-11-20',
            'done': false,
            'lms': true,
            'in_week_list': false,
            'next_block': '',
          },
          {
            'id': 1,
            'title': '과제 3',
            'kind': 'assignment',
            'course': '선형대수',
            'due': '2026-11-21 23:59',
            'done': false,
            'lms': false,
            'in_week_list': true,
            // 지난 블록은 빼고 가장 이른 제안·확정 블록.
            'next_block': '2026-11-19 18:00–19:00',
          },
          {
            'id': 3,
            'title': '독서',
            'kind': 'assignment',
            'course': '',
            'due': '',
            'done': false,
            'lms': false,
            'in_week_list': false,
            'next_block': '',
          },
        ],
      });
    });

    test('마감 범위·과목으로 거르고 끝낸 것을 넣을 수 있다', () {
      List<Object?> ids(Map<String, Object?> result) => [
        for (final task in result['tasks']! as List<Object?>)
          (task! as Map<String, Object?>)['id'],
      ];
      expect(
        ids(
          tasksLookup(
            tasks: tasks,
            blocks: blocks,
            week: week,
            now: _now,
            from: DateTime(2026, 11, 20),
            to: DateTime(2026, 11, 20),
            includeDone: true,
          ),
        ),
        [2, 4],
      );
      expect(
        ids(
          tasksLookup(
            tasks: tasks,
            blocks: blocks,
            week: null,
            now: _now,
            course: '선형대수',
          ),
        ),
        [1],
      );
    });

    test('30개를 넘으면 more에 남은 수를 적는다', () {
      final many = [
        for (var i = 1; i <= agentLookupMaxTasks + 3; i++)
          _entry(i, '과제 $i', due: DateTime(2026, 11, 20, 12)),
      ];
      final result = tasksLookup(
        tasks: many,
        blocks: const [],
        week: null,
        now: _now,
      );
      expect(result['tasks'], hasLength(agentLookupMaxTasks));
      expect(result['more'], 3);
    });
  });

  group('scheduleLookup·freeTimeLookup', () {
    final schedule = Schedule(
      classSlots: const [
        ClassSlot(
          id: 7,
          courseId: 1,
          weekday: DateTime.thursday,
          startMin: 13 * 60,
          endMin: 15 * 60,
          place: '공대 1호관',
          online: false,
          source: SlotSource.manual,
        ),
      ],
      events: [
        Event(
          id: 1,
          title: '동아리',
          startAt: DateTime(2026, 11, 19, 18),
          endAt: DateTime(2026, 11, 19, 19),
          allDay: false,
          place: '학생회관',
          prep: '회비',
          source: EventSource.manual,
        ),
        Event(
          id: 2,
          title: '축제',
          startAt: DateTime(2026, 11, 19),
          endAt: DateTime(2026, 11, 20),
          allDay: true,
          source: EventSource.manual,
        ),
      ],
      planBlocks: [
        _block(20, 1, DateTime(2026, 11, 19, 16), DateTime(2026, 11, 19, 17)),
        _block(
          21,
          1,
          DateTime(2026, 11, 19, 20),
          DateTime(2026, 11, 19, 21),
          status: PlanBlockStatus.missed,
        ),
      ],
    );
    final tasks = [_entry(1, '과제 3', due: DateTime(2026, 11, 21, 23, 59))];

    test('일정은 제목과 시각만 담고 장소·준비물은 넣지 않는다', () {
      final result = scheduleLookup(
        days: [_today],
        schedule: schedule,
        config: _config,
        tasks: tasks,
        dayBoundaryMin: _boundary,
        courseOfSlot: const {7: '데이터구조'},
      );
      final day =
          (result['days']! as List<Object?>).single! as Map<String, Object?>;
      expect(day['date'], '2026-11-19');
      expect(day['weekday'], '목');
      final items = day['items']! as List<Object?>;
      expect(items, [
        {'kind': 'event', 'title': '축제', 'all_day': true},
        {
          'kind': 'class',
          'title': '데이터구조 수업',
          'start': '13:00',
          'end': '15:00',
          'note': '',
        },
        {
          'kind': 'block',
          'title': '과제 3',
          'task_id': 1,
          'status': 'confirmed',
          'start': '16:00',
          'end': '17:00',
        },
        {'kind': 'event', 'title': '동아리', 'start': '18:00', 'end': '19:00'},
      ]);
      expect(items.toString(), isNot(contains('학생회관')));
      expect(items.toString(), isNot(contains('회비')));
      expect(items.toString(), isNot(contains('공대')));
    });

    test('빈 시간은 지금 뒤이고 확정 블록·수업·일정을 뺀다', () {
      final result = freeTimeLookup(
        days: [_today],
        schedule: schedule,
        config: _config,
        dayBoundaryMin: _boundary,
        now: _now,
        minMinutes: 30,
      );
      final free = result['free']! as List<Object?>;
      expect(free, isNotEmpty);
      for (final span in free.cast<Map<String, Object?>>()) {
        expect(span['date'], '2026-11-19');
        expect(span['minutes']! as int, greaterThanOrEqualTo(30));
        final start = span['start']! as String;
        final end = span['end']! as String;
        expect(start.compareTo('10:30'), greaterThanOrEqualTo(0));
        // 수업(13–15), 확정 블록(16–17), 동아리(18–19)와 겹치지 않는다.
        for (final (from, to) in [
          ('13:00', '15:00'),
          ('16:00', '17:00'),
          ('18:00', '19:00'),
        ]) {
          expect(
            end.compareTo(from) <= 0 || start.compareTo(to) >= 0,
            isTrue,
            reason: '$start–$end overlaps $from–$to',
          );
        }
      }
    });
  });
}

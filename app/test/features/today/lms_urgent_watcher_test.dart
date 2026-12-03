// LMS에서 새로 받은 할 일의 긴급 확인 테스트(domain/lms_urgent.dart, features/today/lms_urgent_watcher.dart).
// docs/screens.md '긴급 과업 재배치안'.
//
// 지금은 2026-11-19(목) 10:30이다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/lms_urgent.dart';
import 'package:cnu_ai_assistant/domain/models/models.dart';
import 'package:cnu_ai_assistant/features/today/lms_urgent_watcher.dart';
import 'package:cnu_ai_assistant/features/today/urgent_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 11, 19, 10, 30);

TaskEntry _lms(
  int id, {
  required DateTime firstSeen,
  required DateTime due,
  TaskStatus status = TaskStatus.todo,
}) => TaskEntry(
  task: Task(
    id: id,
    title: '과제 $id',
    kind: TaskKind.assignment,
    dueAt: due,
    dueTimeUnknown: false,
    status: status,
    lmsKey: 'k$id',
  ),
  lmsItem: LmsItem(
    id: id,
    remoteKey: 'k$id',
    courseId: 1,
    courseName: '데이터구조',
    title: '과제 $id',
    kind: LmsItemKind.assignment,
    dueAt: due,
    dueTimeUnknown: false,
    firstSeenAt: firstSeen,
    lastSeenAt: _now,
    missCount: 0,
    contentHash: 'h',
  ),
);

class _FakeUrgent extends UrgentController {
  final checked = <int>[];

  /// 띄웠다고 답할 할 일.
  int? shows;

  @override
  Future<Result<bool>> check(int taskId, {bool saidUrgent = false}) async {
    checked.add(taskId);
    return Ok(taskId == shows);
  }
}

void main() {
  final since = DateTime(2026, 11, 19, 9);
  final entries = [
    _lms(
      1,
      firstSeen: DateTime(2026, 11, 19, 10),
      due: _now.add(const Duration(hours: 30)),
    ),
    _lms(
      2,
      firstSeen: DateTime(2026, 11, 19, 10),
      due: _now.add(const Duration(hours: 5)),
    ),
    _lms(
      3,
      firstSeen: DateTime(2026, 11, 18),
      due: _now.add(const Duration(hours: 5)),
    ), // 예전에 본 것
    _lms(
      4,
      firstSeen: DateTime(2026, 11, 19, 10),
      due: _now.add(const Duration(days: 5)),
    ), // 48시간 밖
    _lms(
      5,
      firstSeen: DateTime(2026, 11, 19, 10),
      due: _now.subtract(const Duration(hours: 1)),
    ), // 지남
    _lms(
      6,
      firstSeen: DateTime(2026, 11, 19, 10),
      due: _now.add(const Duration(hours: 3)),
      status: TaskStatus.hidden,
    ),
  ];

  test('본 때 뒤에 처음 보였고 마감이 48시간 안인 남은 LMS 할 일만 마감 순서로 고른다', () {
    expect(newUrgentLmsTaskIds(entries, since: since, now: _now), [2, 1]);
    expect(latestLmsSeen(entries), DateTime(2026, 11, 19, 10));
  });

  group('LmsUrgentWatcher', () {
    Future<(ProviderContainer, _FakeUrgent, SharedPreferences)> setUp(
      Map<String, Object> prefs,
    ) async {
      SharedPreferences.setMockInitialValues(prefs);
      final preferences = await SharedPreferences.getInstance();
      final urgent = _FakeUrgent();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          clockProvider.overrideWithValue(TestClock(_now)),
          urgentProvider.overrideWith(() => urgent),
          taskEntriesProvider.overrideWith((ref) => const Stream.empty()),
        ],
      );
      addTearDown(container.dispose);
      return (container, urgent, preferences);
    }

    test('처음 켤 때는 지금을 본 때로 적고 카드를 띄우지 않는다', () async {
      final (container, urgent, prefs) = await setUp({});
      await container.read(lmsUrgentWatcherProvider).onTasks(entries);
      expect(urgent.checked, isEmpty);
      expect(
        prefs.getString(LmsUrgentWatcher.checkedAtKey),
        _now.toIso8601String(),
      );
    });

    test('새 할 일을 마감 순서로 확인하고 처음 띄운 것에서 멈추며, 본 때를 옮긴다', () async {
      final (container, urgent, prefs) = await setUp({
        LmsUrgentWatcher.checkedAtKey: since.toIso8601String(),
      });
      urgent.shows = 2;
      final watcher = container.read(lmsUrgentWatcherProvider);
      await watcher.onTasks(entries);
      expect(urgent.checked, [2]);
      expect(
        prefs.getString(LmsUrgentWatcher.checkedAtKey),
        DateTime(2026, 11, 19, 10).toIso8601String(),
      );
      // 같은 목록이 다시 와도 또 묻지 않는다.
      await watcher.onTasks(entries);
      expect(urgent.checked, [2]);
    });
  });
}

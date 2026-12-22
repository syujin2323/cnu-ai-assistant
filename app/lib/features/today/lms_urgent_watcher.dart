// LMS에서 새로 받은 할 일의 긴급 재배치안(docs/screens.md '긴급 과업 재배치안', 기획 답변 U-2).
//
// 앱이 화면에 있는 동안 할 일 목록이 바뀌면(전경 동기화가 썼거나, 앱으로 돌아와 백그라운드 동기화가 쓴 표를 다시
// 읽음) 마지막으로 본 때 뒤에 처음 보인 LMS 할 일을 골라 `urgentProvider.check`를 부른다. 카드는 하나씩이라 처음
// 띄운 할 일에서 멈춘다. 본 때는 `shared_preferences`의 `lms_urgent_checked_at`이고, 처음 켤 때는 지금으로
// 적어 이미 있던 할 일로 카드를 띄우지 않는다. 데모 모드에서는 보지 않는다(LMS를 부르지 않음). bootstrap이 앱을
// 켤 때 한 번 읽어 시작한다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/lms_urgent.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/features/today/urgent_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 새 LMS 할 일을 지켜본다.
final lmsUrgentWatcherProvider = Provider<LmsUrgentWatcher>((ref) {
  final watcher = LmsUrgentWatcher(ref);
  ref.listen(taskEntriesProvider, (_, next) {
    if (next.value case final entries?) unawaited(watcher.onTasks(entries));
  }, fireImmediately: true);
  return watcher;
});

/// 새 LMS 할 일의 긴급 확인.
class LmsUrgentWatcher {
  LmsUrgentWatcher(this._ref);

  /// 마지막으로 본 때(ISO 8601)를 두는 `shared_preferences` 키.
  static const checkedAtKey = 'lms_urgent_checked_at';

  final Ref _ref;
  bool _running = false;

  /// 할 일 목록이 바뀌었을 때 부른다. 돌고 있으면 이번 것은 건너뛴다(다음 바뀜에 다시 봄).
  Future<void> onTasks(List<TaskEntry> entries) async {
    if (_running || _ref.read(appModeProvider) == AppMode.demo) return;
    _running = true;
    try {
      final prefs = _ref.read(sharedPreferencesProvider);
      final now = _ref.read(clockProvider).now();
      final since = DateTime.tryParse(prefs.getString(checkedAtKey) ?? '');
      final latest = latestLmsSeen(entries);
      // 본 때를 먼저 옮겨, 카드를 띄운 뒤 목록이 다시 바뀌어도 같은 할 일을 또 묻지 않게 한다.
      final mark = latest != null && latest.isAfter(since ?? latest)
          ? latest
          : since ?? now;
      await prefs.setString(checkedAtKey, mark.toIso8601String());
      if (since == null) return;
      final ids = newUrgentLmsTaskIds(entries, since: since, now: now);
      for (final id in ids) {
        switch (await _ref.read(urgentProvider.notifier).check(id)) {
          case Ok(value: true):
            return;
          case Ok():
            break;
          case Err(:final error):
            appLog(
              'lms_urgent_failed',
              area: 'planner',
              data: errorLogData(error),
            );
            return;
        }
      }
    } finally {
      _running = false;
    }
  }
}

// 03 할 일 줄을 밀어 이번 주에 넣기·빼기. docs/screens.md '03 할 일'의 주간 할 일 새 표시.
//
// 줄을 왼쪽으로 밀면 [changeWeekPin]이 주간 리스트에 없는 할 일은 넣고 있는 할 일은 뺀다. 넣기는 저장하지 않고 넣은
// 뒤를 미리 계산해(`PlanRecalculator.previewWeekPin`) 다음 주로 밀리는 할 일을 확인 카드로 보이고
// (`weekAddPushedText`, 06 AI 비서의 넣기 카드와 같음), 필수를 뺄 때는 한 번 더 묻는다. 필수가 아닌 할 일은 묻지 않고
// 뺀다. 저장은 `WeekPinRepository.set`이고 10초 되돌리기다. 문구는 디자인 전 임시 문구다.
//
// 미리 계산·확인 시트·저장을 기다린 뒤에 쓸 것은 `ref`에서 먼저 읽어 둔다. 기다리는 사이 줄이 있던 화면이 닫히면 그
// `ref`는 더 쓸 수 없기 때문이다.

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/app_sheet.dart';
import 'package:cnu_ai_assistant/domain/assistant/task_requests.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/planner/weekly.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 필수 할 일을 뺄 때 한 번 더 묻는 말.
const String weekRemoveRequiredText = '이번 주 마감이라 빼면 마감 전에 할 자리가 없어요. 그래도 뺄까요?';

/// 줄을 밀었을 때 보이는 말([include]면 넣기).
String weekPinActionText({required bool include}) =>
    include ? '이번 주에 넣기' : '이번 주에서 빼기';

/// 할 일 [taskId]([title])를 [monday] 주에 넣거나 뺀다. [entry]는 그 할 일의 주간 리스트 줄(없으면 넣기)이다.
Future<void> changeWeekPin(
  BuildContext context,
  WidgetRef ref, {
  required int taskId,
  required String title,
  required DateTime monday,
  required WeekEntry? entry,
}) async {
  final motion = ref.read(motionLevelProvider);
  final pins = ref.read(weekPinRepositoryProvider);
  final toast = ref.read(toastControllerProvider.notifier);
  final clock = ref.read(clockProvider);
  final include = entry == null;
  final String? question;
  if (include) {
    question = await _pushedText(ref, taskId, title);
    if (question == null) return;
  } else {
    // 직접 넣은 할 일은 넣었기 때문에 필수로 잡힌 것이라('이번 주 마감이라'가 맞지 않음) 묻지 않는다.
    question = entry.required && !entry.pinned ? weekRemoveRequiredText : null;
  }
  if (question != null) {
    if (!context.mounted) return;
    final confirmed = await showAppSheet<bool>(
      context: context,
      motion: motion,
      builder: (context) =>
          _ConfirmSheet(text: question!, confirm: include ? '넣기' : '빼기'),
    );
    if (confirmed != true) return;
  }

  final saved = await pins.set(
    isoDate(monday),
    taskId,
    include,
    now: clock.now(),
  );
  final object = withJosa(title, Josa.eulReul);
  switch (saved) {
    case Ok(value: true):
      toast.show(
        include ? '$object 이번 주 할 일에 넣었어요' : '$object 이번 주 할 일에서 뺐어요',
        undoable: true,
      );
    case Ok():
      break;
    case Err(:final error):
      appLog('week_pin_failed', area: 'tasks', data: errorLogData(error));
      toast.show(AppStrings.saveFailed);
  }
}

/// 넣기 확인 카드의 말. 미리 계산하지 못하면 토스트로 알리고 null이다.
Future<String?> _pushedText(WidgetRef ref, int taskId, String title) async {
  // 미리 계산은 저장하지 않으므로 할 일 이름은 기다리기 전에 읽어도 같다.
  final titles = {
    for (final entry in ref.read(taskEntriesProvider).value ?? const [])
      entry.task.id: entry.task.title,
  };
  final toast = ref.read(toastControllerProvider.notifier);
  switch (await ref
      .read(planRecalculatorProvider)
      .previewWeekPin(taskId, true)) {
    case Ok(value: final preview?):
      return weekAddPushedText(title, [
        for (final item in pushedByPin(
          preview.before,
          preview.after,
          addedTaskId: taskId,
        ))
          (title: titles[item.taskId] ?? '할 일', minutes: item.minutes),
      ]);
    case Ok():
      return weekAddPushedText(title, const []);
    case Err(:final error):
      appLog('week_preview_failed', area: 'tasks', data: errorLogData(error));
      toast.show(AppStrings.saveFailed);
      return null;
  }
}

/// 넣기·빼기 확인 카드: 한 줄과 [넣기|빼기][취소].
class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({required this.text, required this.confirm});

  final String text;
  final String confirm;

  @override
  Widget build(BuildContext context) {
    const size = Size.fromHeight(AppSize.minTouch);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        0,
        AppSpace.screen,
        AppSpace.s20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text, style: AppText.body),
          const SizedBox(height: AppSpace.s16),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(minimumSize: size),
            child: Text(confirm),
          ),
          const SizedBox(height: AppSpace.s8),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: OutlinedButton.styleFrom(minimumSize: size),
            child: const Text('취소'),
          ),
        ],
      ),
    );
  }
}

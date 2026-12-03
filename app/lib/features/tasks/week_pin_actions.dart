// 03 할 일 줄에서 이번 주에 넣기·빼기. docs/screens.md '03 할 일'의 주간 할 일 새 표시.
//
// 줄을 길게 누르면 [openWeekPinSheet]가 '이번 주에 넣기'(주간 리스트에 없는 할 일)나 '이번 주에서 빼기'(있는 할 일)
// 한 줄짜리 시트를 연다. 넣기는 저장하지 않고 넣은 뒤를 미리 계산해(`PlanRecalculator.previewWeekPin`) 다음 주로
// 밀리는 할 일을 확인 카드로 보이고(`weekAddPushedText`, 06 AI 비서의 넣기 카드와 같음), 필수를 뺄 때는 한 번 더
// 묻는다. 저장은 `WeekPinRepository.set`이고 10초 되돌리기다. 시트·토스트 문구는 디자인 전 임시 문구다.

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

/// 할 일 [taskId]([title])를 [monday] 주에 넣거나 뺀다. [entry]는 그 할 일의 주간 리스트 줄(없으면 넣기)이다.
Future<void> openWeekPinSheet(
  BuildContext context,
  WidgetRef ref, {
  required int taskId,
  required String title,
  required DateTime monday,
  required WeekEntry? entry,
}) async {
  final motion = ref.read(motionLevelProvider);
  final include = entry == null;
  final picked = await showAppSheet<bool>(
    context: context,
    motion: motion,
    builder: (context) =>
        _ActionSheet(title: title, action: include ? '이번 주에 넣기' : '이번 주에서 빼기'),
  );
  if (picked != true || !context.mounted) return;

  final String? question;
  if (include) {
    question = await _pushedText(ref, taskId, title);
    if (question == null) return;
  } else {
    question = entry.required ? weekRemoveRequiredText : null;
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

  final toast = ref.read(toastControllerProvider.notifier);
  final saved = await ref
      .read(weekPinRepositoryProvider)
      .set(
        isoDate(monday),
        taskId,
        include,
        now: ref.read(clockProvider).now(),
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
  switch (await ref
      .read(planRecalculatorProvider)
      .previewWeekPin(taskId, true)) {
    case Ok(value: final preview?):
      final titles = {
        for (final entry in ref.read(taskEntriesProvider).value ?? const [])
          entry.task.id: entry.task.title,
      };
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
      ref.read(toastControllerProvider.notifier).show(AppStrings.saveFailed);
      return null;
  }
}

/// 줄을 길게 눌렀을 때의 시트: 할 일 제목과 동작 하나.
class _ActionSheet extends StatelessWidget {
  const _ActionSheet({required this.title, required this.action});

  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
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
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppText.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: AppSpace.s12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSize.minTouch),
              foregroundColor: colors.ink,
            ),
            child: Text(action),
          ),
        ],
      ),
    );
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

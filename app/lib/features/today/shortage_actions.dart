// 02 홈 '시간이 부족해요' 카드의 [방법 보기]. docs/screens.md '시간 부족'.
//
// 선택지 시트를 열고, 고르면 [applyShortageChoice]로 저장한 뒤 10초 되돌리기 토스트를 띄운다. 저장하면 표가 바뀌어
// 재계산이 바로 다시 놓는다(`PlanController`). 토스트 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/widgets/app_sheet.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/shortage.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/today/shortage_controller.dart';
import 'package:cnu_ai_assistant/features/today/widgets/shortage_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// [card]의 선택지 시트를 열고 고른 것을 저장한다.
Future<void> openShortageSheet(
  BuildContext context,
  WidgetRef ref,
  ShortageCard card,
) async {
  final repository = ref.read(taskRepositoryProvider);
  final clock = ref.read(clockProvider);
  final toast = ref.read(toastControllerProvider.notifier);
  final choice = await showAppSheet<ShortageChoice>(
    context: context,
    motion: ref.read(motionLevelProvider),
    builder: (_) => ShortageSheet(card: card),
  );
  if (choice == null) return;
  final entries = ref.read(taskEntriesProvider).value ?? const <TaskEntry>[];
  String? titleOf(int? id) =>
      entries.where((entry) => entry.task.id == id).firstOrNull?.task.title;
  switch (await applyShortageChoice(
    repository,
    card,
    choice,
    now: clock.now(),
  )) {
    case Ok(value: true):
      toast.show(
        shortageChoiceToast(
          card,
          choice,
          title: titleOf(card.taskId) ?? '',
          deferTitle: titleOf(card.deferTaskId),
        ),
        undoable: true,
      );
    case Ok():
      break;
    case Err(:final error):
      appLog('shortage_choice_failed', area: 'plan', data: errorLogData(error));
      toast.show(AppStrings.saveFailed);
  }
}

/// 고른 뒤의 토스트. [title]은 시간이 모자란 할 일, [deferTitle]은 미룬 할 일의 제목이다.
String shortageChoiceToast(
  ShortageCard card,
  ShortageChoice choice, {
  required String title,
  String? deferTitle,
}) => switch (choice) {
  ShortageChoice.night => '$title · 마감일까지 밤 1시까지도 놓아요',
  ShortageChoice.defer =>
    '${withJosa(deferTitle ?? '다른 할 일', Josa.eulReul)} 이번 계획에서 뺐어요',
  ShortageChoice.partial =>
    '$title · ${durationText(card.partialGoalMin ?? 0)}만 놓고 부분으로 표시했어요',
};

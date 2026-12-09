// 조기 완료 추천 카드를 띄우고 답한다. docs/screens.md '02 홈'의 조기 완료 추천, `recommend_controller.dart`.
//
// 할 일을 끝내는 흐름(03 할 일의 동그라미, 할 일 시트 [끝내기], 02 홈 할 일 체크, 알림 카드 [네, 끝났어요])이 끝내기
// 직전에 [runningBlockEnd]로 지금 하는 중인 그 할 일의 블록의 원래 끝을 읽고(끝내면 그 블록을 지금까지로 줄이므로),
// 끝낸 뒤 [offerRecommendation]을 부른다. 02 홈은 [recommendProvider]를 그려 [지금 하기]면 [acceptRecommendation],
// [괜찮아요]면 `decline`을 부른다. 토스트 문구는 디자인 전 임시 문구다.
//
// 기다린 뒤에 쓸 것은 `ref`에서 먼저 읽어 두거나, 화면이 남아 있는지(`ref.context.mounted`) 본 뒤에 읽는다. 기다리는
// 사이 그 화면이 닫히면 그 `ref`는 더 쓸 수 없기 때문이다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/move_sheet.dart';
import 'package:cnu_ai_assistant/features/today/recommend_controller.dart';
import 'package:cnu_ai_assistant/features/today/today_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 지금 하는 중인 할 일 [taskId]의 오늘 블록(확정·완료이고 지금을 감싸는 것)의 끝. 없으면 null이다. 할 일을 끝내기
/// 직전에 부른다.
DateTime? runningBlockEnd(WidgetRef ref, int taskId) {
  final home = ref.read(todayHomeProvider).value;
  if (home == null) return null;
  final now = ref.read(clockProvider).now();
  for (final item in home.blocks) {
    final block = item.block;
    if (block.taskId != taskId) continue;
    if (block.status != PlanBlockStatus.confirmed &&
        block.status != PlanBlockStatus.done) {
      continue;
    }
    if (!block.startAt.isAfter(now) && block.endAt.isAfter(now)) {
      return block.endAt;
    }
  }
  return null;
}

/// 할 일 [taskId]를 끝낸 뒤에 부른다. 그 블록을 [blockEnd]보다 20분 이상 일찍 끝냈으면 권할 일을 찾아 02 홈에
/// 카드를 띄운다. 끝내며 줄인 블록이 오늘 빈 시간에 들어온 뒤에 찾도록 02 홈 내용이 한 번 바뀌기를 기다린다(바뀌지
/// 않으면 [homeSettle] 뒤에 찾는다).
Future<void> offerRecommendation(
  WidgetRef ref,
  int taskId,
  DateTime? blockEnd,
) async {
  if (blockEnd == null || !ref.context.mounted) return;
  final before = ref.read(todayHomeProvider).value;
  final changed = Completer<void>();
  final subscription = ref.listenManual(todayHomeProvider, (_, next) {
    final value = next.value;
    if (value != null && !identical(value, before) && !changed.isCompleted) {
      changed.complete();
    }
  });
  await changed.future.timeout(homeSettle, onTimeout: () {});
  subscription.close();
  if (!ref.context.mounted) return;
  ref.read(recommendProvider.notifier).offer(taskId, blockEnd: blockEnd);
}

/// [offerRecommendation]이 02 홈 내용이 바뀌기를 기다리는 가장 긴 시간.
const Duration homeSettle = Duration(seconds: 1);

/// [지금 하기]: 지금부터 확정 블록을 놓고 10초 되돌리기 토스트를 띄운다.
Future<void> acceptRecommendation(WidgetRef ref) async {
  final card = ref.read(recommendProvider);
  if (card == null) return;
  final recommend = ref.read(recommendProvider.notifier);
  final toast = ref.read(toastControllerProvider.notifier);
  final clock = ref.read(clockProvider);
  final title =
      ref
          .read(taskEntriesProvider)
          .value
          ?.where((entry) => entry.task.id == card.taskId)
          .firstOrNull
          ?.task
          .title ??
      '';
  final boundary = ref.read(todayHomeProvider).value?.dayBoundaryMin;
  switch (await recommend.accept()) {
    case Ok(value: _?):
      toast.show(
        placedToast(
          title,
          card.span,
          now: clock.now(),
          dayBoundaryMin: boundary ?? Defaults.dayBoundaryMin,
        ),
        undoable: true,
      );
    case Ok():
      // 그사이 할 일이 없어졌다.
      recommend.decline();
    case Err(:final error):
      appLog(
        'recommend_accept_failed',
        area: 'today',
        data: errorLogData(error),
      );
      toast.show(AppStrings.saveFailed);
  }
}

import 'dart:async';

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/strings.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:cnu_ai_assistant/features/tasks/task_actions.dart';
import 'package:cnu_ai_assistant/features/today/recommend_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 이번 주 마감 할 일 체크. 체크는 03 할 일의 동그라미와 같은 흐름이고, 풀면 남은 일로 돌린 뒤 되돌리기 토스트를
/// 띄운다(`TaskRepository.reopen`. 끝내며 지운 확정 블록은 다음 재계산이 제안으로 다시 놓는다). 바뀐 할 일은 DB 흐름을 따라 다른 영역과 02·03에 바로 보인다.
class WeekChecklist extends ConsumerWidget {
  const WeekChecklist({super.key, required this.rows});

  final List<WeekChecklistRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Material(
    // 눌림 물결이 카드 배경 위에 보이게 한다.
    type: MaterialType.transparency,
    child: Column(
      children: [
        for (final row in rows)
          _ChecklistRow(
            row: row,
            onTap: row.canToggle ? () => _toggle(context, ref, row) : null,
          ),
      ],
    ),
  );

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    WeekChecklistRow row,
  ) async {
    final entry = row.entry;
    final tasks = ref.read(taskRepositoryProvider);
    final toast = ref.read(toastControllerProvider.notifier);
    final now = ref.read(clockProvider).now();
    final done = entry.isDone;
    final blockEnd = done ? null : runningBlockEnd(ref, entry.task.id);
    final result = done
        ? await tasks.reopen(entry.task.id, now: now)
        : await tasks.complete(entry.task.id, now: now);
    switch (result) {
      case Ok(value: true) when done:
        toast.show('${entry.task.title} · 남은 일로 돌렸어요', undoable: true);
      case Ok(value: true):
        unawaited(offerRecommendation(ref, entry.task.id, blockEnd));
        if (context.mounted) {
          await afterTaskCompleted(context, ref, entry, completedAt: now);
        }
      case Ok():
        break;
      case Err(:final error):
        appLog(
          done ? 'task_reopen_failed' : 'task_complete_failed',
          area: 'tasks',
          data: errorLogData(error),
        );
        toast.show(AppStrings.saveFailed);
    }
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.row, required this.onTap});

  final WeekChecklistRow row;

  /// null이면 LMS가 끝냈다고 알려 준 일이라 누를 수 없다.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final done = row.entry.isDone;
    final urgent = !done && isDueSoon(row.dueDayOffset);
    final dDay = dDayText(row.dueDayOffset);
    return Semantics(
      container: true,
      checked: done,
      enabled: onTap != null,
      label: [
        row.entry.task.title,
        dDay,
        if (onTap == null) 'LMS에서 끝남',
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.minTouch),
          child: Row(
            children: [
              Checkbox(
                value: done,
                onChanged: onTap == null ? null : (_) => onTap!(),
              ),
              Expanded(
                child: Text(
                  row.entry.task.title,
                  style: AppText.body.copyWith(
                    color: done ? colors.faint : colors.ink,
                    decoration: done
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: colors.faint,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: urgent ? colors.alertSoft : colors.tint2,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s8,
                    vertical: 2,
                  ),
                  child: Text(
                    dDay,
                    style: AppText.caption.copyWith(
                      fontWeight: AppText.semibold,
                      color: urgent ? colors.alert : colors.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

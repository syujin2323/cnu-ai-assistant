// 긴급 과업 재배치안 카드의 문구. docs/screens.md '02 홈'·'06 AI 비서'·'직접 추가 폼', `domain/planner/urgent_replan.dart`.
//
// 02 홈이 `features/today/widgets/urgent_card.dart`로 그린다. 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/urgent_replan.dart';
import 'package:cnu_ai_assistant/domain/text/josa.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';

/// 재배치안의 바뀌는 블록 한 줄.
final class UrgentMoveLine {
  const UrgentMoveLine({required this.text, required this.overdue});

  /// '{할 일} · {전 날짜 말 HH:MM} → {후 날짜 말 HH:MM}'(옮길 자리가 없으면 '→ 마감 넘김').
  final String text;

  /// 마감을 넘긴다('마감 넘김' 표시).
  final bool overdue;
}

/// 재배치안 카드.
final class UrgentCard {
  const UrgentCard({
    required this.title,
    required this.lines,
    required this.canApply,
    this.missing,
  });

  /// '{할 일}을 넣으려면 {N}개를 옮겨야 해요', 옮길 블록이 없으면 '옮길 수 있는 블록이 없어요. 빈 시간에만 넣어 둘게요'.
  final String title;

  final List<UrgentMoveLine> lines;

  /// [반영][취소]를 두는지(옮길 블록이 없으면 [확인]만 두고 시간 부족 카드로 이어짐).
  final bool canApply;

  /// 옮겨도 모자라는 시간('{N} 모자라요'). 다 들어가면 null이다.
  final String? missing;
}

/// [plan]의 카드. 긴급이 아니면 null이다.
UrgentCard? urgentCard(
  UrgentPlan plan,
  TaskEntry urgent, {
  required List<TaskEntry> tasks,
  required DateTime now,
  required int dayBoundaryMin,
}) {
  String at(DateTime time) =>
      '${dayWord(time, now: now, dayBoundaryMin: dayBoundaryMin)} '
      '${hhmmText(time.hour * 60 + time.minute)}';
  final byId = {for (final entry in tasks) entry.task.id: entry};
  return switch (plan) {
    NotUrgent() => null,
    NoMovable(:final missingMin) => UrgentCard(
      title: '옮길 수 있는 블록이 없어요. 빈 시간에만 넣어 둘게요',
      lines: const [],
      canApply: false,
      missing: '${durationText(missingMin)} 모자라요',
    ),
    Rearrangement(:final moves, :final missingMin) => UrgentCard(
      title:
          '${withJosa(urgent.task.title, Josa.eulReul)} 넣으려면 '
          '${moves.length}개를 옮겨야 해요',
      lines: [
        for (final move in moves)
          UrgentMoveLine(
            text:
                '${byId[move.block.taskId]?.task.title ?? '할 일'} · '
                '${at(move.block.startAt)} → '
                '${move.to == null ? '마감 넘김' : at(move.to!.start)}',
            overdue: move.to == null,
          ),
      ],
      canApply: true,
      missing: missingMin > 0 ? '${durationText(missingMin)} 모자라요' : null,
    ),
  };
}

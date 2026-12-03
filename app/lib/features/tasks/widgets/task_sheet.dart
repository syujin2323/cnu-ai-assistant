// 작은 할 일 시트. docs/screens.md '할 일 시트'.
//
// 근거 시트(`design/widgets/block_sheet.dart`) 모양으로 머리·제목·마감, 예상 시간 칩과 '[{말한 값}으로 두기]',
// 중요도·난이도 칩, 이 할 일의 블록, [빈 시간에 놓기], [끝내기]와 [지우기]·[숨기기]를 그린다. 보일 것은 `domain/task_sheet.dart`의
// [TaskSheetContent]이다. 예상 시간 칩·'말한 값으로 두기'·중요도·난이도는 시트를 닫지 않고 콜백
// ([TaskSheet.onEstimate]·[TaskSheet.onKeepSaid]·[TaskSheet.onLevel])을 부르며, 그 밖의 동작은 고른 것
// ([TaskSheetAction])을 돌려주며 닫는다. 중요도·난이도 칩을 누르면 그 아래에 낮음·보통·높음·자동을 펼친다.
// 문구는 디자인 전 임시 문구다.

import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/motion/press.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/dashed_border.dart';
import 'package:cnu_ai_assistant/domain/models/plan_block.dart';
import 'package:cnu_ai_assistant/domain/models/task.dart';
import 'package:cnu_ai_assistant/domain/task_levels.dart';
import 'package:cnu_ai_assistant/domain/task_sheet.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/tasks/widgets/task_kind_icon.dart';
import 'package:material_ui/material_ui.dart';

/// 시트에서 고른 동작.
sealed class TaskSheetAction {
  const TaskSheetAction();
}

/// [끝내기].
final class TaskSheetComplete extends TaskSheetAction {
  const TaskSheetComplete();
}

/// [지우기](직접 넣은 할 일)·[숨기기](LMS 할 일).
final class TaskSheetRemove extends TaskSheetAction {
  const TaskSheetRemove();
}

/// [빈 시간에 놓기](노션 명세 할 일 상세의 '배치 버튼'): 놓을 자리를 고르는 시트를 연다.
final class TaskSheetPlace extends TaskSheetAction {
  const TaskSheetPlace();
}

/// 블록 줄을 눌러 근거 시트를 연다.
final class TaskSheetOpenBlock extends TaskSheetAction {
  const TaskSheetOpenBlock(this.block);

  final PlanBlock block;
}

/// 작은 할 일 시트.
class TaskSheet extends StatefulWidget {
  const TaskSheet({
    super.key,
    required this.kind,
    required this.content,
    required this.onEstimate,
    required this.onKeepSaid,
    required this.onLevel,
    this.canPlace = false,
  });

  /// [빈 시간에 놓기]를 두는지(남은 할 일이고 남은 작업 시간이 있을 때).
  final bool canPlace;

  /// 할 일 종류(머리의 아이콘).
  final TaskKind kind;
  final TaskSheetContent content;

  /// 예상 시간 칩을 골랐을 때(분). 시트는 닫지 않는다.
  final ValueChanged<int> onEstimate;

  /// '[{말한 값}으로 두기]'를 눌렀을 때. 시트는 닫지 않는다.
  final VoidCallback onKeepSaid;

  /// 중요도·난이도를 골랐을 때(null은 자동). 시트는 닫지 않는다.
  final void Function(TaskLevelAxis axis, TaskLevel? level) onLevel;

  @override
  State<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<TaskSheet> {
  /// 고르는 줄을 펼친 축. 펼치지 않았으면 null이다.
  TaskLevelAxis? _open;

  void _toggle(TaskLevelAxis axis) =>
      setState(() => _open = _open == axis ? null : axis);

  void _pick(TaskLevelAxis axis, TaskLevel? level) {
    setState(() => _open = null);
    widget.onLevel(axis, level);
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    final kind = widget.kind;
    final onEstimate = widget.onEstimate;
    final colors = AppColors.of(context);
    const size = Size.fromHeight(AppSize.minTouch);
    final estimate = content.estimate;
    final video = content.video;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s4,
        AppSpace.screen,
        AppSpace.s20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIcon(taskKindIcon(kind), size: 14, color: colors.icon),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  content.kicker,
                  style: AppText.caption.copyWith(color: colors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Semantics(
            header: true,
            child: Text(content.title, style: AppText.title),
          ),
          const SizedBox(height: 2),
          Text(
            content.due,
            style: AppText.small.copyWith(
              color: content.dueUrgent ? colors.alert : colors.ink2,
              fontWeight: content.dueUrgent
                  ? AppText.semibold
                  : AppText.regular,
            ),
          ),
          if (video != null) ...[
            const SizedBox(height: AppSpace.s4),
            Text(video, style: AppText.small.copyWith(color: colors.ink2)),
          ],
          if (content.estimateChoices.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s16),
            _Label('예상 시간'),
            const SizedBox(height: AppSpace.s8),
            Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: [
                for (final minutes in content.estimateChoices)
                  _EstimateChip(
                    label: durationText(minutes),
                    selected: minutes == estimate,
                    onTap: () => onEstimate(minutes),
                  ),
              ],
            ),
            if (content.estimateNote case final note?) ...[
              const SizedBox(height: AppSpace.s8),
              Text(note, style: AppText.caption.copyWith(color: colors.muted)),
            ],
            if (content.keepSaidMin case final said?)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: widget.onKeepSaid,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, AppSize.minTouch),
                    padding: EdgeInsets.zero,
                    foregroundColor: colors.accent,
                    textStyle: AppText.small.copyWith(
                      fontWeight: AppText.semibold,
                    ),
                  ),
                  child: Text('${durationText(said)}으로 두기'),
                ),
              ),
          ],
          if (content.levels case final levels?) ...[
            const SizedBox(height: AppSpace.s16),
            _Label('중요도·난이도'),
            const SizedBox(height: AppSpace.s8),
            Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: [
                _LevelChip(
                  label: '중요도 ${taskLevelText(levels.importance)}',
                  open: _open == TaskLevelAxis.importance,
                  onTap: () => _toggle(TaskLevelAxis.importance),
                ),
                if (levels.difficulty case final difficulty?)
                  _LevelChip(
                    label: '난이도 ${taskLevelText(difficulty)}',
                    open: _open == TaskLevelAxis.difficulty,
                    onTap: () => _toggle(TaskLevelAxis.difficulty),
                  ),
              ],
            ),
            if (_open case final axis?) ...[
              const SizedBox(height: AppSpace.s8),
              _LevelChoices(
                axis: axis,
                current: switch (axis) {
                  TaskLevelAxis.importance =>
                    levels.importanceFrom == LevelSource.user
                        ? levels.importance
                        : null,
                  TaskLevelAxis.difficulty =>
                    levels.difficultyFrom == LevelSource.user
                        ? levels.difficulty
                        : null,
                },
                onPick: (level) => _pick(axis, level),
              ),
            ],
          ],
          const SizedBox(height: AppSpace.s16),
          _Label('계획'),
          const SizedBox(height: AppSpace.s4),
          if (content.blocks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
              child: Text(
                '아직 놓인 시간이 없어요',
                style: AppText.small.copyWith(color: colors.muted),
              ),
            )
          else
            for (final line in content.blocks) _BlockRow(line: line),
          if (widget.canPlace) ...[
            const SizedBox(height: AppSpace.s4),
            Press(
              child: OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(context).pop(const TaskSheetPlace()),
                style: OutlinedButton.styleFrom(
                  minimumSize: size,
                  foregroundColor: colors.accent,
                ),
                icon: AppIcon(AppIconName.plus, size: 16, color: colors.accent),
                label: const Text('빈 시간에 놓기'),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.s16),
          if (content.remaining) ...[
            Press(
              child: FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(const TaskSheetComplete()),
                style: FilledButton.styleFrom(minimumSize: size),
                child: const Text('끝내기'),
              ),
            ),
            const SizedBox(height: AppSpace.s8),
          ],
          Press(
            child: OutlinedButton(
              onPressed: () =>
                  Navigator.of(context).pop(const TaskSheetRemove()),
              style: OutlinedButton.styleFrom(
                minimumSize: size,
                foregroundColor: colors.ink2,
              ),
              child: Text(content.lms ? '숨기기' : '지우기'),
            ),
          ),
          if (content.lms) ...[
            const SizedBox(height: AppSpace.s8),
            Text(
              '숨겨도 LMS에서는 그대로예요',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: colors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppText.caption.copyWith(
      fontWeight: AppText.semibold,
      color: AppColors.of(context).ink2,
    ),
  );
}

/// 예상 시간 칩 하나(중요도·난이도를 고르는 칩도 같은 모양). 고른 값은 진하게 칠한다.
class _EstimateChip extends StatelessWidget {
  const _EstimateChip({
    required this.label,
    this.semanticsLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// 읽어 줄 글. 없으면 '예상 {label}'이다.
  final String? semanticsLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticsLabel ?? '예상 $label',
      excludeSemantics: true,
      child: Press(
        child: Material(
          color: selected ? colors.strong : colors.surface,
          shape: StadiumBorder(
            side: BorderSide(color: selected ? colors.strong : colors.edge),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: selected ? null : onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSize.minTouch,
                minWidth: 64,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: AppText.body.copyWith(
                      fontSize: 14,
                      fontWeight: AppText.semibold,
                      color: selected ? colors.onStrong : colors.accent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 중요도·난이도 칩 하나('중요도 높음'). 누르면 고르는 줄을 펼치거나 접는다.
class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.label,
    required this.open,
    required this.onTap,
  });

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      button: true,
      expanded: open,
      label: label,
      excludeSemantics: true,
      child: Press(
        child: Material(
          color: colors.surface,
          shape: StadiumBorder(
            side: BorderSide(color: open ? colors.strong : colors.edge),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.minTouch),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: AppText.body.copyWith(
                      fontSize: 14,
                      fontWeight: AppText.semibold,
                      color: colors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 펼친 고르는 줄: 낮음·보통·높음과 자동. [current]는 사용자가 정한 값이고, 정하지 않았으면 null(자동)이다.
class _LevelChoices extends StatelessWidget {
  const _LevelChoices({
    required this.axis,
    required this.current,
    required this.onPick,
  });

  final TaskLevelAxis axis;
  final TaskLevel? current;
  final ValueChanged<TaskLevel?> onPick;

  @override
  Widget build(BuildContext context) {
    final name = switch (axis) {
      TaskLevelAxis.importance => '중요도',
      TaskLevelAxis.difficulty => '난이도',
    };
    return Wrap(
      spacing: AppSpace.s8,
      runSpacing: AppSpace.s8,
      children: [
        for (final level in [...TaskLevel.values, null])
          _EstimateChip(
            label: level == null ? '자동' : taskLevelText(level),
            semanticsLabel:
                '$name ${level == null ? '자동' : taskLevelText(level)} 고르기',
            selected: level == current,
            onTap: () => onPick(level),
          ),
      ],
    );
  }
}

/// 이 할 일의 블록 한 줄. 누르면 근거 시트를 연다.
class _BlockRow extends StatelessWidget {
  const _BlockRow({required this.line});

  final TaskSheetBlock line;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final glyph = switch (line.kind) {
      TaskSheetBlockKind.suggested => SizedBox(
        width: 10,
        height: 10,
        child: DashedBorder(
          color: colors.taskInk,
          radius: 3,
          child: const SizedBox.expand(),
        ),
      ),
      TaskSheetBlockKind.now => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: colors.strong, shape: BoxShape.circle),
      ),
      TaskSheetBlockKind.confirmed => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: colors.bg,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: colors.taskInk, width: 1.5),
        ),
      ),
    };
    return Semantics(
      button: true,
      label: '${line.text}, 근거 보기',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(TaskSheetOpenBlock(line.block)),
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.minTouch),
          child: Row(
            children: [
              SizedBox(width: 13, child: Center(child: glyph)),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: Text(
                  line.text,
                  style: AppText.small.copyWith(color: colors.ink2),
                ),
              ),
              AppIcon(AppIconName.chevronRight, size: 16, color: colors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

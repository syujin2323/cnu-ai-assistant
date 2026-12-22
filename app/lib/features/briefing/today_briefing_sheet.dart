// '오늘의 브리핑' 시트. docs/screens.md '오늘의 브리핑', docs/decisions.md 2026-12-03 '상단 바 브리핑 버튼은
// '오늘의 브리핑' 시트를 열고 01 계획은 유지한다'.
//
// 상단 바의 브리핑 버튼이 지금 탭 위에 연다. 01 계획(`briefing_screen.dart`)과는 다른 화면이고, 열어도 그날 01
// 계획을 본 것으로 적지 않는다. 네 줄(남은 일정, 가장 급한 일, 다음 일정, 빈 시간)은 `domain/today_briefing.dart`가
// 02 홈과 같은 값으로 계산하고, 이 시트는 그리기만 한다. 모양은 앱의 다른 시트를 따른다. [계획 세우기]는 시트를
// 닫고 부르는 쪽이 01 계획을 연다. 문구는 모두 임시다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/app_sheet.dart';
import 'package:cnu_ai_assistant/domain/today_briefing.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/today/today_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 오늘의 브리핑. 02 홈의 오늘([todayHomeProvider])과 할 일을 읽지 못했으면 불러오는 중이거나 오류다.
final todayBriefingProvider = Provider<AsyncValue<TodayBriefing>>((ref) {
  final home = ref.watch(todayHomeProvider);
  final tasks = ref.watch(taskEntriesProvider);
  final homeValue = home.value;
  final tasksValue = tasks.value;
  if (homeValue == null || tasksValue == null) {
    for (final value in [home, tasks]) {
      if (value case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
    }
    return const AsyncLoading();
  }
  return AsyncData(
    todayBriefing(
      now: homeValue.now,
      dayBoundaryMin: homeValue.dayBoundaryMin,
      eventsLeft: homeValue.eventsLeft,
      items: homeValue.items,
      free: homeValue.free,
      courseNames: homeValue.courseNames,
      tasks: tasksValue,
    ),
  );
});

/// '오늘의 브리핑' 시트를 연다. [계획 세우기]를 누르면 시트를 닫은 뒤 [onPlan]을 부른다.
Future<void> openTodayBriefingSheet(
  BuildContext context,
  WidgetRef ref, {
  required VoidCallback onPlan,
}) async {
  final plan = await showAppSheet<bool>(
    context: context,
    motion: ref.read(motionLevelProvider),
    builder: (context) => const TodayBriefingSheet(),
  );
  if (plan == true && context.mounted) onPlan();
}

/// '오늘의 브리핑' 시트의 몸통. [계획 세우기]면 true, [확인]이면 false로 닫는다.
class TodayBriefingSheet extends ConsumerWidget {
  const TodayBriefingSheet({super.key});

  /// 시트 제목.
  static const String title = '오늘의 브리핑';

  /// 01 계획을 여는 버튼.
  static const String planLabel = '계획 세우기';

  /// 닫는 버튼.
  static const String okLabel = '확인';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final briefing = ref.watch(todayBriefingProvider);
    const size = Size.fromHeight(AppSize.minTouch);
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
          Semantics(header: true, child: Text(title, style: AppText.title)),
          const SizedBox(height: AppSpace.s16),
          switch (briefing) {
            AsyncData(:final value) => _Rows(briefing: value),
            AsyncError() => Text(
              '오늘 일정을 불러오지 못했어요',
              style: AppText.body.copyWith(color: colors.muted),
            ),
            _ => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpace.s16),
              child: Center(child: CircularProgressIndicator()),
            ),
          },
          const SizedBox(height: AppSpace.s20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: OutlinedButton.styleFrom(minimumSize: size),
                  child: const Text(okLabel),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: FilledButton.styleFrom(minimumSize: size),
                  child: const Text(planLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 네 줄. 줄마다 위에 이름, 아래에 값이다.
class _Rows extends StatelessWidget {
  const _Rows({required this.briefing});

  final TodayBriefing briefing;

  @override
  Widget build(BuildContext context) {
    final urgent = briefing.urgent;
    final next = briefing.next;
    final rows = [
      (
        '남은 일정',
        briefing.eventsLeft == 0 ? '오늘 남은 일정이 없어요' : '${briefing.eventsLeft}개',
      ),
      (
        '가장 급한 일',
        urgent == null
            ? '급한 할 일이 없어요'
            : '${urgent.title} · ${dDayText(urgent.days)}',
      ),
      (
        '다음 일정',
        next == null
            ? '오늘 남은 일정이 없어요'
            : '${hhmmText(next.start.hour * 60 + next.start.minute)} · '
                  '${next.title}',
      ),
      (
        '빈 시간',
        briefing.freeLeftMin == 0
            ? '오늘 남은 빈 시간이 없어요'
            : durationText(briefing.freeLeftMin),
      ),
    ];
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (label, value)) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpace.s12),
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.small.copyWith(color: colors.muted)),
                const SizedBox(height: 2),
                Text(value, style: AppText.body),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

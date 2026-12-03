// 검색 화면(`/search`, 셸 밖 전체 화면). docs/screens.md '검색'.
//
// 상단 바의 검색 버튼이 push로 열고, 뒤로 가기로 연 탭에 돌아간다. 위에 뒤로 가기와 검색 칸('일정, 할 일
// 검색')이 있고, 검색어가 비면 추천 검색어(이번 학기 과목 이름) 칩을, 쓰면 할 일과 일정 결과를 보인다. 찾는
// 규칙은 `domain/search.dart`가 정한다. 할 일을 누르면 작은 할 일 시트, 일정을 누르면 일정 정보 시트를 연다.
// 모양은 앱의 다른 화면과 같은 토큰을 쓴다. 문구는 모두 임시다.

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/design/icons.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/form_parts.dart';
import 'package:cnu_ai_assistant/domain/clock.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/models/event.dart';
import 'package:cnu_ai_assistant/domain/models/task_entry.dart';
import 'package:cnu_ai_assistant/domain/planner/day_items.dart';
import 'package:cnu_ai_assistant/domain/planner/time_span.dart';
import 'package:cnu_ai_assistant/domain/search.dart';
import 'package:cnu_ai_assistant/domain/text/task_kind_text.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/features/tasks/task_actions.dart';
import 'package:cnu_ai_assistant/features/today/event_info_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 검색 화면.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  /// 검색 칸의 안내 문구.
  static const String hint = '일정, 할 일 검색';

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _fill(String text) {
    _query.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final query = _query.text;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s4,
                AppSpace.s4,
                AppSpace.screen,
                AppSpace.s8,
              ),
              child: Row(
                children: [
                  const BackButton(),
                  const SizedBox(width: AppSpace.s4),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      decoration:
                          formInputDecoration(
                            context,
                            hint: SearchScreen.hint,
                          ).copyWith(
                            prefixIcon: Padding(
                              padding: const EdgeInsets.all(AppSpace.s12),
                              child: AppIcon(
                                AppIconName.search,
                                size: 18,
                                color: colors.muted,
                              ),
                            ),
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: '검색어 지우기',
                                    onPressed: () => _fill(''),
                                    icon: AppIcon(
                                      AppIconName.close,
                                      size: 18,
                                      color: colors.muted,
                                    ),
                                  ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: normalizeQuery(query).isEmpty
                  ? _Suggestions(onPick: _fill)
                  : _Results(query: query),
            ),
          ],
        ),
      ),
    );
  }
}

/// 검색어가 빌 때의 추천 검색어.
class _Suggestions extends ConsumerWidget {
  const _Suggestions({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final names = searchSuggestions([
      for (final entry in ref.watch(classSlotEntriesProvider).value ?? const [])
        entry.course.name,
    ]);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s8,
        AppSpace.screen,
        AppSpace.s24,
      ),
      children: [
        if (names.isNotEmpty) ...[
          Text('추천 검색어', style: AppText.small.copyWith(color: colors.muted)),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final name in names)
                ChoiceChipButton(
                  label: name,
                  selected: false,
                  onTap: () => onPick(name),
                ),
            ],
          ),
        ] else
          Text(
            '일정 제목, 장소, 할 일, 과목 이름으로 찾을 수 있어요',
            style: AppText.body.copyWith(color: colors.muted),
          ),
      ],
    );
  }
}

/// 검색 결과.
class _Results extends ConsumerWidget {
  const _Results({required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final tasks = ref.watch(taskEntriesProvider);
    final events = ref.watch(allEventsProvider);
    final tasksValue = tasks.value;
    final eventsValue = events.value;
    if (tasksValue == null || eventsValue == null) {
      if (tasks.hasError || events.hasError) {
        return _Message('찾지 못했어요. 다시 해 주세요', color: colors.muted);
      }
      return const Center(child: CircularProgressIndicator());
    }
    final now = ref.watch(minuteClockProvider);
    final boundary =
        ref.watch(settingsProvider).value?.dayBoundaryMin ??
        Defaults.dayBoundaryMin;
    final found = searchAll(
      query,
      tasks: tasksValue,
      events: eventsValue,
      now: now,
    );
    if (found.tasks.isEmpty && found.events.isEmpty) {
      return _Message('찾는 일정이나 할 일이 없어요', color: colors.muted);
    }
    final today = logicalDate(now, dayBoundaryMin: boundary);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s8,
        AppSpace.screen,
        AppSpace.s24,
      ),
      children: [
        if (found.tasks.isNotEmpty) ...[
          _SectionTitle('할 일 ${found.tasks.length}'),
          for (final entry in found.tasks)
            _ResultRow(
              title: entry.task.title,
              sub: _taskSub(entry, now: now, boundary: boundary),
              done: entry.isDone,
              onTap: () => openTaskSheet(context, ref, entry.task.id),
            ),
          const SizedBox(height: AppSpace.s16),
        ],
        if (found.events.isNotEmpty) ...[
          _SectionTitle('일정 ${found.events.length}'),
          for (final event in found.events)
            _ResultRow(
              title: event.title,
              sub: _eventSub(event, today: today),
              done: !event.endAt.isAfter(now),
              onTap: () => openEventInfoSheet(
                context,
                ref,
                EventItem(TimeSpan(event.startAt, event.endAt), event: event),
              ),
            ),
        ],
      ],
    );
  }

  String _taskSub(
    TaskEntry entry, {
    required DateTime now,
    required int boundary,
  }) {
    final course = entry.course?.name ?? entry.lmsItem?.courseName;
    return [
      taskKindText(entry.task.kind),
      if (course != null && course.trim().isNotEmpty) course.trim(),
      if (entry.isDone)
        '끝냄'
      else
        dueText(
          entry.task.dueAt,
          dueTimeUnknown: entry.task.dueTimeUnknown,
          now: now,
          dayBoundaryMin: boundary,
        ),
    ].join(' · ');
  }

  String _eventSub(Event event, {required DateTime today}) {
    final day = monthDayText(
      DateTime(event.startAt.year, event.startAt.month, event.startAt.day),
      today: today,
    );
    final start = event.startAt.hour * 60 + event.startAt.minute;
    final minutes = event.endAt.difference(event.startAt).inMinutes;
    return [
      event.allDay
          ? '$day 종일'
          : minutes > 0 && minutes < 1440
          ? '$day ${timeRangeText(start, start + minutes)}'
          : day,
      if (event.place case final place? when place.trim().isNotEmpty)
        place.trim(),
    ].join(' · ');
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: AppText.small.copyWith(
          fontWeight: AppText.semibold,
          color: AppColors.of(context).muted,
        ),
      ),
    ),
  );
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.title,
    required this.sub,
    required this.done,
    required this.onTap,
  });

  final String title;
  final String sub;

  /// 끝낸 할 일이나 지난 일정(흐리게).
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.input),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.minTouch),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(
                        fontWeight: AppText.semibold,
                        color: done ? colors.muted : colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
              AppIcon(AppIconName.chevronRight, size: 16, color: colors.icon),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.screen),
    child: Text(text, style: AppText.body.copyWith(color: color)),
  );
}

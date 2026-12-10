import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/motion/expand_route.dart';
import 'package:cnu_ai_assistant/design/motion/press.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/text/word_break.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:cnu_ai_assistant/features/today/week_review_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 02 홈의 이번 주 카드. 앱 테마와 관계없이 다크로 그리고, 누르면 제자리에서 이번 주 돌아보기로 펼친다.
class WeekReviewCard extends ConsumerStatefulWidget {
  const WeekReviewCard({super.key});

  @override
  ConsumerState<WeekReviewCard> createState() => _WeekReviewCardState();
}

class _WeekReviewCardState extends ConsumerState<WeekReviewCard> {
  final _cardKey = GlobalKey();

  Rect? _readCardRect() {
    final box = _cardKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    // 누르는 동안 Press가 줄인 크기까지 반영한 화면 좌표.
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
  }

  void _open() => Navigator.of(context, rootNavigator: true).push(
    expandRoute<void>(
      fromRect: _readCardRect,
      fromRadius: AppRadius.card,
      backgroundColor: AppColors.dark.bg,
      motion: MotionScope.of(context),
      builder: (_) => const WeekReviewScreen(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(weekReviewCardProvider).value;
    if (content == null) return const SizedBox.shrink();
    return WeekReviewTheme(
      child: Builder(
        builder: (context) {
          final colors = AppColors.of(context);
          final next = content.next;
          final progress = content.progress;
          return Press(
            child: Semantics(
              container: true,
              button: true,
              label: '이번 주 돌아보기 열기',
              onTap: _open,
              child: Material(
                key: _cardKey,
                color: colors.bg,
                borderRadius: BorderRadius.circular(AppRadius.card),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _open,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.card),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          label: content.changeText,
                          excludeSemantics: true,
                          child: Text(
                            keepWordsWhole(content.changeText),
                            style: AppText.bodyLarge.copyWith(
                              fontWeight: AppText.semibold,
                            ),
                          ),
                        ),
                        // 기획안 시안: '다음 일정'과 '오늘 할 일' 이름을 앞에 둔 두 줄.
                        const SizedBox(height: AppSpace.s12),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '다음 일정  ',
                                style: AppText.small.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                              if (next == null)
                                const TextSpan(text: '오늘 남은 일정이 없어요')
                              else ...[
                                TextSpan(
                                  text:
                                      '${hhmmText(next.start.hour * 60 + next.start.minute)}'
                                      ' · ${next.title}',
                                ),
                                TextSpan(
                                  text:
                                      ' · ${durationText(next.startsInMin)} 뒤',
                                  style: AppText.small.copyWith(
                                    color: colors.accent,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          style: AppText.body.copyWith(
                            fontWeight: AppText.medium,
                          ),
                        ),
                        if (progress.total > 0) ...[
                          const SizedBox(height: AppSpace.s12),
                          Row(
                            children: [
                              Text(
                                '오늘 할 일',
                                style: AppText.small.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                              const SizedBox(width: AppSpace.s12),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  child: LinearProgressIndicator(
                                    value: progress.done / progress.total,
                                    minHeight: 6,
                                    color: colors.strong,
                                    backgroundColor: colors.tint2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpace.s12),
                              Text(
                                '${progress.done}/${progress.total}',
                                style: AppText.small.copyWith(
                                  fontWeight: AppText.semibold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

import 'package:cnu_ai_assistant/app/theme.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/features/today/week_review_controller.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 이번 주 카드와 이번 주 돌아보기를 앱 테마와 관계없이 다크로 그린다(글자색도 다크 토큰).
class WeekReviewTheme extends StatelessWidget {
  const WeekReviewTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: buildAppTheme(brightness: Brightness.dark),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: AppColors.dark.ink),
      child: child,
    ),
  );
}

/// 이번 주 돌아보기. 02 홈의 이번 주 카드가 제자리에서 펼쳐 연다.
class WeekReviewScreen extends ConsumerWidget {
  const WeekReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tallies = ref.watch(weekTalliesProvider).value;
    return WeekReviewTheme(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.dark.bg,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.s4,
                AppSpace.screen,
                AppSpace.s32,
              ),
              children: [
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BackButton(),
                ),
                const SizedBox(height: AppSpace.s16),
                if (tallies != null)
                  Text(weekChangeTextOf(tallies), style: AppText.heading),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

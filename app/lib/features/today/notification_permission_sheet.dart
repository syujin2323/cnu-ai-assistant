// 알림 권한 안내 시트. docs/screens.md '18 알림'의 알림 권한. 문구는 디자인 전 임시 문구다.
//
// 02 홈이 보이고 [homeReadyToAsk]일 때 [askNotificationPermission]을 부른다. 확정을 되돌리지 않아 물을 차례이고
// (`app/notification_permission.dart`), 실제 모드에서 로그인했고 앱이 아직 알림 권한을 물은 적이 없고
// (`notifyPermissionAskedAt`) OS 알림 권한이 없을 때만 띄운다. 띄우기 전에 그 시각을 실제 DB에 적어 다시 저절로 묻지
// 않는다. [알림 받기]는 OS 권한 창을 띄우고, 허용하면 바로 예약을 맞춘다. [나중에]는 닫기만 한다(10 나 › 알림에서 켬).

import 'package:cnu_ai_assistant/app/notification_permission.dart';
import 'package:cnu_ai_assistant/app/notification_scheduler.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/data/repositories/settings_repository.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/app_sheet.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:cnu_ai_assistant/domain/models/app_settings.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/platform/notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 02 홈([context])에서 지금 안내 시트를 띄울 수 있는지. 02 홈이 보이고(티커가 켜짐), 그 위에 시트·전체 화면이
/// 없고(루트 Navigator에 돌아갈 곳이 없음), 토스트가 보이지 않을 때다(다음 동작의 [되돌리기]를 가리지 않게).
bool homeReadyToAsk(BuildContext context, WidgetRef ref) =>
    TickerMode.valuesOf(context).enabled &&
    !Navigator.of(context, rootNavigator: true).canPop() &&
    ref.read(toastControllerProvider)?.visible != true;

/// 물을 차례면 알림 권한 안내 시트를 띄운다. 차례가 아니거나 띄울 조건이 아니면 아무것도 하지 않는다. 읽는 동안
/// 02 홈이 가려지면([homeReadyToAsk]가 아님) 차례를 다시 기억하고 띄우지 않는다.
Future<void> askNotificationPermission(
  BuildContext context,
  WidgetRef ref,
) async {
  if (ref.read(appModeProvider) != AppMode.real) return;
  if (ref.read(settingsProvider).value?.lmsSessionState.beforeLogin != false) {
    return;
  }
  final ask = ref.read(notificationPermissionAskProvider.notifier);
  if (!ask.take()) return;
  final repository = SettingsRepository(ref.read(realDatabaseProvider));
  final AppSettings settings;
  switch (await repository.read()) {
    case Ok(:final value) when value.notifyPermissionAskedAt == null:
      settings = value;
    case _:
      return;
  }
  final client = ref.read(appNotificationsProvider).client;
  if (await client.permitted()) return;
  if (!context.mounted || !homeReadyToAsk(context, ref)) {
    ask.putBack();
    return;
  }
  final now = ref.read(clockProvider).now();
  if (await repository.write(SettingKeys.notifyPermissionAskedAt, now)
      case Err()) {
    return;
  }
  if (!context.mounted) return;
  final scheduler = ref.read(notificationSchedulerProvider);
  final accepted = await showAppSheet<bool>(
    context: context,
    motion: ref.read(motionLevelProvider),
    builder: (context) => _PermissionSheet(
      wakeMin: settings.notifyWakeMin,
      bedMin: settings.notifyBedMin,
    ),
  );
  if (accepted != true) return;
  if (await client.requestPermission()) await scheduler.sync();
}

class _PermissionSheet extends StatelessWidget {
  const _PermissionSheet({required this.wakeMin, required this.bedMin});

  final int wakeMin;
  final int bedMin;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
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
          Semantics(
            header: true,
            child: const KeepAllText(
              '할 일을 시작할 때 알려 드릴까요?',
              style: AppText.title,
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          KeepAllText(
            '확정한 할 일이 시작하기 ${Defaults.taskStartLeadMin}분 전과, 시간을 잡지 않은 마감이 '
            '다가올 때 알려 드려요. ${hhmmText(bedMin)}부터 ${hhmmText(wakeMin)}까지는 보내지 않아요.',
            style: AppText.body.copyWith(color: colors.ink2),
          ),
          const SizedBox(height: AppSpace.s24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('알림 받기'),
          ),
          const SizedBox(height: AppSpace.s8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSize.minTouch),
            ),
            child: const Text('나중에'),
          ),
        ],
      ),
    );
  }
}

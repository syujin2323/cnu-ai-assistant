// 알림 권한 안내 시트를 띄울 차례인지. docs/screens.md '18 알림'의 알림 권한, docs/architecture.md '알림'.
//
// 실제 모드에서 블록을 확정한 동작의 되돌리기 토스트가 [되돌리기] 없이 닫히면(시간이 지남, 다른 토스트·시트가 거둠)
// 그 사실을 메모리에 기억한다. 앱을 끄면 잊는다. 확정했는지는 토스트를 띄울 때 마지막 되돌리기 기록에서 읽는다
// (`UndoRepository.lastConfirmedBlocks`). 그래서 확정하는 곳마다 따로 알리지 않고, 되돌리기 토스트 하나로 본다.
// 시트는 02 홈이 보일 때 띄운다(`features/today/notification_permission_sheet.dart`). 안내 시트를 이미 띄웠으면
// (`notifyPermissionAskedAt`) 기억하지 않는다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/toast_controller.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 확정을 되돌리지 않아 02 홈에서 알림 권한을 물을 차례인지. `app/app.dart`가 앱이 켜진 동안 듣는다.
final notificationPermissionAskProvider =
    NotifierProvider<NotificationPermissionAsk, bool>(
      NotificationPermissionAsk.new,
    );

/// 되돌리기 토스트를 보고, 블록을 확정한 동작이 되돌려지지 않고 닫히면 true가 된다.
class NotificationPermissionAsk extends Notifier<bool> {
  /// 보이는 되돌리기 토스트와, 그 동작이 블록을 확정했는지 읽는 중인 값.
  ToastState? _toast;
  Future<bool>? _confirmed;

  @override
  bool build() {
    ref.listen<ToastState?>(toastControllerProvider, _onToast);
    return false;
  }

  /// 02 홈이 시트를 띄우기 전에 부른다. 차례면 true를 돌려주고 기억을 지운다.
  bool take() {
    final due = state;
    state = false;
    return due;
  }

  void _onToast(ToastState? previous, ToastState? next) {
    if (identical(previous, next)) return;
    if (previous != null && identical(previous, _toast)) {
      final confirmed = _confirmed;
      _toast = null;
      _confirmed = null;
      if (next?.undone != true) unawaited(_kept(confirmed));
    }
    if (next != null && next.visible && next.undoable && _watching()) {
      _toast = next;
      _confirmed = ref
          .read(undoRepositoryProvider)
          .lastConfirmedBlocks()
          .then((result) => result is Ok<bool> && result.value);
    }
  }

  /// 실제 모드이고 아직 안내 시트를 띄운 적이 없는지.
  bool _watching() =>
      ref.read(appModeProvider) == AppMode.real &&
      ref.read(settingsProvider).value?.notifyPermissionAskedAt == null;

  Future<void> _kept(Future<bool>? confirmed) async {
    if (confirmed == null || !await confirmed) return;
    if (ref.mounted) state = true;
  }
}

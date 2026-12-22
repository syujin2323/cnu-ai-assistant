// 알림 권한 안내 시트를 띄울 차례인지. docs/screens.md '18 알림'의 알림 권한, docs/architecture.md '알림'.
//
// 실제 모드에서 블록을 확정한 동작의 되돌리기 토스트가 [되돌리기] 없이 닫히면(시간이 지남, 다른 토스트·시트가 거둠)
// 그 사실을 메모리에 기억한다. 앱을 끄거나 모드가 바뀌거나 로그아웃·데이터 삭제로 로그인 전이 되면 잊는다.
// 확정했는지는 토스트를 띄울 때 마지막 되돌리기 기록에서 읽는다(`UndoRepository.lastActionConfirmedBlock`). 그래서
// 확정하는 곳마다 따로 알리지 않고, 되돌리기 토스트 하나로 본다. [되돌리기]를 눌렀어도 되돌리지 못했으면 되돌리지
// 않은 것으로 본다. 시트는 02 홈이 보일 때 띄운다(`features/today/notification_permission_sheet.dart`). 앱이 이미
// 알림 권한을 물었으면(`notifyPermissionAskedAt`) 기억하지 않는다.

import 'dart:async';

import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/app/toast_controller.dart';
import 'package:cnu_ai_assistant/domain/app_mode.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

  /// 로그인 전이 되는지 듣는 구독. 기억할 것(보는 토스트나 물을 차례)이 있는 동안만 둔다.
  ProviderSubscription<bool?>? _login;

  @override
  bool build() {
    ref.listen<ToastState?>(toastControllerProvider, _onToast);
    ref.listen(appModeProvider, (_, _) => _forget());
    ref.onDispose(() => _login = null);
    return false;
  }

  /// 02 홈이 시트를 띄우기 전에 부른다. 차례면 true를 돌려주고 기억을 지운다.
  bool take() {
    final due = state;
    state = false;
    _syncLoginWatch();
    return due;
  }

  /// [take]로 꺼냈지만 시트를 띄우지 못했을 때(그사이 02 홈이 가려짐) 다시 기억한다. 그사이 모드가 바뀌었거나 로그인
  /// 전이 됐으면 기억하지 않는다.
  void putBack() {
    if (_watching()) state = true;
    _syncLoginWatch();
  }

  /// 물을 차례면 듣는 쪽에 다시 알린다(02 홈 위의 시트·대화 상자가 닫힘). 차례가 아니면 아무것도 하지 않는다.
  void recheck() {
    if (state) ref.notifyListeners();
  }

  void _forget() {
    _toast = null;
    _confirmed = null;
    state = false;
    _syncLoginWatch();
  }

  /// 기억할 것이 있으면 로그인 전이 되는지 듣고(로그아웃, 데이터 삭제), 없으면 듣지 않는다.
  void _syncLoginWatch() {
    if (state || _toast != null) {
      _login ??= ref.listen(
        settingsProvider.select(
          (settings) => settings.value?.lmsSessionState.beforeLogin,
        ),
        (_, beforeLogin) {
          if (beforeLogin == true) _forget();
        },
      );
    } else {
      _login?.close();
      _login = null;
    }
  }

  void _onToast(ToastState? previous, ToastState? next) {
    if (identical(previous, next)) return;
    if (previous != null && identical(previous, _toast)) {
      final confirmed = _confirmed;
      // [되돌리기]를 눌러 되돌리는 중이면 그 결과(되돌림, 되돌리지 못함 토스트)를 기다린다.
      if (next != null && next.undoing) {
        _toast = next;
        return;
      }
      _toast = null;
      _confirmed = null;
      if (next?.undone != true) unawaited(_kept(confirmed));
    }
    if (next != null && next.visible && next.undoable && _watching()) {
      _toast = next;
      _confirmed = ref
          .read(undoRepositoryProvider)
          .lastActionConfirmedBlock()
          .then((result) => result is Ok<bool> && result.value);
    }
    _syncLoginWatch();
  }

  /// 실제 모드에서 로그인했고 앱이 아직 알림 권한을 물은 적이 없는지.
  bool _watching() {
    final settings = ref.read(settingsProvider).value;
    return ref.read(appModeProvider) == AppMode.real &&
        settings != null &&
        !settings.lmsSessionState.beforeLogin &&
        settings.notifyPermissionAskedAt == null;
  }

  Future<void> _kept(Future<bool>? confirmed) async {
    if (confirmed == null || !await confirmed) return;
    // 확정했는지 읽는 동안 모드가 바뀌었거나 로그인 전이 됐으면 기억하지 않는다.
    if (ref.mounted && _watching()) {
      state = true;
      _syncLoginWatch();
    }
  }
}

/// 루트 Navigator의 시트·대화 상자(PopupRoute)가 닫히면 [onClosed]를 부른다. 02 홈 위의 시트가 닫힌 뒤 물을 차례를
/// 다시 보게 GoRouter의 루트 Navigator에 건다(`app/router.dart`). 닫힌 화면이 Navigator에서 빠진 뒤 보도록 다음
/// microtask에 부른다.
class PopupClosedObserver extends NavigatorObserver {
  PopupClosedObserver(this.onClosed);

  final VoidCallback onClosed;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) scheduleMicrotask(onClosed);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) scheduleMicrotask(onClosed);
  }
}

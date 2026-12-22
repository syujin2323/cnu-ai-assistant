// 앱의 토스트 하나. docs/screens.md '되돌리기', docs/architecture.md '모션 프리셋'(toast)·'폰 DB'의 되돌리기.
//
// 토스트는 앱에 늘 하나이고 `app/app.dart`가 모든 화면 위에 그린다(`design/widgets/app_toast.dart`). 새
// 토스트가 오면 앞의 것을 바꿔 끼운다(다음 동작을 하면 이전 동작의 되돌리기는 사라짐). 되돌리기가 있으면
// 10초, 없으면 3.4초 보인다. '되돌리기'는 저장소의 마지막 동작을 되돌린다([UndoRepository.undoLast]).
// 그 밖에 토스트를 거두는 때:
// - 시트·대화 상자가 열릴 때([ToastPopupObserver]). 토스트는 화면 맨 위에 그려지므로 시트 아래쪽 버튼을
//   가리지 않게 한다.
// - 앱 모드가 바뀔 때(데모에 들어가거나 나옴). 되돌릴 기록은 앞 모드의 폰 DB에 있다.
//
// 폰 DB가 방금 저장 공간 부족으로 실패했으면(`StorageFullSignal`), 되돌리기 없는 다음 토스트(그 동작의 실패 토스트)를
// [ToastController.storageFullText]로 바꿔 띄운다(docs/screens.md '20 시스템').

import 'dart:async';

import 'package:cnu_ai_assistant/app/logging.dart';
import 'package:cnu_ai_assistant/app/providers.dart';
import 'package:cnu_ai_assistant/data/repositories/guard_storage.dart';
import 'package:cnu_ai_assistant/data/repositories/undo_repository.dart';
import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/domain/errors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 지금 토스트. [visible]이 false면 내려가는 중이거나 다 내려간 것이다(내려가는 동안 같은 문구를 그림).
@immutable
final class ToastState {
  const ToastState({
    required this.text,
    required this.undoable,
    required this.visible,
    this.undoing = false,
    this.undone = false,
  });

  final String text;

  /// '되돌리기'를 다는지.
  final bool undoable;

  final bool visible;

  /// '되돌리기'를 눌러 거두고 되돌리는 중인지. 되돌리면 [undone]인 토스트로, 되돌리지 못하면
  /// [ToastController.undoFailedText] 토스트로 바뀐다.
  final bool undoing;

  /// '되돌리기'로 되돌렸는지. 그 밖의 까닭(시간이 지남, 다른 토스트·시트, 모드 바꿈, 되돌리지 못함)으로 거두면
  /// false다. 되돌리기 토스트가 되돌리지 않고 닫혔는지를 보는 쪽(알림 권한 안내, `app/notification_permission.dart`)이
  /// [undoing]과 함께 읽는다.
  final bool undone;
}

/// 토스트를 띄우고 거둔다. 처음에는 토스트가 없다(null).
class ToastController extends Notifier<ToastState?> {
  /// 되돌리지 못했을 때(시간이 지났거나 기록이 없음, 폰 DB를 읽거나 쓰지 못함)의 문구. 디자인 전 임시 문구다.
  static const String undoFailedText = '되돌리지 못했어요';

  /// 저장 공간이 부족해 저장하지 못했을 때 그 동작의 실패 토스트 대신 띄우는 문구(docs/screens.md '20 시스템').
  /// 디자인 전 임시 문구다.
  static const String storageFullText = '저장 공간이 부족해 저장하지 못했어요 · 이전 데이터는 그대로예요';

  Timer? _timer;

  /// 보이는 되돌리기 토스트의 '되돌리기'가 되돌린 뒤 부를 것([show]의 `onUndone`).
  VoidCallback? _onUndone;

  @override
  ToastState? build() {
    ref.onDispose(() => _timer?.cancel());
    ref.listen(appModeProvider, (_, _) => hide());
    return null;
  }

  /// [text]를 띄운다. [undoable]이면 '되돌리기'를 달고 10초, 아니면 3.4초 보인다. 보이던 토스트는 바꿔
  /// 끼우고 보이는 시간을 다시 잰다. [onUndone]은 이 토스트의 '되돌리기'가 되돌린 뒤에 부른다(06 AI 비서가
  /// 저장한 카드를 저장 전으로 돌림). 되돌리지 못했거나 다른 토스트로 바뀌었으면 부르지 않고, 되돌리기가 없는
  /// 토스트에서는 되돌리지 않으므로 부르지 않는다. 폰 DB가 방금(`StorageFullSignal.window` 안) 저장 공간
  /// 부족으로 실패했으면 되돌리기 없는 토스트는 [storageFullText]로 바꿔 띄운다(되돌리기가 있는 토스트는 저장에
  /// 성공한 뒤의 것이라 바꾸지 않음).
  void show(String text, {bool undoable = false, VoidCallback? onUndone}) {
    _timer?.cancel();
    _onUndone = onUndone;
    final shown = !undoable && StorageFullSignal.take()
        ? storageFullText
        : text;
    state = ToastState(text: shown, undoable: undoable, visible: true);
    _timer = Timer(undoable ? AppMotion.toastWithUndo : AppMotion.toast, hide);
  }

  /// 토스트를 거둔다. 보이는 토스트가 없으면 아무것도 하지 않는다.
  void hide() => _hide();

  void _hide({bool undoing = false}) {
    _timer?.cancel();
    _timer = null;
    final current = state;
    if (current == null || !current.visible) return;
    state = ToastState(
      text: current.text,
      undoable: current.undoable,
      visible: false,
      undoing: undoing,
    );
  }

  /// 보이는 되돌리기 토스트의 '되돌리기'. 토스트를 거두고 마지막 동작을 되돌린다([UndoRepository.undoLast]).
  /// 되돌리지 못하면 [undoFailedText]를 띄운다. 되돌리기 토스트가 보이지 않으면 아무것도 하지 않는다(두 번
  /// 눌러도 한 번).
  Future<void> undo() async {
    final current = state;
    if (current == null || !current.visible || !current.undoable) return;
    final onUndone = _onUndone;
    _hide(undoing: true);
    final undoing = state!;
    final result = await ref
        .read(undoRepositoryProvider)
        .undoLast(now: ref.read(clockProvider).now());
    if (!ref.mounted) return;
    switch (result) {
      case Ok(value: true):
        // 그사이 다른 토스트가 뜨지 않았을 때만 바꾼다.
        if (identical(state, undoing)) {
          state = ToastState(
            text: undoing.text,
            undoable: undoing.undoable,
            visible: false,
            undone: true,
          );
        }
        onUndone?.call();
        return;
      case Ok():
        appLog('undo_unavailable', area: 'undo');
      case Err(:final error):
        appLog('undo_failed', area: 'undo', data: errorLogData(error));
    }
    show(undoFailedText);
  }
}

/// 시트·대화 상자(PopupRoute)가 열리면 [onPopup]을 부른다. GoRouter의 루트 Navigator에 건다
/// (`app/router.dart`. 시트는 늘 루트 Navigator에 열린다). Navigator는 화면을 그리는 중에도 쌓기를 알리므로
/// 다음 microtask에 부른다.
class ToastPopupObserver extends NavigatorObserver {
  ToastPopupObserver(this.onPopup);

  final VoidCallback onPopup;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) scheduleMicrotask(onPopup);
  }
}

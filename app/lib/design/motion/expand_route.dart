// expand 프리셋. docs/architecture.md '모션 프리셋'.
//
// 카드를 제자리에서 전체 화면으로 펼친다(400ms, `ease.emphasized`). 위치·크기·모서리가 함께 바뀌고 안의 내용은
// 160ms부터 나타난다. 닫을 때는 내용이 먼저 사라진 뒤 카드 자리로 줄어든다. 카드 자리를 알 수 없으면 페이드만 한다.

import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:material_ui/material_ui.dart';

/// 진행 [t](0–1)에서 상자가 펼쳐진 정도와 내용의 불투명도. [closing]이면 내용이 먼저 사라지고 상자가 줄어든다.
({double box, double content}) expandProgress(
  double t, {
  required bool closing,
}) {
  final delayFraction =
      AppMotion.expandContentDelay.inMicroseconds /
      AppMotion.expand.inMicroseconds;
  if (closing) {
    return (
      box: AppEase.emphasized.transform((t / (1 - delayFraction)).clamp(0, 1)),
      content: ((t - (1 - delayFraction)) / delayFraction).clamp(0, 1),
    );
  }
  return (
    box: AppEase.emphasized.transform(t),
    content: ((t - delayFraction) / (1 - delayFraction)).clamp(0, 1),
  );
}

/// [fromRect]의 카드를 펼쳐 [builder]의 화면을 여는 라우트. [fromRect]는 카드의 화면 좌표이고, 열 때와 닫는 동안 build
/// 중 프레임마다 읽는다(열린 동안 아래 화면은 배치되지 않아, 그사이 바뀐 카드 자리는 닫을 때에야 맞음). 카드가 붙어
/// 있지 않거나 크기가 없으면 null을 돌려줘야 한다. [motion]은 여는 곳의 `MotionScope.of(context)`다.
PageRoute<T> expandRoute<T>({
  required Rect? Function() fromRect,
  required double fromRadius,
  required Color backgroundColor,
  required WidgetBuilder builder,
  required MotionLevel motion,
}) => _ExpandRoute<T>(
  fromRect: fromRect,
  fromRadius: fromRadius,
  backgroundColor: backgroundColor,
  builder: builder,
  duration: motion.duration(AppMotion.expand),
);

class _ExpandRoute<T> extends PageRoute<T> {
  _ExpandRoute({
    required this.fromRect,
    required this.fromRadius,
    required this.backgroundColor,
    required this.builder,
    required this.duration,
  });

  final Rect? Function() fromRect;
  final double fromRadius;
  final Color backgroundColor;
  final WidgetBuilder builder;
  final Duration duration;

  Rect? _from;

  /// 다 열린 적이 있는지. 여는 도중에 닫으면 여는 곡선을 거꾸로 따라가 튀지 않게 한다.
  bool _opened = false;

  @override
  bool get opaque => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => duration;

  @override
  TickerFuture didPush() {
    _from = fromRect();
    // 첫 프레임은 화면 밖에서 다 열린 애니메이션으로 그리므로, 상태가 아니라 실제로 다 열린 때를 적는다.
    return super.didPush()..then((_) => _opened = true);
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final closing = _opened && !animation.isForwardOrCompleted;
        final from = closing ? fromRect() : _from;
        if (from == null) {
          return Opacity(opacity: animation.value, child: child);
        }
        final progress = expandProgress(animation.value, closing: closing);
        final full = Offset.zero & MediaQuery.sizeOf(context);
        final rect = Rect.lerp(from, full, progress.box)!;
        final radius = fromRadius * (1 - progress.box);
        return ClipRRect(
          clipper: _RRectClipper(
            RRect.fromRectAndRadius(rect, Radius.circular(radius)),
          ),
          child: ColoredBox(
            color: backgroundColor,
            child: Opacity(opacity: progress.content, child: child),
          ),
        );
      },
    );
  }
}

class _RRectClipper extends CustomClipper<RRect> {
  const _RRectClipper(this.rrect);

  final RRect rrect;

  @override
  RRect getClip(Size size) => rrect;

  @override
  bool shouldReclip(_RRectClipper oldClipper) => oldClipper.rrect != rrect;
}

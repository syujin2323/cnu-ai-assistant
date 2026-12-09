import 'package:cnu_ai_assistant/design/motion/press.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// 이번 주 돌아보기의 슬라이드 한 자리(docs/screens.md '이번 주 돌아보기'의 슬라이드). 좌우 가장자리 세로 가운데의
/// 삼각형과 아래 점으로 넘기고, 끝에서 넘기면 처음으로 돈다. 저절로 넘어가지 않는다. 한 장뿐이면 삼각형과 점을
/// 두지 않는다.
///
/// 지금 슬라이드는 부르는 쪽이 갖는다([index]). 넘기면 [onSelect]로 새 순번을 알리고, 부르는 쪽이 [index]를
/// 바꿔 다시 그린다. 슬라이드는 장 수와 관계없이 늘 좌우를 [inset]만큼 비워 그린다(장이 늘거나 줄어도 내용이
/// 옮겨지지 않게). 삼각형은 그 빈자리 가운데에 그리고, 48pt 누르는 자리의 안쪽 절반은 내용 가장자리에 겹친다.
/// 그래서 슬라이드의 좌우 가장자리 세로 가운데에는 누르는 것을 두지 않는다.
class SlideCarousel extends StatelessWidget {
  const SlideCarousel({
    super.key,
    required this.count,
    required this.index,
    required this.itemBuilder,
    required this.onSelect,
  }) : assert(count > 0 && index >= 0 && index < count);

  final int count;
  final int index;
  final IndexedWidgetBuilder itemBuilder;
  final ValueChanged<int> onSelect;

  /// 슬라이드 좌우의 빈자리. 누르는 자리(48pt)를 통째로 비우면 좁은 폰에서 그래프 폭이 모자라 절반만 비운다.
  static const double inset = AppSize.minTouch / 2;

  /// 삼각형 하나의 크기(가로, 세로).
  static const Size _arrow = Size(9, 14);

  /// 점의 지름과 지금 슬라이드 막대의 너비.
  static const double _dot = 6;
  static const double _currentDot = 20;

  @override
  Widget build(BuildContext context) {
    final slide = Padding(
      padding: const EdgeInsets.symmetric(horizontal: inset),
      child: itemBuilder(context, index),
    );
    if (count == 1) return slide;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            slide,
            Positioned(
              left: 0,
              child: _arrowButton(
                context,
                label: '이전 슬라이드',
                pointsLeft: true,
                to: (index - 1 + count) % count,
              ),
            ),
            Positioned(
              right: 0,
              child: _arrowButton(
                context,
                label: '다음 슬라이드',
                pointsLeft: false,
                to: (index + 1) % count,
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [for (var i = 0; i < count; i++) _dotButton(context, i)],
        ),
      ],
    );
  }

  Widget _arrowButton(
    BuildContext context, {
    required String label,
    required bool pointsLeft,
    required int to,
  }) => Semantics(
    button: true,
    label: label,
    onTap: () => onSelect(to),
    excludeSemantics: true,
    child: Press(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(to),
        child: SizedBox.square(
          dimension: AppSize.minTouch,
          // 삼각형은 바깥쪽 절반(빈자리 [inset]) 가운데에 그려 내용에 겹치지 않게 한다.
          child: Align(
            alignment: Alignment(pointsLeft ? -0.5 : 0.5, 0),
            child: CustomPaint(
              size: _arrow,
              painter: _TrianglePainter(
                color: AppColors.of(context).icon,
                pointsLeft: pointsLeft,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _dotButton(BuildContext context, int i) {
    final colors = AppColors.of(context);
    final current = i == index;
    return Semantics(
      button: true,
      selected: current,
      label: '${i + 1}번째 슬라이드',
      onTap: current ? null : () => onSelect(i),
      excludeSemantics: true,
      child: Press(
        enabled: !current,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: current ? null : () => onSelect(i),
          child: SizedBox.square(
            dimension: AppSize.minTouch,
            child: Center(
              child: Container(
                width: current ? _currentDot : _dot,
                height: _dot,
                decoration: BoxDecoration(
                  color: current ? colors.accent : colors.faint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 왼쪽이나 오른쪽을 가리키는 채운 삼각형.
class _TrianglePainter extends CustomPainter {
  const _TrianglePainter({required this.color, required this.pointsLeft});

  final Color color;
  final bool pointsLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = pointsLeft ? 0.0 : size.width;
    final base = pointsLeft ? size.width : 0.0;
    canvas.drawPath(
      Path()
        ..moveTo(tip, size.height / 2)
        ..lineTo(base, 0)
        ..lineTo(base, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_TrianglePainter oldDelegate) =>
      color != oldDelegate.color || pointsLeft != oldDelegate.pointsLeft;
}

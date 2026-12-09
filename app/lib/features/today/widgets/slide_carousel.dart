import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/motion/press.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';

/// 이번 주 돌아보기의 슬라이드 한 자리(docs/screens.md '이번 주 돌아보기'의 슬라이드). 좌우 가장자리 세로 가운데의
/// 삼각형과 아래 점으로 넘기고, 끝에서 넘기면 처음으로 돈다. 저절로 넘어가지 않는다. 한 장뿐이면 삼각형과 점을
/// 두지 않는다.
///
/// 지금 슬라이드는 부르는 쪽이 갖는다([index]). 넘기면 [onSelect]로 새 순번을 알리고, 부르는 쪽이 [index]를
/// 바꿔 다시 그린다. 슬라이드는 장 수와 관계없이 늘 좌우를 [inset]만큼 비워 그린다(장이 늘거나 줄어도 내용이
/// 옮겨지지 않게). 삼각형은 그 빈자리 가운데에 그리고, 48pt 누르는 자리의 안쪽 절반은 내용 가장자리에 겹친다.
/// 그래서 슬라이드의 좌우 가장자리 세로 가운데에는 누르는 것을 두지 않는다.
///
/// 좌우로 밀어도 넘긴다. 가로로 [swipeMin] 이상, 세로보다 많이 밀었을 때만 넘겨 화면의 세로 스크롤과 부딪히지
/// 않는다(기획 명세 2판 '넘기는 방법').
///
/// 사용자가 넘겼을 때만 가로로 미끄러지며 바뀐다(`slide`). 할 일을 체크해 숫자가 바뀌는 등 부르는 쪽이 [index]나
/// [count]를 바꾸면 미끄러지지 않고 바로 바꾼다(읽는 도중에 화면이 움직이지 않게). 높이는 늘 부드럽게 맞춘다.
class SlideCarousel extends StatefulWidget {
  const SlideCarousel({
    super.key,
    required this.count,
    required this.index,
    required this.itemBuilder,
    required this.onSelect,
    this.idOf,
  }) : assert(count > 0 && index >= 0 && index < count);

  final int count;
  final int index;

  /// [index]번째 장. 넘긴 순간에도(나가는 장의 모습) 불리므로 위젯만 만들고, `ref.watch` 같은 구독이나 부수
  /// 효과는 두지 않는다. 부르는 쪽은 build에서 읽어 둔 값만 쓴다.
  final IndexedWidgetBuilder itemBuilder;
  final ValueChanged<int> onSelect;

  /// [index]번째 장이 무엇인지 나타내는 값(장마다 달라야 함). 장의 상태(그래프가 늘어나는 애니메이션 등)는 이
  /// 값을 따라가서, 앞에 장이 끼어들어 순번이 바뀌어도 같은 장은 상태를 그대로 가진다. 없으면 순번을 쓴다.
  final Object Function(int index)? idOf;

  /// 넘기는 데 필요한 가로 밀기(기획 명세의 임시값 60px).
  static const double swipeMin = 60;

  /// 슬라이드 좌우의 빈자리. 누르는 자리(48pt)를 통째로 비우면 좁은 폰에서 그래프 폭이 모자라 절반만 비운다.
  static const double inset = AppSize.minTouch / 2;

  /// 삼각형 하나의 크기(가로, 세로).
  static const Size _arrow = Size(9, 14);

  /// 점의 지름과 지금 슬라이드 막대의 너비.
  static const double _dot = 6;
  static const double _currentDot = 20;

  @override
  State<SlideCarousel> createState() => _SlideCarouselState();
}

class _SlideCarouselState extends State<SlideCarousel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: AppEase.emphasized,
  );

  /// 이 위젯이 [SlideCarousel.onSelect]로 마지막에 보낸 순번. 부르는 쪽이 그 순번으로 바꿔 그릴 때만 움직인다.
  int? _sent;

  /// 넘긴 방향. 1이면 새 장이 오른쪽에서, -1이면 왼쪽에서 들어온다.
  int _direction = 1;

  /// 미끄러져 나가는 장. 넘긴 순간의 모습과 그 장의 값([SlideCarousel.idOf])을 한 번 만들어 두고 움직이는
  /// 동안만 둔다. 그 뒤 목록이 바뀌어도 나가는 장은 그대로 나간다.
  ({Widget slide, Object id})? _outgoing;

  /// 장마다([SlideCarousel.idOf]의 값마다) 키. 나가는 장이 들어와 있던 장의 상태를 그대로 가지고 미끄러져
  /// 나가고, 순번이 바뀐 장도 상태를 잃지 않게 한다.
  final Map<Object, GlobalKey> _slideKeys = {};

  int get _count => widget.count;
  int get _index => widget.index;

  /// [carousel]의 [index]번째 장의 값. [SlideCarousel.idOf]가 없으면 순번이다.
  static Object _idIn(SlideCarousel carousel, int index) =>
      carousel.idOf?.call(index) ?? index;

  /// 밀기를 시작한 곳(손가락이 닿은 곳)과 마지막 곳. 밀기가 끝나면 둘의 차이로 넘길지 정한다.
  Offset? _dragFrom;
  Offset? _dragTo;

  void _onDragEnd(DragEndDetails _) {
    final (from, to) = (_dragFrom, _dragTo);
    _dragFrom = _dragTo = null;
    if (from == null || to == null) return;
    final delta = to - from;
    if (delta.dx.abs() < SlideCarousel.swipeMin ||
        delta.dx.abs() <= delta.dy.abs()) {
      return;
    }
    // 왼쪽으로 밀면 다음 장, 오른쪽으로 밀면 이전 장.
    final direction = delta.dx < 0 ? 1 : -1;
    _select((_index + direction + _count) % _count, direction);
  }

  void _select(int to, int direction) {
    _sent = to;
    _direction = direction;
    widget.onSelect(to);
  }

  @override
  void didUpdateWidget(SlideCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final duration = MotionScope.of(context).duration(AppMotion.slide);
    final flipped =
        _index != oldWidget.index &&
        _index == _sent &&
        _count == oldWidget.count &&
        duration > Duration.zero;
    if (flipped) {
      _outgoing = (
        slide: oldWidget.itemBuilder(context, oldWidget.index),
        id: _idIn(oldWidget, oldWidget.index),
      );
      _controller
        ..duration = duration
        ..forward(from: 0);
    } else if (_index != oldWidget.index || _count != oldWidget.count) {
      // 장 수가 바뀌면 움직이던 장도 멈춘다(나가던 장의 순번이 새 목록에 없을 수 있음).
      _outgoing = null;
      _controller.value = 1;
    }
    // 같은 장이 나가면서 들어올 수는 없다(키가 겹침). 그런 목록이 오면 움직임을 멈춘다.
    if (_outgoing?.id == _idIn(widget, _index)) {
      _outgoing = null;
      _controller.value = 1;
    }
    // 부르는 쪽이 보낸 순번을 받기 전에 다시 그리면 움직임은 없던 것이 되고 바로 바뀐다(일부러 그렇게 둠).
    _sent = null;
    final live = {
      ...List.generate(_count, (index) => _idIn(widget, index)),
      ?_outgoing?.id,
    };
    _slideKeys.removeWhere((id, _) => !live.contains(id));
  }

  void _onStatus(AnimationStatus status) {
    if (status.isCompleted && _outgoing != null) {
      setState(() => _outgoing = null);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// 지금 장. 움직이는 동안에는 나가는 장을 뒤에 겹쳐 함께 미끄러뜨린다. 자리의 높이는 들어오는 장을 따른다.
  Widget _slides(BuildContext context) {
    final outgoing = _outgoing;
    final offset = Offset(_direction.toDouble(), 0);
    // 너비는 움직임 등급과 관계없이 늘 자리를 꽉 채운다(화면 테스트와 앱이 같은 너비로 그리게).
    final slides = SizedBox(
      width: double.infinity,
      child: ClipRect(
        child: Stack(
          children: [
            if (outgoing != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                // 나가는 장은 새 장과 함께 읽히지 않게 한다.
                child: ExcludeSemantics(
                  child: SlideTransition(
                    position: Tween(
                      begin: Offset.zero,
                      end: -offset,
                    ).animate(_curve),
                    child: _content(outgoing.id, outgoing.slide),
                  ),
                ),
              ),
            SlideTransition(
              position: outgoing == null
                  ? const AlwaysStoppedAnimation(Offset.zero)
                  : Tween(begin: offset, end: Offset.zero).animate(_curve),
              child: _content(
                _idIn(widget, _index),
                widget.itemBuilder(context, _index),
              ),
            ),
          ],
        ),
      ),
    );
    final duration = MotionScope.of(context).duration(AppMotion.slide);
    // 높이는 늘 부드럽게 맞춘다. AnimatedSize는 시간이 0일 때 크기가 바뀌면 그리는 도중에 오류가 나므로
    // 움직이지 않는 등급(화면 테스트)에서는 두지 않는다.
    if (duration == Duration.zero) return slides;
    return AnimatedSize(
      duration: duration,
      curve: AppEase.standard,
      alignment: Alignment.topCenter,
      child: slides,
    );
  }

  /// 값이 [id]인 장. 키가 장마다 같아서 들어온 자리에서 나가는 자리로 옮기거나 순번이 바뀌어도 상태가 남는다.
  Widget _content(Object id, Widget slide) => KeyedSubtree(
    key: _slideKeys.putIfAbsent(id, GlobalKey.new),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: SlideCarousel.inset),
      child: slide,
    ),
  );

  @override
  Widget build(BuildContext context) {
    assert(
      List.generate(_count, (index) => _idIn(widget, index)).toSet().length ==
          _count,
      'SlideCarousel.idOf는 장마다 달라야 한다',
    );
    final slide = _slides(context);
    if (_count == 1) return slide;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            // 손가락이 닿은 곳부터 재야 하므로 시작을 down으로 둔다(기본값은 움직임을 알아챈 곳부터 잼).
            // 가로 밀기는 세로보다 가로로 먼저 움직일 때만 받으므로 세로 스크롤은 목록이 그대로 받는다.
            // 장의 빈 곳(좌우 여백, 글 옆)에서 밀어도 넘기도록 자리 전체에서 받는다.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onHorizontalDragStart: (details) =>
                  _dragFrom = _dragTo = details.globalPosition,
              onHorizontalDragUpdate: (details) =>
                  _dragTo = details.globalPosition,
              onHorizontalDragEnd: _onDragEnd,
              onHorizontalDragCancel: () => _dragFrom = _dragTo = null,
              child: slide,
            ),
            Positioned(
              left: 0,
              child: _arrowButton(
                context,
                label: '이전 슬라이드',
                pointsLeft: true,
                to: (_index - 1 + _count) % _count,
                direction: -1,
              ),
            ),
            Positioned(
              right: 0,
              child: _arrowButton(
                context,
                label: '다음 슬라이드',
                pointsLeft: false,
                to: (_index + 1) % _count,
                direction: 1,
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [for (var i = 0; i < _count; i++) _dotButton(context, i)],
        ),
      ],
    );
  }

  Widget _arrowButton(
    BuildContext context, {
    required String label,
    required bool pointsLeft,
    required int to,
    required int direction,
  }) => Semantics(
    button: true,
    label: label,
    onTap: () => _select(to, direction),
    excludeSemantics: true,
    child: Press(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(to, direction),
        child: SizedBox.square(
          dimension: AppSize.minTouch,
          // 삼각형은 바깥쪽 절반(빈자리 [inset]) 가운데에 그려 내용에 겹치지 않게 한다.
          child: Align(
            alignment: Alignment(pointsLeft ? -0.5 : 0.5, 0),
            child: CustomPaint(
              size: SlideCarousel._arrow,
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
    final current = i == _index;
    void select() => _select(i, i > _index ? 1 : -1);
    return Semantics(
      button: true,
      selected: current,
      label: '${i + 1}번째 슬라이드',
      onTap: current ? null : select,
      excludeSemantics: true,
      child: Press(
        enabled: !current,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: current ? null : select,
          child: SizedBox.square(
            dimension: AppSize.minTouch,
            child: Center(
              child: Container(
                width: current ? SlideCarousel._currentDot : SlideCarousel._dot,
                height: SlideCarousel._dot,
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

import 'package:cnu_ai_assistant/design/motion.dart';
import 'package:cnu_ai_assistant/design/tokens.dart';
import 'package:cnu_ai_assistant/design/widgets/keep_all_text.dart';
import 'package:cnu_ai_assistant/domain/defaults.dart';
import 'package:cnu_ai_assistant/domain/text/time_text.dart';
import 'package:cnu_ai_assistant/domain/week_review.dart';
import 'package:material_ui/material_ui.dart';

/// 주말 여유 장의 그래프(기획 명세 2판 '슬라이드 1'). 맨 위에 더 쉬는 시간을 크게 쓰고, 미룰 때와 끝낼 때의
/// 막대, 막대마다 토·일 칸을 그린다. 막대 길이는 주말 기준 시간([Defaults.weekendBaseMin])에 견준다.
///
/// 끝낼 때 막대는 미룰 때 막대와 같은 길이의 회색 구간 뒤에 더 쉬는 시간을 강조색 꼬리로 잇는다. 꼬리는 장이
/// 나타날 때 한 번 0에서 늘어나고(`grow`), 숫자가 바뀌면 움직이지 않고 바로 그린다. 사용자가 보는 동안 늘어나도록
/// 화면이 다 열리고(이번 주 돌아보기가 펼쳐지는 동안은 내용이 가려 있음) 끝낼 때 막대가 스크롤 안에 들어온 뒤에
/// 시작한다.
class WeekendSlide extends StatefulWidget {
  const WeekendSlide({super.key, required this.copy});

  final WeekendCopy copy;

  @override
  State<WeekendSlide> createState() => _WeekendSlideState();
}

class _WeekendSlideState extends State<WeekendSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(vsync: this);
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _grow,
    curve: AppEase.standard,
  );

  /// 끝낼 때 막대. 스크롤 안에 들어왔는지 볼 때 쓴다.
  final GlobalKey _targetBar = GlobalKey();

  /// 늘리기를 기다리는 동안 지켜보는 화면 열림과 스크롤. 늘리기를 시작하면 놓는다.
  Animation<double>? _route;
  ScrollableState? _scrollable;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 처음 한 번만 늘린다.
    if (!_grow.isDismissed) return;
    _stopWatching();
    final duration = MotionScope.of(context).duration(AppMotion.grow);
    if (duration == Duration.zero) {
      // 모션 등급이 꺼져 있으면(화면 테스트) 기다리지 않고 끝 상태로 그린다.
      _grow.value = 1;
      return;
    }
    _grow.duration = duration;
    _route = ModalRoute.of(context)?.animation?..addStatusListener(_onRoute);
    _scrollable = Scrollable.maybeOf(context)
      ?..position.addListener(_maybeGrow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeGrow());
  }

  void _onRoute(AnimationStatus _) => _maybeGrow();

  /// 화면이 다 열렸고 끝낼 때 막대가 스크롤 안에 보이면 늘리기를 시작한다.
  void _maybeGrow() {
    if (!mounted || !_grow.isDismissed) return;
    final routeOpen = _route?.isCompleted ?? true;
    if (!routeOpen || !_targetBarVisible()) return;
    _stopWatching();
    _grow.forward();
  }

  /// 끝낼 때 막대가 스크롤의 보이는 자리와 세로로 겹치는지. 스크롤 안에 있지 않으면 늘 보인다고 본다.
  bool _targetBarVisible() {
    final bar = _targetBar.currentContext?.findRenderObject() as RenderBox?;
    final viewport = _scrollable?.context.findRenderObject();
    if (bar == null || !bar.hasSize) return false;
    if (viewport is! RenderBox || !viewport.hasSize) return true;
    final barRect = bar.localToGlobal(Offset.zero) & bar.size;
    final viewRect = viewport.localToGlobal(Offset.zero) & viewport.size;
    return barRect.top < viewRect.bottom && barRect.bottom > viewRect.top;
  }

  void _stopWatching() {
    _route?.removeStatusListener(_onRoute);
    _scrollable?.position.removeListener(_maybeGrow);
    _route = null;
    _scrollable = null;
  }

  @override
  void dispose() {
    _stopWatching();
    _curve.dispose();
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final copy = widget.copy;
    final gain = copy.gainMin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (gain > 0) ...[
          KeepAllText.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '+${durationText(gain)} ',
                  style: AppText.display.copyWith(color: colors.accent),
                ),
                TextSpan(text: '더 쉬어요', style: AppText.title),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s16),
        ],
        _Scenario(
          label: '미룰 때',
          restMin: copy.postponeMin,
          bar: _Bar(base: copy.postponeMin),
          days: (sat: copy.satMin, sun: copy.sunMin),
        ),
        const SizedBox(height: AppSpace.s16),
        _Scenario(
          label: copy.onTimeLabel,
          restMin: copy.postponeMin + gain,
          bar: AnimatedBuilder(
            key: _targetBar,
            animation: _curve,
            builder: (context, _) =>
                _Bar(base: copy.postponeMin, tail: gain * _curve.value),
          ),
          days: (sat: 0, sun: 0),
        ),
      ],
    );
  }
}

/// 미룰 때나 끝낼 때 한 줄: 이름, 막대, 주말 여유 시간과 그 아래 토·일 칸.
class _Scenario extends StatelessWidget {
  const _Scenario({
    required this.label,
    required this.restMin,
    required this.bar,
    required this.days,
  });

  final String label;

  /// 주말 여유 시간(분).
  final int restMin;
  final Widget bar;

  /// 토·일로 넘어오는 시간(분).
  final ({int sat, int sun}) days;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppText.small.copyWith(color: colors.muted),
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            // 좁은 폭·큰 글자에서는 시간이 두 줄로 내려간다('19시간 / 59분').
            Flexible(
              child: Text(
                durationText(restMin),
                textAlign: TextAlign.end,
                style: AppText.body.copyWith(fontWeight: AppText.semibold),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        bar,
        const SizedBox(height: AppSpace.s8),
        Row(
          children: [
            Expanded(
              child: _DayCell(weekday: DateTime.saturday, minutes: days.sat),
            ),
            const SizedBox(width: AppSpace.s8),
            Expanded(
              child: _DayCell(weekday: DateTime.sunday, minutes: days.sun),
            ),
          ],
        ),
      ],
    );
  }
}

/// 주말 기준 시간에 견준 막대. 회색 구간 [base]분 뒤에 강조색 꼬리 [tail]분을 잇는다.
class _Bar extends StatelessWidget {
  const _Bar({required this.base, this.tail = 0});

  final int base;
  final double tail;

  static const double _height = 12;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    const total = Defaults.weekendBaseMin;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: SizedBox(
        height: _height,
        child: ColoredBox(
          color: colors.tint2,
          child: Row(
            children: [
              _segment(base / total, colors.icon),
              _segment(tail / total, colors.accent),
              _segment(1 - (base + tail) / total, null),
            ],
          ),
        ),
      ),
    );
  }

  /// 막대 폭의 [fraction]만큼 차는 구간. 비율이 0이면 차지하지 않는다.
  Widget _segment(double fraction, Color? color) {
    final flex = (fraction.clamp(0, 1) * 1000).round();
    if (flex == 0) return const SizedBox.shrink();
    return Expanded(
      flex: flex,
      child: color == null ? const SizedBox.expand() : ColoredBox(color: color),
    );
  }
}

/// 토·일 칸 하나. 넘어온 시간만큼 하루(주말 기준의 절반)에 견줘 차고, 글은 [weekendCellText]다.
class _DayCell extends StatelessWidget {
  const _DayCell({required this.weekday, required this.minutes});

  final int weekday;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fill = minutes / (Defaults.weekendBaseMin / 2);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.input),
      child: ColoredBox(
        color: colors.tint2,
        child: Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fill.clamp(0, 1).toDouble(),
                child: ColoredBox(color: colors.faint),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s8,
                vertical: AppSpace.s4,
              ),
              child: Text(
                weekendCellText(weekday, minutes),
                style: AppText.small,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared motion language for the VIPsMart admin console.
///
/// The console is used on large screens for long sessions, so motion is a
/// little quicker and quieter than the customer app. Everything is finite and
/// respects the platform's reduced-motion setting.
abstract final class Motion {
  static const instant = Duration(milliseconds: 80);
  static const micro = Duration(milliseconds: 120);
  static const standard = Duration(milliseconds: 200);
  static const entrance = Duration(milliseconds: 320);
  static const page = Duration(milliseconds: 260);
  static const progress = Duration(milliseconds: 650);

  static const curve = Curves.easeOutCubic;
  static const emphasized = Curves.easeInOutCubic;

  static bool enabled(BuildContext context) =>
      !MediaQuery.disableAnimationsOf(context);
}

/// Quiet fade + lift used to introduce a section when a page opens.
///
/// Delays are expressed as an interval on one controller instead of timers, so
/// widget tests never end with a pending timer.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    required this.child,
    this.index = 0,
    this.step = const Duration(milliseconds: 35),
    this.offset = 12,
    this.duration = Motion.entrance,
    super.key,
  });

  final Widget child;
  final int index;
  final Duration step;
  final double offset;
  final Duration duration;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final int _slot = widget.index.clamp(0, 10);
  late final int _delayMs = widget.step.inMilliseconds * _slot;
  late final int _totalMs = widget.duration.inMilliseconds + _delayMs;
  late final double _startFraction = _totalMs <= 0 ? 0 : _delayMs / _totalMs;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _totalMs <= 0 ? 1 : _totalMs),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Interval(_startFraction, 1, curve: Motion.curve),
  );
  late final Animation<Offset> _slide =
      Tween<Offset>(
        begin: Offset(0, widget.offset / 100),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(_startFraction, 1, curve: Motion.curve),
        ),
      );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!Motion.enabled(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    child: SlideTransition(position: _slide, child: widget.child),
  );
}

/// Subtle pointer press feedback for clickable cards and actions.
class PressScale extends StatefulWidget {
  const PressScale({
    required this.child,
    this.scale = .985,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final double scale;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) {
      if (widget.enabled) setState(() => _pressed = true);
    },
    onPointerUp: (_) => _release(),
    onPointerCancel: (_) => _release(),
    child: AnimatedScale(
      scale: _pressed ? widget.scale : 1,
      duration: Motion.micro,
      curve: Motion.curve,
      child: widget.child,
    ),
  );

  void _release() {
    if (_pressed) setState(() => _pressed = false);
  }
}

/// A small lift on pointer hover, used by clickable dashboard surfaces.
class HoverLift extends StatefulWidget {
  const HoverLift({
    required this.child,
    this.lift = .012,
    this.cursor = SystemMouseCursors.click,
    super.key,
  });

  final Widget child;
  final double lift;
  final MouseCursor cursor;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: widget.cursor,
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: AnimatedScale(
      scale: _hovered ? 1 + widget.lift : 1,
      duration: Motion.micro,
      curve: Motion.curve,
      child: widget.child,
    ),
  );
}

/// Animated metric text that understands strings such as `₹8.42L` or `18,294`.
class AnimatedValueText extends StatefulWidget {
  const AnimatedValueText({
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 620),
    this.textAlign,
    super.key,
  });

  final String value;
  final TextStyle? style;
  final Duration duration;
  final TextAlign? textAlign;

  @override
  State<AnimatedValueText> createState() => _AnimatedValueTextState();
}

class _AnimatedValueTextState extends State<AnimatedValueText>
    with SingleTickerProviderStateMixin {
  static final _pattern = RegExp(r'^([^\d]*)([\d,]+(?:\.\d+)?)(.*)$');

  late ({
    String prefix,
    String suffix,
    double number,
    int decimals,
    bool grouped,
  })
  _parts = _parse();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late double _from = 0;
  double _shown = 0;
  bool _started = false;

  ({String prefix, String suffix, double number, int decimals, bool grouped})
  _parse() {
    final match = _pattern.firstMatch(widget.value);
    final raw = match?.group(2);
    final number = raw == null
        ? null
        : double.tryParse(raw.replaceAll(',', ''));
    if (match == null || raw == null || number == null) {
      return (
        prefix: '',
        suffix: '',
        number: double.nan,
        decimals: 0,
        grouped: false,
      );
    }
    return (
      prefix: match.group(1) ?? '',
      suffix: match.group(3) ?? '',
      number: number,
      decimals: raw.contains('.') ? raw.split('.').last.length : 0,
      grouped: raw.contains(','),
    );
  }

  bool get _valid => !_parts.number.isNaN;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!_valid) return;
    if (!Motion.enabled(context)) {
      _controller.value = 1;
      _shown = _parts.number;
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(AnimatedValueText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    _parts = _parse();
    if (!_valid) return;
    _from = _shown;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_valid) return Text(widget.value, style: widget.style);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final progress = Motion.curve.transform(_controller.value);
        _shown = _from + (_parts.number - _from) * progress;
        final raw = _shown.toStringAsFixed(_parts.decimals);
        final body = _parts.grouped ? _group(raw) : raw;
        return Text(
          '${_parts.prefix}$body${_parts.suffix}',
          textAlign: widget.textAlign,
          style: widget.style?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }

  String _group(String text) {
    final negative = text.startsWith('-');
    final body = negative ? text.substring(1) : text;
    final parts = body.split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (match) => '${match[1]},',
    );
    final rest = parts.length > 1 ? '.${parts[1]}' : '';
    return '${negative ? '-' : ''}$whole$rest';
  }
}

/// One-shot bar growth used by the revenue chart.
class GrowBar extends StatelessWidget {
  const GrowBar({
    required this.height,
    required this.color,
    this.delay = 0,
    this.radius = 7,
    super.key,
  });

  final double height;
  final Color color;
  final int delay;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bar = Container(
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    if (!Motion.enabled(context)) return bar;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + delay),
      curve: Motion.curve,
      builder: (context, grow, child) => Transform.scale(
        scaleY: grow,
        alignment: Alignment.bottomCenter,
        child: child,
      ),
      child: bar,
    );
  }
}

/// Progress bar that eases between values instead of snapping.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    required this.value,
    required this.color,
    this.height = 6,
    this.background,
    this.duration = Motion.progress,
    super.key,
  });

  final double value;
  final Color color;
  final double height;
  final Color? background;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    Widget bar(double animated) => ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: animated,
        minHeight: height,
        color: color,
        backgroundColor: background ?? color.withValues(alpha: .12),
      ),
    );
    if (!Motion.enabled(context)) return bar(value.clamp(0, 1));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: duration,
      curve: Motion.emphasized,
      builder: (context, animated, _) => bar(animated),
    );
  }
}

/// Quiet shared-axis page transition for the console.
class AdminPageTransitionsBuilder extends PageTransitionsBuilder {
  const AdminPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!Motion.enabled(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Motion.emphasized,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(.025, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// One-shot skeleton shimmer for loading placeholders.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({this.height = 14, this.width, this.radius = 8, super.key});

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final base = const Color(0xFFE8EEE9);
    if (!Motion.enabled(context)) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 800),
      curve: Motion.emphasized,
      builder: (context, value, _) => Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment(-1 + 2 * value, 0),
            end: Alignment(.2 + 2 * value, 0),
            colors: [base, const Color(0xFFF2F6F2), Colors.white, base],
          ),
        ),
      ),
    );
  }
}

/// Small helper so counters never show `NaN` for unparseable input.
bool isAnimatedValue(String value) =>
    RegExp(r'^[^\d]*[\d,]+(?:\.\d+)?').hasMatch(value) &&
    !value.contains('∞') &&
    !value.toLowerCase().contains('nan');

/// Kept for parity with the mobile motion layer when a one-shot ring is useful.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    required this.progress,
    required this.color,
    this.size = 88,
    this.stroke = 6,
    super.key,
  });

  final double progress;
  final Color color;
  final double size;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    if (!Motion.enabled(context)) {
      return SizedBox.square(
        dimension: size,
        child: CircularProgressIndicator(
          value: progress.clamp(0, 1),
          color: color,
          strokeWidth: stroke,
        ),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0, 1)),
      duration: Motion.progress,
      curve: Motion.emphasized,
      builder: (context, value, _) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(progress: value, color: color, stroke: stroke),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.stroke,
  });

  final double progress;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.shortestSide - stroke) / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: .13)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.stroke != stroke;
}

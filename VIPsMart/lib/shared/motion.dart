import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared motion language for VIPsMart.
///
/// The app should feel responsive and alive without being noisy: fast,
/// purposeful, and consistent. Everything here is finite so widget tests can
/// settle, and decorative motion is skipped when the platform asks for
/// reduced motion.
abstract final class Motion {
  static const instant = Duration(milliseconds: 90);
  static const micro = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 240);
  static const entrance = Duration(milliseconds: 360);
  static const page = Duration(milliseconds: 300);
  static const progress = Duration(milliseconds: 750);

  static const curve = Curves.easeOutCubic;
  static const emphasized = Curves.easeInOutCubic;

  static bool enabled(BuildContext context) =>
      !MediaQuery.disableAnimationsOf(context);
}

/// Fade + slide reveal with an optional per-item delay.
///
/// The child stays in the tree the whole time, so layout, semantics, and tests
/// see stable widgets while the entrance plays.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    required this.child,
    this.index = 0,
    this.step = const Duration(milliseconds: 45),
    this.offset = 14,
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
  late final int _slot = widget.index.clamp(0, 8);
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

/// Springy press feedback that never swallows the child's gesture.
class PressScale extends StatefulWidget {
  const PressScale({
    required this.child,
    this.scale = .975,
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

/// Animated number display used by metrics, totals, and ETAs.
class CountUpText extends StatefulWidget {
  const CountUpText({
    required this.value,
    this.prefix = '',
    this.suffix = '',
    this.decimals = 0,
    this.grouping = false,
    this.style,
    this.duration = const Duration(milliseconds: 620),
    this.textAlign,
    super.key,
  });

  final num value;
  final String prefix;
  final String suffix;
  final int decimals;
  final bool grouping;
  final TextStyle? style;
  final Duration duration;
  final TextAlign? textAlign;

  @override
  State<CountUpText> createState() => _CountUpTextState();
}

class _CountUpTextState extends State<CountUpText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..forward();
  late double _from = 0;
  late double _to = widget.value.toDouble();
  double _shown = 0;

  @override
  void didUpdateWidget(CountUpText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = _shown;
      _to = widget.value.toDouble();
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!Motion.enabled(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final progress = Curves.easeOutCubic.transform(_controller.value);
      _shown = _from + (_to - _from) * progress;
      final text = _shown.toStringAsFixed(widget.decimals);
      final formatted = widget.grouping ? _group(text) : text;
      return Text(
        '${widget.prefix}$formatted${widget.suffix}',
        textAlign: widget.textAlign,
        style: widget.style?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    },
  );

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

/// Count badge that pops when its number changes.
class PopNumber extends StatelessWidget {
  const PopNumber({
    required this.value,
    required this.child,
    this.duration = Motion.standard,
    super.key,
  });

  final Object value;
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (!Motion.enabled(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(value),
      tween: Tween(begin: .82, end: 1),
      duration: duration,
      curve: Curves.easeOutBack,
      builder: (context, scale, _) =>
          Transform.scale(scale: scale, child: child),
    );
  }
}

/// A one-shot settle-in scale used by hero imagery.
class SlowReveal extends StatelessWidget {
  const SlowReveal({
    required this.child,
    this.beginScale = 1.045,
    this.duration = const Duration(milliseconds: 1100),
    super.key,
  });

  final Widget child;
  final double beginScale;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (!Motion.enabled(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: beginScale, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}

/// One-shot shine used by loading placeholders.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({this.height = 14, this.width, this.radius = 8, super.key});

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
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
      duration: const Duration(milliseconds: 900),
      curve: Motion.emphasized,
      builder: (context, value, _) => Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment(-1 + 2 * value, 0),
            end: Alignment(.2 + 2 * value, 0),
            colors: [
              base,
              base.withValues(alpha: .45),
              Colors.white.withValues(alpha: .5),
              base,
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated success mark: ring draws in, tick follows, soft rays expand.
class SuccessMark extends StatelessWidget {
  const SuccessMark({this.size = 132, this.color, super.key});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? Theme.of(context).colorScheme.primary;
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.enabled(context)
            ? const Duration(milliseconds: 780)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CustomPaint(
          size: Size.square(size),
          painter: _SuccessMarkPainter(progress: value, color: accent),
          child: SizedBox.square(dimension: size),
        ),
      ),
    );
  }
}

class _SuccessMarkPainter extends CustomPainter {
  _SuccessMarkPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .34;
    final fill = Paint()
      ..color = color.withValues(alpha: .1 + .05 * progress)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * (.55 + .45 * progress), fill);

    final ring = Paint()
      ..color = color.withValues(alpha: .22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius + 10 + 12 * progress, ring);

    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 6),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0, 1),
      false,
      arc,
    );

    final tickProgress = ((progress - .25) / .55).clamp(0, 1);
    if (tickProgress > 0) {
      final tick = Path()
        ..moveTo(center.dx - radius * .36, center.dy + radius * .02)
        ..lineTo(center.dx - radius * .08, center.dy + radius * .3)
        ..lineTo(center.dx + radius * .4, center.dy - radius * .3);
      final metric = tick.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * tickProgress),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_SuccessMarkPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Smoothly animates a progress value without restarting from zero.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    required this.value,
    this.color,
    this.height = 7,
    this.background,
    this.duration = Motion.progress,
    super.key,
  });

  final double value;
  final Color? color;
  final double height;
  final Color? background;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Theme.of(context).colorScheme.primary;
    final resolvedBackground =
        background ?? Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double animated) => ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: animated,
        minHeight: height,
        backgroundColor: resolvedBackground,
        valueColor: AlwaysStoppedAnimation<Color>(resolvedColor),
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

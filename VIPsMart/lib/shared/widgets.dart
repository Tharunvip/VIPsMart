import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_constants.dart';
import '../data/mock_data.dart';
import 'motion.dart';

class AppImage extends StatelessWidget {
  const AppImage({
    required this.url,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.borderRadius = 18,
    super.key,
  });

  final String url;
  final double? height;
  final double? width;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: url.startsWith('data:')
        ? _dataImage(url, height: height, width: width, fit: fit)
        : CachedNetworkImage(
            imageUrl: url,
      height: height,
      width: width,
      fit: fit,
      placeholder: (context, _) =>
          _ImageLoadingPlaceholder(height: height, width: width),
      errorWidget: (context, _, _) => Container(
        height: height,
        width: width,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Center(
          child: Icon(Icons.eco_rounded, color: AppColors.success),
        ),
      ),
    ),
  );
}

class _ImageLoadingPlaceholder extends StatefulWidget {
  const _ImageLoadingPlaceholder({this.height, this.width});

  final double? height;
  final double? width;

  @override
  State<_ImageLoadingPlaceholder> createState() =>
      _ImageLoadingPlaceholderState();
}

class _ImageLoadingPlaceholderState extends State<_ImageLoadingPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final base = Theme.of(context).colorScheme.surfaceContainerHighest;
      final begin = Alignment(-1.5 + 3 * _controller.value, 0);
      final end = Alignment(-.35 + 3 * _controller.value, 0);
      return Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: begin,
            end: end,
            colors: [
              base,
              base.withValues(alpha: .55),
              Colors.white.withValues(alpha: .75),
              base,
            ],
          ),
        ),
        child: const Center(
          child: Icon(Icons.image_outlined, color: AppColors.muted),
        ),
      );
    },
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(
    this.title, {
    this.action,
    this.onAction,
    this.titleColor,
    this.actionColor,
    super.key,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  /// Override the title/action colors for headings sitting on dark canvases
  /// (e.g. the obsidian customer dashboard).
  final Color? titleColor;
  final Color? actionColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 25, bottom: 13),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: titleColor,
            ),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              action!,
              style: TextStyle(
                fontSize: 12,
                color: actionColor,
              ),
            ),
          ),
      ],
    ),
  );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.height = 54,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) => PressScale(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 19),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        style: FilledButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
  );
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {this.color = AppColors.success, super.key});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Motion.micro,
    curve: Motion.curve,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: AnimatedDefaultTextStyle(
        duration: Motion.micro,
        curve: Motion.curve,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        child: Text(label),
      ),
    ),
  );
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.trend,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? trend;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 142),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.line.withValues(alpha: .7)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
        const SizedBox(height: 16),
        _AnimatedMetricValue(
          value: value,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 3),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        if (trend != null) ...[
          const SizedBox(height: 7),
          Text(
            trend!,
            style: const TextStyle(
              color: AppColors.success,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    ),
  );
}

class ActionTile extends StatelessWidget {
  const ActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.color,
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: (color ?? Theme.of(context).colorScheme.primary)
                    .withValues(alpha: .11),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: color ?? Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    ),
  );
}

class ProductTile extends StatelessWidget {
  const ProductTile({
    required this.product,
    required this.onTap,
    required this.onAdd,
    this.isAvailable = true,
    this.onDark = false,
    super.key,
  });

  final MockProduct product;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final bool isAvailable;

  /// Renders the tile in the obsidian-and-gold palette for the dark
  /// customer dashboard instead of the light theme surface.
  final bool onDark;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 158,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: onDark
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: .22),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.alphaBlend(
                        AppColors.gold.withValues(alpha: .05),
                        AppColors.obsidian,
                      ),
                      AppColors.obsidianSoft,
                    ],
                  ),
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AppImage(
                    url: product.image,
                    height: 116,
                    width: double.infinity,
                    borderRadius: 14,
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: StatusPill(
                      product.tag,
                      color: const Color(0xFF137A58),
                    ),
                  ),
                  if (!isAvailable)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: const StatusPill(
                        'SOLD OUT',
                        color: AppColors.error,
                      ),
                    ),
                  Positioned(
                    right: 5,
                    bottom: 5,
                    child: _AddButton(
                      available: isAvailable,
                      onTap: isAvailable ? onAdd : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: onDark ? AppColors.ivory : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                product.unit,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '₹${product.price}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: onDark ? AppColors.goldBright : null,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.star_rounded,
                    size: 14,
                    color: Color(0xFFFFB546),
                  ),
                  Text(
                    product.rating.toString(),
                    style: TextStyle(
                      fontSize: 11,
                      color: onDark ? AppColors.ivory : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AnimatedMetricValue extends StatelessWidget {
  const _AnimatedMetricValue({required this.value, this.style});

  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final match = RegExp(r'^([^\d]*)([\d,]+(?:\.\d+)?)(.*)$').firstMatch(value);
    final raw = match?.group(2);
    final number = raw == null
        ? null
        : double.tryParse(raw.replaceAll(',', ''));
    if (match == null || raw == null || number == null) {
      return Text(value, style: style);
    }
    final decimals = raw.contains('.') ? raw.split('.').last.length : 0;
    return CountUpText(
      value: number,
      prefix: match.group(1) ?? '',
      suffix: match.group(3) ?? '',
      decimals: decimals,
      grouping: raw.contains(','),
      style: style,
      duration: const Duration(milliseconds: 640),
    );
  }
}

class _AddButton extends StatefulWidget {
  const _AddButton({required this.available, this.onTap});

  final bool available;
  final VoidCallback? onTap;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  int _pulse = 0;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(_pulse),
    tween: Tween(begin: .78, end: 1),
    duration: Motion.standard,
    curve: Curves.easeOutBack,
    builder: (context, scale, child) =>
        Transform.scale(scale: scale, child: child),
    child: IconButton.filled(
      onPressed: widget.onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onTap!();
              setState(() => _pulse++);
            },
      icon: Icon(widget.available ? Icons.add_rounded : Icons.remove_rounded),
      iconSize: 20,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: widget.available
            ? const Color(0xFF137A58)
            : AppColors.muted,
      ),
    ),
  );
}

/// Renders an image embedded as a base64 data URI (data:image/...;base64,...).
/// Falls back to a placeholder when the payload cannot be decoded.
Widget _dataImage(String url,
    {double? height, double? width, required BoxFit fit}) {
  try {
    return Image.memory(
      base64Decode(url.split(',').last),
      height: height,
      width: width,
      fit: fit,
    );
  } catch (_) {
    return _ImageLoadingPlaceholder(height: height, width: width);
  }
}
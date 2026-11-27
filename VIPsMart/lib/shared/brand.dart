import 'package:flutter/material.dart';

import '../core/app_constants.dart';
import 'motion.dart';

/// Gold gradients used by the brand-facing surfaces (splash, onboarding).
///
/// The icon art is gold on black, so the landing experience stays obsidian with
/// champagne metal accents instead of the emerald product palette.
abstract final class BrandGradients {
  static const gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFEDBE), AppColors.goldBright, AppColors.gold],
    stops: [0, .48, 1],
  );

  static const plate = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF7E0), Color(0xFFF4F5F3)],
  );
}

/// Rounded brand plaque showing the launcher artwork.
///
/// The artwork itself is gold on pure black, so the plaque adds a hairline gold
/// keyline, a soft halo, and a graceful fallback if the asset is unavailable.
class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 96, this.radius, this.glow = true, super.key});

  final double size;
  final double? radius;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final corner = radius ?? size * .28;
    return RepaintBoundary(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .07),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: BrandGradients.plate,
          borderRadius: BorderRadius.circular(corner),
          border: Border.all(color: AppColors.gold.withValues(alpha: .34)),
          boxShadow: glow
              ? [
                  BoxShadow(
                    color: const Color(0x55FFC000),
                    blurRadius: size * .52,
                    spreadRadius: -size * .2,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(corner * .8),
          child: Image.asset(
            'assets/brand/app_icon.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => const DecoratedBox(
              decoration: BoxDecoration(gradient: BrandGradients.gold),
              child: Center(
                child: Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.obsidian,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Obsidian canvas with a slow, painted aurora, faint rule lines, and gold dust.
///
/// Everything is a single static paint pass, so it is cheap enough to sit
/// behind a [PageView].
class ObsidianBackdrop extends StatelessWidget {
  const ObsidianBackdrop({
    required this.child,
    this.accent = AppColors.goldBright,
    this.dust = true,
    super.key,
  });

  final Widget child;
  final Color accent;
  final bool dust;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(-.7, -.9),
        radius: 1.5,
        colors: [AppColors.obsidianSoft, AppColors.obsidian],
      ),
    ),
    child: CustomPaint(
      painter: _AuroraPainter(accent: accent, dust: dust),
      child: child,
    ),
  );
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({required this.accent, required this.dust});

  final Color accent;
  final bool dust;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;

    final warm = Paint()
      ..shader =
          RadialGradient(
            colors: [
              accent.withValues(alpha: .15),
              accent.withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .9, size.height * .04),
              radius: size.shortestSide * .9,
            ),
          );
    canvas.drawRect(bounds, warm);

    final cool = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFF1E5F4B).withValues(alpha: .2),
              const Color(0x001E5F4B),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .04, size.height * .96),
              radius: size.shortestSide * .85,
            ),
          );
    canvas.drawRect(bounds, cool);

    final rule = Paint()
      ..color = Colors.white.withValues(alpha: .02)
      ..strokeWidth = 1;
    for (var i = 1; i < 5; i++) {
      final x = size.width * i / 5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), rule);
    }

    if (!dust) return;
    final mote = Paint();
    for (var i = 0; i < 28; i++) {
      final dx = ((i * 7919) % 1000) / 1000 * size.width;
      final dy = ((i * 104729) % 1000) / 1000 * size.height;
      mote.color = accent.withValues(alpha: i.isEven ? .22 : .1);
      canvas.drawCircle(Offset(dx, dy), (i % 3) * .5 + .6, mote);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.dust != dust;
}

/// Small letterspaced uppercase label used for eyebrows and captions.
class MicroLabel extends StatelessWidget {
  const MicroLabel(
    this.text, {
    this.color,
    this.size = 9.5,
    this.spacing = 2.6,
    this.textAlign,
    super.key,
  });

  final String text;
  final Color? color;
  final double size;
  final double spacing;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    textAlign: textAlign,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      color: color ?? AppColors.gold.withValues(alpha: .72),
      fontSize: size,
      letterSpacing: spacing,
      fontWeight: FontWeight.w700,
      height: 1.2,
    ),
  );
}

/// Champagne-metal primary action for the landing flow.
class GoldActionButton extends StatelessWidget {
  const GoldActionButton({
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.height = 56,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final double height;

  @override
  Widget build(BuildContext context) => PressScale(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: BrandGradients.gold,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55D5A85B),
            blurRadius: 26,
            spreadRadius: -10,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          splashColor: AppColors.obsidian.withValues(alpha: .08),
          highlightColor: AppColors.obsidian.withValues(alpha: .05),
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.only(left: 22, right: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.obsidian,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .2,
                      ),
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AppColors.obsidian,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 18, color: AppColors.goldBright),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

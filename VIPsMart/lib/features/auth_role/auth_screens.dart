import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_constants.dart';
import '../../core/app_state.dart';
import '../../core/auth/auth_service.dart';
import '../../shared/brand.dart';
import '../../shared/motion.dart';
import '../../shared/widgets.dart';

/// The mobile-number login screen lives in its own module.
export 'phone_login_screens.dart';

/// Landing surfaces for VIPsMart.
///
/// The app opens on an obsidian-and-champagne canvas so the gold launcher art
/// feels intentional rather than pasted on. Both screens keep finite motion so
/// widget tests can settle.
class SplashScreen extends StatefulWidget {
  const SplashScreen({required this.appState, super.key});

  final AppState appState;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1750), () {
      if (!mounted) return;
      final state = widget.appState;
      // Only an authenticated session re-enters the app directly; a saved
      // role without one (e.g. a leftover demo account) re-starts at role
      // selection so registration and login both stay reachable.
      if (state.role != null && state.isAuthenticated) {
        // Customers confirm their delivery location before the dashboard.
        if (state.role == AppRole.customer && !state.hasDeliveryLocation) {
          context.go('/location');
        } else {
          context.go('/app/home');
        }
      } else if (!state.onboardingComplete) {
        context.go('/onboarding');
      } else {
        context.go('/role');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final markIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .62, curve: Curves.easeOutBack),
    );
    final copyIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(.24, 1, curve: Motion.curve),
    );
    final barIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(.12, 1, curve: Motion.emphasized),
    );

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.obsidian,
        ),
        child: ObsidianBackdrop(
          child: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FadeTransition(
                          opacity: copyIn,
                          child: ScaleTransition(
                            scale: Tween<double>(
                              begin: .78,
                              end: 1,
                            ).animate(markIn),
                            child: const BrandMark(size: 112),
                          ),
                        ),
                        const SizedBox(height: 30),
                        FadeTransition(
                          opacity: copyIn,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, .18),
                              end: Offset.zero,
                            ).animate(copyIn),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ShaderMask(
                                  blendMode: BlendMode.srcIn,
                                  shaderCallback:
                                      BrandGradients.gold.createShader,
                                  child: Text(
                                    appName,
                                    style: text.headlineLarge?.copyWith(
                                      color: Colors.white,
                                      fontSize: 38,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 13),
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _GoldRule(),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      child: MicroLabel(
                                        'curated delivery',
                                        size: 8.6,
                                        spacing: 2.9,
                                      ),
                                    ),
                                    _GoldRule(),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'A little fresher. A lot faster.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.ivory.withValues(
                                      alpha: .58,
                                    ),
                                    fontSize: 13.5,
                                    letterSpacing: .4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 34,
                  child: FadeTransition(
                    opacity: barIn,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 132,
                          height: 2,
                          child: AnimatedBuilder(
                            animation: barIn,
                            builder: (context, _) => Stack(
                              children: [
                                Positioned.fill(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: AppColors.gold.withValues(
                                        alpha: .16,
                                      ),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: barIn.value.clamp(.02, 1.0),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: BrandGradients.gold,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const MicroLabel(
                          'neighbourhood • curated',
                          size: 7.8,
                          spacing: 3.2,
                          color: Color(0x8C9AA39E),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoldRule extends StatelessWidget {
  const _GoldRule();

  @override
  Widget build(BuildContext context) => Container(
    width: 26,
    height: 1,
    color: AppColors.gold.withValues(alpha: .3),
  );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.appState, super.key});

  final AppState appState;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      title: 'Good things, closer.',
      body:
          'Meet your neighbourhood’s best food shops and fresh market finds, '
          'curated every morning.',
      icon: Icons.local_grocery_store_rounded,
      accent: Color(0xFFE7C88A),
      eyebrow: 'Neighbourhood picks',
    ),
    _OnboardingSlide(
      title: 'Freshness on your time.',
      body:
          'From the morning market to dinner tonight, every delivery feels '
          'effortless and exactly on schedule.',
      icon: Icons.delivery_dining_rounded,
      accent: Color(0xFFB9CBB4),
      eyebrow: 'On your schedule',
    ),
    _OnboardingSlide(
      title: 'Your neighbourhood, thriving.',
      body:
          'Shop local, find your next favourite, and make every day a little '
          'better for the people around you.',
      icon: Icons.favorite_rounded,
      accent: Color(0xFFD9A88F),
      eyebrow: 'Local love',
    ),
  ];

  Future<void> _continue() async {
    if (_index < _slides.length - 1) {
      await _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Motion.curve,
      );
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    await widget.appState.completeOnboarding();
    if (mounted) context.go('/role');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.obsidian,
        ),
        child: ObsidianBackdrop(
          accent: _slides[_index].accent,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final pageHeight = (constraints.maxHeight - 168).clamp(
                  316.0,
                  520.0,
                );
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _OnboardingHeader(onSkip: _finish),
                          SizedBox(
                            height: pageHeight,
                            child: PageView.builder(
                              controller: _controller,
                              onPageChanged: (value) =>
                                  setState(() => _index = value),
                              itemCount: _slides.length,
                              itemBuilder: (context, index) {
                                return AnimatedBuilder(
                                  animation: _controller,
                                  builder: (context, _) {
                                    final page = _controller.hasClients
                                        ? (_controller.page ??
                                              _index.toDouble())
                                        : _index.toDouble();
                                    return _OnboardingSlideView(
                                      slide: _slides[index],
                                      index: index,
                                      delta: (page - index).clamp(-1.0, 1.0),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          _OnboardingFooter(
                            index: _index,
                            count: _slides.length,
                            onPressed: _continue,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.title,
    required this.body,
    required this.icon,
    required this.accent,
    required this.eyebrow,
  });

  final String title;
  final String body;
  final IconData icon;
  final Color accent;
  final String eyebrow;
}

class _OnboardingHeader extends StatelessWidget {
  const _OnboardingHeader({required this.onSkip});

  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandMark(size: 36, radius: 12, glow: false),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.ivory,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .6,
                ),
              ),
              const SizedBox(height: 3),
              const MicroLabel('curated delivery', size: 7.4, spacing: 2.2),
            ],
          ),
        ),
        const SizedBox(width: 8),
        PressScale(
          child: OutlinedButton(
            onPressed: onSkip,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ivory.withValues(alpha: .72),
              side: BorderSide(color: AppColors.gold.withValues(alpha: .24)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: const Size(0, 34),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(99),
              ),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: .3,
              ),
            ),
            child: const Text('Skip'),
          ),
        ),
      ],
    );
  }
}

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({
    required this.slide,
    required this.index,
    required this.delta,
  });

  final _OnboardingSlide slide;
  final int index;
  final double delta;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final heroHeight = (constraints.maxHeight * .42).clamp(136.0, 248.0);
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: SizedBox(
            width: constraints.maxWidth,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _HeroCard(
                  slide: slide,
                  index: index,
                  height: heroHeight,
                  delta: delta,
                ),
                const SizedBox(height: 22),
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.ivory,
                    fontSize: 26,
                    height: 1.16,
                    letterSpacing: -.7,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    slide.body,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.ivory.withValues(alpha: .55),
                      height: 1.55,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.slide,
    required this.index,
    required this.height,
    required this.delta,
  });

  final _OnboardingSlide slide;
  final int index;
  final double height;
  final double delta;

  @override
  Widget build(BuildContext context) {
    final accent = slide.accent;
    final disc = height * .46;
    return Container(
      height: height,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: accent.withValues(alpha: .26)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              accent.withValues(alpha: .2),
              const Color(0xFF101713),
            ),
            const Color(0xFF0B100E),
            AppColors.obsidian,
          ],
          stops: const [0, .55, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: .12),
            blurRadius: 40,
            spreadRadius: -18,
            offset: const Offset(0, 22),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _HeroPatternPainter(accent: accent)),
          ),
          Positioned(
            top: 18,
            left: 20,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                MicroLabel(
                  slide.eyebrow,
                  color: accent.withValues(alpha: .86),
                  size: 8,
                  spacing: 2.4,
                ),
              ],
            ),
          ),
          Positioned(
            top: 4,
            right: 18,
            child: Text(
              '0${index + 1}',
              style: TextStyle(
                fontSize: height * .34,
                height: 1,
                fontWeight: FontWeight.w800,
                color: accent.withValues(alpha: .13),
                letterSpacing: -2,
              ),
            ),
          ),
          Center(
            child: Transform.translate(
              offset: Offset(-delta * 34, delta.abs() * 6),
              child: Container(
                width: disc,
                height: disc,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: .14),
                      Colors.white.withValues(alpha: .03),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .16),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: .22),
                      blurRadius: 26,
                      spreadRadius: -8,
                    ),
                  ],
                ),
                child: Icon(
                  slide.icon,
                  size: height * .2,
                  color: const Color(0xFFFDF8EC),
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 16,
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 1,
                  color: accent.withValues(alpha: .5),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'HANDPICKED BY VIPSMART',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.ivory.withValues(alpha: .42),
                      fontSize: 8.4,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPatternPainter extends CustomPainter {
  const _HeroPatternPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              accent.withValues(alpha: .17),
              accent.withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width, 0),
              radius: size.width * .55,
            ),
          );
    canvas.drawRect(Offset.zero & size, glow);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width * .5, size.height * .5);
    for (var i = 0; i < 3; i++) {
      ring.color = accent.withValues(alpha: .1 - i * .025);
      canvas.drawCircle(center, size.height * (.2 + i * .22), ring);
    }

    final line = Paint()
      ..color = Colors.white.withValues(alpha: .026)
      ..strokeWidth = 1;
    for (var i = -2; i < 8; i++) {
      final x = size.width * i / 6;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.width * .5, 0),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_HeroPatternPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _OnboardingFooter extends StatelessWidget {
  const _OnboardingFooter({
    required this.index,
    required this.count,
    required this.onPressed,
  });

  final int index;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final last = index == count - 1;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: List.generate(
                  count,
                  (i) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == count - 1 ? 0 : 6),
                      child: AnimatedContainer(
                        duration: Motion.standard,
                        curve: Motion.curve,
                        height: 3,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          gradient: i == index ? BrandGradients.gold : null,
                          color: i == index
                              ? null
                              : AppColors.ivory.withValues(alpha: .12),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            AnimatedSwitcher(
              duration: Motion.micro,
              child: Text(
                '0${index + 1} / 0$count',
                key: ValueKey(index),
                style: TextStyle(
                  color: AppColors.ivory.withValues(alpha: .5),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.6,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GoldActionButton(
          label: last ? 'Enter VIPsMart' : 'Continue',
          icon: last
              ? Icons.workspace_premium_rounded
              : Icons.arrow_forward_rounded,
          onPressed: onPressed,
        ),
      ],
    );
  }
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({required this.appState, super.key});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.obsidian,
        ),
        child: ObsidianBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
                  children: [
                    Row(
                      children: [
                        const BrandMark(size: 34, radius: 11, glow: false),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            appName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.ivory,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: .6,
                                ),
                          ),
                        ),
                        const MicroLabel(
                          'welcome',
                          size: 7.8,
                          spacing: 2.6,
                          color: Color(0x8CD5A85B),
                        ),
                      ],
                    ),
                    const SizedBox(height: 34),
                    const MicroLabel(
                      'choose your path',
                      size: 8.4,
                      spacing: 2.8,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'I am a…',
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            color: AppColors.ivory,
                            fontSize: 34,
                            letterSpacing: -1,
                            height: 1.1,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Choose how you’d like to experience $appName.',
                      style: TextStyle(
                        color: AppColors.ivory.withValues(alpha: .55),
                        fontSize: 14.5,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 26),
                    for (final (index, role) in AppRole.values.indexed)
                      StaggeredEntrance(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: PressScale(
                            child: _RoleCard(
                              role: role,
                              registered: appState.registeredRoles.contains(
                                role,
                              ),
                              onTap: () async {
                                HapticFeedback.selectionClick();
                                if (appState.registeredRoles.contains(role)) {
                                  if (AuthService.available &&
                                      AuthService().currentUser == null) {
                                    // Real auth is live but this account has
                                    // no session yet ’ sign in for the role.
                                    await appState.beginRoleSignIn(role);
                                    if (context.mounted) context.go('/login');
                                  } else {
                                    await appState.switchToRegisteredRole(role);
                                    if (context.mounted) {
                                      context.go('/app/home');
                                    }
                                  }
                                } else {
                                  // New accounts sign in locally before the
                                  // registration wizard collects profile details.
                                  appState.beginRegistration(role);
                                  if (context.mounted) context.go('/login');
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1,
                            color: AppColors.gold.withValues(alpha: .18),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: MicroLabel(
                            'one app • your role',
                            size: 7.4,
                            spacing: 2.4,
                            color: Color(0x8C9AA39E),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1,
                            color: AppColors.gold.withValues(alpha: .18),
                          ),
                        ),
                      ],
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
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.registered,
    required this.onTap,
  });

  final AppRole role;
  final bool registered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = role.accent;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        splashColor: accent.withValues(alpha: .06),
        highlightColor: accent.withValues(alpha: .04),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: accent.withValues(alpha: .22)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(accent.withValues(alpha: .09), AppColors.onyx),
                AppColors.obsidianSoft,
              ],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x59000000),
                blurRadius: 26,
                spreadRadius: -12,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: .22),
                      accent.withValues(alpha: .05),
                    ],
                  ),
                  border: Border.all(color: accent.withValues(alpha: .32)),
                ),
                child: Icon(role.icon, color: accent, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ivory,
                        fontWeight: FontWeight.w700,
                        fontSize: 16.5,
                        letterSpacing: -.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      role.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ivory.withValues(alpha: .5),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    if (registered) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: accent.withValues(alpha: .3),
                          ),
                        ),
                        child: MicroLabel(
                          'account ready',
                          size: 7.4,
                          spacing: 1.8,
                          color: accent,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 32,
                width: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.ivory.withValues(alpha: .1),
                  ),
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: accent.withValues(alpha: .9),
                  size: 17,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RegistrationWizard extends StatefulWidget {
  const RegistrationWizard({required this.appState, super.key});

  final AppState appState;

  @override
  State<RegistrationWizard> createState() => _RegistrationWizardState();
}

class _RegistrationWizardState extends State<RegistrationWizard> {
  int _step = 0;
  final Set<String> _uploaded = {};
  final Map<String, TextEditingController> _fieldControllers = {};
  final _accountName = TextEditingController();
  final _accountEmail = TextEditingController();
  final _loginPhone = TextEditingController();
  User? _connectedAccount;
  bool _busy = false;

  /// Coming from the login screen with a live session: skip the login step
  /// and start straight at the profile details.
  @override
  void initState() {
    super.initState();
    final user = AuthService.available ? AuthService().currentUser : null;
    if (user != null || widget.appState.isDemoAuthenticated) {
      _connectedAccount = user;
      if (user != null) _adoptAccount(user);
      final firstProfile = _steps.indexWhere((step) => !step.account);
      if (firstProfile > 0) _step = firstProfile;
    }
    if (widget.appState.userPhone?.isNotEmpty ?? false) {
      _controllerForField('Mobile number').text = widget.appState.userPhone!;
    }
  }

  @override
  void dispose() {
    _accountName.dispose();
    _accountEmail.dispose();
    _loginPhone.dispose();
    for (final controller in _fieldControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Normalizes the typed number to an E.164 phone (+91 assumed for 10-digit
  /// local numbers).
  AppRole get _role => widget.appState.pendingRole ?? AppRole.customer;

  void _setBusy(bool value) {
    if (mounted) setState(() => _busy = value);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  List<_WizardStep> get _steps => switch (_role) {
    AppRole.customer => [
      const _WizardStep(
        title: 'Sign in to get started',
        subtitle: 'Enter your mobile number to create a demo account.',
        fields: [],
        icon: Icons.phone_android_rounded,
        account: true,
      ),
      const _WizardStep(
        title: 'A little about you',
        subtitle: 'Make your $appName experience feel like yours.',
        fields: ['Full name', 'Mobile number', 'Profile photo'],
        icon: Icons.person_outline_rounded,
      ),
      const _WizardStep(
        title: 'Where should we deliver?',
        subtitle: 'Your address helps us find the freshest nearby picks.',
        fields: [
          'House / flat number',
          'Street and area',
          'Landmark (optional)',
        ],
        icon: Icons.location_on_rounded,
      ),
    ],
    AppRole.shop => [
      const _WizardStep(
        title: 'Sign in to get started',
        subtitle: 'Enter your mobile number to create a demo account.',
        fields: [],
        icon: Icons.phone_android_rounded,
        account: true,
      ),
      const _WizardStep(
        title: 'Owner details',
        subtitle: 'Who should we contact about your food business?',
        fields: ['Owner full name', 'Mobile number'],
        icon: Icons.person_outline_rounded,
      ),
      const _WizardStep(
        title: 'Tell us about your food shop',
        subtitle:
            '$appName Shop Partners are restaurants, cafes, bakeries and tiffin kitchens.',
        fields: [
          'Food shop name',
          'Food shop type',
          'Cuisine',
          'FSSAI licence number',
          'GST number (optional)',
          'Opening hours',
        ],
        icon: Icons.storefront_rounded,
      ),
      const _WizardStep(
        title: 'Your shop location',
        subtitle: 'Help customers discover your kitchen nearby.',
        fields: ['Shop address', 'Area / landmark', 'Shop photos'],
        icon: Icons.location_on_rounded,
      ),
      const _WizardStep(
        title: 'Payout details',
        subtitle: 'Add the account where your shop earnings should go.',
        fields: ['Bank account / UPI ID'],
        icon: Icons.account_balance_rounded,
      ),
      _WizardStep(
        title: 'Waiting for verification',
        subtitle:
            'Your shop details are with the $appName team. You get dashboard '
            'access as soon as verification completes.',
        fields: [],
        icon: Icons.hourglass_top_rounded,
        pending: true,
      ),
    ],
  };

  String get _normalizedPhone {
    final digits = _loginPhone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '+91$digits';
    if (digits.length == 12 && digits.startsWith('91')) return '+$digits';
    if (digits.length == 13 && digits.startsWith('091')) {
      return '+91${digits.substring(3)}';
    }
    return _loginPhone.text.trim().startsWith('+')
        ? _loginPhone.text.trim()
        : '+$digits';
  }

  Future<void> _continueDemoRegistration() async {
    final digits = _loginPhone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10 &&
        !(digits.length == 12 && digits.startsWith('91')) &&
        !(digits.length == 13 && digits.startsWith('091'))) {
      _showMessage('Enter a valid 10-digit mobile number.');
      return;
    }
    _setBusy(true);
    try {
      await widget.appState.startDemoPhoneSession(
        phone: _normalizedPhone,
        role: _role,
      );
      if (mounted) setState(() => _step++);
    } catch (error) {
      _showMessage('Could not create the demo account: $error');
    } finally {
      _setBusy(false);
    }
  }

  void _adoptAccount(User? user) {
    _connectedAccount = user;
    if (user?.email?.isNotEmpty ?? false) {
      _accountEmail.text = user!.email!;
    }
    if (_metaName(user)?.isNotEmpty ?? false) {
      _accountName.text = _metaName(user)!;
    }
    if (user?.phone?.isNotEmpty ?? false) {
      _loginPhone.text = user!.phone!;
    }
  }

  Future<void> _useCurrentLocation() async {
    _setBusy(true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Turn on location services and try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw StateError('Location permission was denied.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw StateError(
          'Location permission is disabled for this app. Enable it in Settings.',
        );
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final placemarks = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      final place = placemarks.isEmpty ? null : placemarks.first;
      final addressParts =
          [
                place?.street,
                place?.subLocality,
                place?.locality,
                place?.administrativeArea,
                place?.postalCode,
              ]
              .whereType<String>()
              .map((part) => part.trim())
              .where((part) => part.isNotEmpty)
              .toSet();
      final address = addressParts.isEmpty
          ? 'Near ${position.latitude.toStringAsFixed(5)}, '
                '${position.longitude.toStringAsFixed(5)}'
          : addressParts.join(', ');
      final fieldName = switch (_role) {
        AppRole.shop => 'Shop address',

        AppRole.customer => 'Street and area',
      };
      _controllerForField(fieldName).text = address;
      _showMessage('Current location added. You can edit the address above.');
      if (mounted) setState(() {});
    } catch (error) {
      _showMessage('Could not get your location: $error');
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _next() async {
    final step = _steps[_step];
    if (step.account) {
      await _continueDemoRegistration();
      return;
    }
    if (_role == AppRole.customer && _step == _steps.length - 1) {
      await _finish(requireAddress: true);
      return;
    }
    if (step.pending) {
      await _finish();
      return;
    }
    if (_step < _steps.length - 1) {
      setState(() => _step++);
    }
  }

  /// Completes registration. Always reports why it could not finish instead
  /// of failing silently.
  Future<void> _finish({bool requireAddress = false}) async {
    if (requireAddress && (_registeredAddress?.isEmpty ?? true)) {
      _showMessage(
        'Add your delivery address (or use your current location) to '
        'continue.',
      );
      return;
    }
    _setBusy(true);
    try {
      await widget.appState.finishRegistration(
        displayName: _metaName(_connectedAccount) ?? _accountName.text,
        email: _connectedAccount?.email ?? _accountEmail.text,
        photoUrl: _metaPhoto(_connectedAccount),
        uid: _connectedAccount?.id,
        address: _registeredAddress,
        registeredShopName: _registeredShopName,
      );
      if (mounted) {
        context.go('/app/home');
      }
    } catch (error) {
      _showMessage(describeAuthError(error));
    } finally {
      _setBusy(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _steps[_step];
    final progress = (_step + 1) / _steps.length;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
            } else {
              widget.appState.pendingRole = null;
              context.go('/role');
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(_role.label),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'YOUR REGISTRATION',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: _role.color,
                                    letterSpacing: 1,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${_step + 1} of ${_steps.length}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AnimatedProgressBar(
                        value: progress,
                        height: 5,
                        color: _role.color,
                        background: _role.color.withValues(alpha: .12),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: StaggeredEntrance(
                    key: ValueKey(_step),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            color: _role.color.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            current.icon,
                            color: _role.color,
                            size: 31,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          current.title,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          current.subtitle,
                          style: const TextStyle(
                            color: AppColors.muted,
                            height: 1.5,
                          ),
                        ),
                        if (current.pending) ...[
                          const SizedBox(height: 28),
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: _role.color.withValues(alpha: .08),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  current.icon,
                                  color: _role.color,
                                  size: 52,
                                ),
                                const SizedBox(height: 15),
                                const StatusPill(
                                  'Verification pending',
                                  color: AppColors.warning,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Document upload is not configured. No files are stored or verified.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          PrimaryButton(
                            label: 'Preview my dashboard',
                            onPressed: _next,
                            icon: Icons.arrow_forward_rounded,
                            color: _role.color,
                          ),
                        ] else ...[
                          const SizedBox(height: 26),
                          if (current.account)
                            _accountStepBody()
                          else ...[
                            for (final field in current.fields) ...[
                              if (_isUploadField(field))
                                _UploadTile(
                                  label: field,
                                  uploaded: _uploaded.contains(field),
                                  onTap: () => setState(() {
                                    _uploaded.add(field);
                                  }),
                                )
                              else if (field == 'Vehicle type' ||
                                  field == 'Food shop type' ||
                                  field == 'Cuisine' ||
                                  field == 'Opening hours')
                                _choiceField(field)
                              else
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 13),
                                  child: TextField(
                                    controller: _controllerForField(field),
                                    keyboardType:
                                        field == 'Mobile number' ||
                                            field.contains('number')
                                        ? TextInputType.phone
                                        : field.toLowerCase().contains('email')
                                        ? TextInputType.emailAddress
                                        : TextInputType.text,
                                    autofillHints:
                                        field.toLowerCase().contains('email')
                                        ? const [AutofillHints.email]
                                        : null,
                                    decoration: InputDecoration(
                                      hintText: field,
                                      prefixIcon: Icon(_fieldIcon(field)),
                                    ),
                                  ),
                                ),
                            ],
                            if (current.title == 'Where should we deliver?' ||
                                current.title == 'Your shop location' ||
                                current.title == 'Your delivery area')
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : _useCurrentLocation,
                                    icon: const Icon(Icons.my_location_rounded),
                                    label: const Text('Use current location'),
                                  ),
                                  const SizedBox(height: 8),
                                  _MapPreview(color: _role.color),
                                ],
                              ),
                            const SizedBox(height: 12),
                            PrimaryButton(
                              label: _busy
                                  ? 'Saving…'
                                  : _role == AppRole.customer &&
                                        _step == _steps.length - 1
                                  ? 'Save address & continue'
                                  : 'Continue',
                              onPressed: _busy ? null : _next,
                              icon: _busy ? null : Icons.arrow_forward_rounded,
                              color: _role.color,
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'STEP ${_step + 1} OF ${_steps.length}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Collects a mobile number and creates a local demo session immediately.
  Widget _accountStepBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _loginPhone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          enabled: !_busy,
          onFieldSubmitted: (_) => _busy ? null : _continueDemoRegistration(),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
          ],
          validator: (value) {
            final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
            if (digits.length == 10 ||
                digits.length == 12 ||
                digits.length == 13) {
              return null;
            }
            return 'Enter a 10-digit mobile number';
          },
          decoration: const InputDecoration(
            labelText: 'Mobile number',
            hintText: '98765 43210',
            prefixIcon: Icon(Icons.phone_iphone_rounded),
            prefixText: '+91  ',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
          ),
        ),
        const SizedBox(height: 13),
        PrimaryButton(
          label: _busy ? 'Creating account…' : 'Continue',
          color: _role.color,
          icon: _busy ? null : Icons.arrow_forward_rounded,
          onPressed: _busy ? null : _continueDemoRegistration,
        ),
      ],
    );
  }

  /// Account details captured on the first step prefill the profile fields.
  TextEditingController _controllerForField(String field) => switch (field) {
    'Email address' => _accountEmail,
    'Full name' || 'Owner full name' => _accountName,
    _ => _fieldControllers.putIfAbsent(field, TextEditingController.new),
  };

  String? get _registeredAddress {
    final parts = [
      _fieldControllers['House / flat number']?.text.trim(),
      _fieldControllers['Street and area']?.text.trim(),
      _fieldControllers['Landmark (optional)']?.text.trim(),
      _fieldControllers['Shop address']?.text.trim(),
      _fieldControllers['Area / landmark']?.text.trim(),
      _fieldControllers['Service area / home address']?.text.trim(),
    ].whereType<String>().where((part) => part.isNotEmpty);
    final address = parts.join(', ');
    return address.isEmpty ? null : address;
  }

  String? get _registeredShopName {
    final value = _fieldControllers['Food shop name']?.text.trim();
    return value == null || value.isEmpty ? null : value;
  }

  Widget _choiceField(String field) {
    final values = switch (field) {
      'Vehicle type' => ['Scooter', 'Motorcycle', 'Bicycle', 'Car'],
      'Food shop type' => [
        'Restaurant',
        'Cafe',
        'Tiffin kitchen',
        'Bakery',
        'Hotel',
      ],
      'Cuisine' => [
        'North Indian',
        'South Indian',
        'Italian',
        'Bakery',
        'Multi-cuisine',
      ],
      _ => ['7:00 am ’ 10:00 pm', '8:00 am ’ 11:00 pm'],
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: DropdownButtonFormField<String>(
        initialValue: values.first,
        decoration: InputDecoration(
          prefixIcon: Icon(
            field == 'Vehicle type'
                ? Icons.two_wheeler_rounded
                : Icons.restaurant_menu_rounded,
          ),
        ),
        items: values
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(),
        onChanged: (_) {},
      ),
    );
  }

  bool _isUploadField(String field) => [
    'Aadhaar card',
    'Driving licence',
    'Vehicle RC',
    'Live selfie',
    'Profile photo',
    'Shop photos',
  ].contains(field);

  IconData _fieldIcon(String field) {
    if (field.toLowerCase().contains('email')) {
      return Icons.mail_outline_rounded;
    }
    if (field.toLowerCase().contains('address') ||
        field.toLowerCase().contains('street') ||
        field.toLowerCase().contains('area') ||
        field.toLowerCase().contains('landmark')) {
      return Icons.location_on_outlined;
    }
    if (field.toLowerCase().contains('name')) {
      return Icons.person_outline_rounded;
    }
    if (field.toLowerCase().contains('fssai')) return Icons.verified_outlined;
    if (field.toLowerCase().contains('bank') ||
        field.toLowerCase().contains('upi')) {
      return Icons.account_balance_outlined;
    }
    return Icons.edit_outlined;
  }
}

class _WizardStep {
  const _WizardStep({
    required this.title,
    required this.subtitle,
    required this.fields,
    required this.icon,
    this.pending = false,
    this.account = false,
  });

  final String title;
  final String subtitle;
  final List<String> fields;
  final IconData icon;
  final bool pending;

  /// The "Create your account" step handled by Supabase auth instead of the
  /// generic field list.
  final bool account;
}

class _UploadTile extends StatelessWidget {
  const _UploadTile({
    required this.label,
    required this.uploaded,
    required this.onTap,
  });

  final String label;
  final bool uploaded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Icon(
              uploaded ? Icons.check_circle_rounded : Icons.upload_file_rounded,
              color: uploaded ? AppColors.success : AppColors.muted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              uploaded ? 'Added' : 'Add file',
              style: TextStyle(
                color: uploaded ? AppColors.success : AppRole.customer.color,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MapPreview extends StatelessWidget {
  const _MapPreview({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: 150,
    margin: const EdgeInsets.only(bottom: 20, top: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFE8EFE8),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withValues(alpha: .14)),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(child: CustomPaint(painter: _MapLinesPainter())),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .1),
                blurRadius: 15,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(Icons.location_on_rounded, color: color, size: 27),
        ),
        const Positioned(
          right: 12,
          bottom: 12,
          child: Text(
            'Address location',
            style: TextStyle(fontSize: 10, color: AppColors.muted),
          ),
        ),
      ],
    ),
  );
}

class _MapLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-10, size.height * .73),
      Offset(size.width * .45, -10),
      road,
    );
    canvas.drawLine(
      Offset(size.width * .26, size.height + 10),
      Offset(size.width * .85, -10),
      road,
    );
    canvas.drawLine(
      Offset(size.width * .67, size.height + 10),
      Offset(size.width + 10, size.height * .37),
      road,
    );
    canvas.drawLine(
      Offset(-10, size.height * .34),
      Offset(size.width + 10, size.height * .57),
      road,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Reads the display name from Supabase user metadata (Google OAuth and the
/// signup `data` payload both land here).
String? _metaName(User? user) {
  final meta = user?.userMetadata;
  if (meta == null) return null;
  for (final key in ['display_name', 'name', 'full_name']) {
    final value = meta[key];
    if (value is String && value.isNotEmpty) return value;
  }
  return user?.email?.split('@').first;
}

/// Reads the avatar URL from Supabase user metadata.
String? _metaPhoto(User? user) {
  final meta = user?.userMetadata;
  if (meta == null) return null;
  for (final key in ['avatar_url', 'picture', 'photoURL']) {
    final value = meta[key];
    if (value is String && value.isNotEmpty) return value;
  }
  return null;
}

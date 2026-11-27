import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, OtpType, AuthException;

import '../../core/app_constants.dart';
import '../../core/app_state.dart';
import '../../core/auth/auth_service.dart';
import '../../shared/widgets.dart';

/// Professional email-verification screen.
///
/// Opened from the verification link Supabase sends after sign-up. It reads
/// the token_hash / type / email query params, auto-confirms the email
/// with Supabase Auth, then routes the customer to their destination.
enum _Status { verifying, verified, error }

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({
    required this.appState,
    required this.tokenHash,
    required this.type,
    required this.email,
    required this.next,
    super.key,
  });

  final AppState appState;
  final String tokenHash;
  final String type;
  final String email;
  final String next;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  _Status _status = _Status.verifying;
  String _message = 'Verifying your email\u2026';
  String? _error;

  bool get _supabaseReady => AuthService.available;

  @override
  void initState() {
    super.initState();
    _verify();
  }
  Future<void> _verify() async {
    if (!_supabaseReady) {
      setState(() {
        _status = _Status.error;
        _error = 'Supabase is not configured. Please contact support.';
        _message = 'Verification unavailable';
      });
      return;
    }
    if (widget.tokenHash.isEmpty) {
      setState(() {
        _status = _Status.error;
        _error = 'No verification token was provided in this link.';
        _message = 'Invalid verification link';
      });
      return;
    }
    try {
      await Supabase.instance.client.auth.verifyOTP(
        tokenHash: widget.tokenHash,
        type: OtpType.signup,
      );
      if (!mounted) return;
      setState(() {
        _status = _Status.verified;
        _message = 'Your email is verified';
      });
      widget.appState.restoreSession();
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = _Status.error;
        _error = describeAuthError(error);
        _message = 'Verification failed';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = _Status.error;
        _error = 'Unable to verify your email right now. Please try again.';
        _message = 'Verification failed';
      });
    }
  }

  Future<void> _resend() async {
    if (!_supabaseReady || widget.email.isEmpty) return;
    setState(() {
      _status = _Status.verifying;
      _message = 'Sending verification email\u2026';
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.resend(
        type: OtpType.signup,
        email: widget.email.trim(),
      );
      if (!mounted) return;
      setState(() {
        _message = 'Verification email sent again.';
        _status = _Status.error;
      });
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = describeAuthError(error);
        _message = 'Could not resend verification';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to resend the verification email right now.';
        _message = 'Could not resend verification';
      });
    }
  }

  void _continue() {
    final next = widget.next.isNotEmpty ? widget.next : '/app/home';
    context.go(next);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final verified = _status == _Status.verified;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Brand mark
                    FadeTransition(
                      opacity: _controller,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: .85, end: 1).animate(
                          CurvedAnimation(
                            parent: _controller,
                            curve: Curves.easeOutBack,
                          ),
                        ),
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: verified
                                ? AppColors.success.withValues(alpha: .12)
                                : AppColors.muted.withValues(alpha: .1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: verified
                                  ? AppColors.success.withValues(alpha: .3)
                                  : AppColors.line,
                            ),
                          ),
                          child: Icon(
                            verified
                                ? Icons.check_circle_rounded
                                : Icons.email_outlined,
                            size: 42,
                            color: verified
                                ? AppColors.success
                                : AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    FadeTransition(
                      opacity: _controller,
                      child: Text(
                        verified ? 'Email verified' : _message,
                        textAlign: TextAlign.center,
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FadeTransition(
                      opacity: _controller,
                      child: Text(
                        verified
                            ? 'You can now sign in and explore VIPsMart.'
                            : (_status == _Status.error
                                ? _error ?? _message
                                : _message),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 15,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    if (_status == _Status.verifying) ...[
                      FadeTransition(
                        opacity: _controller,
                        child: Column(
                          children: [
                            const SizedBox(
                              height: 40,
                              width: 40,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                valueColor: AlwaysStoppedAnimation(
                                  AppColors.emerald,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Please wait while we confirm your address.',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (_status == _Status.verified) ...[
                      FadeTransition(
                        opacity: _controller,
                        child: Column(
                          children: [
                            PrimaryButton(
                              label: 'Continue to app',
                              onPressed: _continue,
                              icon: Icons.arrow_forward_rounded,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(height: 14),
                            TextButton(
                              onPressed: () => context.go('/login'),
                              child: const Text(
                                'Already verified? Sign in',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      // Error state
                      FadeTransition(
                        opacity: _controller,
                        child: Column(
                          children: [
                            PrimaryButton(
                              label: 'Resend verification email',
                              onPressed: widget.email.isNotEmpty ? _resend : null,
                              icon: Icons.send_rounded,
                              color: AppColors.warning,
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () => context.go('/login'),
                              icon: const Icon(Icons.login_rounded, size: 18),
                              label: const Text('Go to sign in'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.muted,
                                side: BorderSide(color: AppColors.line),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Did not receive the email? Check your spam folder, '
                              'or make sure you entered the right address.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
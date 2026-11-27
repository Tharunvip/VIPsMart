import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;
import 'package:go_router/go_router.dart';

import '../../core/app_constants.dart';
import '../../core/app_state.dart';
import '../../core/auth/auth_service.dart';
import '../../core/config/app_config.dart';
import '../../shared/brand.dart';
import '../../shared/motion.dart';
import '../../shared/widgets.dart';

/// Mobile-number login for the local demo account flow.
class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.appState, super.key});

  final AppState appState;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _focusNode = FocusNode();
  bool _busy = false;
  bool _agreedToTerms = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  /// Normalises Indian mobile input to E.164 (+91XXXXXXXXXX).
  String get _normalizedPhone {
    var digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 13 && digits.startsWith('091')) {
      digits = digits.substring(3);
    }
    return '+91$digits';
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      _showMessage('Please accept the Terms of Service to continue.');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    try {
      final role =
          widget.appState.pendingRole ??
          widget.appState.role ??
          AppRole.customer;
      await widget.appState.startDemoPhoneSession(
        phone: _normalizedPhone,
        role: role,
      );
      if (!mounted) return;
      if (widget.appState.needsProfileSetup) {
        context.go('/register');
        return;
      }
      if (widget.appState.pendingRole != null) {
        await widget.appState.finishRegistration(
          displayName: widget.appState.userDisplayName,
          email: widget.appState.userEmail,
          photoUrl: widget.appState.userPhotoUrl,
          uid: widget.appState.userUid,
          address: widget.appState.userAddress,
          phone: _normalizedPhone,
        );
      }
      if (!mounted) return;
      if (role == AppRole.customer && !widget.appState.hasDeliveryLocation) {
        context.go('/location');
      } else {
        context.go('/app/home');
      }
    } catch (error) {
      _showMessage('Could not sign in: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final role =
        widget.appState.pendingRole ?? widget.appState.role ?? AppRole.customer;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, _) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.sizeOf(context).height - 60,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Form(
                    key: _formKey,
                    child: StaggeredEntrance(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Back',
                                onPressed: () => context.canPop()
                                    ? context.pop()
                                    : context.go('/role'),
                                icon: const Icon(Icons.arrow_back_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const Center(child: BrandMark(size: 72)),
                          const SizedBox(height: 24),
                          Text(
                            'Welcome to $appName',
                            textAlign: TextAlign.center,
                            style: text.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            role == AppRole.customer
                                ? 'Fresh groceries, meals and essentials — '
                                      'delivered from shops near you.'
                                : 'Sign in to manage your ${role.label.toLowerCase()} '
                                      'account.',
                            textAlign: TextAlign.center,
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.muted,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 32),
                          Text(
                            'Enter your mobile number',
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 58,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.line),
                                  color: AppColors.mint.withValues(alpha: .5),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.flag_rounded,
                                      size: 20,
                                      color: AppColors.success,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      '+91',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 18,
                                      color: AppColors.muted,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _phoneController,
                                  focusNode: _focusNode,
                                  keyboardType: TextInputType.phone,
                                  autofillHints: const [
                                    AutofillHints.telephoneNumber,
                                  ],
                                  maxLength: 10,
                                  enabled: !_busy,
                                  onFieldSubmitted: (_) => _continue(),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: .6,
                                  ),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    labelText: 'Mobile number',
                                    hintText: '98765 43210',
                                    prefixIcon: const Icon(
                                      Icons.phone_iphone_rounded,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  validator: (value) {
                                    final digits = (value ?? '').replaceAll(
                                      RegExp(r'\D'),
                                      '',
                                    );
                                    if (digits.length == 10 &&
                                            digits.startsWith('6') ||
                                        digits.length == 10 &&
                                            digits.startsWith('7') ||
                                        digits.length == 10 &&
                                            digits.startsWith('8') ||
                                        digits.length == 10 &&
                                            digits.startsWith('9')) {
                                      return null;
                                    }
                                    return 'Enter a valid 10-digit Indian mobile number';
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          PrimaryButton(
                            label: _busy ? 'Please wait…' : 'Continue',
                            onPressed: _busy ? null : _continue,
                            icon: _busy ? null : Icons.arrow_forward_rounded,
                            color: role.color,
                          ),
                          const SizedBox(height: 18),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(
                              () => _agreedToTerms = !_agreedToTerms,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: Checkbox(
                                      value: _agreedToTerms,
                                      onChanged: (value) => setState(
                                        () => _agreedToTerms = value ?? false,
                                      ),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(
                                        style: text.bodySmall?.copyWith(
                                          color: AppColors.muted,
                                          height: 1.4,
                                        ),
                                        children: const [
                                          TextSpan(
                                            text:
                                                'By continuing, you agree to our ',
                                          ),
                                          TextSpan(
                                            text: 'Terms of Service',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.success,
                                            ),
                                          ),
                                          TextSpan(text: ' and '),
                                          TextSpan(
                                            text: 'Privacy Policy',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.success,
                                            ),
                                          ),
                                          TextSpan(
                                            text:
                                                '. This demo stores your sign-in on this device only.',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Six-digit SMS code verification with a 60-second resend cooldown.
///
/// The code is generated and verified by Supabase Auth (MSG91 delivery);
/// this screen only collects and submits the six digits the customer typed.
class OtpScreen extends StatefulWidget {
  const OtpScreen({required this.appState, required this.phone, super.key});

  final AppState appState;
  final String phone;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const _resendSeconds = 60;
  static const _otpLength = 6;

  final _authService = AuthService();
  final _controllers = List<TextEditingController>.generate(
    _otpLength,
    (_) => TextEditingController(),
  );
  final _focusNodes = List<FocusNode>.generate(_otpLength, (_) => FocusNode());
  final List<bool> _filled = List.filled(_otpLength, false);

  Timer? _resendTimer;
  int _secondsLeft = _resendSeconds;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startResendCooldown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes.first.requestFocus();
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _secondsLeft = _resendSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft = _secondsLeft - 1);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  String get _code => _controllers.map((c) => c.text).join();

  bool get _supabaseReady => AuthService.available;

  void _onChanged(int index, String value) {
    // A paste of the whole code lands in one field — spread it out.
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      var cursor = index;
      for (final char in digits.characters) {
        if (cursor >= _otpLength) break;
        _controllers[cursor].text = char;
        cursor++;
      }
      setState(_syncFilled);
      final target = (index + digits.length).clamp(0, _otpLength - 1);
      _focusNodes[target].requestFocus();
      if (_code.length == _otpLength) _verify();
      return;
    }
    _controllers[index].text = digits;
    setState(_syncFilled);
    _error = null;
    if (digits.isNotEmpty && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }
  }

  void _onBackspace(int index) {
    if (_controllers[index].text.isEmpty && index > 0) {
      _controllers[index - 1].clear();
      setState(_syncFilled);
      _focusNodes[index - 1].requestFocus();
    }
  }

  void _syncFilled() {
    for (var i = 0; i < _otpLength; i++) {
      _filled[i] = _controllers[i].text.isNotEmpty;
    }
  }

  Future<void> _sendOtp() async {
    if (!_supabaseReady && !AppConfig.demoPhoneAuthEnabled) {
      _showMessage('Sign-in is unavailable until Supabase is configured.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!AppConfig.demoPhoneAuthEnabled) {
        await _authService.sendPhoneOtp(phone: widget.phone);
      }
      if (!mounted) return;
      _showMessage(
        AppConfig.demoPhoneAuthEnabled
            ? 'Demo OTP: ${AppConfig.demoPhoneOtp}'
            : 'A new code is on its way to $_maskedPhone.',
      );
      _startResendCooldown();
    } catch (error) {
      setState(() => _error = describeAuthError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _maskedPhone {
    final digits = widget.phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return widget.phone;
    final tail = digits.substring(digits.length - 4);
    return '+91 •••••${tail.substring(tail.length - 4)}';
  }

  Future<void> _verify() async {
    final code = _code;
    if (code.length < _otpLength) {
      setState(() => _error = 'Enter all $_otpLength digits of the code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (AppConfig.demoPhoneAuthEnabled) {
        if (code != AppConfig.demoPhoneOtp) {
          setState(() {
            _error = 'That demo code is incorrect. Try again.';
            _busy = false;
          });
          return;
        }
        await widget.appState.startDemoPhoneSession(
          phone: widget.phone,
          role:
              widget.appState.pendingRole ??
              widget.appState.role ??
              AppRole.customer,
        );
        await _completeSignIn();
        return;
      }
      final response = await _authService.verifyPhoneOtp(
        phone: widget.phone,
        token: code,
      );
      await _completeSignIn(response.user);
    } catch (error) {
      setState(() {
        _error = describeAuthError(error);
        _busy = false;
      });
      // A wrong or expired code should leave the fields ready for a retry.
      for (final node in _focusNodes) {
        node.unfocus();
      }
    }
  }

  Future<void> _completeSignIn([User? user]) async {
    if (user != null) {
      widget.appState.setUser(uid: user.id);
      widget.appState.userPhone = widget.phone;
      try {
        await _authService.upsertUser(
          user: user,
          role: widget.appState.role?.name,
          registeredRoles: widget.appState.registeredRoles
              .map((role) => role.name)
              .toSet(),
          displayName: widget.appState.userDisplayName,
        );
      } catch (_) {
        // profiles policies may not be set up yet; the auth session stands.
      }
    }
    widget.appState.restoreSession();
    if (!mounted) return;

    final role =
        widget.appState.pendingRole ?? widget.appState.role ?? AppRole.customer;
    // New device or incomplete profile: finish the role registration first.
    if (widget.appState.needsProfileSetup) {
      if (widget.appState.pendingRole == null) {
        widget.appState.beginRegistration(role);
      }
      context.go('/register');
      return;
    }
    if (widget.appState.pendingRole != null) {
      await widget.appState.finishRegistration(
        displayName: widget.appState.userDisplayName,
        email: widget.appState.userEmail,
        photoUrl: widget.appState.userPhotoUrl,
        uid: widget.appState.userUid,
        phone: widget.phone,
      );
    }
    if (!mounted) return;
    // Customer flow continues at location selection; shop partners go to
    // their dashboard directly.
    if (widget.appState.role == AppRole.customer &&
        !widget.appState.hasDeliveryLocation) {
      context.go('/location');
      return;
    }
    context.go('/app/home');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final role =
        widget.appState.pendingRole ?? widget.appState.role ?? AppRole.customer;
    final canResend = _secondsLeft <= 0 && !_busy;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Verify your number'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: StaggeredEntrance(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.mint,
                        ),
                        child: const Icon(
                          Icons.sms_rounded,
                          size: 34,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Enter the 6-digit code',
                      textAlign: TextAlign.center,
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppConfig.demoPhoneAuthEnabled
                          ? 'Demo mode — use ${AppConfig.demoPhoneOtp} to continue.'
                          : 'We sent a code by SMS to $_maskedPhone.',
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                    TextButton(
                      onPressed: _busy ? null : () => context.go('/login'),
                      child: const Text('Change mobile number'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(_otpLength, (index) {
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: index == 0 ? 0 : 5,
                              right: index == _otpLength - 1 ? 0 : 5,
                            ),
                            child: _OtpField(
                              controller: _controllers[index],
                              focusNode: _focusNodes[index],
                              filled: _filled[index],
                              enabled: !_busy,
                              hasError: _error != null,
                              onChanged: (value) => _onChanged(index, value),
                              onBackspace: () => _onBackspace(index),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 22),
                    PrimaryButton(
                      label: _busy ? 'Verifying…' : 'Verify & continue',
                      onPressed: _busy ? null : _verify,
                      icon: _busy ? null : Icons.verified_rounded,
                      color: role.color,
                    ),
                    const SizedBox(height: 14),
                    if (canResend)
                      TextButton.icon(
                        onPressed: _busy ? null : _sendOtp,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Resend code'),
                      )
                    else
                      Text(
                        'Resend code in 0:${_secondsLeft.toString().padLeft(2, '0')}',
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      'Codes expire after 5 minutes. Didn’t get one? '
                      'Check your signal and resend.',
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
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

class _OtpField extends StatelessWidget {
  const _OtpField({
    required this.controller,
    required this.focusNode,
    required this.filled,
    required this.enabled,
    required this.hasError,
    required this.onChanged,
    required this.onBackspace,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool filled;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? AppColors.error
        : filled
        ? AppColors.success
        : AppColors.line;
    return KeyboardListener(
      focusNode: FocusNode(skipTraversal: true),
      onKeyEvent: (event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            controller.text.isEmpty) {
          onBackspace();
        }
      },
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 6,
        // Full width so a pasted 6-digit code lands in the focused field and
        // is spread across the row by onChanged.
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          height: 1.1,
        ),
        decoration: InputDecoration(
          counterText: '',
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 4,
          ),
          filled: true,
          fillColor: filled
              ? AppColors.mint.withValues(alpha: .6)
              : Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.success, width: 1.6),
          ),
        ),
      ),
    );
  }
}

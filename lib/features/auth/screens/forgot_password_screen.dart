import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/auth_api.dart';
import '../../../core/di/injection.dart';
import '../../../core/theme/app_theme.dart';
import 'login_screen.dart' show AuthBg;

/// Step 1: enter email  →  Step 2: enter 6-digit code + new password.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl  = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _pass2Ctrl = TextEditingController();

  bool _codeSent = false;
  bool _loading  = false;
  bool _obscure  = true;

  int    _cooldown = 0;
  Timer? _timer;

  AuthApi get _api => getIt<AuthApi>();

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _passCtrl.dispose();
    _pass2Ctrl.dispose();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _snack(String msg, {bool error = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppTheme.danger : const Color(0xFF1FA971),
    ));
  }

  String _errMsg(Object e) {
    if (e is DioException) {
      final raw = e.error;
      if (raw is String && raw.isNotEmpty) {
        return raw.split('|code:').first; // strip "|code:xxx" suffix
      }
      return e.message ?? 'Something went wrong';
    }
    return 'Something went wrong';
  }

  bool _validEmail(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _sendCode() async {
    final email = _emailCtrl.text.trim();
    if (!_validEmail(email)) {
      _snack('Please enter a valid email');
      return;
    }
    setState(() => _loading = true);
    try {
      await _api.forgotPassword(email);
      if (!mounted) return;
      setState(() => _codeSent = true);
      _startCooldown();
      _snack('If this email exists, a code has been sent.', error: false);
    } catch (e) {
      _snack(_errMsg(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (_cooldown > 0 || _loading) return;
    await _sendCode();
  }

  Future<void> _reset() async {
    final code = _codeCtrl.text.trim();
    final p1   = _passCtrl.text;
    final p2   = _pass2Ctrl.text;

    if (code.length != 6) {
      _snack('Enter the 6-digit code from your email');
      return;
    }
    if (p1.length < 8) {
      _snack('Password must be at least 8 characters');
      return;
    }
    if (p1 != p2) {
      _snack('Passwords do not match');
      return;
    }

    setState(() => _loading = true);
    try {
      await _api.resetPassword(
        email:    _emailCtrl.text.trim(),
        code:     code,
        password: p1,
      );
      if (!mounted) return;
      _snack('Password updated. Please log in.', error: false);
      context.go('/auth');
    } catch (e) {
      _snack(_errMsg(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  InputDecoration _dec(String label, IconData icon, {Widget? suffix}) {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white54),
      prefixIcon: Icon(icon, color: const Color(0xFF00C6FF), size: 20),
      suffixIcon: suffix,
      counterText: '',
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      enabledBorder: border(const Color(0xFF342050), 1),
      focusedBorder: border(const Color(0xFFFF1493), 1.5),
    );
  }

  Widget _gradientButton({
    required String text,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF315CFF), Color(0xFFFF1493)],
          ),
          borderRadius: BorderRadius.circular(15),
        ),
        child: ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _stepEmail() {
    return Column(
      key: const ValueKey('step-email'),
      children: [
        const Text(
          "Enter the email you used to sign up. We'll send you a 6-digit code to reset your password.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          style: const TextStyle(color: Colors.white),
          decoration: _dec('Email', Icons.email_outlined),
          onSubmitted: (_) => _loading ? null : _sendCode(),
        ),
        const SizedBox(height: 22),
        _gradientButton(
          text: 'Send code',
          onTap: _loading ? null : _sendCode,
        ),
      ],
    );
  }

  Widget _stepReset() {
    return Column(
      key: const ValueKey('step-reset'),
      children: [
        Text(
          'We sent a 6-digit code to\n${_emailCtrl.text.trim()}',
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Colors.white60, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _codeCtrl,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(
              color: Colors.white, letterSpacing: 6, fontSize: 18),
          decoration: _dec('6-digit code', Icons.pin_outlined),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _passCtrl,
          obscureText: _obscure,
          style: const TextStyle(color: Colors.white),
          decoration: _dec(
            'New password',
            Icons.lock_outline,
            suffix: IconButton(
              icon: Icon(
                _obscure ? Icons.visibility_off : Icons.visibility,
                color: Colors.white54,
                size: 20,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _pass2Ctrl,
          obscureText: _obscure,
          style: const TextStyle(color: Colors.white),
          decoration: _dec('Confirm new password', Icons.lock_reset),
          onSubmitted: (_) => _loading ? null : _reset(),
        ),
        const SizedBox(height: 22),
        _gradientButton(
          text: 'Reset password',
          onTap: _loading ? null : _reset,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _cooldown > 0 ? null : _resend,
          child: Text(
            _cooldown > 0 ? 'Resend code in ${_cooldown}s' : 'Resend code',
            style: TextStyle(
              color: _cooldown > 0 ? Colors.white38 : const Color(0xFF00C6FF),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        TextButton(
          onPressed: _loading
              ? null
              : () => setState(() {
                    _codeSent = false;
                    _codeCtrl.clear();
                  }),
          child: const Text(
            'Use a different email',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF092C35),
      body: Stack(children: [
        const AuthBg(),
        SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white),
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go('/auth'),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.gold, AppTheme.purple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.gold.withOpacity(0.35),
                            blurRadius: 24,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.lock_reset_rounded,
                          color: Colors.white, size: 40),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Forgot password?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: _codeSent ? _stepReset() : _stepEmail(),
                    ),
                    const SizedBox(height: 32),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

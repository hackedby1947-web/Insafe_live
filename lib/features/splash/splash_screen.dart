import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../auth/bloc/auth_bloc.dart';
import '../chat/bloc/chat_bloc.dart';
import '../../core/services/app_version_service.dart';
import '../../core/di/injection.dart';
import '../../core/router/app_router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late AnimationController _textCtrl;
  late AnimationController _glowCtrl;
  late AnimationController _ringCtrl;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<Offset>  _textSlide;
  late Animation<double> _glowRadius;

  @override
  void initState() {
    super.initState();

    _logoCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 700),
    );
    _textCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 400),
    );
    _glowCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _ringCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();

    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoCtrl,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textCtrl, curve: Curves.easeIn),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic));
    _glowRadius = Tween<double>(begin: 55.0, end: 90.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );

    _run();
  }

  /// FAST SPLASH: navigation waits only for the longer of (a) the ~0.8 s
  /// intro and (b) the login check (max 4 s, instant with a cached user).
  /// The version check (max 3 s) runs in parallel and no longer holds the
  /// splash — see below.
  Future<void> _run() async {
    _playIntro(); // not awaited

    final authBloc = context.read<AuthBloc>();

    final Future<AuthState> authDone =
        (authBloc.state is AuthAuthenticated || authBloc.state is AuthUnauthenticated)
            ? Future.value(authBloc.state)
            : authBloc.stream
                .firstWhere((s) => s is AuthAuthenticated || s is AuthUnauthenticated)
                .timeout(const Duration(seconds: 4), onTimeout: () => AuthUnauthenticated());

    final Future<AppVersionResult> versionDone = AppVersionService(client: getIt())
        .check()
        .timeout(const Duration(seconds: 3), onTimeout: () => AppVersionResult.ok())
        .catchError((_) => AppVersionResult.ok());

    // FASTER: the splash no longer waits for the version check (a network
    // call, up to 3 s). It waits only for the intro (~0.8 s) and the login
    // check, which is instant for returning users (cached user).
    AppVersionResult? versionResult;
    versionDone.then((r) => versionResult = r);

    await Future.wait<dynamic>([
      Future.delayed(_introDuration),
      authDone,
    ]);
    if (!mounted) return;

    // Version check already back → handle it here, exactly as before
    // (a force update / maintenance keeps the user on the splash).
    final early = versionResult;
    if (early != null) {
      try {
        if (early.needsAction) {
          final canProceed = await handleVersionCheck(context, early);
          if (!canProceed || !mounted) return;
        }
      } catch (_) {
        // Version check failed — allow app to proceed normally
      }
      if (!mounted) return;
      _goNext(authBloc);
      return;
    }

    // Still pending → open the app now and show the same update /
    // maintenance dialog on top as soon as the answer arrives. Its dialogs
    // are non-dismissible for force update / maintenance, so those still
    // block the app.
    _goNext(authBloc);
    try {
      final lateResult = await versionDone;
      if (!lateResult.needsAction) return;
      final ctx = AppRouter.navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) await handleVersionCheck(ctx, lateResult);
    } catch (_) {}
  }

  void _goNext(AuthBloc authBloc) {
    final state = authBloc.state;
    if (state is AuthAuthenticated) {
      try {
        context.read<ChatBloc>().add(FetchUnreadCountEvent());
      } catch (_) {}
      context.go('/home');
    } else {
      context.go('/auth');
    }
  }

  /// Same intro, slightly tighter: the text fades in while the logo finishes
  /// (was: after it), so the intro ends at ~0.8 s instead of ~1.2 s.
  static const _introDuration = Duration(milliseconds: 800);

  Future<void> _playIntro() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _textCtrl.forward();
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _glowCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07050D),
      body: Stack(
        children: [
          // Base radial gradient
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.3),
                radius: 1.5,
                colors: [Color(0xFF1C0E38), Color(0xFF07050D)],
              ),
            ),
          ),

          // Ambient glow blobs for premium depth
          const _AmbientGlow(),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo with rotating gradient ring + breathing glow
                AnimatedBuilder(
                  animation: _logoCtrl,
                  builder:   (_, __) => AnimatedBuilder(
                    animation: Listenable.merge([_glowCtrl, _ringCtrl]),
                    builder:   (_, __) => Transform.scale(
                      scale: _logoScale.value,
                      child: Opacity(
                        opacity: _logoOpacity.value,
                        child: SizedBox(
                          width:  220,
                          height: 220,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Soft breathing glow behind everything
                              Container(
                                width:  _glowRadius.value * 2,
                                height: _glowRadius.value * 2,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF8B5CF6)
                                          .withOpacity(0.35),
                                      blurRadius:  _glowRadius.value,
                                      spreadRadius: _glowRadius.value / 4,
                                    ),
                                  ],
                                ),
                              ),
                              // Rotating gradient ring
                              Transform.rotate(
                                angle: _ringCtrl.value * 2 * math.pi,
                                child: CustomPaint(
                                  size:    const Size(176, 176),
                                  painter: _GradientRingPainter(),
                                ),
                              ),
                              // Logo mark
                              Container(
                                width:  148,
                                height: 148,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF0C0818),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.5),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(22),
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 36),

                // Wordmark
                SlideTransition(
                  position: _textSlide,
                  child: FadeTransition(
                    opacity: _textOpacity,
                    child: Column(
                      children: [
                        ShaderMask(
                          shaderCallback: (b) => const LinearGradient(
                            colors: [
                              Color(0xFF8B5CF6),
                              Color(0xFFEC4899),
                              Color(0xFFF59E0B),
                            ],
                          ).createShader(b),
                          child: const Text(
                            'INSAFE',
                            style: TextStyle(
                              fontFamily:    'Georgia',
                              fontSize:      34,
                              fontWeight:    FontWeight.w900,
                              letterSpacing: 13,
                              color:         Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width:  36,
                              height: 1,
                              color: const Color(0xFF8B5CF6).withOpacity(0.5),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width:  7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFF59E0B)
                                        .withOpacity(0.7),
                                    blurRadius:  10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'LIVE',
                              style: TextStyle(
                                fontSize:      20,
                                fontWeight:    FontWeight.w300,
                                letterSpacing: 15,
                                color: Colors.white.withOpacity(0.72),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width:  36,
                              height: 1,
                              color: const Color(0xFFF59E0B).withOpacity(0.5),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 64),

                // Progress indicator
                FadeTransition(
                  opacity: _textOpacity,
                  child: SizedBox(
                    width:  130,
                    height: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        backgroundColor: Colors.white.withOpacity(0.08),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFFEC4899),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            bottom: 40,
            left:   0,
            right:  0,
            child: FadeTransition(
              opacity: _textOpacity,
              child: Text(
                'v1.0.0',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color:         Colors.white.withOpacity(0.28),
                  fontSize:      12,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Ambient background glow ─────────────────────────────────────────────────

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox.expand(
        child: Stack(
          children: [
            Positioned(
              top:   -90,
              right: -60,
              child: _blob(240, const Color(0xFF7C3AED), 0.28),
            ),
            Positioned(
              bottom: -60,
              left:   -70,
              child: _blob(220, const Color(0xFFEC4899), 0.18),
            ),
            Positioned(
              top:   200,
              left:  -50,
              child: _blob(160, const Color(0xFFF59E0B), 0.10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _blob(double size, Color color, double opacity) {
    return Container(
      width:  size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(opacity), color.withOpacity(0)],
        ),
      ),
    );
  }
}

// ── Rotating gradient ring painter ──────────────────────────────────────────

class _GradientRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;
    final rect   = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF7C3AED),
          Color(0xFFEC4899),
          Color(0xFFF59E0B),
          Color(0x007C3AED),
        ],
        stops: [0.0, 0.4, 0.75, 1.0],
      ).createShader(rect)
      ..style       = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap   = StrokeCap.round;

    canvas.drawArc(rect, 0, 2 * math.pi * 0.82, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

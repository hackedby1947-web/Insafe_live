import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/auth_bloc.dart';
import '../../../core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _fade;
  late Animation<Offset>   _slide;

  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 700));
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose(); _emailCtrl.dispose(); _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (ctx, state) {
        if (state is AuthAuthenticated) ctx.go('/home');
        if (state is AuthError) {
          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
            content: Text(state.message),
            backgroundColor: AppTheme.danger,
          ));
        }
      },
      child: Scaffold(
        // backgroundColor: const Color(0xFF05030D),
        backgroundColor: const Color(0xFF092C35),
        body: Stack(children: [
          const AuthBg(),
          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(children: [
                    const SizedBox(height: 56),

                    // Logo
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.gold, AppTheme.purple],
                          begin: Alignment.topLeft,
                          end:   Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color:      AppTheme.gold.withOpacity(0.35),
                            blurRadius: 24,
                            offset:     const Offset(0, 8),
                          ),
                        ],
                      ),
                      // child: const Center(
                      //   child: Text('👑',
                      //       style: TextStyle(fontSize: 38)),
                      // ),
                      child: Center(
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 80,
                          height: 80,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xFFE8E8E8), // Silver
                          Color(0xFFFFFFFF), // White
                          Color(0xFFBDBDBD), // Metallic
                          Color(0xFFFF4D8D), // Pink
                          Color(0xFFFF7A00), // Orange
                          Color(0xFFFFD700), // Gold
                        ],
                      ).createShader(bounds),
                      blendMode: BlendMode.srcIn,
                      child: const Text(
                        'Insafe Live',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.8,
                          height: 1.0,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text('Extreme-level Live Experience',
                        style: TextStyle(
                            color: Color(0xFF6A5F80), fontSize: 14)),
                    const SizedBox(height: 44),

                    // Email field
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Email address',
                        hintStyle: const TextStyle(
                          color: Color(0xFF817A95),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        prefixIcon: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [
                              Color(0xFF00C6FF),
                              Color(0xFF8B3DFF),
                              Color(0xFFFF1493),
                            ],
                          ).createShader(bounds),
                          blendMode: BlendMode.srcIn,
                          child: const Icon(
                            Icons.email_outlined,
                            size: 21,
                            color: Colors.white,
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF120D22),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(
                            color: Color(0xFF342050),
                            width: 1,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(
                            color: Color(0xFF342050),
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(
                            color: Color(0xFF8B3DFF),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

// Password field
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Password',
                        hintStyle: const TextStyle(
                          color: Color(0xFF817A95),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),

                        // Lock icon
                        prefixIcon: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [
                              Color(0xFF315CFF),
                              Color(0xFF9C27FF),
                              Color(0xFFFF1493),
                            ],
                          ).createShader(bounds),
                          blendMode: BlendMode.srcIn,
                          child: const Icon(
                            Icons.lock_outline,
                            size: 21,
                            color: Colors.white,
                          ),
                        ),

                        // Visibility icon
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: const Color(0xFFFFA500),
                            size: 21,
                          ),
                          onPressed: () {
                            setState(() => _obscure = !_obscure);
                          },
                        ),

                        filled: true,
                        fillColor: const Color(0xFF120D22),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(
                            color: Color(0xFF342050),
                            width: 1,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(
                            color: Color(0xFF342050),
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(
                            color: Color(0xFFFF1493),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),

// Forgot password
                    Align(
                      alignment: Alignment.centerRight,
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [
                            Color(0xFFFFD700),
                            Color(0xFFFF8A00),
                            Color(0xFFFF1493),
                          ],
                        ).createShader(bounds),
                        blendMode: BlendMode.srcIn,
                        child: TextButton(
                          onPressed: () => context.push('/forgot-password'),
                          child: const Text(
                            'Forgot password?',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

// Login button
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (_, s) => SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                Color(0xFF315CFF),
                                Color(0xFF8B3DFF),
                                Color(0xFFFF1493),
                                Color(0xFFFF6A00),
                                Color(0xFFFFD700),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x558B3DFF),
                                blurRadius: 16,
                                spreadRadius: 1,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: s is AuthLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shadowColor: Colors.transparent,
                              disabledBackgroundColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: s is AuthLoading
                                ? const SizedBox(
                              width: 21,
                              height: 21,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.2,
                              ),
                            )
                                : const Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),


                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Color(0xFF342050),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            'OR CONTINUE WITH',
                            style: TextStyle(
                              color: Color(0xFF8E82A5),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),

                        Expanded(
                          child: Container(
                            height: 1,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF342050),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Google
                    _GoogleButton(
                        onTap: () => context.read<AuthBloc>()
                            .add(GoogleLoginEvent())),
                    const SizedBox(height: 32),




                    // Register
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Don't have an account?",
                          style: TextStyle(
                            color: Color(0xFF6A5F80),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                        const SizedBox(width: 5),

                        TextButton(
                          onPressed: () => context.push('/register'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                Color(0xFFFFD700),
                                Color(0xFFFF8A00),
                                Color(0xFFFF1493),
                              ],
                            ).createShader(bounds),
                            blendMode: BlendMode.srcIn,
                            child: const Text(
                              'Register',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  void _submit() {
    if (_emailCtrl.text.isEmpty || _passCtrl.text.isEmpty) return;
    context.read<AuthBloc>().add(LoginEvent(
      email:    _emailCtrl.text.trim(),
      password: _passCtrl.text,
    ));
  }
}

// ── Auth background ───────────────────────────────────────────────────────────

class AuthBg extends StatelessWidget {
  const AuthBg({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: MediaQuery.of(context).size,
      painter: _AuthBgPainter(),
    );
  }
}

class _AuthBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // ─────────────────────────────────────────────
    // Base dark background
    // ─────────────────────────────────────────────
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF05030D),
          Color(0xFF090517),
          Color(0xFF0D0620),
          Color(0xFF05030D),
        ],
        stops: [
          0.0,
          0.35,
          0.70,
          1.0,
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      bgPaint,
    );

    // ─────────────────────────────────────────────
    // BLUE GLOW — Top Right
    // ─────────────────────────────────────────────
    final blueGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00C6FF).withOpacity(0.18),
          const Color(0xFF315CFF).withOpacity(0.09),
          Colors.transparent,
        ],
        stops: const [
          0.0,
          0.38,
          1.0,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.95, size.height * 0.08),
          radius: 260,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.95, size.height * 0.08),
      260,
      blueGlow,
    );

    // ─────────────────────────────────────────────
    // PURPLE GLOW — Left Middle
    // ─────────────────────────────────────────────
    final purpleGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF8B3DFF).withOpacity(0.20),
          const Color(0xFF6C2BFF).withOpacity(0.09),
          Colors.transparent,
        ],
        stops: const [
          0.0,
          0.42,
          1.0,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(-40, size.height * 0.40),
          radius: 280,
        ),
      );

    canvas.drawCircle(
      Offset(-40, size.height * 0.40),
      280,
      purpleGlow,
    );

    // ─────────────────────────────────────────────
    // PINK GLOW — Bottom Right
    // ─────────────────────────────────────────────
    final pinkGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFF1493).withOpacity(0.15),
          const Color(0xFFFF4D8D).withOpacity(0.07),
          Colors.transparent,
        ],
        stops: const [
          0.0,
          0.40,
          1.0,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.95, size.height * 0.85),
          radius: 300,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.95, size.height * 0.85),
      300,
      pinkGlow,
    );

    // ─────────────────────────────────────────────
    // GOLD GLOW — Bottom Left
    // ─────────────────────────────────────────────
    final goldGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFD700).withOpacity(0.12),
          const Color(0xFFFF8A00).withOpacity(0.05),
          Colors.transparent,
        ],
        stops: const [
          0.0,
          0.40,
          1.0,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.05, size.height * 0.90),
          radius: 250,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.05, size.height * 0.90),
      250,
      goldGlow,
    );

    // ─────────────────────────────────────────────
    // CENTER SOFT PURPLE LIGHT
    // ─────────────────────────────────────────────
    final centerGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF9C27FF).withOpacity(0.055),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.50, size.height * 0.38),
          radius: 330,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.38),
      330,
      centerGlow,
    );

    // ─────────────────────────────────────────────
    // SUBTLE DIAGONAL NEON STREAK
    // ─────────────────────────────────────────────
    final streakPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Colors.transparent,
          Color(0x148B3DFF),
          Color(0x12FF1493),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromLTWH(
          0,
          size.height * 0.25,
          size.width,
          2,
        ),
      )
      ..strokeWidth = 1;

    final path = Path()
      ..moveTo(
        -size.width * 0.2,
        size.height * 0.68,
      )
      ..lineTo(
        size.width * 1.2,
        size.height * 0.30,
      );

    canvas.drawPath(path, streakPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// class AuthBg extends StatelessWidget {
//   const AuthBg({super.key});
//   @override
//   Widget build(BuildContext context) =>
//       CustomPaint(size: MediaQuery.of(context).size, painter: _AuthBgPainter());
// }
//
// class _AuthBgPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final p = Paint()..style = PaintingStyle.fill;
//     p.color = AppTheme.gold.withOpacity(0.07);
//     canvas.drawCircle(Offset(size.width * 0.9, -40), 180, p);
//     p.color = AppTheme.purple.withOpacity(0.08);
//     canvas.drawCircle(Offset(-40, size.height * 0.3), 150, p);
//     p.color = AppTheme.purpleLight.withOpacity(0.05);
//     canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.9), 200, p);
//   }
//   @override bool shouldRepaint(_) => false;
// }

// ── Google Button ─────────────────────────────────────────────────────────────

class _GoogleButton extends StatelessWidget {
  final VoidCallback onTap;
  const _GoogleButton({required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      decoration: BoxDecoration(
        color:        AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.surface2),
      ),
      // child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      //   Icon(Icons.g_mobiledata_rounded, color: Colors.white, size: 24),
      //   SizedBox(width: 12),
      //   Text('Continue with Google',
      //       style: TextStyle(
      //         color:      Colors.white,
      //         fontSize:   15,
      //         fontWeight: FontWeight.w600,
      //       )),
      // ]),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: Text(
                'G',
                style: TextStyle(
                  color: Color(0xFF4285F4),
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          const Text(
            'Continue with Google',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    ),
  );
}

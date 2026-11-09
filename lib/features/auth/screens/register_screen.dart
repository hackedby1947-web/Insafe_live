// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:go_router/go_router.dart';
//
// import '../bloc/auth_bloc.dart';
// import 'login_screen.dart' show AuthBg;
//
// class RegisterScreen extends StatefulWidget {
//   const RegisterScreen({super.key});
//
//   @override
//   State<RegisterScreen> createState() => _RegisterScreenState();
// }
//
// class _RegisterScreenState extends State<RegisterScreen> {
//   final _usernameCtrl = TextEditingController();
//   final _emailCtrl    = TextEditingController();
//   final _passCtrl     = TextEditingController();
//   bool _obscure = true;
//   bool _agreed  = false;
//
//   @override
//   void dispose() {
//     _usernameCtrl.dispose();
//     _emailCtrl.dispose();
//     _passCtrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return BlocListener<AuthBloc, AuthState>(
//       listener: (ctx, state) {
//         if (state is AuthAuthenticated) ctx.go('/home');
//         if (state is AuthError) {
//           ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
//             content:         Text(state.message),
//             backgroundColor: const Color(0xFFE74C3C),
//           ));
//         }
//       },
//       child: Scaffold(
//         backgroundColor: const Color(0xFF0F0A1A),
//         body: Stack(
//           children: [
//             const AuthBg(),
//             SafeArea(
//               child: SingleChildScrollView(
//                 padding: const EdgeInsets.symmetric(horizontal: 28),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const SizedBox(height: 20),
//                     IconButton(
//                       icon: const Icon(Icons.arrow_back_ios,
//                           color: Colors.white70),
//                       onPressed: () => context.pop(),
//                     ),
//                     const SizedBox(height: 16),
//                     const Text(
//                       'Create Account',
//                       style: TextStyle(
//                         color:      Colors.white,
//                         fontSize:   28,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     const Text(
//                       'Join the King Live Pro community',
//                       style: TextStyle(
//                         color:   Color(0xFF9B59B6),
//                         fontSize: 14,
//                       ),
//                     ),
//                     const SizedBox(height: 32),
//                     _field(
//                       controller: _usernameCtrl,
//                       label:      'Username',
//                       hint:       'Choose a unique username',
//                       icon:       Icons.person_outline,
//                     ),
//                     const SizedBox(height: 14),
//                     _field(
//                       controller:   _emailCtrl,
//                       label:        'Email',
//                       icon:         Icons.email_outlined,
//                       keyboardType: TextInputType.emailAddress,
//                     ),
//                     const SizedBox(height: 14),
//                     TextField(
//                       controller:  _passCtrl,
//                       obscureText: _obscure,
//                       style: const TextStyle(color: Colors.white),
//                       decoration: InputDecoration(
//                         labelText: 'Password',
//                         prefixIcon: const Icon(
//                           Icons.lock_outline,
//                           color: Color(0xFF9B59B6),
//                         ),
//                         suffixIcon: IconButton(
//                           icon: Icon(
//                             _obscure
//                                 ? Icons.visibility_off_outlined
//                                 : Icons.visibility_outlined,
//                             color: Colors.white38,
//                           ),
//                           onPressed: () =>
//                               setState(() => _obscure = !_obscure),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: 20),
//                     Row(
//                       children: [
//                         Checkbox(
//                           value:    _agreed,
//                           onChanged: (v) => setState(() => _agreed = v!),
//                           fillColor: WidgetStateProperty.resolveWith((s) =>
//                               s.contains(WidgetState.selected)
//                                   ? const Color(0xFFFFD700)
//                                   : Colors.white24),
//                         ),
//                         Expanded(
//                           child: RichText(
//                             text: const TextSpan(
//                               style: TextStyle(
//                                   color: Colors.white54, fontSize: 12),
//                               children: [
//                                 TextSpan(text: 'I agree to the '),
//                                 TextSpan(
//                                   text:  'Terms of Service',
//                                   style: TextStyle(color: Color(0xFFFFD700)),
//                                 ),
//                                 TextSpan(text: ' and '),
//                                 TextSpan(
//                                   text:  'Privacy Policy',
//                                   style: TextStyle(color: Color(0xFFFFD700)),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 24),
//                     BlocBuilder<AuthBloc, AuthState>(
//                       builder: (_, s) => SizedBox(
//                         width: double.infinity,
//                         child: ElevatedButton(
//                           onPressed:
//                               (s is AuthLoading || !_agreed) ? null : _submit,
//                           child: s is AuthLoading
//                               ? const SizedBox(
//                                   height: 20,
//                                   width:  20,
//                                   child:  CircularProgressIndicator(
//                                     color:       Colors.black,
//                                     strokeWidth: 2,
//                                   ),
//                                 )
//                               : const Text(
//                                   'Create Account',
//                                   style: TextStyle(
//                                     fontSize:   16,
//                                     fontWeight: FontWeight.bold,
//                                   ),
//                                 ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Text(
//                           'Already have an account? ',
//                           style: TextStyle(color: Colors.white54),
//                         ),
//                         GestureDetector(
//                           onTap: () => context.pop(),
//                           child: const Text(
//                             'Login',
//                             style: TextStyle(
//                               color:      Color(0xFFFFD700),
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 40),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _field({
//     required TextEditingController controller,
//     required String label,
//     required IconData icon,
//     String? hint,
//     TextInputType? keyboardType,
//   }) =>
//       TextField(
//         controller:   controller,
//         keyboardType: keyboardType,
//         style:        const TextStyle(color: Colors.white),
//         decoration:   InputDecoration(
//           labelText: label,
//           hintText:  hint,
//           prefixIcon: Icon(icon, color: const Color(0xFF9B59B6)),
//         ),
//       );
//
//   void _submit() {
//     if (_usernameCtrl.text.isEmpty ||
//         _emailCtrl.text.isEmpty ||
//         _passCtrl.text.isEmpty) return;
//
//     context.read<AuthBloc>().add(RegisterEvent(
//           username: _usernameCtrl.text.trim(),
//           email:    _emailCtrl.text.trim(),
//           password: _passCtrl.text,
//         ));
//   }
// }


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/auth_bloc.dart';
import 'login_screen.dart' show AuthBg;

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _obscure = true;
  bool _agreed = false;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (ctx, state) {
        if (state is AuthAuthenticated) {
          ctx.go('/home');
        }

        if (state is AuthError) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: const Color(0xFFE74C3C),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF092C35),

        body: Stack(
          children: [
            // Same background as Login
            const AuthBg(),

            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    // Back button
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF123E4A).withOpacity(0.75),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF00D4D8).withOpacity(0.20),
                        ),
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        onPressed: () => context.pop(),
                      ),
                    ),

                    const SizedBox(height: 26),

                    // Title
                    ShaderMask(
                      shaderCallback: (bounds) =>
                          const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Color(0xFFFFFFFF),
                              Color(0xFFB9FFFF),
                              Color(0xFFFFD166),
                            ],
                          ).createShader(bounds),
                      blendMode: BlendMode.srcIn,
                      child: const Text(
                        'Create Account',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 29,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Join the Insafe Live community',
                      style: TextStyle(
                        color: Color(0xFF91C9D0),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Username
                    _field(
                      controller: _usernameCtrl,
                      label: 'Username',
                      hint: 'Choose a unique username',
                      icon: Icons.person_outline_rounded,
                    ),

                    const SizedBox(height: 14),

                    // Email
                    _field(
                      controller: _emailCtrl,
                      label: 'Email',
                      hint: 'Enter your email address',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),

                    const SizedBox(height: 14),

                    // Password
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        labelStyle: const TextStyle(
                          color: Color(0xFF91C9D0),
                          fontSize: 13,
                        ),
                        floatingLabelStyle: const TextStyle(
                          color: Color(0xFF00D4D8),
                          fontWeight: FontWeight.w700,
                        ),
                        prefixIcon: ShaderMask(
                          shaderCallback: (bounds) =>
                              const LinearGradient(
                                colors: [
                                  Color(0xFF00D4D8),
                                  Color(0xFFA855F7),
                                  Color(0xFFFF6B6B),
                                ],
                              ).createShader(bounds),
                          blendMode: BlendMode.srcIn,
                          child: const Icon(
                            Icons.lock_outline_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: const Color(0xFFFFD166),
                            size: 21,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscure = !_obscure;
                            });
                          },
                        ),
                        filled: true,
                        fillColor: const Color(0xFF0C3942).withOpacity(0.78),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 17,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(
                            color: const Color(0xFF55DDE0)
                                .withOpacity(0.18),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(
                            color: const Color(0xFF55DDE0)
                                .withOpacity(0.18),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(
                            color: Color(0xFF00D4D8),
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Terms
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Theme(
                          data: Theme.of(context).copyWith(
                            checkboxTheme: CheckboxThemeData(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                              side: const BorderSide(
                                color: Color(0xFF5C8F98),
                                width: 1.2,
                              ),
                            ),
                          ),
                          child: Checkbox(
                            value: _agreed,
                            onChanged: (v) {
                              setState(() {
                                _agreed = v ?? false;
                              });
                            },
                            fillColor:
                            WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.selected)) {
                                return const Color(0xFF00BFC4);
                              }
                              return const Color(0xFF163F48);
                            }),
                            checkColor: Colors.white,
                          ),
                        ),

                        const SizedBox(width: 3),

                        Expanded(
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                color: Color(0xFF8BAEB3),
                                fontSize: 12,
                                height: 1.4,
                              ),
                              children: [
                                TextSpan(text: 'I agree to the '),
                                TextSpan(
                                  text: 'Terms of Service',
                                  style: TextStyle(
                                    color: Color(0xFFFFD166),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextSpan(text: ' and '),
                                TextSpan(
                                  text: 'Privacy Policy',
                                  style: TextStyle(
                                    color: Color(0xFFFFD166),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // Create Account button
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (_, s) {
                        final loading = s is AuthLoading;

                        return SizedBox(
                          width: double.infinity,
                          height: 53,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: _agreed
                                  ? const LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  Color(0xFF00BFC4),
                                  Color(0xFF7C4DFF),
                                  Color(0xFFFF4D8D),
                                  Color(0xFFFFA500),
                                  Color(0xFFFFD166),
                                ],
                              )
                                  : const LinearGradient(
                                colors: [
                                  Color(0xFF28545B),
                                  Color(0xFF28545B),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: _agreed
                                  ? const [
                                BoxShadow(
                                  color: Color(0x4400D4D8),
                                  blurRadius: 16,
                                  spreadRadius: 1,
                                  offset: Offset(0, 5),
                                ),
                              ]
                                  : [],
                            ),
                            child: ElevatedButton(
                              onPressed:
                              (loading || !_agreed) ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                disabledBackgroundColor:
                                Colors.transparent,
                                foregroundColor: Colors.white,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: loading
                                  ? const SizedBox(
                                height: 21,
                                width: 21,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.2,
                                ),
                              )
                                  : const Text(
                                'Create Account',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 24),

                    // Login
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Already have an account?',
                          style: TextStyle(
                            color: Color(0xFF8BAEB3),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                        const SizedBox(width: 5),

                        TextButton(
                          onPressed: () => context.pop(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: ShaderMask(
                            shaderCallback: (bounds) =>
                                const LinearGradient(
                                  colors: [
                                    Color(0xFF00D4D8),
                                    Color(0xFFA855F7),
                                    Color(0xFFFFD166),
                                  ],
                                ).createShader(bounds),
                            blendMode: BlendMode.srcIn,
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,

        labelStyle: const TextStyle(
          color: Color(0xFF91C9D0),
          fontSize: 13,
        ),

        floatingLabelStyle: const TextStyle(
          color: Color(0xFF00D4D8),
          fontWeight: FontWeight.w700,
        ),

        hintStyle: const TextStyle(
          color: Color(0xFF64878D),
          fontSize: 13,
        ),

        prefixIcon: ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Color(0xFF00D4D8),
              Color(0xFFA855F7),
              Color(0xFFFF6B6B),
            ],
          ).createShader(bounds),
          blendMode: BlendMode.srcIn,
          child: Icon(
            icon,
            color: Colors.white,
            size: 21,
          ),
        ),

        filled: true,
        fillColor: const Color(0xFF0C3942).withOpacity(0.78),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: const Color(0xFF55DDE0).withOpacity(0.18),
          ),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: const Color(0xFF55DDE0).withOpacity(0.18),
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: Color(0xFF00D4D8),
            width: 1.4,
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (_usernameCtrl.text.isEmpty ||
        _emailCtrl.text.isEmpty ||
        _passCtrl.text.isEmpty) {
      return;
    }

    context.read<AuthBloc>().add(
      RegisterEvent(
        username: _usernameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/app_constants.dart';
import '../widgets/common_widgets.dart';
import 'register_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _isLoading  = false;

  late AnimationController _floatCtrl;
  late Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))
      ..repeat(reverse: true);
    _floatAnim = Tween(begin: 0.0, end: 14.0)
        .animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 1000));
    
    final prefs = await SharedPreferences.getInstance();
    final String usersJson = prefs.getString('users_db') ?? '{}';
    final Map<String, dynamic> usersMap = jsonDecode(usersJson);
    
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;

    if (!usersMap.containsKey(email)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('No account found with this email.'),
          backgroundColor: AppColors.accent,
          behavior: SnackBarBehavior.floating,
        ));
      }
      setState(() => _isLoading = false);
      return;
    }

    if (usersMap[email]['pass'] != pass) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Incorrect password. Please try again.'),
          backgroundColor: AppColors.accent,
          behavior: SnackBarBehavior.floating,
        ));
      }
      setState(() => _isLoading = false);
      return;
    }

    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_email', email);
    await prefs.setString('user_name', usersMap[email]['name'] ?? 'Architect');
    
    if (mounted) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, anim, __) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(gradient: AppColors.bgGradient)),
          const GlowOrb(color: AppColors.primary, size: 400, alignment: Alignment.topRight),
          const GlowOrb(color: AppColors.purple,  size: 300, alignment: Alignment.bottomLeft),
          Opacity(opacity: 0.03, child: CustomPaint(painter: _GridPainter(), size: size)),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  AnimatedBuilder(
                    animation: _floatAnim,
                    builder: (_, child) => Transform.translate(
                      offset: Offset(0, -_floatAnim.value), child: child),
                    child: _buildLogo(),
                  ),
                  const SizedBox(height: 48),
                  GlassCard(
                    blur: 20, borderRadius: 28, padding: const EdgeInsets.all(28),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Welcome back',
                              style: GoogleFonts.syne(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                          const SizedBox(height: 6),
                          Text('Sign in to continue designing',
                              style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                          const SizedBox(height: 28),
                          GlowTextField(hint: 'Email address *', icon: Icons.email_outlined,
                              controller: _emailCtrl, keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Required';
                                if (!v.contains('@')) return 'Invalid email';
                                return null;
                              }),
                          const SizedBox(height: 16),
                          GlowTextField(hint: 'Password *', icon: Icons.lock_outline,
                              controller: _passCtrl, obscure: true,
                              validator: (v) => (v == null || v.trim().length < 6) ? 'Min 6 characters' : null),
                          const SizedBox(height: 24),
                          PrimaryButton(label: 'Sign In', icon: Icons.arrow_forward_rounded,
                              isLoading: _isLoading, onTap: _isLoading ? null : _login),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Don't have an account? ",
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                      GestureDetector(
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                        child: Text('Sign Up',
                            style: TextStyle(color: AppColors.primary, fontSize: 14,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Column(children: [
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 30, spreadRadius: 5)],
        ),
        child: const Icon(Icons.architecture, color: Colors.black, size: 40),
      ),
      const SizedBox(height: 16),
      Text(AppConstants.appName,
          style: GoogleFonts.syne(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 1)),
      const SizedBox(height: 6),
      Text(AppConstants.appTagline,
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
    ]);
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white..strokeWidth = 0.5;
    const spacing = 30.0;
    for (double x = 0; x < size.width; x += spacing)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    for (double y = 0; y < size.height; y += spacing)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
  }
  @override bool shouldRepaint(_) => false;
}

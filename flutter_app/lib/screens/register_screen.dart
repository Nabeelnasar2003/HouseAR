import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_constants.dart';
import '../widgets/common_widgets.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey  = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl= TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;
  bool _agreed    = false;

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose(); _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Please agree to the terms'),
        backgroundColor: AppColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 1000));
    
    final prefs = await SharedPreferences.getInstance();
    final String usersJson = prefs.getString('users_db') ?? '{}';
    final Map<String, dynamic> usersMap = jsonDecode(usersJson);
    
    final email = _emailCtrl.text.trim();
    
    // Check if email already registered
    if (usersMap.containsKey(email)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('An account with this email already exists.'),
          backgroundColor: AppColors.accent,
          behavior: SnackBarBehavior.floating,
        ));
      }
      setState(() => _isLoading = false);
      return;
    }

    // Save new user
    usersMap[email] = {
      'name': _nameCtrl.text.trim(),
      'pass': _passCtrl.text,
    };
    await prefs.setString('users_db', jsonEncode(usersMap));

    // Auto login after registration
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_name', _nameCtrl.text.trim());
    await prefs.setString('user_email', email);
    
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        PageRouteBuilder(
          pageBuilder: (_, anim, __) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 600),
        ),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          const GlowOrb(color: AppColors.accent,  size: 350, alignment: Alignment.topLeft),
          const GlowOrb(color: AppColors.primary, size: 300, alignment: Alignment.bottomRight),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(height: 24),
                    Text('Create account',
                        style: GoogleFonts.syne(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
                    const SizedBox(height: 6),
                    Text('Start designing your dream home',
                        style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
                    const SizedBox(height: 36),
                    GlowTextField(hint: 'Full name *', icon: Icons.person_outline,
                        controller: _nameCtrl,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                    const SizedBox(height: 16),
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
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () => setState(() => _agreed = !_agreed),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 22, height: 22,
                            decoration: BoxDecoration(
                              color: _agreed ? AppColors.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: _agreed ? AppColors.primary : AppColors.cardBorder,
                                  width: 1.5),
                            ),
                            child: _agreed
                                ? const Icon(Icons.check, color: Colors.black, size: 14)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                text: 'I agree to the ',
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                children: [
                                  TextSpan(text: 'Terms of Service',
                                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                                  const TextSpan(text: ' and '),
                                  TextSpan(text: 'Privacy Policy',
                                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    PrimaryButton(label: 'Create Account', icon: Icons.arrow_forward_rounded,
                        isLoading: _isLoading, onTap: _isLoading ? null : _register),
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Already have an account? ',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Text('Sign In',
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
          ),
        ],
      ),
    );
  }
}

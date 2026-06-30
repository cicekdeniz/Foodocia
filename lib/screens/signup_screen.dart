import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool _obscurePassword = true;
  bool _isLoading = false;
  final List<String> _selectedDiets = [];
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final List<Map<String, String>> _diets = [
    {'key': 'gluten_free', 'emoji': '🌾'},
    {'key': 'vegan', 'emoji': '🌱'},
    {'key': 'vegetarian', 'emoji': '🥗'},
    {'key': 'lactose_free', 'emoji': '🥛'},
    {'key': 'halal', 'emoji': '☪️'},
    {'key': 'sugar_free', 'emoji': '🚫'},
    {'key': 'athlete', 'emoji': '💪'},
  ];

  Future<void> _signup() async {
    if (_nameController.text.isEmpty || _emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showError('fill_all_fields'.tr());
      return;
    }
    if (_passwordController.text.length < 6) {
      _showError('Password_should_include_at_least_6_characters'.tr());
      return;
    }
    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      await credential.user?.updateDisplayName(_nameController.text.trim());
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'diets': _selectedDiets,
        'favorites': [],
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Kayıt başarısız';
      if (e.code == 'email-already-in-use') message = 'email-already-in-use'.tr();
      if (e.code == 'invalid-email') message = 'invalid-email'.tr();
      if (e.code == 'weak-password') message = 'weak-password'.tr();
      _showError(message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildField(controller: _nameController, hint: 'full_name'.tr(), icon: Icons.person_outline),
                  const SizedBox(height: 14),
                  _buildField(controller: _emailController, hint: 'email'.tr(), icon: Icons.email_outlined, keyboardType: TextInputType.emailAddress),
                  const SizedBox(height: 14),
                  _buildField(
                    controller: _passwordController,
                    hint: 'password'.tr(),
                    icon: Icons.lock_outline,
                    obscure: _obscurePassword,
                    suffixIcon: GestureDetector(
                      onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                      child: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppTheme.muted, size: 18),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('diet_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.dark)),
                  const SizedBox(height: 4),
                  Text('diet_sub'.tr(), style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: _diets.map((d) {
                      final label = d['key']!.tr();
                      final isSelected = _selectedDiets.contains(d['key']);
                      return GestureDetector(
                        onTap: () => setState(() {
                          if (isSelected) _selectedDiets.remove(d['key']);
                          else _selectedDiets.add(d['key']!);
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.coral : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: isSelected ? AppTheme.coral : AppTheme.border),
                          ),
                          child: Text('${d['emoji']} $label', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : AppTheme.muted)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 8))],
                      ),
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _signup,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                            : Text('signup'.tr(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('have_account'.tr(), style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                      child: Text('login'.tr(), style: const TextStyle(color: AppTheme.coral, fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SizedBox(
      width: double.infinity,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: AppTheme.headerGradient),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.white)),
                ),
                const SizedBox(height: 20),
                RichText(text: const TextSpan(style: TextStyle(fontFamily: 'serif', fontSize: 26, fontWeight: FontWeight.bold), children: [
                  TextSpan(text: 'food', style: TextStyle(color: Colors.white)),
                  TextSpan(text: 'ocia', style: TextStyle(color: AppTheme.peach)),
                ])),
                const SizedBox(height: 8),
                Text('signup'.tr(), style: const TextStyle(color: Colors.white60, fontSize: 14)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({required TextEditingController controller, required String hint, required IconData icon, bool obscure = false, TextInputType? keyboardType, Widget? suffixIcon}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))]),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
          prefixIcon: Icon(icon, color: AppTheme.muted, size: 18),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}
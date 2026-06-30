import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'home_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _obscurePassword = true;
  bool _isLoading = false;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  Future<void> _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showError('email_password_empty'.tr());
      return;
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Giriş başarısız';
      if (e.code == 'user-not-found') message = 'user-not-found'.tr();
      if (e.code == 'wrong-password') message = 'wrong-password'.tr();
      if (e.code == 'invalid-email') message = 'invalid-email'.tr();
      if (e.code == 'invalid-credential') message = 'invalid-credential'.tr();
      _showError(message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _googleLogin() async {
    setState(() => _isLoading = true);
    try {
      if (kIsWeb) {
        GoogleAuthProvider googleProvider = GoogleAuthProvider();
        await FirebaseAuth.instance.signInWithPopup(googleProvider);
      } else {
        final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) {
          setState(() => _isLoading = false);
          return;
        }
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        await FirebaseAuth.instance.signInWithCredential(credential);
      }
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    } catch (e) {
      _showError('Unsuccesful login with Google'.tr());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showForgotPassword() {
    final controller = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('forgot_password'.tr(), style: const TextStyle(fontFamily: 'serif', fontWeight: FontWeight.bold)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('forgot_password_desc'.tr(), style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
        const SizedBox(height: 16),
        TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'ornek@email.com',
            hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
            filled: true, fillColor: AppTheme.soft,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('cancel'.tr(), style: const TextStyle(color: AppTheme.muted))),
        ElevatedButton(
          onPressed: () async {
            if (controller.text.isEmpty) return;
            try {
              await FirebaseAuth.instance.sendPasswordResetEmail(email: controller.text.trim());
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('✅ ${'password_reset_sent'.tr()}'), backgroundColor: AppTheme.green));
              }
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('❌ ${'password_reset_failed'.tr()}'), backgroundColor: Colors.red),
              );
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.coral, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          child: Text('send'.tr(), style: const TextStyle(color: Colors.white)),
        ),
      ],
    ));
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.arrow_back_ios_new, size: 16, color: AppTheme.dark),
                ),
              ),
              const SizedBox(height: 32),
              Text('welcome_back'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 36, fontWeight: FontWeight.bold, color: AppTheme.dark, height: 1.2)),
              const SizedBox(height: 8),
              Text('welcome_sub'.tr(), style: const TextStyle(fontSize: 14, color: AppTheme.muted)),
              const SizedBox(height: 40),
              Text('email'.tr(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.dark)),
              const SizedBox(height: 8),
              _buildField(controller: _emailController, hint: 'ornek@email.com', icon: Icons.mail_outline, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 20),
              Text('password'.tr(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.dark)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.border), boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))]),
                child: TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    hintStyle: TextStyle(color: AppTheme.muted.withValues(alpha: 0.6), fontSize: 14),
                    prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.muted, size: 20),
                    suffixIcon: GestureDetector(
                      onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                      child: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppTheme.muted, size: 20),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: _showForgotPassword,
                  child: Text('forgot_password'.tr(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.coral)),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 8))],
                  ),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        : Text('login'.tr(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(children: [
                const Expanded(child: Divider(color: AppTheme.border)),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('veya', style: TextStyle(fontSize: 12, color: AppTheme.muted))),
                const Expanded(child: Divider(color: AppTheme.border)),
              ]),
              const SizedBox(height: 24),
              _SocialButton(icon: Icons.g_mobiledata, label: 'google_login'.tr(), onTap: _googleLogin),
              const SizedBox(height: 32),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('no_account'.tr(), style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SignupScreen())),
                  child: Text('signup'.tr(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.coral)),
                ),
              ]),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({required TextEditingController controller, required String hint, required IconData icon, TextInputType? keyboardType}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.border), boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))]),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.muted.withValues(alpha: 0.6), fontSize: 14),
          prefixIcon: Icon(icon, color: AppTheme.muted, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SocialButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.border)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 22, color: AppTheme.dark),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.dark)),
        ]),
      ),
    );
  }
}
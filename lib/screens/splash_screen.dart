import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _selectedLang = 'TR';

  final List<Map<String, dynamic>> _langs = [
    {'code': 'TR', 'locale': Locale('tr')},
    {'code': 'EN', 'locale': Locale('en')},
    {'code': 'KR', 'locale': Locale('ko')},
    {'code': '中文', 'locale': Locale('zh')},
    {'code': 'JP', 'locale': Locale('ja')},
    {'code': 'ES', 'locale': Locale('es')},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppTheme.splashGradient,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height -
                    MediaQuery.of(context).padding.top -
                    MediaQuery.of(context).padding.bottom,
              ),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 80, height: 80,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppTheme.coral, AppTheme.coralLight],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.35), blurRadius: 30, offset: const Offset(0, 12))],
                            ),
                            child: const Icon(Icons.restaurant, color: Colors.white, size: 36),
                          ),
                          const SizedBox(height: 24),
                          RichText(
                            text: const TextSpan(
                              style: TextStyle(fontFamily: 'serif', fontSize: 46, fontWeight: FontWeight.bold, letterSpacing: -1),
                              children: [
                                TextSpan(text: 'food', style: TextStyle(color: AppTheme.coral)),
                                TextSpan(text: 'ocia', style: TextStyle(color: AppTheme.darkBordo)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'tagline'.tr(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppTheme.muted, fontSize: 13, height: 1.7),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 0, 28, 40),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 8))],
                              ),
                              child: ElevatedButton(
                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                child: Text('login'.tr(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupScreen())),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.peachDark,
                                side: const BorderSide(color: AppTheme.peachDark, width: 1.5),
                                padding: const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: Text('signup'.tr(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Dil seçenekleri
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: _langs.map((lang) {
                              final isActive = _selectedLang == lang['code'];
                              return GestureDetector(
                                onTap: () {
                                  setState(() => _selectedLang = lang['code'] as String);
                                  context.setLocale(lang['locale'] as Locale);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isActive ? AppTheme.coral : Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: isActive ? AppTheme.coral : AppTheme.peachDark.withValues(alpha: 0.4)),
                                  ),
                                  child: Text(
                                    lang['code'] as String,
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isActive ? Colors.white : AppTheme.peachDark),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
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
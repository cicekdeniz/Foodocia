import 'package:flutter/material.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'package:easy_localization/easy_localization.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _infoCard(
                icon: Icons.shield_outlined,
                title: 'privacy_intro_title'.tr(),
                body: 'privacy_intro_body'.tr(),
                color: AppTheme.coral,
              ),
              const SizedBox(height: 16),
              _section('privacy_s1_title'.tr(), 'privacy_s1_body'.tr()),
              _section('privacy_s2_title'.tr(), 'privacy_s2_body'.tr()),
              _section('privacy_s3_title'.tr(), 'privacy_s3_body'.tr()),
              _section('privacy_s4_title'.tr(), 'privacy_s4_body'.tr()),
              _section('privacy_s5_title'.tr(), 'privacy_s5_body'.tr()),
              _section('privacy_s6_title'.tr(), 'privacy_s6_body'.tr()),
              _section('privacy_s7_title'.tr(), 'privacy_s7_body'.tr()),
              _section('privacy_s8_title'.tr(), 'privacy_s8_body'.tr()),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.soft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(
                  'privacy_footer'.tr(),
                  style: const TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.6),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: AppTheme.headerGradient)),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.white)),
            ),
            const SizedBox(width: 16),
            Text('privacy_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          ]),
        ),
      ),
    );
  }

  Widget _infoCard({required IconData icon, required String title, required String body, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1A0805), Color(0xFF3D1208)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: Colors.white, size: 22)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontFamily: 'serif', fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 6),
          Text(body, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.75), height: 1.5)),
        ])),
      ]),
    );
  }

  Widget _section(String title, String body) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.dark)),
        const SizedBox(height: 6),
        Text(body, style: const TextStyle(fontSize: 13, color: AppTheme.muted, height: 1.6)),
      ]),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:foodocia/theme/app_theme.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  int? _expandedIndex;

  List<Map<String, String>> get _faqs => [
    {'q': 'help_q1'.tr(), 'a': 'help_a1'.tr()},
    {'q': 'help_q2'.tr(), 'a': 'help_a2'.tr()},
    {'q': 'help_q3'.tr(), 'a': 'help_a3'.tr()},
    {'q': 'help_q4'.tr(), 'a': 'help_a4'.tr()},
    {'q': 'help_q5'.tr(), 'a': 'help_a5'.tr()},
    {'q': 'help_q6'.tr(), 'a': 'help_a6'.tr()},
    {'q': 'help_q7'.tr(), 'a': 'help_a7'.tr()},
    {'q': 'help_q8'.tr(), 'a': 'help_a8'.tr()},
  ];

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
              Container(
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF1A0805), Color(0xFF3D1208)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(children: [
                  Container(width: 48, height: 48, decoration: BoxDecoration(color: AppTheme.coral, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.support_agent_outlined, color: Colors.white, size: 24)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('help_header_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text('help_header_sub'.tr(), style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.7))),
                  ])),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text('help_faq_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 19, fontWeight: FontWeight.bold, color: AppTheme.dark)),
              ),
              ...List.generate(_faqs.length, (i) {
                final isExpanded = _expandedIndex == i;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
                    border: isExpanded ? Border.all(color: AppTheme.coral.withValues(alpha: 0.3)) : null,
                  ),
                  child: Column(children: [
                    GestureDetector(
                      onTap: () => setState(() => _expandedIndex = isExpanded ? null : i),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(children: [
                          Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(color: isExpanded ? AppTheme.coral : AppTheme.soft, borderRadius: BorderRadius.circular(10)),
                            child: Center(child: Text('${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isExpanded ? Colors.white : AppTheme.coral))),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(_faqs[i]['q']!, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: isExpanded ? AppTheme.coral : AppTheme.dark))),
                          Icon(isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: AppTheme.muted, size: 20),
                        ]),
                      ),
                    ),
                    if (isExpanded) ...[
                      const Divider(height: 1, color: AppTheme.border),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: Text(_faqs[i]['a']!, style: const TextStyle(fontSize: 13, color: AppTheme.muted, height: 1.6)),
                      ),
                    ],
                  ]),
                );
              }),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))]),
                child: Column(children: [
                  const Icon(Icons.mail_outline, color: AppTheme.coral, size: 32),
                  const SizedBox(height: 8),
                  Text('help_contact_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.dark)),
                  const SizedBox(height: 4),
                  const Text('destek@foodocia.com', style: TextStyle(fontSize: 13, color: AppTheme.coral, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('help_contact_sub'.tr(), style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                ]),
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
            Text('help_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          ]),
        ),
      ),
    );
  }
}
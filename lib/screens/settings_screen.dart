import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:foodocia/theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _campaignNotifs = true;
  bool _reservationNotifs = true;
  bool _reminderNotifs = false;
  bool _locationEnabled = true;
  String _selectedLang = 'Türkçe';
  String _selectedRadius = '1 km';

  final List<Map<String, dynamic>> _langOptions = [
    {'label': 'Türkçe', 'locale': const Locale('tr')},
    {'label': 'English', 'locale': const Locale('en')},
    {'label': '한국어', 'locale': const Locale('ko')},
    {'label': '中文', 'locale': const Locale('zh')},
    {'label': '日本語', 'locale': const Locale('ja')},
    {'label': 'Español', 'locale': const Locale('es')},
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
              _sectionTitle('notifications'.tr()),
              _buildCard([
                _switchTile(icon: Icons.local_offer_outlined, label: 'campaign_notifs'.tr(), sub: 'campaign_notifs_sub'.tr(), value: _campaignNotifs, onChanged: (v) => setState(() => _campaignNotifs = v)),
                _switchTile(icon: Icons.calendar_today_outlined, label: 'reservation_notifs'.tr(), sub: 'reservation_notifs_sub'.tr(), value: _reservationNotifs, onChanged: (v) => setState(() => _reservationNotifs = v)),
                _switchTile(icon: Icons.access_time_outlined, label: 'reminders'.tr(), sub: 'reminders_sub'.tr(), value: _reminderNotifs, onChanged: (v) => setState(() => _reminderNotifs = v)),
              ]),
              const SizedBox(height: 20),
              // ✅ Konum — karanlık mod kaldırıldı
              _sectionTitle('location'.tr()),
              _buildCard([
                _switchTile(icon: Icons.location_on_outlined, label: 'location'.tr(), sub: 'location_sub'.tr(), value: _locationEnabled, onChanged: (v) => setState(() => _locationEnabled = v)),
              ]),
              const SizedBox(height: 20),
              _sectionTitle('language'.tr()),
              _buildCard([
                _dropdownTile(
                  icon: Icons.language_outlined,
                  label: 'language'.tr(),
                  value: _selectedLang,
                  options: _langOptions.map((e) => e['label'] as String).toList(),
                  onChanged: (v) {
                    setState(() => _selectedLang = v!);
                    final locale = _langOptions.firstWhere((e) => e['label'] == v)['locale'] as Locale;
                    context.setLocale(locale);
                    Navigator.pop(context);
                  },
                ),
                _dropdownTile(
                  icon: Icons.radar,
                  label: 'search_radius'.tr(),
                  value: _selectedRadius,
                  options: ['500m', '1 km', '2 km', '5 km'],
                  onChanged: (v) => setState(() => _selectedRadius = v!),
                ),
              ]),
              const SizedBox(height: 20),
              _sectionTitle('account'.tr()),
              _buildCard([
                _actionTile(icon: Icons.lock_outline, label: 'change_password'.tr(), onTap: () => _showPasswordDialog()),
                _actionTile(icon: Icons.email_outlined, label: 'change_email'.tr(), onTap: () {}),
                _actionTile(icon: Icons.delete_outline, label: 'delete_account'.tr(), isDestructive: true, onTap: () {}),
              ]),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]), borderRadius: BorderRadius.circular(16)),
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('settings_saved'.tr()), backgroundColor: AppTheme.green));
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: Text('save_settings'.tr(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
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
            GestureDetector(onTap: () => Navigator.pop(context), child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.white))),
            const SizedBox(width: 16),
            Text('settings'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          ]),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title, style: const TextStyle(fontFamily: 'serif', fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.dark)),
  );

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))]),
      child: Column(children: children.asMap().entries.map((e) => Column(children: [
        e.value,
        if (e.key < children.length - 1) const Divider(height: 1, indent: 60, color: AppTheme.border),
      ])).toList()),
    );
  }

  Widget _switchTile({required IconData icon, required String label, required String sub, required bool value, required ValueChanged<bool> onChanged}) {
    return ListTile(
      leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: AppTheme.coral, size: 18)),
      title: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.dark)),
      subtitle: Text(sub, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
      trailing: Switch(value: value, onChanged: onChanged, activeColor: AppTheme.coral),
    );
  }

  Widget _dropdownTile({required IconData icon, required String label, required String value, required List<String> options, required ValueChanged<String?> onChanged}) {
    return ListTile(
      leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: AppTheme.coral, size: 18)),
      title: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.dark)),
      trailing: DropdownButton<String>(
        value: value,
        underline: const SizedBox(),
        style: const TextStyle(fontSize: 13, color: AppTheme.coral, fontWeight: FontWeight.w600),
        items: options.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _actionTile({required IconData icon, required String label, required VoidCallback onTap, bool isDestructive = false}) {
    return ListTile(
      leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: isDestructive ? const Color(0xFFFFEEEE) : AppTheme.soft, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: isDestructive ? Colors.red : AppTheme.coral, size: 18)),
      title: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDestructive ? Colors.red : AppTheme.dark)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 13, color: AppTheme.muted),
      onTap: onTap,
    );
  }

  void _showPasswordDialog() {
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('change_password'.tr(), style: const TextStyle(fontFamily: 'serif', fontWeight: FontWeight.bold)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        _dialogField('current_password'.tr(), obscure: true),
        const SizedBox(height: 12),
        _dialogField('new_password'.tr(), obscure: true),
        const SizedBox(height: 12),
        _dialogField('repeat_password'.tr(), obscure: true),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('cancel'.tr(), style: const TextStyle(color: AppTheme.muted))),
        ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: AppTheme.coral, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: Text('save'.tr(), style: const TextStyle(color: Colors.white))),
      ],
    ));
  }

  Widget _dialogField(String hint, {bool obscure = false}) {
    return TextField(
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
        filled: true, fillColor: AppTheme.soft,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
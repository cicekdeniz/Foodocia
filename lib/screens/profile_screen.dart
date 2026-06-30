import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'settings_screen.dart';
import 'splash_screen.dart';
import 'help_screen.dart';
import 'privacy_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final User? _user = FirebaseAuth.instance.currentUser;
  List<String> _selectedDiets = [];
  List<Map<String, dynamic>> _allReservations = [];
  int _favoriteCount = 0;
  bool _isLoading = true;
  String _aiRecommendation = '';
  bool _aiLoading = false;
  bool _showAllReservations = false;
  String _profilePhotoUrl = '';
  bool _photoLoading = false;

  static const String _geminiKey = 'AIzaSyByKzpRYciZSfAJnVWkGOmMQeqV3vsj8XU';

  final List<Map<String, String>> _diets = [
    {'key': 'gluten_free', 'emoji': '🌾'},
    {'key': 'vegan', 'emoji': '🌱'},
    {'key': 'vegetarian', 'emoji': '🥗'},
    {'key': 'lactose_free', 'emoji': '🥛'},
    {'key': 'halal', 'emoji': '☪️'},
    {'key': 'sugar_free', 'emoji': '🚫'},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (_user == null) { setState(() => _isLoading = false); return; }
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(_user!.uid).get();
      if (userDoc.exists) {
        _selectedDiets = List<String>.from(userDoc.data()?['diets'] ?? []);
        _favoriteCount = (userDoc.data()?['favorites'] as List?)?.length ?? 0;
        _profilePhotoUrl = userDoc.data()?['photoUrl'] ?? '';
      }

      final reservSnap = await FirebaseFirestore.instance
          .collection('reservations')
          .where('userId', isEqualTo: _user!.uid)
          .get();

      final reservList = reservSnap.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'restaurant': data['restaurantName'] ?? '-',
          'date': data['date'] ?? '-',
          'time': data['time'] ?? '-',
          'guests': data['guests'] ?? 1,
          'status': data['status'] ?? 'confirmed',
          'createdAt': data['createdAt'],
        };
      }).where((r) => r['status'] != 'cancelled').toList();

      reservList.sort((a, b) {
        final aTime = a['createdAt'];
        final bTime = b['createdAt'];
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        final aTs = (aTime as dynamic).toDate() as DateTime;
        final bTs = (bTime as dynamic).toDate() as DateTime;
        return bTs.compareTo(aTs);
      });

      if (mounted) {
        setState(() { _allReservations = reservList; _isLoading = false; });
      }
      if (reservList.isNotEmpty) await _generateRecommendation(reservList);
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ✅ Profil fotoğrafı seç ve yükle
  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;

    setState(() => _photoLoading = true);
    try {
      final file = File(picked.path);
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_photos/${_user!.uid}.jpg');
      await storageRef.putFile(file);
      final url = await storageRef.getDownloadURL();
      await FirebaseFirestore.instance.collection('users').doc(_user!.uid).update({'photoUrl': url});
      if (mounted) setState(() { _profilePhotoUrl = url; _photoLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _photoLoading = false);
    }
  }

  Future<void> _cancelReservation(String reservationId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 60, height: 60, decoration: const BoxDecoration(color: Color(0xFFFFEEEE), shape: BoxShape.circle), child: const Icon(Icons.cancel_outlined, color: Colors.red, size: 30)),
          const SizedBox(height: 16),
          Text('cancel_reservation'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.dark), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('cancel_reservation_confirm'.tr(), style: const TextStyle(fontSize: 13, color: AppTheme.muted, height: 1.5), textAlign: TextAlign.center),
        ]),
        actions: [
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text('go_back'.tr(), style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w600)))),
            const SizedBox(width: 10),
            Expanded(child: ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text('_cancel'.tr(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))),
          ]),
        ],
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
    if (confirmed != true) return;
    try {
      await FirebaseFirestore.instance.collection('reservations').doc(reservationId).update({'status': 'cancelled'});
      setState(() {
        final index = _allReservations.indexWhere((r) => r['id'] == reservationId);
        if (index != -1) _allReservations[index] = {..._allReservations[index], 'status': 'cancelled'};
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('reservation_cancelled'.tr()), backgroundColor: Colors.red.shade600, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('cancel_failed'.tr()), backgroundColor: Colors.red));
    }
  }

  Future<void> _generateRecommendation(List<Map<String, dynamic>> reservations) async {
    if (mounted) setState(() => _aiLoading = true);
    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _geminiKey);
      final restaurantNames = reservations.map((r) => r['restaurant'] as String).toSet().toList();
      final diets = _selectedDiets.isNotEmpty ? _selectedDiets.join(', ') : 'belirtilmemiş';
      final prompt = '''
Bir Kapadokya yemek uygulaması kullanıcısının profili:
- Gittiği restoranlar: ${restaurantNames.join(', ')}
- Diyet tercihleri: $diets
- Toplam rezervasyon sayısı: ${reservations.length}
Bu kullanıcıya Kapadokya'da deneyebileceği yeni restoran veya yemek türü öner. 
Kısa, samimi ve motive edici 2-3 cümle yaz. Türkçe yaz.
''';
      final response = await model.generateContent([Content.text(prompt)]);
      if (mounted) setState(() { _aiRecommendation = response.text ?? ''; _aiLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  Future<void> _saveDiets() async {
    if (_user == null) return;
    await FirebaseFirestore.instance.collection('users').doc(_user!.uid).update({'diets': _selectedDiets});
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'confirmed': return const Color(0xFF1565C0);
      case 'completed': return const Color(0xFF2D9B6F);
      case 'cancelled': return Colors.red;
      default: return AppTheme.coral;
    }
  }

  String _statusText(String status) {
    switch (status) {
      case 'confirmed': return 'confirmed'.tr();
      case 'completed': return 'completed'.tr();
      case 'cancelled': return 'cancelled'.tr();
      default: return status;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'confirmed': return Icons.check_circle_outline;
      case 'completed': return Icons.done_all;
      case 'cancelled': return Icons.cancel_outlined;
      default: return Icons.schedule;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.coral))
          : SingleChildScrollView(child: Column(children: [
              _buildHeader(),
              _buildStats(),
              if (_aiRecommendation.isNotEmpty || _aiLoading) _buildAIRecommendation(),
              _buildDietPreferences(),
              _buildReservations(),
              _buildMenuItems(),
              const SizedBox(height: 32),
            ])),
    );
  }

  Widget _buildHeader() {
    final displayName = _user?.displayName?.isNotEmpty == true
        ? _user!.displayName!
        : _user?.email?.split('@').first ?? 'user'.tr();
    final initial = displayName.substring(0, 1).toUpperCase();

    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: AppTheme.headerGradient)),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              GestureDetector(onTap: () => Navigator.pop(context), child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.white))),
              RichText(text: const TextSpan(style: TextStyle(fontFamily: 'serif', fontSize: 20, fontWeight: FontWeight.bold), children: [
                TextSpan(text: 'food', style: TextStyle(color: Colors.white)),
                TextSpan(text: 'ocia', style: TextStyle(color: AppTheme.peach)),
              ])),
              GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())), child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.settings_outlined, size: 18, color: Colors.white))),
            ]),
            const SizedBox(height: 24),
            // ✅ Tıklanabilir profil fotoğrafı
            GestureDetector(
              onTap: _pickAndUploadPhoto,
              child: Stack(children: [
                Container(
                  width: 88, height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: _photoLoading
                      ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      : _profilePhotoUrl.isNotEmpty
                          ? ClipOval(child: Image.network(_profilePhotoUrl, fit: BoxFit.cover, width: 88, height: 88, errorBuilder: (_, __, ___) => _buildInitialAvatar(initial)))
                          : _buildInitialAvatar(initial),
                ),
                Positioned(
                  bottom: 0, right: 0,
                  child: Container(
                    width: 26, height: 26,
                    decoration: BoxDecoration(color: AppTheme.peach, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                    child: const Icon(Icons.camera_alt, size: 13, color: Colors.white),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Text(displayName, style: const TextStyle(fontFamily: 'serif', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 4),
            Text(_user?.email ?? '', style: const TextStyle(color: Colors.white60, fontSize: 13)),
            // ✅ Konum kaldırıldı
          ]),
        ),
      ),
    );
  }

  Widget _buildInitialAvatar(String initial) {
    return Container(
      width: 88, height: 88,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]),
      ),
      child: Center(child: Text(initial, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white))),
    );
  }

  Widget _buildStats() {
    return Transform.translate(
      offset: const Offset(0, -20),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 4))]),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _statItem(_allReservations.length.toString(), 'reservation'.tr()),
          _statItem(_favoriteCount.toString(), 'favorites'.tr()),
          _statItem(_allReservations.where((r) => r['status'] == 'completed').length.toString(), 'completed'.tr()),
        ]),
      ),
    );
  }

  Widget _statItem(String value, String label) {
    return Column(children: [
      Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.coral)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
    ]);
  }

  Widget _buildAIRecommendation() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1A0805), Color(0xFF3D1208)]), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.2), blurRadius: 16, offset: const Offset(0, 4))]),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 40, height: 40, decoration: BoxDecoration(color: AppTheme.coral, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.auto_awesome, color: Colors.white, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ai_recommendation'.tr(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.peach, letterSpacing: 0.3)),
          const SizedBox(height: 6),
          _aiLoading
              ? const SizedBox(height: 14, child: LinearProgressIndicator(color: AppTheme.coral, backgroundColor: Colors.white24))
              : Text(_aiRecommendation, style: const TextStyle(fontSize: 13, color: Colors.white70, height: 1.5)),
        ])),
      ]),
    );
  }

  Widget _buildDietPreferences() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('diet_preferences'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.dark)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: _diets.map((d) {
          final isSelected = _selectedDiets.contains(d['key']);
          final label = d['key']!.tr();
          return GestureDetector(
            onTap: () { setState(() { if (isSelected) _selectedDiets.remove(d['key']); else _selectedDiets.add(d['key']!); }); _saveDiets(); },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(color: isSelected ? AppTheme.coral : AppTheme.soft, borderRadius: BorderRadius.circular(20), border: Border.all(color: isSelected ? AppTheme.coral : AppTheme.border)),
              child: Text('${d['emoji']} $label', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : AppTheme.muted)),
            ),
          );
        }).toList()),
      ]),
    );
  }

  Widget _buildReservations() {
    final displayList = _showAllReservations ? _allReservations : _allReservations.take(3).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('recent__reservations'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.dark)),
          if (_allReservations.length > 3)
            GestureDetector(
              onTap: () => setState(() => _showAllReservations = !_showAllReservations),
              child: Text(_showAllReservations ? 'show_less'.tr() : 'show_all'.tr(args: ['${_allReservations.length}']), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.coral)),
            ),
        ]),
        const SizedBox(height: 12),
        _allReservations.isEmpty
            ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                const Text('📅', style: TextStyle(fontSize: 32)),
                const SizedBox(height: 8),
                Text('no_reservations'.tr(), style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
              ])))
            : Column(children: displayList.map((r) {
                final status = r['status'] as String;
                final isCancellable = status == 'confirmed';
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(14), border: Border.all(color: _statusColor(status).withValues(alpha: 0.15))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(width: 44, height: 44, decoration: BoxDecoration(color: _statusColor(status).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(_statusIcon(status), color: _statusColor(status), size: 22)),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r['restaurant'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.dark)),
                        const SizedBox(height: 2),
                        Text('${r['date']} • ${r['time']} • ${r['guests']} ${'person'.tr()}', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                      ])),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: _statusColor(status).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: Text(_statusText(status), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _statusColor(status)))),
                    ]),
                    if (isCancellable) ...[
                      const SizedBox(height: 10),
                      SizedBox(width: double.infinity, child: OutlinedButton.icon(
                        onPressed: () => _cancelReservation(r['id'] as String),
                        icon: const Icon(Icons.cancel_outlined, size: 14, color: Colors.red),
                        label: Text('cancel_reservation'.tr(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.red)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red, width: 1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(vertical: 8)),
                      )),
                    ],
                  ]),
                );
              }).toList()),
      ]),
    );
  }

  Widget _buildMenuItems() {
    final items = [
      {'icon': Icons.notifications_outlined, 'labelKey': 'notification_settings', 'subKey': 'notification_settings_sub'},
      {'icon': Icons.language_outlined, 'labelKey': 'language', 'subKey': 'language'},
      {'icon': Icons.privacy_tip_outlined, 'labelKey': 'privacy', 'subKey': 'privacy_sub'},
      {'icon': Icons.help_outline, 'labelKey': 'help', 'subKey': 'help_sub'},
      {'icon': Icons.star_outline, 'labelKey': 'rate_app', 'subKey': 'rate_app_sub'},
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))]),
      child: Column(children: [
        ...items.asMap().entries.map((e) => Column(children: [
          ListTile(
            leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(11)), child: Icon(e.value['icon'] as IconData, color: AppTheme.coral, size: 18)),
            title: Text((e.value['labelKey'] as String).tr(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.dark)),
            subtitle: Text((e.value['subKey'] as String).tr(), style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 13, color: AppTheme.muted),
            onTap: () {
              if (e.value['labelKey'] == 'notification_settings' || e.value['labelKey'] == 'language') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
              } else if (e.value['labelKey'] == 'help') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen()));
              } else if (e.value['labelKey'] == 'privacy') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen()));
              }
            },
          ),
          if (e.key < items.length - 1) const Divider(height: 1, indent: 66, color: AppTheme.border),
        ])),
        const Divider(height: 1, color: AppTheme.border),
        ListTile(
          leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.logout, color: Colors.red, size: 18)),
          title: Text('logout'.tr(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.red)),
          onTap: () async {
            await FirebaseAuth.instance.signOut();
            if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const SplashScreen()), (route) => false);
          },
        ),
      ]),
    );
  }
}
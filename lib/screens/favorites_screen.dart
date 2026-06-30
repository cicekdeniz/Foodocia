import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'restaurant_detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Map<String, dynamic>> _favorites = [];
  bool _isLoading = true;
  final _user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    if (_user == null) { setState(() => _isLoading = false); return; }
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(_user!.uid).get();
      final favoriteIds = List<String>.from(userDoc.data()?['favorites'] ?? []);
      if (favoriteIds.isEmpty) { setState(() => _isLoading = false); return; }

      final List<Map<String, dynamic>> favList = [];
      for (final id in favoriteIds) {
        final doc = await FirebaseFirestore.instance.collection('restaurants').doc(id).get();
        if (doc.exists) {
          final data = doc.data()!;
          favList.add({
            'id': doc.id,
            'name': data['name'] ?? '',
            'cuisine': data['cuisine'] ?? '',
            'distance': data['distance'] ?? '',
            'time': data['time'] ?? '',
            'price': data['price'] ?? '',
            'rating': data['rating'] ?? '0',
            'isOpen': data['isOpen'] ?? false,
            'tags': List<String>.from(data['tags'] ?? []),
            'diets': List<String>.from(data['diets'] ?? []),
            'color1': _hexToColor(data['color1'] ?? '#FF6B5B'),
            'color2': _hexToColor(data['color2'] ?? '#FFAB91'),
            'address': data['address'] ?? '',
            'phone': data['phone'] ?? '',
            'website': data['website'] ?? '',
            'placeId': data['placeId'] ?? '',
            'lat': (data['lat'] as num?)?.toDouble() ?? 38.6431,
            'lng': (data['lng'] as num?)?.toDouble() ?? 34.8289,
            'photoUrl': data['photoUrl'] ?? '',       // ✅ eklendi
            'photos': List<String>.from(data['photos'] ?? []), // ✅ eklendi
            'openTime': data['openTime'] ?? '09:00',
            'closeTime': data['closeTime'] ?? '22:00',
          });
        }
      }
      if (mounted) setState(() { _favorites = favList; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeFavorite(int index) async {
    if (_user == null) return;
    final id = _favorites[index]['id'] as String;
    setState(() => _favorites.removeAt(index));
    final userRef = FirebaseFirestore.instance.collection('users').doc(_user!.uid);
    final doc = await userRef.get();
    final List<String> favIds = List<String>.from(doc.data()?['favorites'] ?? []);
    favIds.remove(id);
    await userRef.update({'favorites': favIds});
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.coral))
              : _favorites.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text('💔', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      Text('my_favorites'.tr(), style: const TextStyle(fontSize: 15, color: AppTheme.muted)),
                    ]))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _favorites.length,
                      itemBuilder: (context, i) => _buildCard(_favorites[i], i),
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
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.white))),
            const SizedBox(width: 12),
            Text('my_favorites'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
              child: Text('${_favorites.length} ${'results'.tr()}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> r, int index) {
    final photoUrl = r['photoUrl'] as String? ?? '';
    final hasPhoto = photoUrl.isNotEmpty;

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantDetailScreen(restaurant: r))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 12, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          // ✅ Fotoğraf varsa göster, yoksa gradient
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: SizedBox(
              height: 120,
              child: hasPhoto
                  ? Stack(fit: StackFit.expand, children: [
                      Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildGradientHeader(r),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.3)],
                          ),
                        ),
                      ),
                      _buildBadges(r, index),
                    ])
                  : _buildGradientHeader(r, index: index),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r['name'] as String, style: const TextStyle(fontFamily: 'serif', fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.dark)),
                const SizedBox(height: 3),
                Row(children: [
                  const Icon(Icons.location_on_outlined, size: 11, color: AppTheme.muted),
                  const SizedBox(width: 3),
                  Text(r['distance'] as String, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: (r['isOpen'] as bool) ? const Color(0xFFD1FAE5) : const Color(0xFFFFE4E4),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      (r['isOpen'] as bool) ? 'open'.tr() : 'closed'.tr(),
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: (r['isOpen'] as bool) ? AppTheme.green : AppTheme.coral),
                    ),
                  ),
                ]),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]), borderRadius: BorderRadius.circular(12)),
                child: Text('reservation'.tr(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _buildGradientHeader(Map<String, dynamic> r, {int? index}) {
    return Stack(fit: StackFit.expand, children: [
      Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [r['color1'] as Color, r['color2'] as Color],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      Center(child: Container(
        width: 60, height: 60,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
        child: const Icon(Icons.restaurant, color: Colors.white, size: 28),
      )),
      if (index != null) _buildBadges(r, index),
    ]);
  }

  Widget _buildBadges(Map<String, dynamic> r, int index) {
    return Stack(children: [
      Positioned(
        top: 10, right: 10,
        child: GestureDetector(
          onTap: () => _removeFavorite(index),
          child: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.favorite, color: AppTheme.coral, size: 18),
          ),
        ),
      ),
      Positioned(
        top: 10, left: 10,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.95), borderRadius: BorderRadius.circular(9)),
          child: Row(children: [
            const Icon(Icons.star, color: Color(0xFFF59E0B), size: 12),
            const SizedBox(width: 3),
            Text(r['rating'] as String, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.dark)),
          ]),
        ),
      ),
    ]);
  }
}
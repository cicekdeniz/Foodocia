import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'chatbot_screen.dart';
import 'search_screen.dart';
import 'restaurant_detail_screen.dart';
import 'map_screen.dart';
import 'campaigns_screen.dart';
import 'favorites_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'package:foodocia/services/translation_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedNav = 0;
  int _selectedCategory = 0;
  List<Map<String, dynamic>> _restaurants = [];
  bool _isLoading = true;
  bool _dataLoaded = false;
  String _locationText = 'Konum alınıyor...';

  List<Map<String, dynamic>> get _categories => [
    {'label': 'all'.tr(), 'icon': Icons.public},
    {'label': 'category_turkish'.tr(), 'icon': Icons.kebab_dining},
    {'label': 'category_korean'.tr(), 'icon': Icons.ramen_dining_outlined},
    {'label': 'category_chinese'.tr(), 'icon': Icons.rice_bowl_outlined},  
    {'label': 'category_japanese'.tr(), 'icon': Icons.ramen_dining_outlined}, 
    {'label': 'category_indian'.tr(), 'icon': Icons.set_meal_outlined},
    {'label': 'category_sweet'.tr(), 'icon': Icons.cake_outlined},
    {'label': 'category_coffee'.tr(), 'icon': Icons.coffee_outlined},
    {'label': 'category_breakfast'.tr(), 'icon': Icons.breakfast_dining_outlined},
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dataLoaded) {
      _dataLoaded = true;
      _loadRestaurants();
      _loadLocation();
    }
  }

  Future<void> _loadLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) setState(() => _locationText = 'Kapadokya, Nevşehir');
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _locationText = 'Kapadokya, Nevşehir');
        return;
      }
      final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium);
      final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final district = place.subLocality ?? place.locality ?? '';
        final city = place.administrativeArea ?? '';
        final locationStr = district.isNotEmpty && city.isNotEmpty
            ? '$district, $city'
            : city.isNotEmpty ? city : 'Kapadokya, Nevşehir';
        if (mounted) setState(() => _locationText = locationStr);
      }
    } catch (e) {
      if (mounted) setState(() => _locationText = 'Kapadokya, Nevşehir');
    }
  }

  bool _isOpenNow(Map<String, dynamic> data) {
    final openTime = data['openTime'] as String? ?? '09:00';
    final closeTime = data['closeTime'] as String? ?? '22:00';
    final now = TimeOfDay.now();
    final openParts = openTime.split(':');
    final closeParts = closeTime.split(':');
    if (openParts.length < 2 || closeParts.length < 2) return data['isOpen'] ?? false;
    final openMinutes = int.parse(openParts[0]) * 60 + int.parse(openParts[1]);
    final closeMinutes = int.parse(closeParts[0]) * 60 + int.parse(closeParts[1]);
    final nowMinutes = now.hour * 60 + now.minute;
    if (closeMinutes > openMinutes) return nowMinutes >= openMinutes && nowMinutes < closeMinutes;
    return nowMinutes >= openMinutes || nowMinutes < closeMinutes;
  }

  Future<void> _loadRestaurants() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('restaurants').get();
      final langCode = context.locale.languageCode;
      final googleLang = TranslationService.getGoogleLangCode(langCode);

      final list = await Future.wait(snap.docs.map((doc) async {
        final data = doc.data();
        String name = data['name'] ?? '';
        String cuisine = data['cuisine'] ?? '';
        List<String> tags = List<String>.from(data['tags'] ?? []);

        if (langCode != 'tr') {
          final translated = await TranslationService.translateBatch([name, cuisine, ...tags], googleLang);
          name = translated[0];
          cuisine = translated[1];
          tags = translated.sublist(2);
        }

        return {
          'id': doc.id,
          'name': name,
          'cuisine': cuisine,
          'distance': data['distance'] ?? '',
          'time': data['time'] ?? '',
          'price': data['price'] ?? '',
          'rating': data['rating'] ?? '0',
          'isOpen': _isOpenNow(data),
          'tags': tags,
          'diets': List<String>.from(data['diets'] ?? []),
          'color1': _hexToColor(data['color1'] ?? '#FF6B5B'),
          'color2': _hexToColor(data['color2'] ?? '#FFAB91'),
          'address': data['address'] ?? '',
          'phone': data['phone'] ?? '',
          'website': data['website'] ?? '',
          'placeId': data['placeId'] ?? '',
          'lat': (data['lat'] as num?)?.toDouble() ?? 38.6431,
          'lng': (data['lng'] as num?)?.toDouble() ?? 34.8289,
          'photoUrl': data['photoUrl'] ?? '',
          'photos': List<String>.from(data['photos'] ?? []),
          'openTime': data['openTime'] ?? '09:00',
          'closeTime': data['closeTime'] ?? '22:00',
        };
      }));

      if (mounted) setState(() { _restaurants = list; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredRestaurants {
  if (_selectedCategory == 0) return _restaurants;
  
  final categoryMap = {
  1: ['türk', 'turkish', 'türkiye', 'kebap', 'döner'],
  2: ['kore', 'korean', 'korece'],
  3: ['çin', 'chinese', 'china', 'asya'],
  4: ['japon', 'japanese', 'sushi', 'ramen'],
  5: ['hint', 'indian', 'india', 'curry'],
  6: ['tatlı', 'sweet', 'dessert', 'pastane'],
  7: ['kahve', 'coffee', 'kafeterya'],
  8: ['kahvaltı', 'breakfast'],
  
};

  final keywords = categoryMap[_selectedCategory] ?? [];

  return _restaurants.where((r) {
    final cuisine = (r['cuisine'] as String).toLowerCase();
    final name = (r['name'] as String).toLowerCase();
    final tags = (r['tags'] as List<String>).map((t) => t.toLowerCase()).toList();
    final diets = (r['diets'] as List<String>).map((d) => d.toLowerCase()).toList();

    return keywords.any((kw) =>
      cuisine.contains(kw) ||
      name.contains(kw) ||
      tags.any((t) => t.contains(kw)) ||
      diets.any((d) => d.contains(kw))
    );
  }).toList();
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen())),
        backgroundColor: AppTheme.coral,
        child: const Icon(Icons.chat_bubble_outline, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.coral))
              : SingleChildScrollView(child: Column(children: [
                  _buildEventBanner(),
                  _buildCategories(),
                  _buildRestaurantList(),
                ])),
        ),
        _buildBottomNav(),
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              RichText(text: const TextSpan(style: TextStyle(fontFamily: 'serif', fontSize: 26, fontWeight: FontWeight.bold), children: [
                TextSpan(text: 'food', style: TextStyle(color: Colors.white)),
                TextSpan(text: 'ocia', style: TextStyle(color: AppTheme.peach)),
              ])),
              Row(children: [
                GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())), child: _headerIcon(Icons.notifications_outlined)),
                const SizedBox(width: 8),
                GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())), child: _headerIcon(Icons.person_outline)),
              ]),
            ]),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _loadLocation,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.location_on_outlined, color: AppTheme.peach, size: 13),
                  const SizedBox(width: 4),
                  Text(_locationText, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
                  const SizedBox(width: 4),
                  const Icon(Icons.refresh, color: Colors.white54, size: 11),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Text('good_morning'.tr(), style: const TextStyle(color: Colors.white60, fontSize: 13)),
            const SizedBox(height: 2),
            Text('home_question'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 6))]),
              child: Row(children: [
                const SizedBox(width: 14),
                const Icon(Icons.search, color: AppTheme.muted, size: 18),
                const SizedBox(width: 8),
                Expanded(child: GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
                  child: TextField(enabled: false, decoration: InputDecoration(hintText: 'search_hint'.tr(), hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 13))),
                )),
                Container(
                  margin: const EdgeInsets.all(6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(9)),
                  child: Row(children: [
                    const Icon(Icons.tune, color: AppTheme.coral, size: 14),
                    const SizedBox(width: 4),
                    Text('filter'.tr(), style: const TextStyle(color: AppTheme.coral, fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _headerIcon(IconData icon) => Container(
    width: 36, height: 36,
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11), border: Border.all(color: Colors.white.withValues(alpha: 0.1))),
    child: Icon(icon, color: Colors.white, size: 18),
  );

  // ✅ YENİ KAMPANYA BANNER
  Widget _buildEventBanner() {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CampaignsScreen())),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A0A3A), Color(0xFF2D1B69), Color(0xFF4A1A8A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: const Color(0xFF2D1B69).withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppTheme.coral, borderRadius: BorderRadius.circular(6)),
                child: Text('campaigns'.tr().toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 1.2)),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                child: Row(children: [
                  Container(width: 5, height: 5, decoration: const BoxDecoration(color: Color(0xFF4AE09B), shape: BoxShape.circle)),
                  const SizedBox(width: 4),
                  Text('active'.tr(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white)),
                ]),
              ),
            ]),
            const SizedBox(height: 10),
            Text('campaign_banner_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, height: 1.3)),
            const SizedBox(height: 4),
            Text('campaign_banner_sub'.tr(), style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.65))),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.local_offer_outlined, color: AppTheme.peach, size: 13),
              const SizedBox(width: 4),
              Text('campaign_banner_cta'.tr(), style: const TextStyle(fontSize: 11, color: AppTheme.peach, fontWeight: FontWeight.w700)),
            ]),
          ])),
          const SizedBox(width: 12),
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: 0.15))),
              child: const Center(child: Text('🎉', style: TextStyle(fontSize: 26))),
            ),
            const SizedBox(height: 10),
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(color: AppTheme.coral, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 13),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _buildCategories() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('categories'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 19, fontWeight: FontWeight.bold, color: AppTheme.dark)),
          Text('all'.tr(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.coral)),
        ]),
      ),
      SizedBox(
        height: 85,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: _categories.length,
          itemBuilder: (context, index) {
            final isSelected = _selectedCategory == index;
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = index),
              child: Container(
                margin: const EdgeInsets.only(right: 10),
                child: Column(children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.coral : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: isSelected ? AppTheme.coral.withValues(alpha: 0.4) : Colors.black.withValues(alpha: 0.06), blurRadius: isSelected ? 12 : 8, offset: const Offset(0, 4))],
                    ),
                    child: Icon(_categories[index]['icon'] as IconData, color: isSelected ? Colors.white : AppTheme.muted, size: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(_categories[index]['label'] as String, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: isSelected ? AppTheme.coral : AppTheme.muted)),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }

  Widget _buildRestaurantList() {
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('nearby'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 19, fontWeight: FontWeight.bold, color: AppTheme.dark)),
        GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MapScreen())), child: Text('map'.tr(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.coral))),
      ]),
    ),
    _filteredRestaurants.isEmpty
        ? Center(child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(children: [
              const Text('🍽️', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text('no_restaurants'.tr(), style: const TextStyle(fontSize: 14, color: AppTheme.muted)),
            ]),
          ))
        : ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _filteredRestaurants.length,
            itemBuilder: (context, index) => _buildRestaurantCard(_filteredRestaurants[index]),
          ),
    const SizedBox(height: 16),
  ]);
}

  Widget _buildRestaurantCard(Map<String, dynamic> r) {
    final photoUrl = r['photoUrl'] as String? ?? '';
    final hasPhoto = photoUrl.isNotEmpty;
    final openTime = r['openTime'] as String? ?? '09:00';
    final closeTime = r['closeTime'] as String? ?? '22:00';

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantDetailScreen(restaurant: r))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 12, offset: const Offset(0, 2))]),
        child: Column(children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: SizedBox(
              height: 130,
              child: hasPhoto
                  ? Stack(fit: StackFit.expand, children: [
                      Image.network(photoUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _buildGradientHeader(r)),
                      Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withValues(alpha: 0.3)]))),
                      _buildCardBadges(r),
                    ])
                  : _buildGradientHeader(r),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r['name'] as String, style: const TextStyle(fontFamily: 'serif', fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.dark)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.location_on_outlined, size: 11, color: AppTheme.muted),
                const SizedBox(width: 3),
                Text(r['distance'] as String, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                const SizedBox(width: 10),
                const Icon(Icons.access_time_outlined, size: 11, color: AppTheme.muted),
                const SizedBox(width: 3),
                Text(r['time'] as String, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                const SizedBox(width: 10),
                Text(r['price'] as String, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                const Spacer(),
                Text('$openTime - $closeTime', style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 6, children: (r['tags'] as List<String>).map((tag) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(6)),
                child: Text(tag, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.coral)),
              )).toList()),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _buildGradientHeader(Map<String, dynamic> r) {
    return Stack(fit: StackFit.expand, children: [
      Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [r['color1'] as Color, r['color2'] as Color], begin: Alignment.topLeft, end: Alignment.bottomRight))),
      Center(child: Container(width: 70, height: 70, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle), child: const Icon(Icons.restaurant, color: Colors.white, size: 32))),
      _buildCardBadges(r),
    ]);
  }

  Widget _buildCardBadges(Map<String, dynamic> r) {
    return Stack(children: [
      if (r['isOpen'] as bool)
        Positioned(top: 10, left: 10, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(7), border: Border.all(color: Colors.white.withValues(alpha: 0.3))),
          child: Row(children: [
            Container(width: 5, height: 5, decoration: const BoxDecoration(color: Color(0xFF4AE09B), shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text('open'.tr(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          ]),
        )),
      if (!(r['isOpen'] as bool))
        Positioned(top: 10, left: 10, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(7)),
          child: Row(children: [
            Container(width: 5, height: 5, decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text('closed'.tr(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          ]),
        )),
      Positioned(top: 10, right: 10, child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.95), borderRadius: BorderRadius.circular(9)),
        child: Row(children: [
          const Icon(Icons.star, color: Color(0xFFF59E0B), size: 12),
          const SizedBox(width: 3),
          Text(r['rating'] as String, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.dark)),
        ]),
      )),
    ]);
  }

  Widget _buildBottomNav() {
    final items = [
      {'icon': Icons.home_outlined, 'label': 'home'.tr()},
      {'icon': Icons.map_outlined, 'label': 'map'.tr()},
      {'icon': Icons.favorite_outline, 'label': 'favorites'.tr()},
      {'icon': Icons.person_outline, 'label': 'profile'.tr()},
    ];
    return Container(
      decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppTheme.border, width: 1)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4))]),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final isSelected = _selectedNav == index;
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedNav = index);
                  if (index == 1) Navigator.push(context, MaterialPageRoute(builder: (_) => const MapScreen()));
                  else if (index == 2) Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen()));
                  else if (index == 3) Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
                },
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(items[index]['icon'] as IconData, color: isSelected ? AppTheme.coral : AppTheme.muted, size: 22),
                  const SizedBox(height: 3),
                  Text(items[index]['label'] as String, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: isSelected ? AppTheme.coral : AppTheme.muted)),
                  if (isSelected) Container(margin: const EdgeInsets.only(top: 3), width: 4, height: 4, decoration: const BoxDecoration(color: AppTheme.coral, shape: BoxShape.circle)),
                ]),
              );
            }),
          ),
        ),
      ),
    );
  }
}
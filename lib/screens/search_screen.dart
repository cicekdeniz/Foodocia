import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'package:foodocia/services/translation_service.dart';
import 'restaurant_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedCategory = 0;
  String _sortBy = 'rating';
  bool _onlyOpen = false;
  double _maxPrice = 2000;
  List<String> _selectedDiets = [];
  List<String> _userDiets = [];
  List<Map<String, dynamic>> _allRestaurants = [];
  List<Map<String, dynamic>> _displayList = [];
  bool _isLoading = true;

  List<String> get _categories => [
    'all'.tr(), 'Türk', 'Kore', 'Çin', 'Japon' ,'Hint', 'Tatlı', 'Kahve', 'Kahvaltı',
  ];

  

  @override
  void initState() {
    super.initState();
    _loadUserDietsAndRestaurants();
  }

  Future<void> _loadUserDietsAndRestaurants() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (userDoc.exists) {
          _userDiets = List<String>.from(userDoc.data()?['diets'] ?? []);
          _selectedDiets = List.from(_userDiets);
          debugPrint('=== KULLANICI DİYETLERİ: $_userDiets');
        }
      } catch (e) {
        debugPrint('Diyet yüklenemedi: $e');
      }
    }
    await _loadRestaurants();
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

        // ✅ DEBUG: Her restoranın diets field'ını göster
        debugPrint('=== RESTORAN: ${data['name']} | diets: ${data['diets']}');

        if (langCode != 'tr') {
          final translated = await TranslationService.translateBatch(
            [name, cuisine, ...tags], googleLang,
          );
          name = translated[0];
          cuisine = translated[1];
          tags = translated.sublist(2);
        }

        return {
          'id': doc.id,
          'name': name,
          'cuisine': cuisine,
          'distance': data['distance'] ?? '',
          'distanceNum': _extractDistance(data['distance'] ?? ''),
          'time': data['time'] ?? '',
          'price': data['price'] ?? '',
          'priceMax': _extractMaxPrice(data['price'] ?? ''),
          'rating': data['rating'] ?? '0',
          'ratingNum': double.tryParse(data['rating']?.toString() ?? '0') ?? 0.0,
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
        };
      }));

      if (mounted) {
        setState(() {
          _allRestaurants = list;
          _isLoading = false;
          _applyFilters();
        });
      }
    } catch (e) {
      debugPrint('Restoran yükleme HATA: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
  final selectedCat = _selectedCategory == 0
      ? ''
      : _categories[_selectedCategory].toLowerCase();

  var list = _allRestaurants.where((r) {
    // 1. Metin arama
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      if (!(r['name'] as String).toLowerCase().contains(q) &&
          !(r['cuisine'] as String).toLowerCase().contains(q) &&
          !(r['tags'] as List<String>).any((t) => t.toLowerCase().contains(q))) {
        debugPrint('${r['name']} — METİN FİLTRESİNDE ELENDİ');
        return false;
      }
    }

    // 2. Kategori
    if (_selectedCategory != 0) {
  final categoryKeywords = {
    1: ['türk', 'turkish', 'türkiye', 'kebap', 'döner'],
    2: ['kore', 'korean', 'korece'],
    3: ['çin', 'chinese', 'china', 'asya'],
    4: ['japon', 'japanese', 'sushi', 'ramen'],
    5: ['hint', 'indian', 'india', 'curry'],
    6: ['tatlı', 'sweet', 'dessert', 'pastane'],
    7: ['kahve', 'coffee', 'cafe', 'kafeterya'],
    8: ['kahvaltı', 'breakfast'],
  };
  final keywords = categoryKeywords[_selectedCategory] ?? [];
  final cuisine = (r['cuisine'] as String).toLowerCase();
  final tags = (r['tags'] as List<String>).map((t) => t.toLowerCase()).toList();
  final name = (r['name'] as String).toLowerCase();

  debugPrint('KATEGORİ: $_selectedCategory | keywords: $keywords');
  debugPrint('RESTORAN: ${r['name']} | cuisine: $cuisine | tags: $tags');

  if (!keywords.any((kw) => cuisine.contains(kw) || tags.any((t) => t.contains(kw)) || name.contains(kw))) {
    debugPrint('❌ ELENDİ: ${r['name']}');
    return false;
  }
  debugPrint('✅ GEÇTİ: ${r['name']}');
}

    // 3. Sadece açık
    if (_onlyOpen && !(r['isOpen'] as bool)) {
      debugPrint('${r['name']} — KAPALI ELENDİ');
      return false;
    }

    // 4. Fiyat
    debugPrint('${r['name']} — priceMax: ${r['priceMax']}, maxPrice: $_maxPrice');
    if ((r['priceMax'] as int) > _maxPrice) {
      debugPrint('${r['name']} — FİYAT FİLTRESİNDE ELENDİ');
      return false;
    }

    // 5. Diyet
    if (_selectedDiets.isNotEmpty) {
      final restaurantDiets = List<String>.from(r['diets'] ?? []);
      final hasMatch = _selectedDiets.any((d) => restaurantDiets.contains(d));
      if (!hasMatch) {
        debugPrint('${r['name']} — DİYET FİLTRESİNDE ELENDİ');
        return false;
      }
    }

    return true;
  }).toList();

  list.sort((a, b) {
    switch (_sortBy) {
      case 'rating':
        return (b['ratingNum'] as double).compareTo(a['ratingNum'] as double);
      case 'price':
        return (a['priceMax'] as int).compareTo(b['priceMax'] as int);
      case 'distance':
        return (a['distanceNum'] as int).compareTo(b['distanceNum'] as int);
      default:
        return 0;
    }
  });

  _displayList = list;
  debugPrint('=== DISPLAY LIST: ${_displayList.map((r) => r['name']).toList()}');
}

  int _extractMaxPrice(String price) {
    final matches = RegExp(r'(\d+)').allMatches(price.replaceAll('₺', ''));
    if (matches.isEmpty) return 100;
    return matches.map((m) => int.tryParse(m.group(1) ?? '0') ?? 0).reduce((a, b) => a > b ? a : b);
  }
  bool _isOpenNow(Map<String, dynamic> data) {
  final openTime = data['openTime'] as String? ?? '09:00';
  final closeTime = data['closeTime'] as String? ?? '22:00';
  final now = TimeOfDay.now();
  final openParts = openTime.split(':');
  final closeParts = closeTime.split(':');
  if (openParts.length < 2 || closeParts.length < 2) {
    return data['isOpen'] ?? false;
  }
  final openMinutes = int.parse(openParts[0]) * 60 + int.parse(openParts[1]);
  final closeMinutes = int.parse(closeParts[0]) * 60 + int.parse(closeParts[1]);
  final nowMinutes = now.hour * 60 + now.minute;
  if (closeMinutes > openMinutes) {
    return nowMinutes >= openMinutes && nowMinutes < closeMinutes;
  } else {
    return nowMinutes >= openMinutes || nowMinutes < closeMinutes;
  }
}

  int _extractDistance(String dist) {
    if (dist.isEmpty) return 9999;
    final lower = dist.toLowerCase();
    final numMatch = RegExp(r'[\d.]+').firstMatch(lower);
    final num = double.tryParse(numMatch?.group(0) ?? '0') ?? 0;
    return lower.contains('km') ? (num * 1000).toInt() : num.toInt();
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
        _buildFilters(),
        if (!_isLoading) Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${_displayList.length} ${'results'.tr()}',
                style: const TextStyle(fontSize: 13, color: AppTheme.muted, fontWeight: FontWeight.w600)),
            Row(children: [
              _sortChip('rating'.tr(), 'rating'),
              _sortChip('distance'.tr(), 'distance'),
              _sortChip('price'.tr(), 'price'),
            ]),
          ]),
        ),
        if (_selectedDiets.isNotEmpty && !_isLoading)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.green.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.eco_outlined, color: AppTheme.green, size: 14),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text('Diyet tercihlerinize uygun restoranlar gösteriliyor',
                      style: TextStyle(fontSize: 11, color: AppTheme.green, fontWeight: FontWeight.w600)),
                ),
                GestureDetector(
                  onTap: () => setState(() {
                    _selectedDiets = [];
                    _applyFilters();
                  }),
                  child: const Icon(Icons.close, color: AppTheme.green, size: 14),
                ),
              ]),
            ),
          ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.coral))
              : _displayList.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text('🔍', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      Text(
                        _selectedDiets.isNotEmpty
                            ? 'Bu diyete uygun restoran bulunamadı'
                            : 'no_results'.tr(),
                        style: const TextStyle(fontSize: 15, color: AppTheme.muted, fontWeight: FontWeight.w600),
                      ),
                    ]))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: _displayList.length,
                      itemBuilder: (context, i) => _buildCard(_displayList[i]),
                    ),
        ),
      ]),
    );
  }

  Widget _sortChip(String label, String value) {
    final isSelected = _sortBy == value;
    return GestureDetector(
      onTap: () => setState(() {
        _sortBy = value;
        _applyFilters();
      }),
      child: Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.coral : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? AppTheme.coral : AppTheme.border),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : AppTheme.muted)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: AppTheme.headerGradient)),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.arrow_back_ios_new, size: 16, color: Colors.white)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (v) => setState(() {
                  _searchQuery = v;
                  _applyFilters();
                }),
                decoration: InputDecoration(
                  hintText: 'search_hint'.tr(),
                  hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: AppTheme.muted, size: 18),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            )),
          ]),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      color: Colors.white,
      child: Column(children: [
        SizedBox(
          height: 48,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            itemCount: _categories.length,
            itemBuilder: (context, i) {
              final isSelected = _selectedCategory == i;
              return GestureDetector(
                onTap: () => setState(() {
                  _selectedCategory = i;
                  _applyFilters();
                }),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                      color: isSelected ? AppTheme.coral : AppTheme.soft,
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(_categories[i], style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : AppTheme.muted)),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Row(children: [
            GestureDetector(
              onTap: () => setState(() {
                _onlyOpen = !_onlyOpen;
                _applyFilters();
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: _onlyOpen ? AppTheme.green : AppTheme.soft,
                    borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  Icon(Icons.circle, size: 8, color: _onlyOpen ? Colors.white : AppTheme.muted),
                  const SizedBox(width: 5),
                  Text('only_open'.tr(), style: TextStyle(fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _onlyOpen ? Colors.white : AppTheme.muted)),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            Text('price'.tr(), style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
            Expanded(child: Slider(
                value: _maxPrice, min: 20, max: 2000,
                activeColor: AppTheme.coral,
                onChanged: (v) => setState(() {
                  _maxPrice = v;
                  _applyFilters();
                }))),
            Text('${_maxPrice.round()}₺',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.coral)),
          ]),
        ),
        
        const SizedBox(height: 8),
        const Divider(height: 1, color: AppTheme.border),
      ]),
    );
  }

  Widget _buildCard(Map<String, dynamic> r) {
    final restaurantDiets = List<String>.from(r['diets'] ?? []);
    final matchCount = _selectedDiets.where((d) => restaurantDiets.contains(d)).length;
    final hasMatch = _selectedDiets.isNotEmpty && matchCount > 0;

    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => RestaurantDetailScreen(restaurant: r))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10, offset: const Offset(0, 2))],
          border: hasMatch
              ? Border.all(color: AppTheme.green.withValues(alpha: 0.4), width: 1.5)
              : null,
        ),
        child: Row(children: [
          Container(
            width: 85, height: 85,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [r['color1'] as Color, r['color2'] as Color],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
            ),
            child: const Icon(Icons.restaurant, color: Colors.white, size: 32),
          ),
          Expanded(child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Text(r['name'] as String,
                    style: const TextStyle(fontFamily: 'serif', fontSize: 14,
                        fontWeight: FontWeight.bold, color: AppTheme.dark))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: (r['isOpen'] as bool) ? const Color(0xFFD1FAE5) : const Color(0xFFFFE4E4),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text((r['isOpen'] as bool) ? 'open'.tr() : 'closed'.tr(),
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700,
                          color: (r['isOpen'] as bool) ? AppTheme.green : AppTheme.coral)),
                ),
              ]),
              const SizedBox(height: 2),
              Text(r['cuisine'] as String,
                  style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
              const SizedBox(height: 5),
              Row(children: [
                const Icon(Icons.star, color: Color(0xFFF59E0B), size: 12),
                const SizedBox(width: 3),
                Text(r['rating'] as String,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.dark)),
                const SizedBox(width: 8),
                const Icon(Icons.location_on_outlined, size: 11, color: AppTheme.muted),
                const SizedBox(width: 2),
                Text(r['distance'] as String,
                    style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                const SizedBox(width: 8),
                Text(r['price'] as String,
                    style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
              ]),
              const SizedBox(height: 5),
              Row(children: [
                Expanded(
                  child: Wrap(spacing: 5,
                      children: (r['tags'] as List<String>).map((tag) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                            color: AppTheme.soft, borderRadius: BorderRadius.circular(5)),
                        child: Text(tag, style: const TextStyle(fontSize: 9,
                            fontWeight: FontWeight.w700, color: AppTheme.coral)),
                      )).toList()),
                ),
                if (hasMatch)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppTheme.green.withValues(alpha: 0.3)),
                    ),
                    child: Text('✅ Uygun', style: const TextStyle(fontSize: 9,
                        fontWeight: FontWeight.w700, color: AppTheme.green)),
                  ),
              ]),
            ]),
          )),
        ]),
      ),
    );
  }
}
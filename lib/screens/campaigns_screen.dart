import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'package:foodocia/services/translation_service.dart';
import 'restaurant_detail_screen.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  int _selectedFilter = 0;
  List<Map<String, dynamic>> _campaigns = [];
  List<Map<String, dynamic>> _restaurants = [];
  bool _isLoading = true;
  bool _dataLoaded = false;

  List<String> get _filters => [
    'all'.tr(),
    'active'.tr(),
    'this_week'.tr(),
    'discount'.tr(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dataLoaded) {
      _dataLoaded = true;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    try {
      final campSnap = await FirebaseFirestore.instance
          .collection('campaigns')
          .where('active', isEqualTo: true)
          .get();

      final restSnap = await FirebaseFirestore.instance
          .collection('restaurants')
          .get();

      final langCode = context.locale.languageCode;
      final googleLang = TranslationService.getGoogleLangCode(langCode);

      final Map<String, Map<String, dynamic>> restaurantMap = {};
      for (final doc in restSnap.docs) {
        final data = doc.data();
        String name = data['name'] ?? '';
        String cuisine = data['cuisine'] ?? '';
        List<String> tags = List<String>.from(data['tags'] ?? []);

        if (langCode != 'tr') {
          final translated = await TranslationService.translateBatch(
            [name, cuisine, ...tags], googleLang,
          );
          name = translated[0];
          cuisine = translated[1];
          tags = translated.sublist(2);
        }

        restaurantMap[doc.id] = {
          'id': doc.id,
          'name': name,
          'cuisine': cuisine,
          'distance': data['distance'] ?? '',
          'time': data['time'] ?? '15-25dk',
          'price': data['price'] ?? '',
          'rating': data['rating'] ?? '0',
          'isOpen': data['isOpen'] ?? false,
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
      }

      final campList = await Future.wait(campSnap.docs.map((doc) async {
        final data = doc.data();
        String title = data['title'] ?? '';
        String desc = data['desc'] ?? '';
        String discount = data['discount'] ?? '';

        if (langCode != 'tr' && (title.isNotEmpty || desc.isNotEmpty)) {
          final toTranslate = [title, desc, discount].where((s) => s.isNotEmpty).toList();
          final translated = await TranslationService.translateBatch(toTranslate, googleLang);
          int idx = 0;
          if (title.isNotEmpty) title = translated[idx++];
          if (desc.isNotEmpty) desc = translated[idx++];
          if (discount.isNotEmpty) discount = translated[idx++];
        }

        return {
          'id': doc.id,
          'restaurantId': data['restaurantId'] ?? '',
          'restaurantName': data['restaurantName'] ?? '',
          'restaurantPhoto': data['restaurantPhoto'] ?? '',
          'campaignPhoto': data['campaignPhoto'] ?? '', // ✅ yeni alan
          'title': title,
          'desc': desc,
          'discount': discount,
          'endDate': data['endDate'] ?? '',
          'emoji': data['emoji'] ?? '🎉',
          'active': data['active'] ?? true,
        };
      }));

      if (mounted) {
        setState(() {
          _campaigns = campList;
          _restaurants = restaurantMap.values.toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  List<Map<String, dynamic>> get _filtered {
    if (_selectedFilter == 0) return _campaigns;
    if (_selectedFilter == 1) return _campaigns.where((c) => c['active'] == true).toList();
    if (_selectedFilter == 3) return _campaigns.where((c) => (c['discount'] as String).isNotEmpty).toList();
    return _campaigns;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(children: [
        _buildHeader(),
        _buildFilters(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.coral))
              : _filtered.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text('🎉', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      Text('no_campaigns'.tr(), style: const TextStyle(fontSize: 14, color: AppTheme.muted)),
                    ]))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filtered.length,
                      itemBuilder: (context, i) => _buildCampaignCard(_filtered[i]),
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
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.white)),
            ),
            const SizedBox(width: 12),
            Text('campaigns'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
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
            itemCount: _filters.length,
            itemBuilder: (context, i) {
              final isSelected = _selectedFilter == i;
              return GestureDetector(
                onTap: () => setState(() => _selectedFilter = i),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: isSelected ? AppTheme.coral : AppTheme.soft, borderRadius: BorderRadius.circular(20)),
                  child: Text(_filters[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isSelected ? Colors.white : AppTheme.muted)),
                ),
              );
            },
          ),
        ),
        const Divider(height: 1, color: AppTheme.border),
      ]),
    );
  }

  Widget _buildCampaignCard(Map<String, dynamic> camp) {
    final restaurant = _restaurants.firstWhere(
      (r) => r['id'] == camp['restaurantId'],
      orElse: () => <String, dynamic>{},
    );
    final campaignPhoto = camp['campaignPhoto'] as String? ?? '';

    return GestureDetector(
      onTap: restaurant.isNotEmpty
          ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantDetailScreen(restaurant: restaurant)))
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 12, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          // ✅ Header — campaignPhoto varsa fotoğraf, yoksa gradient
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: SizedBox(
              height: 120,
              child: campaignPhoto.isNotEmpty
                  ? Stack(fit: StackFit.expand, children: [
                      Image.network(
                        campaignPhoto,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildCampaignGradient(camp, restaurant),
                      ),
                      // Karartma katmanı — yazılar okunabilsin
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
                          ),
                        ),
                      ),
                      _buildCampaignOverlay(camp),
                    ])
                  : _buildCampaignGradient(camp, restaurant),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: AppTheme.soft),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: (camp['restaurantPhoto'] as String).isNotEmpty
                      ? Image.network(camp['restaurantPhoto'] as String, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, color: AppTheme.coral, size: 20))
                      : const Icon(Icons.restaurant, color: AppTheme.coral, size: 20),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(camp['restaurantName'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.dark)),
                if ((camp['desc'] as String).isNotEmpty)
                  Text(camp['desc'] as String, style: const TextStyle(fontSize: 11, color: AppTheme.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
              const Icon(Icons.arrow_forward_ios, size: 13, color: AppTheme.muted),
            ]),
          ),
        ]),
      ),
    );
  }

  // Gradient arka plan (fotoğraf yoksa)
  Widget _buildCampaignGradient(Map<String, dynamic> camp, Map<String, dynamic> restaurant) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: restaurant.isNotEmpty
              ? [restaurant['color1'] as Color, restaurant['color2'] as Color]
              : [AppTheme.coral, AppTheme.coralLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: _buildCampaignOverlay(camp),
    );
  }

  // Kampanya overlay içeriği (emoji, başlık, indirim, tarih)
  Widget _buildCampaignOverlay(Map<String, dynamic> camp) {
    return Stack(children: [
      Positioned(right: -20, top: -20, child: Container(width: 120, height: 120, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), shape: BoxShape.circle))),
      Positioned(left: -30, bottom: -30, child: Container(width: 80, height: 80, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), shape: BoxShape.circle))),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(camp['emoji'] as String, style: const TextStyle(fontSize: 28)),
            const Spacer(),
            if ((camp['discount'] as String).isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8)],
                ),
                child: Text(camp['discount'] as String, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.coral)),
              ),
          ]),
          const Spacer(),
          Text(camp['title'] as String, style: const TextStyle(fontFamily: 'serif', fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
          if ((camp['endDate'] as String).isNotEmpty)
            Row(children: [
              const Icon(Icons.access_time, color: Colors.white60, size: 11),
              const SizedBox(width: 3),
              Text('${'campaign_end'.tr()}: ${camp['endDate']}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ]),
        ]),
      ),
    ]);
  }
}
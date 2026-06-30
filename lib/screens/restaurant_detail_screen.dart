import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'package:foodocia/services/translation_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'reservation_screen.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final Map<String, dynamic> restaurant;
  final bool openCampaigns;
  const RestaurantDetailScreen({super.key, required this.restaurant, this.openCampaigns = false});

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _menuItems = [];
  List<Map<String, dynamic>> _lastChanceItems = [];
  List<Map<String, dynamic>> _campaigns = [];
  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _googleReviews = [];
  bool _hasSonSans = false;
  bool _hasCampaigns = false;
  bool _isLoading = true;
  bool _isFavorite = false;
  bool _favLoading = false;
  bool _reviewsLoading = true;
  int _currentPhotoIndex = 0;
  double _avgRating = 0.0;
  double _googleRating = 0.0;
  String _reviewSummary = '';
  bool _summaryLoading = false;
  bool _dataLoaded = false;

  int _selectedStar = 0;
  final _reviewController = TextEditingController();
  bool _submitting = false;

  final _user = FirebaseAuth.instance.currentUser;
  static const String _geminiKey = 'AIzaSyByKzpRYciZSfAJnVWkGOmMQeqV3vsj8XU';
  static const String _apiKey = 'AIzaSyA0PAIWb7wuY5vBNJ0P6eExJYXypvil2Ig';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dataLoaded) {
      _dataLoaded = true;
      _loadData();
      _checkFavorite();
    }
  }

  int get _tabCount {
    int count = 3;
    if (_hasSonSans) count++;
    if (_hasCampaigns) count++;
    return count;
  }

  int get _campaignTabIndex {
    int index = 3;
    if (_hasSonSans) index++;
    return index;
  }

  Future<void> _loadData() async {
    final restaurantId = widget.restaurant['id'] as String? ?? '';
    final langCode = context.locale.languageCode;
    final googleLang = TranslationService.getGoogleLangCode(langCode);

    final menuSnap = await FirebaseFirestore.instance
        .collection('menuItems')
        .where('restaurantId', isEqualTo: restaurantId)
        .get();

    final lcSnap = await FirebaseFirestore.instance
        .collection('lastChance')
        .where('restaurantId', isEqualTo: restaurantId)
        .get();

    final campSnap = await FirebaseFirestore.instance
        .collection('campaigns')
        .where('restaurantId', isEqualTo: restaurantId)
        .where('active', isEqualTo: true)
        .get();

    final menuList = await Future.wait(menuSnap.docs.map((d) async {
      final data = d.data();
      String name = data['name'] ?? '';
      String desc = data['desc'] ?? '';
      String category = data['category'] ?? '';
      if (langCode != 'tr') {
        final translated = await TranslationService.translateBatch([name, desc, category], googleLang);
        name = translated[0]; desc = translated[1]; category = translated[2];
      }
      return {'id': d.id, ...data, 'name': name, 'desc': desc, 'category': category, 'photoUrl': data['photoUrl'] ?? ''};
    }));

    final lcList = await Future.wait(lcSnap.docs.map((d) async {
      final data = d.data();
      String name = data['name'] ?? '';
      String desc = data['desc'] ?? '';
      if (langCode != 'tr') {
        final translated = await TranslationService.translateBatch([name, desc], googleLang);
        name = translated[0]; desc = translated[1];
      }
      return {
        'id': d.id, ...data,
        'name': name, 'desc': desc,
        'photoUrl': data['photoUrl'] ?? '', // ✅
      };
    }));

    final campList = await Future.wait(campSnap.docs.map((d) async {
      final data = d.data();
      String title = data['title'] ?? '';
      String desc = data['desc'] ?? '';
      String discount = data['discount'] ?? '';

      if (langCode != 'tr' && title.isNotEmpty) {
        final toTranslate = <String>[];
        if (title.isNotEmpty) toTranslate.add(title);
        if (desc.isNotEmpty) toTranslate.add(desc);
        if (discount.isNotEmpty) toTranslate.add(discount);
        final translated = await TranslationService.translateBatch(toTranslate, googleLang);
        int idx = 0;
        if (title.isNotEmpty) title = translated[idx++];
        if (desc.isNotEmpty) desc = translated[idx++];
        if (discount.isNotEmpty) discount = translated[idx++];
      }

      return {
        'id': d.id, ...data,
        'title': title, 'desc': desc, 'discount': discount,
        'campaignPhoto': data['campaignPhoto'] ?? '', // ✅
      };
    }));

    if (mounted) {
      setState(() {
        _menuItems = menuList;
        _lastChanceItems = lcList;
        _campaigns = campList;
        _hasSonSans = lcList.isNotEmpty;
        _hasCampaigns = campList.isNotEmpty;
        _tabController = TabController(length: _tabCount, vsync: this);
        _isLoading = false;
      });

      if (widget.openCampaigns && _hasCampaigns) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _tabController.animateTo(_campaignTabIndex);
        });
      }
    }

    await _loadReviews();
    final placeId = widget.restaurant['placeId'] as String? ?? '';
    if (placeId.isNotEmpty) await _loadGoogleReviews(placeId);
  }

  Future<void> _loadReviews() async {
    final restaurantId = widget.restaurant['id'] as String? ?? '';
    try {
      final snap = await FirebaseFirestore.instance
          .collection('reviews')
          .where('restaurantId', isEqualTo: restaurantId)
          .orderBy('createdAt', descending: true)
          .get();
      final list = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      double avg = 0;
      if (list.isNotEmpty) {
        avg = list.map((r) => (r['rating'] as num? ?? 0).toDouble()).reduce((a, b) => a + b) / list.length;
      }
      if (mounted) setState(() { _reviews = list; _avgRating = avg; _reviewsLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _reviewsLoading = false);
    }
  }

  Future<void> _loadGoogleReviews(String placeId) async {
    final url = 'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$placeId&fields=rating,user_ratings_total,reviews&language=tr&key=$_apiKey';
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = data['result'];
        if (result != null && mounted) {
          final reviews = List<Map<String, dynamic>>.from(result['reviews'] ?? []);
          setState(() { _googleRating = (result['rating'] ?? 0.0).toDouble(); _googleReviews = reviews; });
          if (reviews.isNotEmpty) await _generateSummary(reviews);
        }
      }
    } catch (e) { /* sessizce geç */ }
  }

  Future<void> _generateSummary(List<Map<String, dynamic>> googleReviews) async {
    if (mounted) setState(() => _summaryLoading = true);
    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _geminiKey);
      final texts = googleReviews.take(5).map((r) => '${r['rating']} yıldız: ${r['text']}').join('\n');
      final prompt = 'Aşağıdaki Google restoran yorumlarını tek kısa Türkçe cümleyle özetle (max 15 kelime):\n$texts';
      final response = await model.generateContent([Content.text(prompt)]);
      if (mounted) setState(() { _reviewSummary = response.text ?? ''; _summaryLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _summaryLoading = false);
    }
  }

  Future<void> _submitReview() async {
    if (_user == null || _selectedStar == 0 || _reviewController.text.trim().isEmpty) return;
    setState(() => _submitting = true);
    final existing = await FirebaseFirestore.instance
        .collection('reviews')
        .where('restaurantId', isEqualTo: widget.restaurant['id'])
        .where('userId', isEqualTo: _user!.uid)
        .get();
    if (existing.docs.isNotEmpty) {
      if (mounted) { setState(() => _submitting = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('already_reviewed'.tr()), backgroundColor: Colors.orange)); }
      return;
    }
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(_user!.uid).get();
    final userName = userDoc.data()?['name'] ?? 'user'.tr();
    await FirebaseFirestore.instance.collection('reviews').add({
      'restaurantId': widget.restaurant['id'], 'restaurantName': widget.restaurant['name'],
      'userId': _user!.uid, 'userName': userName,
      'rating': _selectedStar, 'comment': _reviewController.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    _reviewController.clear();
    if (mounted) setState(() { _selectedStar = 0; _submitting = false; });
    await _loadReviews();
  }

  Future<void> _checkFavorite() async {
    if (_user == null) return;
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(_user!.uid).get();
    final favorites = List<String>.from(userDoc.data()?['favorites'] ?? []);
    if (mounted) setState(() => _isFavorite = favorites.contains(widget.restaurant['id']));
  }

  Future<void> _toggleFavorite() async {
    if (_user == null) return;
    setState(() => _favLoading = true);
    final userRef = FirebaseFirestore.instance.collection('users').doc(_user!.uid);
    final userDoc = await userRef.get();
    final List<String> favorites = List<String>.from(userDoc.data()?['favorites'] ?? []);
    final restaurantId = widget.restaurant['id'] as String;
    if (_isFavorite) favorites.remove(restaurantId); else favorites.add(restaurantId);
    await userRef.update({'favorites': favorites});
    if (mounted) {
      setState(() { _isFavorite = !_isFavorite; _favLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isFavorite ? 'added_favorites'.tr() : 'removed_favorites'.tr()),
        backgroundColor: _isFavorite ? AppTheme.coral : AppTheme.muted,
        duration: const Duration(seconds: 2),
      ));
    }
  }

  @override
  void dispose() {
    if (!_isLoading) _tabController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(backgroundColor: AppTheme.cream, body: Center(child: CircularProgressIndicator(color: AppTheme.coral)));
    }
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [_buildSliverHeader()],
        body: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            color: Colors.white,
            child: SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]), borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))]),
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReservationScreen(restaurant: widget.restaurant))),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  icon: const Icon(Icons.calendar_today_outlined, color: Colors.white, size: 16),
                  label: Text('reservation'.tr(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ),
          ),
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: AppTheme.coral,
              unselectedLabelColor: AppTheme.muted,
              indicatorColor: AppTheme.coral,
              indicatorWeight: 2.5,
              isScrollable: true,
              labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              tabs: [
                Tab(text: 'menu'.tr()),
                Tab(text: 'contact'.tr()),
                Tab(text: 'reviews'.tr()),
                if (_hasSonSans) Tab(text: 'last_chance'.tr()),
                if (_hasCampaigns) Tab(text: 'campaigns'.tr()),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildMenuTab(),
                _buildContactTab(),
                _buildReviewsTab(),
                if (_hasSonSans) _buildSonSansTab(),
                if (_hasCampaigns) _buildCampaignsTab(),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildSliverHeader() {
    final r = widget.restaurant;
    final photos = r['photos'] as List<String>? ?? [];
    final photoUrl = r['photoUrl'] as String? ?? '';
    final allPhotos = photoUrl.isNotEmpty ? [photoUrl, ...photos.where((p) => p != photoUrl).toList()] : photos;
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      backgroundColor: Colors.white,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(margin: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.arrow_back_ios_new, size: 16, color: AppTheme.dark)),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(10)),
          child: _favLoading
              ? const Padding(padding: EdgeInsets.all(8), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.coral)))
              : IconButton(icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border, color: AppTheme.coral, size: 18), onPressed: _toggleFavorite),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: allPhotos.isNotEmpty ? _buildPhotoSlider(allPhotos, r) : _buildGradientHeader(r),
      ),
    );
  }

  Widget _buildPhotoSlider(List<String> photos, Map<String, dynamic> r) {
    return Stack(children: [
      PageView.builder(
        itemCount: photos.length,
        onPageChanged: (i) => setState(() => _currentPhotoIndex = i),
        itemBuilder: (context, i) => Stack(fit: StackFit.expand, children: [
          Image.network(photos[i], fit: BoxFit.cover,
            loadingBuilder: (_, child, p) => p == null ? child : Container(color: Colors.grey[200], child: const Center(child: CircularProgressIndicator(color: AppTheme.coral, strokeWidth: 2))),
            errorBuilder: (_, __, ___) => _buildGradientHeader(r)),
          Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withValues(alpha: 0.6)]))),
        ]),
      ),
      if (photos.length > 1) ...[
        Positioned(top: 60, right: 14, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.photo_library_outlined, color: Colors.white, size: 12),
            const SizedBox(width: 4),
            Text('${_currentPhotoIndex + 1}/${photos.length}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
        )),
        Positioned(bottom: 72, left: 0, right: 0, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(photos.length, (i) => AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: _currentPhotoIndex == i ? 18 : 6, height: 6,
          decoration: BoxDecoration(color: _currentPhotoIndex == i ? Colors.white : Colors.white.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(3)),
        )))),
      ],
      _buildHeaderInfo(r),
    ]);
  }

  Widget _buildGradientHeader(Map<String, dynamic> r) {
    return Stack(children: [
      Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [r['color1'] as Color, r['color2'] as Color], begin: Alignment.topLeft, end: Alignment.bottomRight))),
      Center(child: Container(width: 90, height: 90, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle), child: const Icon(Icons.restaurant, color: Colors.white, size: 44))),
      _buildHeaderInfo(r),
    ]);
  }

  Widget _buildHeaderInfo(Map<String, dynamic> r) {
    return Positioned(
      bottom: 0, left: 0, right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black.withValues(alpha: 0.7), Colors.transparent])),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r['name'] as String, style: const TextStyle(fontFamily: 'serif', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.star, color: Color(0xFFF59E0B), size: 14),
            const SizedBox(width: 4),
            Text(_avgRating > 0 ? _avgRating.toStringAsFixed(1) : r['rating'] as String, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(width: 12),
            const Icon(Icons.location_on_outlined, color: Colors.white70, size: 13),
            const SizedBox(width: 3),
            Text(r['distance'] as String, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: (r['isOpen'] as bool) ? const Color(0xFF4AE09B) : Colors.red, borderRadius: BorderRadius.circular(5)),
              child: Text((r['isOpen'] as bool) ? 'open'.tr() : 'closed'.tr(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          ]),
        ]),
      ),
    );
  }

  // ── ✅ KAMPANYA TAB — fotoğraf desteği eklendi ──
  Widget _buildCampaignsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1A0A3A), Color(0xFF2D1B69)]), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Text('🎉', style: TextStyle(fontSize: 32)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('campaigns'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 4),
              Text('campaign_banner_sub'.tr(), style: const TextStyle(fontSize: 11, color: Colors.white70, height: 1.4)),
            ])),
          ]),
        ),
        const SizedBox(height: 16),
        ..._campaigns.map((camp) {
          final campaignPhoto = camp['campaignPhoto'] as String? ?? '';
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 2))],
            ),
            child: Column(children: [
              // ✅ Kampanya fotoğrafı varsa göster, yoksa restoran renkleriyle gradient
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                child: SizedBox(
                  height: 100,
                  child: campaignPhoto.isNotEmpty
                      ? Stack(fit: StackFit.expand, children: [
                          Image.network(campaignPhoto, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _buildCampGradient(camp)),
                          Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withValues(alpha: 0.5)]))),
                          _buildCampOverlay(camp),
                        ])
                      : _buildCampGradient(camp),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  const Icon(Icons.access_time, color: AppTheme.muted, size: 13),
                  const SizedBox(width: 4),
                  Text(
                    (camp['endDate'] as String? ?? '').isNotEmpty ? '${'campaign_end'.tr()}: ${camp['endDate']}' : '',
                    style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                  ),
                  const Spacer(),
                  if ((camp['desc'] as String? ?? '').isNotEmpty)
                    Expanded(child: Text(camp['desc'] as String, style: const TextStyle(fontSize: 11, color: AppTheme.muted), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right)),
                ]),
              ),
            ]),
          );
        }),
      ],
    );
  }

  Widget _buildCampGradient(Map<String, dynamic> camp) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [widget.restaurant['color1'] as Color, widget.restaurant['color2'] as Color],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: _buildCampOverlay(camp),
    );
  }

  Widget _buildCampOverlay(Map<String, dynamic> camp) {
    return Stack(children: [
      Positioned(right: -20, top: -20, child: Container(width: 100, height: 100, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), shape: BoxShape.circle))),
      Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(camp['emoji'] as String? ?? '🎉', style: const TextStyle(fontSize: 24)),
            const Spacer(),
            if ((camp['discount'] as String? ?? '').isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Text(camp['discount'] as String, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.coral)),
              ),
          ]),
          const Spacer(),
          Text(camp['title'] as String? ?? '', style: const TextStyle(fontFamily: 'serif', fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
        ]),
      ),
    ]);
  }

  // ── ✅ SON ŞANS TAB — fotoğraf desteği eklendi ──
  Widget _buildSonSansTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1A472A), Color(0xFF2D6A4F)]), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Text('🍀', style: TextStyle(fontSize: 32)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('last_chance_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 4),
              Text('last_chance_desc'.tr(), style: const TextStyle(fontSize: 11, color: Colors.white70, height: 1.4)),
            ])),
          ]),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.access_time, color: Color(0xFF856404), size: 16),
            const SizedBox(width: 8),
            Text('valid_until'.tr(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF856404))),
          ]),
        ),
        const SizedBox(height: 16),
        ..._lastChanceItems.map((item) {
          final itemPhoto = item['photoUrl'] as String? ?? '';
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2D6A4F).withValues(alpha: 0.2)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Row(children: [
              // ✅ Fotoğraf varsa göster, yoksa emoji
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: itemPhoto.isNotEmpty
                    ? Image.network(
                        itemPhoto,
                        width: 70, height: 70,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildLcEmojiBox(item),
                      )
                    : _buildLcEmojiBox(item),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(item['name'] as String? ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.dark))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFFD8F3DC), borderRadius: BorderRadius.circular(6)),
                    child: Text('${item['stock']} ${'remaining'.tr()}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF1A472A))),
                  ),
                ]),
                const SizedBox(height: 3),
                Text(item['desc'] as String? ?? '', style: const TextStyle(fontSize: 11, color: AppTheme.muted, height: 1.4)),
                const SizedBox(height: 6),
                Row(children: [
                  Text(item['originalPrice'] as String? ?? '', style: const TextStyle(fontSize: 12, color: AppTheme.muted, decoration: TextDecoration.lineThrough)),
                  const SizedBox(width: 8),
                  Text(item['discountedPrice'] as String? ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF2D6A4F))),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppTheme.coral.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                    child: Text(item['discount'] as String? ?? '', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.coral)),
                  ),
                ]),
              ])),
            ]),
          );
        }),
      ],
    );
  }

  Widget _buildLcEmojiBox(Map<String, dynamic> item) {
    return Container(
      width: 70, height: 70,
      decoration: BoxDecoration(color: const Color(0xFFD8F3DC), borderRadius: BorderRadius.circular(14)),
      child: Center(child: Text(item['emoji'] as String? ?? '🍽️', style: const TextStyle(fontSize: 28))),
    );
  }

  // ── YORUMLAR TAB ──
  Widget _buildReviewsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1A0805), Color(0xFF3D1208)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(16)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('⭐', style: TextStyle(fontSize: 22)),
              const SizedBox(height: 2),
              Text(_googleRating > 0 ? _googleRating.toStringAsFixed(1) : widget.restaurant['rating'] as String? ?? '-', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              const Text('Google', style: TextStyle(fontSize: 9, color: Colors.white54, letterSpacing: 0.5)),
            ]),
            Container(width: 1, height: 44, color: Colors.white24, margin: const EdgeInsets.symmetric(horizontal: 14)),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.auto_awesome, color: AppTheme.peach, size: 12),
                const SizedBox(width: 5),
                Text('gemini_summary'.tr(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.peach, letterSpacing: 0.3)),
              ]),
              const SizedBox(height: 5),
              _summaryLoading
                  ? const SizedBox(height: 12, child: LinearProgressIndicator(color: AppTheme.coral, backgroundColor: Colors.white24))
                  : Text(
                      _reviewSummary.isNotEmpty ? _reviewSummary : _googleReviews.isEmpty ? 'no_google_review'.tr() : 'summary_generating'.tr(),
                      style: const TextStyle(fontSize: 12, color: Colors.white70, height: 1.4),
                    ),
            ])),
          ]),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
          child: Row(children: [
            Column(children: [
              Text(_avgRating > 0 ? _avgRating.toStringAsFixed(1) : '-', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.bold, color: AppTheme.dark, fontFamily: 'serif')),
              Row(children: List.generate(5, (i) => Icon(Icons.star, color: i < _avgRating.round() ? const Color(0xFFF59E0B) : AppTheme.border, size: 14))),
              const SizedBox(height: 4),
              Text('${_reviews.length} ${'app_reviews'.tr()}', style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
            ]),
            const SizedBox(width: 20),
            Expanded(child: Column(children: [5, 4, 3, 2, 1].map((star) {
              final count = _reviews.where((r) => (r['rating'] as num? ?? 0).round() == star).length;
              final ratio = _reviews.isEmpty ? 0.0 : count / _reviews.length;
              return _ratingBar(star, ratio);
            }).toList())),
          ]),
        ),
        const SizedBox(height: 12),
        if (_user != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('write_review'.tr(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.dark, fontFamily: 'serif')),
              const SizedBox(height: 12),
              Row(children: List.generate(5, (i) => GestureDetector(
                onTap: () => setState(() => _selectedStar = i + 1),
                child: Padding(padding: const EdgeInsets.only(right: 6), child: Icon(Icons.star, color: i < _selectedStar ? const Color(0xFFF59E0B) : AppTheme.border, size: 32)),
              ))),
              const SizedBox(height: 12),
              TextField(
                controller: _reviewController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'review_hint'.tr(),
                  hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.border)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.coral)),
                  contentPadding: const EdgeInsets.all(12),
                  fillColor: AppTheme.cream, filled: true,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submitReview,
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.coral, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), shadowColor: Colors.transparent),
                  child: _submitting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text('submit_review'.tr(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
        ],
        if (_reviewsLoading)
          const Center(child: CircularProgressIndicator(color: AppTheme.coral))
        else if (_reviews.isEmpty)
          Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(children: [
            const Text('💬', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text('no__reviews'.tr(), style: const TextStyle(fontSize: 14, color: AppTheme.muted), textAlign: TextAlign.center),
          ])))
        else
          ..._reviews.map((review) {
            final rating = (review['rating'] as num? ?? 0).toInt();
            final date = review['createdAt'] != null ? (review['createdAt'] as dynamic).toDate() : DateTime.now();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    Container(width: 36, height: 36, decoration: const BoxDecoration(color: AppTheme.soft, shape: BoxShape.circle), child: Center(child: Text(
                      (review['userName'] as String? ?? 'U').isNotEmpty ? (review['userName'] as String)[0].toUpperCase() : 'U',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.coral, fontSize: 15),
                    ))),
                    const SizedBox(width: 10),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(review['userName'] as String? ?? 'user'.tr(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.dark)),
                      Text('${date.day}.${date.month}.${date.year}', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                    ]),
                  ]),
                  Row(children: List.generate(5, (i) => Icon(Icons.star, color: i < rating ? const Color(0xFFF59E0B) : AppTheme.border, size: 13))),
                ]),
                const SizedBox(height: 10),
                Text(review['comment'] as String? ?? '', style: const TextStyle(fontSize: 13, color: AppTheme.muted, height: 1.5)),
              ]),
            );
          }),
      ],
    );
  }

  Widget _ratingBar(int star, double ratio) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        Text('$star', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
        const SizedBox(width: 6),
        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: ratio, backgroundColor: AppTheme.soft, valueColor: const AlwaysStoppedAnimation(Color(0xFFF59E0B)), minHeight: 6))),
      ]),
    );
  }

  Widget _buildMenuTab() {
    if (_menuItems.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('🍽️', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 12),
        Text('no_menu'.tr(), style: const TextStyle(fontSize: 14, color: AppTheme.muted)),
      ]));
    }
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final item in _menuItems) {
      final cat = item['category'] as String? ?? 'other'.tr();
      grouped.putIfAbsent(cat, () => []).add(item);
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: grouped.entries.map((entry) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(bottom: 10, top: 4), child: Text(entry.key, style: const TextStyle(fontFamily: 'serif', fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.dark))),
        ...entry.value.map((m) {
          final menuPhoto = m['photoUrl'] as String? ?? '';
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (menuPhoto.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(menuPhoto, width: 80, height: 80, fit: BoxFit.cover,
                    loadingBuilder: (_, child, p) => p == null ? child : Container(width: 80, height: 80, decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(10)), child: const Center(child: CircularProgressIndicator(color: AppTheme.coral, strokeWidth: 2))),
                    errorBuilder: (_, __, ___) => Container(width: 80, height: 80, decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.restaurant, color: AppTheme.muted, size: 32)),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text(m['name'] as String? ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.dark))),
                  const SizedBox(width: 8),
                  Text(m['price'] as String? ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.coral)),
                ]),
                const SizedBox(height: 4),
                Text(m['desc'] as String? ?? '', style: const TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.4)),
                const SizedBox(height: 6),
                Row(children: [
                  if ((m['cal'] as String? ?? '').isNotEmpty)
                    Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(5)), child: Text(m['cal'] as String? ?? '', style: const TextStyle(fontSize: 10, color: AppTheme.muted, fontWeight: FontWeight.w600))),
                  const SizedBox(width: 6),
                  Flexible(child: Wrap(spacing: 4, children: (m['allergens'] as List<dynamic>? ?? []).map((a) => Container(margin: const EdgeInsets.only(bottom: 2), padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(5)), child: Text(a.toString().tr(), style: const TextStyle(fontSize: 10, color: Color(0xFF856404), fontWeight: FontWeight.w600)))).toList())),
                ]),
              ])),
            ]),
          );
        }),
        const SizedBox(height: 8),
      ])).toList(),
    );
  }

  Widget _buildContactTab() {
    final r = widget.restaurant;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _contactCard(icon: Icons.location_on_outlined, title: 'address'.tr(), value: r['address'] as String? ?? 'Göreme, Nevşehir'),
        _contactCard(icon: Icons.phone_outlined, title: 'phone'.tr(), value: r['phone'] as String? ?? '-'),
        _contactCard(icon: Icons.language_outlined, title: 'website'.tr(), value: r['website'] as String? ?? '-'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('working_hours'.tr(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.dark)),
            const SizedBox(height: 12),
            _workingHoursRow('monday_friday'.tr(), '09:00 - 22:00'),
            _workingHoursRow('saturday'.tr(), '10:00 - 23:00'),
            _workingHoursRow('sunday'.tr(), '10:00 - 21:00'),
          ]),
        ),
      ],
    );
  }

  Widget _workingHoursRow(String day, String hours) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(day, style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
        Text(hours, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.dark)),
      ]),
    );
  }

  Widget _contactCard({required IconData icon, required String title, required String value}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Row(children: [
        Container(width: 40, height: 40, decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: AppTheme.coral, size: 18)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.dark)),
        ])),
      ]),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'restaurant_detail_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  String _timeAgo(dynamic timestamp) {
    if (timestamp == null) return '';
    try {
      final dt = (timestamp as dynamic).toDate() as DateTime;
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'just_now'.tr();
      if (diff.inMinutes < 60) return '${diff.inMinutes} ${'min_ago'.tr()}';
      if (diff.inHours < 24) return '${diff.inHours} ${'hour_ago'.tr()}';
      return '${diff.inDays} ${'dayn_ago'.tr()}';
    } catch (e) {
      return '';
    }
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'reservation_confirmed': return Icons.calendar_today_outlined;
      case 'reservation_cancelled': return Icons.cancel_outlined;
      case 'campaign': return Icons.local_offer_outlined;
      default: return Icons.notifications_outlined;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'reservation_confirmed': return AppTheme.green;
      case 'reservation_cancelled': return AppTheme.coral;
      case 'campaign': return const Color(0xFFF59E0B);
      default: return AppTheme.muted;
    }
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  Future<void> _onTapNotification(
    BuildContext context,
    DocumentSnapshot doc,
    Map<String, dynamic> data,
    String type,
  ) async {
    // Okundu olarak işaretle
    await doc.reference.update({'read': true});

    // Kampanya bildirimine tıklanınca restorana git
    if (type == 'campaign') {
      final restaurantId = data['restaurantId'] as String? ?? '';
      if (restaurantId.isEmpty) return;

      final restSnap = await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurantId)
          .get();

      if (restSnap.exists && context.mounted) {
        final restData = restSnap.data()!;
        final restaurant = {
          'id': restSnap.id,
          ...restData,
          'color1': _hexToColor(restData['color1'] as String? ?? '#FF6B5B'),
          'color2': _hexToColor(restData['color2'] as String? ?? '#FFAB91'),
          'tags': List<String>.from(restData['tags'] ?? []),
          'photos': List<String>.from(restData['photos'] ?? []),
          'diets': List<String>.from(restData['diets'] ?? []),
          'isOpen': restData['isOpen'] ?? false,
          'lat': (restData['lat'] as num?)?.toDouble() ?? 38.6431,
          'lng': (restData['lng'] as num?)?.toDouble() ?? 34.8289,
          'distance': restData['distance'] ?? '',
          'time': restData['time'] ?? '',
          'price': restData['price'] ?? '',
          'rating': restData['rating'] ?? '0',
          'address': restData['address'] ?? '',
          'phone': restData['phone'] ?? '',
          'website': restData['website'] ?? '',
          'placeId': restData['placeId'] ?? '',
          'photoUrl': restData['photoUrl'] ?? '',
          'openTime': restData['openTime'] ?? '09:00',
          'closeTime': restData['closeTime'] ?? '22:00',
        };

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RestaurantDetailScreen(
              restaurant: restaurant,
              openCampaigns: true, // ✅ Kampanya sekmesini direkt aç
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(children: [
        _buildHeader(context, user),
        Expanded(
          child: user == null
              ? Center(child: Text('no_notifications'.tr(), style: const TextStyle(color: AppTheme.muted)))
              : StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('notifications')
                      .where('userId', isEqualTo: user.uid)
                      .orderBy('createdAt', descending: true)
                      .limit(50)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppTheme.coral));
                    }

                    final docs = snapshot.data?.docs ?? [];

                    if (docs.isEmpty) {
                      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('🔔', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        Text('no_notifications'.tr(), style: const TextStyle(fontSize: 14, color: AppTheme.muted)),
                      ]));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, i) {
                        final data = docs[i].data() as Map<String, dynamic>;
                        final isRead = data['read'] as bool? ?? false;
                        final type = data['type'] as String? ?? '';

                        return GestureDetector(
                          onTap: () => _onTapNotification(context, docs[i], data, type),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isRead ? Colors.white : AppTheme.soft,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isRead ? AppTheme.border : AppTheme.coral.withValues(alpha: 0.2),
                              ),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
                            ),
                            child: Row(children: [
                              Container(
                                width: 44, height: 44,
                                decoration: BoxDecoration(
                                  color: _colorForType(type).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(_iconForType(type), color: _colorForType(type), size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                  Expanded(child: Text(
                                    data['title'] as String? ?? '',
                                    style: TextStyle(fontSize: 13, fontWeight: isRead ? FontWeight.w600 : FontWeight.w800, color: AppTheme.dark),
                                  )),
                                  if (!isRead)
                                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.coral, shape: BoxShape.circle)),
                                ]),
                                const SizedBox(height: 3),
                                Text(data['body'] as String? ?? '', style: const TextStyle(fontSize: 11, color: AppTheme.muted, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Row(children: [
                                  Text(_timeAgo(data['createdAt']), style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
                                  if (type == 'campaign') ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(color: const Color(0xFFF59E0B).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(5)),
                                      child: Text('campaigns'.tr(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFFF59E0B))),
                                    ),
                                  ],
                                ]),
                              ])),
                              if (type == 'campaign')
                                const Padding(
                                  padding: EdgeInsets.only(left: 8),
                                  child: Icon(Icons.arrow_forward_ios, size: 12, color: AppTheme.muted),
                                ),
                            ]),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ]),
    );
  }

  Widget _buildHeader(BuildContext context, User? user) {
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
            Expanded(child: Text('notifications_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white))),
            if (user != null)
              GestureDetector(
                onTap: () async {
                  final snap = await FirebaseFirestore.instance
                      .collection('notifications')
                      .where('userId', isEqualTo: user.uid)
                      .where('read', isEqualTo: false)
                      .get();
                  for (final doc in snap.docs) {
                    await doc.reference.update({'read': true});
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                  child: Text('mark_all_read'.tr(), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
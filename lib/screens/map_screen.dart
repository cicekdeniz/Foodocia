import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:ui' as ui;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'restaurant_detail_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  List<Map<String, dynamic>> _restaurants = [];
  Map<String, dynamic>? _selectedRestaurant;
  bool _isLoading = true;
  final MapController _mapController = MapController();
  LatLng? _userLocation;
  List<LatLng> _routePoints = [];
  bool _routeLoading = false;

  static const LatLng _center = LatLng(38.6280, 34.7230);

  final List<Color> _markerColors = [
    const Color(0xFFE8473F),
    const Color(0xFF2D9B6F),
    const Color(0xFF1565C0),
    const Color(0xFFF59E0B),
    const Color(0xFF7C3AED),
    const Color(0xFFDB2777),
    const Color(0xFF0891B2),
    const Color(0xFF059669),
    const Color(0xFFDC2626),
    const Color(0xFF7C2D12),
  ];

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
        });
        _mapController.move(_userLocation!, 15);
      }
    } catch (e) {
      // sessizce geç
    }
  }

  Future<void> _getRoute(LatLng destination) async {
    if (_userLocation == null) return;
    setState(() { _routeLoading = true; _routePoints = []; });

    try {
      final url = 'https://router.project-osrm.org/route/v1/driving/'
          '${_userLocation!.longitude},${_userLocation!.latitude};'
          '${destination.longitude},${destination.latitude}'
          '?overview=full&geometries=geojson';

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final coords = data['routes'][0]['geometry']['coordinates'] as List;
        final points = coords.map((c) => LatLng(c[1] as double, c[0] as double)).toList();
        if (mounted) setState(() { _routePoints = points; _routeLoading = false; });
      }
    } catch (e) {
      if (mounted) setState(() => _routeLoading = false);
    }
  }

  Future<void> _loadRestaurants() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('restaurants').get();
      final list = snap.docs.map((doc) {
        final data = doc.data();
        return {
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
          'photoUrl': data['photoUrl'] ?? '',
          'photos': List<String>.from(data['photos'] ?? []),
          'lat': (data['lat'] as num?)?.toDouble() ?? 38.6431,
          'lng': (data['lng'] as num?)?.toDouble() ?? 34.8289,
          'openTime': data['openTime'] ?? '09:00',
          'closeTime': data['closeTime'] ?? '22:00',
        };
      }).toList();

      if (mounted) setState(() { _restaurants = list; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  Color _getMarkerColor(int index) => _markerColors[index % _markerColors.length];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.coral))
              : Stack(children: [
                  _buildMap(),
                  // Rota yükleniyor göstergesi
                  if (_routeLoading)
                    Positioned(
                      top: 16, left: 0, right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10)]),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.coral)),
                            SizedBox(width: 8),
                            Text('Rota hesaplanıyor...', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.dark)),
                          ]),
                        ),
                      ),
                    ),
                  if (_selectedRestaurant != null)
                    Positioned(
                      bottom: 16, left: 16, right: 16,
                      child: _buildRestaurantCard(_selectedRestaurant!),
                    ),
                  if (_selectedRestaurant == null && _restaurants.isNotEmpty)
                    Positioned(
                      bottom: 0, left: 0, right: 0,
                      child: _buildRestaurantList(),
                    ),
                  // Kontrol butonları
                  Positioned(
                    right: 16, top: 16,
                    child: Column(children: [
                      _mapButton(Icons.add, () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1)),
                      const SizedBox(height: 8),
                      _mapButton(Icons.remove, () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1)),
                      const SizedBox(height: 8),
                      _mapButton(Icons.my_location, () {
                        if (_userLocation != null) {
                          _mapController.move(_userLocation!, 15);
                        } else {
                          _mapController.move(_center, 14);
                        }
                      }),
                      if (_routePoints.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _mapButton(Icons.close, () => setState(() { _routePoints = []; _selectedRestaurant = null; }), color: AppTheme.coral),
                      ],
                    ]),
                  ),
                ]),
        ),
      ]),
    );
  }

  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _userLocation ?? _center,
        initialZoom: 14,
        onTap: (_, __) => setState(() => _selectedRestaurant = null),
      ),
      children: [
        // ✅ Daha detaylı ve güzel harita tile'ı
        TileLayer(
          urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
          subdomains: const ['a', 'b', 'c', 'd'],
          userAgentPackageName: 'com.foodocia.app',
          retinaMode: true,
        ),
        // ✅ Rota çizgisi
        if (_routePoints.isNotEmpty)
          PolylineLayer(
            polylines: [
              Polyline(
                points: _routePoints,
                strokeWidth: 5,
                color: AppTheme.coral,
                borderStrokeWidth: 2,
                borderColor: Colors.white,
              ),
            ],
          ),
        // Restoran marker'ları
        MarkerLayer(
          markers: [
            // ✅ Kullanıcı konumu — kırmızı pin
            if (_userLocation != null)
              Marker(
                point: _userLocation!,
                width: 60,
                height: 70,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.coral,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(color: AppTheme.coral.withValues(alpha: 0.5), blurRadius: 16, spreadRadius: 2, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: const Icon(Icons.person_pin_circle, color: Colors.white, size: 22),
                    ),
                    CustomPaint(
                      size: const Size(14, 8),
                      painter: _TrianglePainter(color: AppTheme.coral),
                    ),
                  ],
                ),
              ),
            // Restoran marker'ları
            ..._restaurants.asMap().entries.map((entry) {
              final i = entry.key;
              final r = entry.value;
              final color = _getMarkerColor(i);
              final isSelected = _selectedRestaurant?['id'] == r['id'];

              return Marker(
                point: LatLng(r['lat'] as double, r['lng'] as double),
                width: isSelected ? 70 : 56,
                height: isSelected ? 80 : 64,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedRestaurant = r;
                      _routePoints = [];
                    });
                    _mapController.move(LatLng(r['lat'] as double, r['lng'] as double), 16);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: isSelected ? 52 : 42,
                        height: isSelected ? 52 : 42,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: isSelected ? 3 : 2),
                          boxShadow: [
                            BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: isSelected ? 16 : 8, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: (r['photoUrl'] as String).isNotEmpty
                            ? ClipOval(
                                child: Image.network(
                                  r['photoUrl'] as String,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, color: Colors.white, size: 20),
                                ),
                              )
                            : const Icon(Icons.restaurant, color: Colors.white, size: 20),
                      ),
                      CustomPaint(
                        size: const Size(14, 8),
                        painter: _TrianglePainter(color: color),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _mapButton(IconData icon, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42, height: 42,
        decoration: BoxDecoration(
          color: color ?? Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Icon(icon, color: color != null ? Colors.white : AppTheme.dark, size: 20),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: AppTheme.headerGradient)),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Text('map_title'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
              child: Text('${_restaurants.length} ${'results'.tr()}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildRestaurantCard(Map<String, dynamic> r) {
    return Column(
      children: [
        // ✅ Yol tarifi butonu
        if (_userLocation != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => _getRoute(LatLng(r['lat'] as double, r['lng'] as double)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.coral, AppTheme.coralLight]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.directions, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  const Text('Yol Tarifi Al', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                  if (_routePoints.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                      child: const Text('Aktif', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ]),
              ),
            ),
          ),
        // Restoran kart
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RestaurantDetailScreen(restaurant: r))),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 4))],
            ),
            child: Row(children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [r['color1'] as Color, r['color2'] as Color]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: (r['photoUrl'] as String).isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(r['photoUrl'] as String, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, color: Colors.white, size: 28)),
                      )
                    : const Icon(Icons.restaurant, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r['name'] as String, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.dark)),
                const SizedBox(height: 2),
                Text(r['cuisine'] as String, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.star, color: Color(0xFFF59E0B), size: 13),
                  const SizedBox(width: 3),
                  Text(r['rating'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.dark)),
                  const SizedBox(width: 8),
                  const Icon(Icons.location_on_outlined, size: 12, color: AppTheme.muted),
                  const SizedBox(width: 2),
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
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: (r['isOpen'] as bool) ? const Color(0xFF065F46) : AppTheme.coral),
                    ),
                  ),
                ]),
              ])),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() { _selectedRestaurant = null; _routePoints = []; }),
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.close, size: 16, color: AppTheme.muted),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildRestaurantList() {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: Column(children: [
        Container(
          width: 40, height: 4,
          margin: const EdgeInsets.only(top: 10, bottom: 12),
          decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
        ),
        Expanded(child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          itemCount: _restaurants.length,
          itemBuilder: (context, i) {
            final r = _restaurants[i];
            final color = _getMarkerColor(i);
            return GestureDetector(
              onTap: () {
                setState(() { _selectedRestaurant = r; _routePoints = []; });
                _mapController.move(LatLng(r['lat'] as double, r['lng'] as double), 16);
              },
              child: Container(
                width: 160,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.cream,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
                      child: (r['photoUrl'] as String).isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(r['photoUrl'] as String, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, color: Colors.white, size: 16)),
                            )
                          : const Icon(Icons.restaurant, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(r['name'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.dark), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
                  const SizedBox(height: 6),
                  Text(r['cuisine'] as String, style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.star, color: Color(0xFFF59E0B), size: 10),
                    const SizedBox(width: 2),
                    Text(r['rating'] as String, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.dark)),
                    const SizedBox(width: 6),
                    Container(
                      width: 6, height: 6,
                      decoration: BoxDecoration(
                        color: (r['isOpen'] as bool) ? const Color(0xFF4AE09B) : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      (r['isOpen'] as bool) ? 'open'.tr() : 'closed'.tr(),
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: (r['isOpen'] as bool) ? const Color(0xFF065F46) : AppTheme.coral),
                    ),
                  ]),
                ]),
              ),
            );
          },
        )),
      ]),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  const _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.fill;
    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) => old.color != color;
}
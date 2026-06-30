import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:foodocia/theme/app_theme.dart';

class ReservationScreen extends StatefulWidget {
  final Map<String, dynamic> restaurant;
  const ReservationScreen({super.key, required this.restaurant});

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  int _selectedDay = 0;
  int _selectedTime = -1;
  int _guestCount = 2;
  bool _isLoading = false;
  final TextEditingController _noteController = TextEditingController();

  List<String> get _days => [
    'day_today'.tr(), 'day_tomorrow'.tr(), 'day_wed'.tr(),
    'day_thu'.tr(), 'day_fri'.tr(), 'day_sat'.tr(), 'day_sun'.tr(),
  ];

  List<String> _dates = List.generate(7, (i) => '');

  final List<String> _times = ['12:00', '12:30', '13:00', '13:30', '14:00', '19:00', '19:30', '20:00', '20:30', '21:00', '21:30', '22:00'];
  final List<bool> _available = [true, true, false, true, true, false, true, true, false, true, true, false];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dates = _generateDatesLocalized();
  }

  List<String> _generateDatesLocalized() {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final date = now.add(Duration(days: i));
      return '${date.day} ${_monthNameLocalized(date.month)}';
    });
  }

  String _monthNameLocalized(int month) {
    const keys = ['', 'jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
    return keys[month].tr();
  }

  Future<void> _confirmReservation() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _isLoading = true);
    try {
      final reservationData = {
        'userId': user.uid,
        'userEmail': user.email,
        'userName': user.displayName ?? user.email?.split('@').first ?? 'Kullanıcı',
        'restaurantId': widget.restaurant['id'] ?? '',
        'restaurantName': widget.restaurant['name'] ?? '',
        'date': _dates[_selectedDay],
        'day': _days[_selectedDay],
        'time': _times[_selectedTime],
        'guests': _guestCount,
        'note': _noteController.text.trim(),
        'status': 'confirmed',
        'createdAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance.collection('reservations').add(reservationData);
      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final userDoc = await userRef.get();
      if (userDoc.exists) {
        final currentCount = userDoc.data()?['reservationCount'] ?? 0;
        await userRef.update({'reservationCount': currentCount + 1});
      }
      if (mounted) {
        setState(() => _isLoading = false);
        _showConfirmDialog();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rezervasyon kaydedilemedi!'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showConfirmDialog() {
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 64, height: 64, decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.green, Color(0xFF52C89A)]), shape: BoxShape.circle), child: const Icon(Icons.check, color: Colors.white, size: 32)),
        const SizedBox(height: 16),
        Text('reservation_confirmed'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.dark), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text('reservation_confirmed_desc'.tr(), style: const TextStyle(fontSize: 13, color: AppTheme.muted, height: 1.5), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            _summaryRowSmall(Icons.restaurant, widget.restaurant['name'] as String),
            _summaryRowSmall(Icons.calendar_today_outlined, '${_days[_selectedDay]}, ${_dates[_selectedDay]}'),
            _summaryRowSmall(Icons.access_time_outlined, _times[_selectedTime]),
            _summaryRowSmall(Icons.people_outline, '$_guestCount ${'person'.tr()}'),
          ]),
        ),
      ]),
      actions: [
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: () { Navigator.pop(context); Navigator.pop(context); },
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.coral, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: Text('ok'.tr(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        )),
      ],
    ));
  }

  Widget _summaryRowSmall(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Icon(icon, color: AppTheme.coral, size: 14),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 12, color: AppTheme.dark, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(children: [
        _buildHeader(),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _sectionTitle('date'.tr()),
            const SizedBox(height: 12),
            _buildDaySelector(),
            const SizedBox(height: 24),
            _sectionTitle('time_slot'.tr()),
            const SizedBox(height: 12),
            _buildTimeGrid(),
            const SizedBox(height: 24),
            _sectionTitle('guests'.tr()),
            const SizedBox(height: 12),
            _buildGuestSelector(),
            const SizedBox(height: 24),
            _sectionTitle('special_request'.tr()),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
              child: TextField(
                controller: _noteController,
                maxLines: 3,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'special_request_hint'.tr(),
                  hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildSummaryCard(),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: _selectedTime >= 0 ? [AppTheme.coral, AppTheme.coralLight] : [AppTheme.muted, AppTheme.muted]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: _selectedTime >= 0 ? [BoxShadow(color: AppTheme.coral.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 8))] : [],
                ),
                child: ElevatedButton(
                  onPressed: _selectedTime >= 0 && !_isLoading ? _confirmReservation : null,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      : Text('confirm_reservation'.tr(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ]),
        )),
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
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('reservation'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              Text(widget.restaurant['name'] as String, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ])),
          ]),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title, style: const TextStyle(fontFamily: 'serif', fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.dark));

  Widget _buildDaySelector() {
    return SizedBox(
      height: 72,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _days.length,
        itemBuilder: (context, i) {
          final isSelected = _selectedDay == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedDay = i),
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              width: 65,
              decoration: BoxDecoration(color: isSelected ? AppTheme.coral : Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: isSelected ? AppTheme.coral.withValues(alpha: 0.35) : Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(_days[i], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isSelected ? Colors.white70 : AppTheme.muted)),
                const SizedBox(height: 4),
                Text(_dates[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isSelected ? Colors.white : AppTheme.dark)),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimeGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, childAspectRatio: 2.2, mainAxisSpacing: 10, crossAxisSpacing: 10),
      itemCount: _times.length,
      itemBuilder: (context, i) {
        final isSelected = _selectedTime == i;
        final isAvailable = _available[i];
        return GestureDetector(
          onTap: isAvailable ? () => setState(() => _selectedTime = i) : null,
          child: Container(
            decoration: BoxDecoration(
              color: !isAvailable ? AppTheme.soft : isSelected ? AppTheme.coral : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isSelected ? AppTheme.coral : AppTheme.border),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(_times[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: !isAvailable ? AppTheme.muted : isSelected ? Colors.white : AppTheme.dark)),
              Text(isAvailable ? 'available'.tr() : 'unavailable'.tr(), style: TextStyle(fontSize: 8, color: !isAvailable ? AppTheme.muted : isSelected ? Colors.white70 : AppTheme.green)),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildGuestSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('$_guestCount ${'person'.tr()}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.dark)),
        Row(children: [
          _counterBtn(Icons.remove, () { if (_guestCount > 1) setState(() => _guestCount--); }),
          const SizedBox(width: 12),
          _counterBtn(Icons.add, () { if (_guestCount < 10) setState(() => _guestCount++); }),
        ]),
      ]),
    );
  }

  Widget _counterBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(width: 36, height: 36, decoration: BoxDecoration(color: AppTheme.soft, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: AppTheme.coral, size: 18)),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.darkBordo, Color(0xFF4A120A)]), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('reservation_summary'.tr(), style: const TextStyle(fontFamily: 'serif', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 12),
        _summaryRow(Icons.restaurant, widget.restaurant['name'] as String),
        _summaryRow(Icons.calendar_today_outlined, '${_days[_selectedDay]}, ${_dates[_selectedDay]}'),
        _summaryRow(Icons.access_time_outlined, _selectedTime >= 0 ? _times[_selectedTime] : '-'),
        _summaryRow(Icons.people_outline, '$_guestCount ${'person'.tr()}'),
        if (_noteController.text.isNotEmpty) _summaryRow(Icons.note_outlined, _noteController.text),
      ]),
    );
  }

  Widget _summaryRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Icon(icon, color: AppTheme.peach, size: 16),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13))),
      ]),
    );
  }
}
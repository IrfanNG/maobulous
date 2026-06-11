import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'reservation_historypage.dart';

class MainPage extends StatefulWidget {
  final String username; // Simpan untuk backup jika perlu

  const MainPage({super.key, required this.username});

  @override
  State<MainPage> createState() => _MainPageState();
  bool get wantKeepAlive => true;
}

class _MainPageState extends State<MainPage> {
  StreamSubscription? _notificationSubscription;
  OverlayEntry? _currentOverlayEntry;
  Timer? _overlayTimer;
  String _displayName = "user"; // Nama yang akan dipaparkan

  @override
  void initState() {
    super.initState();
    updateFCMTokenInFirestore();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      listenToAdminNotifications();
    });
  }

  // 🌟 FUNGSI TARIK NAMA DARI FIRESTORE
  // Tukar fungsi kepada Future<String>
String _resolveUsername(Map<String, dynamic>? data, User? user) {
    final firestoreName =
        (data?['username'] ?? data?['name'] ?? data?['fullName'])?.toString().trim();

    if (firestoreName != null && firestoreName.isNotEmpty) return firestoreName;

    final authName = user?.displayName?.trim();
    if (authName != null && authName.isNotEmpty) return authName;

    final email = user?.email;
    if (email != null && email.contains('@')) return email.split('@').first;

    return "User";
  }

  Future<String> _fetchUsername() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return widget.username;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (doc.exists) {
        return _resolveUsername(doc.data(), user);
      }
      return _resolveUsername(null, user);
    } catch (e) {
      debugPrint("Failed to fetch username: $e");
      return _resolveUsername(null, user);
    }
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _removeCurrentOverlay();
    super.dispose();
  }

  void _removeCurrentOverlay() {
    _overlayTimer?.cancel();
    if (_currentOverlayEntry != null) {
      _currentOverlayEntry!.remove();
      _currentOverlayEntry = null;
    }
  }

 Future<void> updateFCMTokenInFirestore() async {
    try {
      if (kIsWeb) {
        final settings = await FirebaseMessaging.instance.getNotificationSettings();
        if (settings.authorizationStatus == AuthorizationStatus.denied) {
          debugPrint("FCM skipped: notification permission denied");
          return;
        }
      }

      final token = await FirebaseMessaging.instance.getToken();
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null && token != null) {
        await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).set({
          'fcmToken': token,
          'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint("FCM token skipped: $e");
    }
  }  

  void _showCustomTopNotification(String title, String body) {
    _removeCurrentOverlay();
    _currentOverlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 10,
        left: 15,
        right: 15,
        child: Material(
          color: Colors.transparent,
          child: Dismissible(
            key: UniqueKey(),
            direction: DismissDirection.up,
            onDismissed: (_) => _removeCurrentOverlay(),
            child: GestureDetector(
              onTap: () {
                _removeCurrentOverlay();
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    title: Row(children: [
                      const Icon(Icons.pets, color: Color(0xFF49291D)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(title, style: GoogleFonts.raleway(fontWeight: FontWeight.bold))),
                    ]),
                    content: Text(body, style: GoogleFonts.raleway(fontSize: 14, color: Colors.black87)),
                    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))],
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 10)],
                  border: Border.all(color: const Color(0xFF49291D).withValues(alpha : 0.2)),
                ),
                child: Row(children: [
                  const CircleAvatar(backgroundColor: Color(0xFF49291D), radius: 18, child: Icon(Icons.notifications_active, color: Colors.white, size: 18)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: GoogleFonts.raleway(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF49291D))),
                    Text(body, style: GoogleFonts.raleway(fontSize: 12, color: Colors.grey[700])),
                  ])),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_currentOverlayEntry!);
    _overlayTimer = Timer(const Duration(seconds: 4), _removeCurrentOverlay);
  }

  void listenToAdminNotifications() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final listenerStartedAt = DateTime.now();
    final shownNotificationIds = <String>{};

    _notificationSubscription = FirebaseFirestore.instance
        .collection('notification_requests')
        .where('targetUid', isEqualTo: currentUser.uid)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type != DocumentChangeType.added) continue;
        if (shownNotificationIds.contains(change.doc.id)) continue;

        final data = change.doc.data();
        if (data == null) continue;
        if (data['type'] == 'reservation_status') continue;

        final createdAt = data['createdAt'];
        if (createdAt is! Timestamp) continue;
        if (!createdAt.toDate().isAfter(listenerStartedAt)) continue;

        shownNotificationIds.add(change.doc.id);

        if (mounted) {
          _showCustomTopNotification(
            data['title'] ?? 'Update! 🐾',
            data['body'] ?? '',
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(children: [
          _buildHeader(),
          const SizedBox(height: 20),
          _buildUpcomingSessionSection(),
          const SizedBox(height: 40),
          _buildFeatureSection(),
          const SizedBox(height: 40),
          _buildShopInfoSection(),
        ]),
      ),
    );
  }

 Widget _buildHeader() {
    return FutureBuilder<String>(
      future: _fetchUsername(),
      builder: (context, snapshot) {
        // Jika data belum ada, tunjuk "Hello, ..." terus (lebih cepat/UX lebih baik)
        String displayName = snapshot.hasData ? snapshot.data! : widget.username;
        
        return Container(
          padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 30),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF49291D), Color(0xFF6B4639)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
          ),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("Hello, $displayName!", style: GoogleFonts.raleway(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
              const Text("Ready for your cat's grooming?", style: TextStyle(color: Colors.white70, fontSize: 14)),
            ])),
            const CircleAvatar(radius: 25, backgroundColor: Colors.white, child: Icon(Icons.pets, color: Color(0xFF49291D), size: 28)),
          ]),
        );
      },
    );
  }

  // Widget-widget lain (UpcomingSession, FeatureSection, dll) kekal sama...
  Widget _buildUpcomingSessionSection() {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0xFF49291D).withOpacity(0.8), borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        const Icon(Icons.qr_code_scanner, color: Colors.white, size: 60),
        const SizedBox(width: 15),
        const Expanded(child: Text("Your Upcoming Session", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17))),
        ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ReservationHistoryPage())), child: const Text("View QR")),
      ]),
    ));
  }

  Widget _buildFeatureSection() {
    return SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20), child: Row(children: [
      _buildFeatureItem(Icons.grid_off_rounded, "CAGELESS BOARDING", "Stress-free boarding in spacious, private suites designed for your cat’s ultimate comfort."),
      const SizedBox(width: 20),
      _buildFeatureItem(Icons.eco, "ECO-FRIENDLY CAT PRODUCT", "Māobulous prioritizes sustainability by using exclusively eco-friendly products for all feline guests, from bowls to litter."),
      const SizedBox(width: 20),
      _buildFeatureItem(Icons.eco, "CLEAN, HYGIENIC & SANITIZE", "Our strict rules in cleanliness makes Maobulous as first choice for cat parents.."),
    ]));
  }

  Widget _buildFeatureItem(IconData icon, String title, String desc) {
    return SizedBox(width: 200, child: Row(children: [Icon(icon, color: const Color(0xFF49291D)), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), Text(desc, style: const TextStyle(fontSize: 12))]))]));
  }


  Widget _buildShopInfoSection() {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Shop Information",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
        ),
        const SizedBox(height: 30),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF6B4639), // Warna coklat gelap
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            children: [
              _buildInfoRow(Icons.access_time, "Opening Hours", "10:00 AM - 7:00 PM"),
              const Divider(color: Colors.white24), // Pembahagi antara row
              _buildInfoRow(Icons.location_on, "Location", "Maobulous, Kuala Lumpur\nMaobulous, Subang Jaya"),
              const Divider(color: Colors.white24),
              _buildInfoRow(Icons.phone, "Support", "+018-3616888"),
            ],
          ),
        ),
      ],
    ),
  );
}

  Widget _buildInfoRow(IconData icon, String title, String subtitle) {
    return Row(children: [Icon(icon, color: const Color(0xFFD4AF37), size: 20), const SizedBox(width: 15), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.white54, fontSize: 11)), Text(subtitle, style: const TextStyle(color: Colors.white))])]);
  }
}
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/curved_navigationbar.dart'; 
import 'main_page.dart';
import 'service_catalogpage.dart';
import 'profile_page.dart';
import 'reservation_page.dart';
import 'community_page.dart';
import '../push_notifications.dart'; 

class MainWrapper extends StatefulWidget {
  const MainWrapper({super.key});

  @override
  State<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends State<MainWrapper> {
  int _selectedIndex = 0;
  String? _username;
  bool _isLoading = true;

  OverlayEntry? _currentOverlayEntry;
  Timer? _overlayTimer;
  
  @override
  void initState() {
    super.initState();
    _fetchUserData();
    
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      NotificationService().onInAppNotification = _showAppNotification;
      NotificationService().initialize(user.uid);
    }
  }

  @override
  void dispose() {
    NotificationService().onInAppNotification = null;
    NotificationService().dispose();
    _removeCurrentOverlay();
    super.dispose();
  }

  void _removeCurrentOverlay() {
    _overlayTimer?.cancel();
    _currentOverlayEntry?.remove();
    _currentOverlayEntry = null;
  }

  void _showAppNotification(String title, String body) {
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
                  border: Border.all(color: const Color(0xFF49291D).withValues(alpha: 0.2)),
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

  Future<void> _fetchUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (mounted) {
          setState(() {
            _username = doc.exists
                ? _resolveUsername(doc.data(), user)
                : _resolveUsername(null, user);
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() {
          _username = "Guest";
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() {
        _username = _resolveUsername(null, FirebaseAuth.instance.currentUser);
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      MainPage(username: _username ?? "User"), 
      const ServiceCatalogPage(), 
      const ReservationPage(),
      const CommunityPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF3B0909))) 
          : pages[_selectedIndex],
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}
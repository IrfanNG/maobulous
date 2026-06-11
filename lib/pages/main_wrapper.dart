import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/curved_navigationbar.dart'; 
import 'main_page.dart';
import 'service_catalogpage.dart';
import 'profile_page.dart';
import 'reservation_page.dart';
import 'community_page.dart';
// Import notification service anda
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
  
  @override
  void initState() {
    super.initState();
    _fetchUserData();
    
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      NotificationService().initialize(user.uid);
    }
  }

  @override
  void dispose() {
    NotificationService().dispose();
    super.dispose();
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
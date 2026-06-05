import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/curved_navigationbar.dart'; 
import 'main_page.dart';
import 'service_catalogpage.dart';
import 'profile_page.dart';
import 'reservation_page.dart';
import 'community_page.dart';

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
  }

  Future<void> _fetchUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Cuba ambil data dari Firestore
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (mounted) {
          setState(() {
            _username = doc.exists ? (doc.data()?['username'] ?? "User") : "User";
            _isLoading = false;
          });
        }
      } else {
        // Jika tidak login, jangan biar ia stuck
        if (mounted) setState(() {
          _username = "Guest";
          _isLoading = false;
        });
      }
    } catch (e) {
      // PENTING: Jika ada ralat, paksa ia berhenti loading
      if (mounted) setState(() {
        _username = "User";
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
      // Jika masih loading, tunjuk spinner, jika tidak, tunjuk halaman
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
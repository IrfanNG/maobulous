import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';

class CustomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemSelected;

  const CustomNavBar({
    super.key, 
    required this.selectedIndex, 
    required this.onItemSelected
  });

  @override
  Widget build(BuildContext context) {
    return CurvedNavigationBar(
      index: selectedIndex,
      height: 60.0,
      items: const <Widget>[
        Icon(Icons.home, size: 30, color: Color(0xFFFFA08C)),
        Icon(Icons.medical_services_rounded, size: 30, color: Color(0xFFFFA08C)),
        Icon(Icons.pending_actions_outlined, size: 30, color: Color(0xFFFFA08C)),
        Icon(Icons.message, size: 30, color: Color(0xFFFFA08C)),
        Icon(Icons.person, size: 30, color: Color(0xFFFFA08C)),
      ],
      color: const Color.fromARGB(255, 73, 41, 29),
      buttonBackgroundColor: const Color.fromARGB(255, 255, 255, 255),
      backgroundColor: Colors.grey[50]!,
      animationCurve: Curves.easeInOut,
      animationDuration: const Duration(milliseconds: 400),
      onTap: onItemSelected, 
    );
  }
}
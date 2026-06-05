import 'package:flutter/material.dart';

class MaobulousLogo extends StatefulWidget {
  const MaobulousLogo({super.key});

  @override
  State<MaobulousLogo> createState() => _MaobulousLogoState();
}

class _MaobulousLogoState extends State<MaobulousLogo> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

  @override
  void initState() {
    super.initState();
    // 1. Setup Controller (Macam durasi dalam CSS)
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // 2. Setup Offset (Macam 'background-position' dalam CSS)
    // Offset(0, 1) maksudnya kat bawah, Offset(0, 0) maksudnya posisi asal
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5), 
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack, // Bagi efek 'spring' sikit
    ));

    // Start animasi lepas 1 saat (delay)
    Future.delayed(Duration(seconds: 1), () {
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipOval( // Ini adalah 'masking' bulatan macam CSS tadi
      child: Container(
        width: 300,
        height: 300,
        color: Color(0xFFFCA78E), // Warna peach logo tu
        child: SlideTransition(
          position: _offsetAnimation,
          child: Image.asset(
            'assets/images/maobulous_Icon.png', 
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
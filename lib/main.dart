import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart'; 
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'pages/post_provider.dart';
import 'pages/main_wrapper.dart'; 
import 'pages/login_page.dart';
import 'pages/payment_return_page.dart';
import 'push_notifications.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (e) {
    if (e.code == 'duplicate-app') {
      debugPrint('Firebase sudah diinisialisasi, meneruskan aplikasi...');
    } else {
      rethrow;
    }
  }

  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  String? paymentBillCode;
  String? paymentReservationId;
  String? initialReturnStatus;
  bool isPaymentReturn = false;

  if (kIsWeb) {
    final uri = Uri.base;
    isPaymentReturn = uri.path.contains('payment-return') ||
        uri.queryParameters['paymentReturn'] == 'toyyibpay' ||
        uri.fragment.contains('payment-return');

    if (isPaymentReturn) {
      final prefs = await SharedPreferences.getInstance();
      paymentBillCode = prefs.getString('pendingToyyibBillCode');
      paymentReservationId = prefs.getString('pendingReservationId');

      paymentBillCode ??= uri.queryParameters['billcode'] ??
          uri.queryParameters['billCode'] ??
          uri.queryParameters['BillCode'];
      paymentReservationId ??= uri.queryParameters['reservationId'] ??
          uri.queryParameters['reservation_id'] ??
          uri.queryParameters['order_id'] ??
          uri.queryParameters['externalRefNo'];

      initialReturnStatus = uri.queryParameters['status_id'] ??
          uri.queryParameters['status'] ??
          uri.queryParameters['billpaymentStatus'] ??
          uri.queryParameters['billPaymentStatus'];
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PostProvider()),
      ],
      child: MyApp(
        paymentBillCode: paymentBillCode,
        paymentReservationId: paymentReservationId,
        isPaymentReturn: isPaymentReturn,
        initialReturnStatus: initialReturnStatus,
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  final String? paymentBillCode;
  final String? paymentReservationId;
  final bool isPaymentReturn;
  final String? initialReturnStatus;

  const MyApp({
    super.key,
    this.paymentBillCode,
    this.paymentReservationId,
    this.isPaymentReturn = false,
    this.initialReturnStatus,
  });

  @override
  Widget build(BuildContext context) {
    final Widget home;
    if (paymentBillCode != null && paymentReservationId != null) {
      home = PaymentReturnPage(
        billCode: paymentBillCode!,
        reservationId: paymentReservationId!,
        initialReturnStatus: initialReturnStatus,
      );
    } else if (isPaymentReturn) {
      home = const PaymentSessionExpiredPage();
    } else {
      home = const SplashScreen();
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Maobulous',
      theme: ThemeData(
        useMaterial3: true,
        textTheme: GoogleFonts.ralewayTextTheme(),
      ),
      home: home,
    );
  }
}

// --- GATEKEEPER ---
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Color(0xFFFCA78E))),
          );
        }

        if (snapshot.hasData) {
          return const MainWrapper();
        }

        return const LoginPage(); 
      },
    );
  }
}

// --- SPLASH SCREEN ---
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack)),
    );

    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.5, curve: Curves.easeOut)),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.5, 1.0, curve: Curves.easeInOut)),
    );

    Timer(const Duration(seconds: 6), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AuthGate()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: _controller.value < 0.5 ? _scaleAnimation.value : _pulseAnimation.value,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: child,
                  ),
                );
              },
              child: ClipOval(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCA78E),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/maobulous_Icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            AnimatedOpacity(
              duration: const Duration(seconds: 1),
              opacity: _controller.value > 0.4 ? 1.0 : 0.0,
              child: Text(
                "Maobulous",
                style: GoogleFonts.raleway(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF3B0909),
                  letterSpacing: 4.0,
                ),
              ),
            ),
            const SizedBox(height: 50),
            const SizedBox(
              width: 40,
              height: 2,
              child: LinearProgressIndicator(
                backgroundColor: Colors.white,
                color: Color(0xFFFCA78E),
              ),
            )
          ],
        ),
      ),
    );
  }
}

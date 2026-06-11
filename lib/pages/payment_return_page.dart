import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'main_wrapper.dart';

class PaymentReturnPage extends StatefulWidget {
  final String billCode;
  final String reservationId;
  final String? initialReturnStatus;

  const PaymentReturnPage({
    super.key,
    required this.billCode,
    required this.reservationId,
    this.initialReturnStatus,
  });

  @override
  State<PaymentReturnPage> createState() => _PaymentReturnPageState();
}

class PaymentSessionExpiredPage extends StatelessWidget {
  const PaymentSessionExpiredPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.info_outline, color: Color(0xFF49291D), size: 70),
                const SizedBox(height: 20),
                Text(
                  "Payment Return Detected",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.raleway(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF49291D),
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  "Payment session data was not found. Please check your reservation history.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                const SizedBox(height: 35),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const MainWrapper()),
                      (route) => false,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF49291D),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text(
                      "Back to Home",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PaymentSuccessHomePage extends StatefulWidget {
  final String reservationId;
  const PaymentSuccessHomePage({super.key, required this.reservationId});

  @override
  State<PaymentSuccessHomePage> createState() => _PaymentSuccessHomePageState();
}

class _PaymentSuccessHomePageState extends State<PaymentSuccessHomePage> {
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_shown) {
      _shown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _buildReceiptBottomSheet(),
        );
      });
    }
  }

  Widget _buildReceiptBottomSheet() {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 16;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF49291D),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(25, 25, 25, bottomPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 70),
              const SizedBox(height: 15),
              Text(
                "Reservation Logged!",
                style: GoogleFonts.raleway(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: QrImageView(
                  data: widget.reservationId,
                  size: 150,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF49291D),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF49291D),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Reservation ID: ${widget.reservationId}",
                textAlign: TextAlign.center,
                style: GoogleFonts.raleway(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: const Text(
                    "Done",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const MainWrapper();
  }
}

enum _PaymentStatus { checking, failed }

class _PaymentReturnPageState extends State<PaymentReturnPage> {
  _PaymentStatus _status = _PaymentStatus.checking;

  @override
  void initState() {
    super.initState();
    _checkPayment();
  }

  bool _isPaidValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    return normalized == '1' ||
        normalized == 'success' ||
        normalized == 'successful' ||
        normalized == 'paid';
  }

  Future<void> _checkPayment() async {
    debugPrint('PaymentReturnPage billCode=${widget.billCode} reservationId=${widget.reservationId} initialReturnStatus=${widget.initialReturnStatus}');

    final bool paidFromReturn = _isPaidValue(widget.initialReturnStatus);

    bool paidFromApi = false;
    try {
      var statusResp = await http.post(
        Uri.parse('https://toyyibpay.com/index.php/api/getBillTransactions'),
        body: {
          'userSecretKey': 'cmxm0i8h-4ar7-36q1-dtx2-5tozvfmn0isb',
          'billCode': widget.billCode,
        },
      );

      debugPrint('ToyyibPay status response: ${statusResp.statusCode} ${statusResp.body}');

      if (statusResp.statusCode == 200 && statusResp.body != "No data found!") {
        var statusData = jsonDecode(statusResp.body);
        if (statusData is List && statusData.isNotEmpty) {
          var paymentStatus = statusData[0]['billpaymentStatus']?.toString() ??
              statusData[0]['billPaymentStatus']?.toString() ??
              statusData[0]['billpaymentStatusCode']?.toString() ??
              statusData[0]['billPaymentStatusCode']?.toString() ??
              statusData[0]['status']?.toString() ??
              statusData[0]['status_id']?.toString() ??
              '';
          paidFromApi = _isPaidValue(paymentStatus);
        }
      }
    } catch (e) {
      debugPrint('ToyyibPay API error: $e');
    }

    final paid = paidFromReturn || paidFromApi;
    debugPrint('Payment decision: paid=$paid (return=$paidFromReturn api=$paidFromApi)');

    if (paid) {
      try {
        await FirebaseFirestore.instance
            .collection('reservations')
            .doc(widget.reservationId)
            .update({
          'status': 'Paid',
          'paymentStatus': 'Paid',
          'paidAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }

    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('pendingToyyibBillCode');
      await prefs.remove('pendingReservationId');
    }

    if (mounted) {
      if (paid) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => PaymentSuccessHomePage(reservationId: widget.reservationId),
          ),
          (route) => false,
        );
      } else {
        setState(() => _status = _PaymentStatus.failed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: _status == _PaymentStatus.checking
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Color(0xFF49291D)),
                    const SizedBox(height: 20),
                    Text(
                      "Verifying payment...",
                      style: GoogleFonts.raleway(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                )
              : _buildFailed(),
        ),
      ),
    );
  }

  Widget _buildFailed() {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 70),
          const SizedBox(height: 20),
          Text(
            "Payment Unsuccessful",
            style: GoogleFonts.raleway(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF49291D),
            ),
          ),
          const SizedBox(height: 15),
          Text(
            "Transaction was not completed. Please try again to secure your slot.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                final url = Uri.parse("https://toyyibpay.com/${widget.billCode}");
                launchUrl(
                  url,
                  mode: kIsWeb
                      ? LaunchMode.platformDefault
                      : LaunchMode.externalApplication,
                  webOnlyWindowName: kIsWeb ? '_self' : null,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: const Text(
                "Try Again",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 15),
          TextButton(
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainWrapper()),
              (route) => false,
            ),
            child: const Text("Back to Home"),
          ),
        ],
      ),
    );
  }
}

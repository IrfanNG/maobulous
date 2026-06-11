import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(home: ReservationPage(), debugShowCheckedModeBanner: false));
class BookingItem {
  String? selectedCatId;
  String? selectedCatName;
  String? selectedCategoryId;
  String? selectedServiceId;
  String? selectedServiceName;
  DateTime? selectedDate;
  String? selectedTime;
  double price = 0.0;
  BookingItem();
}

class ReservationPage extends StatefulWidget {
  const ReservationPage({super.key});

  @override
  State<ReservationPage> createState() => _ReservationPageState();
}
class _ReservationPageState extends State<ReservationPage> with WidgetsBindingObserver {
  final TextEditingController _remarksController = TextEditingController();

  final List<BookingItem> _items = [BookingItem()];
  final List<String> timeSlots = ['11:00 AM', '12:00 PM', '01:00 PM', '02:00 PM', '03:00 PM', '04:00 PM','05:00 PM', '06:00 PM'];
  bool _isProcessing = false;
  String? _pendingBillCode;
  DocumentReference? _pendingDocRef;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // Daftar observer
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); // Buang observer
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Apabila app kembali ke foreground (dari payment)
    if (state == AppLifecycleState.resumed) {
      if (_pendingBillCode != null && _pendingDocRef != null) {
        // Panggil fungsi semakan status sekali lagi
        _checkPaymentStatus(_pendingBillCode!, _pendingDocRef!);
      }
    }
  }

  void _showBookingSummary() {
    double totalAmount = _items.fold(0, (total, item) => total + item.price);
    double depositAmount = totalAmount * 0.50;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: EdgeInsets.zero,
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(35),
                decoration: BoxDecoration(
                  color:  Color.fromARGB(255, 73, 41, 29),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.pending_actions, color: Colors.white, size: 40),
                    const SizedBox(height: 10),
                    Text(
                      "RESERVATION SUMMARY",
                      style: GoogleFonts.raleway(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeader("RESERVATION DETAILS"),
                    ..._items.map((item) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.pets, size: 16, color:  Color.fromARGB(255, 73, 41, 29)),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Text(
                                  "${item.selectedCatName ?? 'Cat'} - ${item.selectedServiceName ?? 'Service'}",
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  softWrap: true,
                                ),
                              ),
                              const SizedBox(width: 5),

                              Text(
                                "RM ${item.price.toStringAsFixed(2)}",
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.green),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.event_available, size: 14, color: Colors.grey),
                              const SizedBox(width: 8),
                              Text(
                                "${item.selectedDate?.day}/${item.selectedDate?.month}/${item.selectedDate?.year} || ${item.selectedTime ?? 'TBD'}",
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )),
                    const Divider(height: 30, thickness: 1),

                    _priceRow("Subtotal", "RM ${totalAmount.toStringAsFixed(2)}", isBold: false),
                    _priceRow("Deposit to Pay (50%)", "RM ${depositAmount.toStringAsFixed(2)}", isBold: true, color: Colors.green),
                    const SizedBox(height: 25),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color.fromARGB(255, 255, 255, 255), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color.fromARGB(255, 239, 239, 239))),
                      child: const Text(
                        "You will be redirected to the payment gateway to secure your slot.",
                        style: TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("EDIT", style: TextStyle(color: Color.fromARGB(255, 74, 71, 71)))),
          ElevatedButton(
  style: ElevatedButton.styleFrom(
    backgroundColor: _isProcessing ? Colors.grey : Colors.green, // Tukar warna bila processing
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
  ),
  onPressed: _isProcessing 
      ? null 
      : () async {
          setState(() => _isProcessing = true); // Kunci butang
          await _processReservation(totalAmount, depositAmount);
          if (mounted) setState(() => _isProcessing = false); // Buka kunci semula
        },
  child: _isProcessing 
      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
      : const Text("PAY NOW", style: TextStyle(color: Colors.white)),
),
        ],
      ),
    );
  }

  Future<void> _checkPaymentStatus(String billCode, DocumentReference ref) async {
  var statusResp = await http.post(
    Uri.parse('https://toyyibpay.com/index.php/api/getBillTransactions'),
    body: {
      'userSecretKey': 'cmxm0i8h-4ar7-36q1-dtx2-5tozvfmn0isb', 
      'billCode': billCode
    },
  );
  
  // 1. Semak sama ada status kod adalah 200 (berjaya)
  // 2. Pastikan badan respons bukan teks "No data found!"
  if (statusResp.statusCode == 200 && statusResp.body != "No data found!") {
    try {
      var statusData = jsonDecode(statusResp.body);
      
      if (statusData is List && statusData.isNotEmpty) {
        var paymentStatus = statusData[0]['billpaymentStatus']?.toString() ?? 
                            statusData[0]['billPaymentStatus']?.toString() ?? '0';
        
        if (paymentStatus == '1') {
          await ref.update({'status': 'Paid'});
          if (mounted) _showReceipt(ref.id);
        } else {
          if (mounted) _showPaymentFailed(billCode);
        }
      }
    } catch (e) {
      // Jika JSON rosak atau format luar biasa
      print("Error decoding JSON: $e");
    }
  } else {
    // Jika API return "No data found!" atau error lain
    print("API respons tidak sah: ${statusResp.body}");
    if (mounted) _showPaymentFailed(billCode);
  }
}

  Future<void> _processReservation(double total, double depo) async {
  final User? user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  // 1. Tunjukkan loading
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.white)),
  );

  try {
    // 2. Simpan ke Firestore
    List<Map<String, dynamic>> servicesData = _items.map((item) => {
      'catID': item.selectedCatId,
      'catName': item.selectedCatName,
      'serviceName': item.selectedServiceName,
      'price': item.price,
      'date': item.selectedDate != null ? Timestamp.fromDate(item.selectedDate!) : null,
      'time': item.selectedTime,
    }).toList();

    DocumentReference ref = await FirebaseFirestore.instance.collection('reservations').add({
      'services': servicesData,
      'status': "Waiting for Payment",
      'userID': user.uid,
      'totalAmount': total,
      'depositPaid': depo,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 3. Request ToyyibPay
    String amountInCents = (depo * 100).toInt().toString();
String billTo = (user.displayName != null && user.displayName!.isNotEmpty) 
    ? user.displayName! 
    : (user.email ?? "Valued Customer");

// 2. Gunakan pembolehubah dalam body
var response = await http.post(
  Uri.parse('https://toyyibpay.com/index.php/api/createBill'),
  body: {
    'userSecretKey': 'cmxm0i8h-4ar7-36q1-dtx2-5tozvfmn0isb',
    'categoryCode': 'z1xophgo',
    'billName': 'Maobulous Deposit Payment',
    'billDescription': 'Grooming Session Deposit',
    'billPriceSetting': '1',
    'billPayorInfo': '1',
    'billAmount': amountInCents, // Gunakan pembolehubah
    'billExternalReferenceNo': ref.id,
    'billTo': billTo,             // Gunakan pembolehubah
    'billEmail': user.email ?? "user@mail.com",
    'billPhone': '0123456789',
    'billReturnUrl': kIsWeb
        ? '${Uri.base.origin}/payment-return?reservationId=${ref.id}'
        : 'maobulous://success',
    'billCallbackUrl': '', // Buang URL functions jika belum ada backend
  },
    );
if (!mounted) return;
    Navigator.pop(context); // Tutup loading

    if (response.statusCode == 200) {
      var result = jsonDecode(response.body);

      // --- TAMBAH PEMERIKSAAN DI SINI ---
      if (result != null && result is List && result.isNotEmpty && result[0] != null) {
        String billCode = result[0]['BillCode'];
        
        setState(() {
    _pendingBillCode = billCode;
    _pendingDocRef = ref;
  });

        await ref.update({
          'toyyibpayBillCode': billCode,
          'paymentStatus': 'Waiting for Payment',
        });

        if (kIsWeb) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('pendingToyyibBillCode', billCode);
          await prefs.setString('pendingReservationId', ref.id);
        }
        
        final Uri paymentUri = Uri.parse('https://toyyibpay.com/$billCode');

        final launched = await launchUrl(
          paymentUri,
          mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
          webOnlyWindowName: kIsWeb ? '_self' : null,
        );

        if (!launched && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Unable to open payment page. Please try again."),
              action: SnackBarAction(
                label: "Open",
                onPressed: () {
                  launchUrl(
                    paymentUri,
                    mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
                    webOnlyWindowName: kIsWeb ? '_self' : null,
                  );
                },
              ),
            ),
          );
        }
      } else {
        // Jika respon 200 tapi format data pelik
        throw Exception("Format respon ToyyibPay salah: ${response.body}");
      }
      // ----------------------------------
      
    } else {
      throw Exception("Gagal buat bil: ${response.statusCode}");
    }
  } catch (e) {
    if (mounted) {
        // Hanya pop jika dialog masih aktif (untuk elak error 'Navigator not mounted')
        Navigator.pop(context); 
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Reservation', style: GoogleFonts.raleway(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor:const Color.fromARGB(255, 73, 41, 29), elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _items.length,
              itemBuilder: (context, index) => _buildBookingCard(index),
            ),
            TextButton.icon(
              onPressed: () => setState(() => _items.add(BookingItem())),
              icon: const Icon(Icons.add_circle_outline, color: Colors.blue),
              label: Text("Add Another Service", style: GoogleFonts.raleway(color: Colors.blue, fontWeight: FontWeight.bold)),
            ),
            const Divider(height: 40),
            _label("Special Remarks"),
            TextField(
              controller: _remarksController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "E.g. My cat is allergic to some soaps...",
                filled: true, fillColor: Colors.grey[50],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade300)),
              ),
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity, height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color.fromARGB(255, 73, 41, 29), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: _isFormValid() ? () => _showBookingSummary() : null,
                child: const Text("Review Summary", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingCard(int index) {
    var item = _items[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Service #${index + 1}", style: GoogleFonts.raleway(fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 73, 41, 29))),
              if (_items.length > 1) IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.red), onPressed: () => setState(() => _items.removeAt(index))),
            ],
          ),
          const Divider(),

          _labelSmall("Select Cat"),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('cats').where('userID', isEqualTo: FirebaseAuth.instance.currentUser?.uid).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const LinearProgressIndicator();
              var docs = snapshot.data!.docs;
              return _buildDropdown(
                hint: "Choose Cat",
                value: item.selectedCatId,
                items: docs.map((doc) => doc.id).toList(),
                displayItems: docs.map((doc) => (doc.data() as Map<String, dynamic>)['catName']?.toString() ?? "Unnamed").toList().cast<String>(),
                onChanged: (val) {
                  setState(() {
                    item.selectedCatId = val;
                    item.selectedCatName = (docs.firstWhere((d) => d.id == val).data() as Map<String, dynamic>)['catName'];
                  });
                },
              );
            },
          ),
          const SizedBox(height: 15),

          _labelSmall("Select Category"),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('categories').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();
              var docs = snapshot.data!.docs;
              return _buildDropdown(
                hint: "Choose Category",
                value: item.selectedCategoryId,
                items: docs.map((doc) => doc.id).toList(),
                displayItems: docs.map((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  return (data['name'] ?? data['categoryName'] ?? "Unknown").toString();
                }).toList().cast<String>(),
                onChanged: (val) => setState(() {
                  item.selectedCategoryId = val;
                  item.selectedServiceId = null;
                  item.selectedServiceName = null;
                  item.price = 0.0;
                }),
              );
            },
          ),
          const SizedBox(height: 15),

          _labelSmall("Select Service"),
          item.selectedCategoryId == null
            ? _buildDropdown(hint: "Select category first", value: null, items: [], displayItems: [], onChanged: null)
            : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('services').where('categoryID', isEqualTo: item.selectedCategoryId).snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox();
                  var docs = snapshot.data!.docs;
                  List<String> ids = docs.map((doc) => doc.id).toList();

                  // Logic cari Nama Service yang flexible
                  List<String> names = docs.map((doc) {
                    var d = doc.data() as Map<String, dynamic>;
                    return (d['name'] ?? d['serviceName'] ?? "Service").toString();
                  }).toList().cast<String>();
                  return _buildDropdown(
                    hint: "Choose Service",
                    value: item.selectedServiceId,
                    items: ids,
                    displayItems: names,
                    onChanged: (val) {
                      setState(() {
                        item.selectedServiceId = val;
                        var selectedDoc = docs.firstWhere((d) => d.id == val).data() as Map<String, dynamic>;

                        // Set Nama Service
                        item.selectedServiceName = names[ids.indexOf(val!)];
     
                        // Set Harga (Cari field 'price' atau 'Price')
                        var rawPrice = selectedDoc['price'] ?? selectedDoc['Price'] ?? 0;
                        if (rawPrice is String) {
                          item.price = double.tryParse(rawPrice) ?? 0.0;
                        } else {
                          item.price = rawPrice.toDouble();
                        }
                      });
                    },
                  );
                },
              ),
          const SizedBox(height: 15),

          Row(children: [
            Expanded(child: _buildDateTile(index)),
            const SizedBox(width: 10),
            Expanded(child: _buildTimeDropdown(index)),
          ]),
        ],
      ),
    );
  }
  // --- UI HELPERS ---

  bool _isFormValid() => _items.every((item) => item.selectedCatId != null && item.selectedServiceId != null && item.selectedDate != null && item.selectedTime != null);
  Widget _sectionHeader(String title) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600, letterSpacing: 1.0)));
  Widget _priceRow(String l, String v, {required bool isBold, Color? color}) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(l, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)), Text(v, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color))]);
  Widget _label(String t) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t, style: GoogleFonts.raleway(fontWeight: FontWeight.bold, fontSize: 16, color: const Color.fromARGB(255, 73, 41, 29))));
  Widget _labelSmall(String t) => Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(t, style: GoogleFonts.raleway(fontSize: 12, fontWeight: FontWeight.w600)));
  Widget _buildDropdown({required String hint, String? value, required List<String> items, required List<String> displayItems, Function(String?)? onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: Colors.grey[50], border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(10)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true, value: value, hint: Text(hint, style: const TextStyle(fontSize: 13)),
          items: List.generate(items.length, (i) => DropdownMenuItem(value: items[i], child: Text(displayItems[i], style: const TextStyle(fontSize: 13)))),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildDateTile(int index) {
    var item = _items[index];
    return InkWell(

      onTap: () async {
        DateTime? picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime(2027));
        if (picked != null) setState(() => item.selectedDate = picked);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.grey[50], border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(item.selectedDate == null ? "Date" : "${item.selectedDate!.day}/${item.selectedDate!.month}", style: const TextStyle(fontSize: 13)),
          const Icon(Icons.calendar_today, size: 14),
        ]),
      ),
    );
  }

  Widget _buildTimeDropdown(int index) => _buildDropdown(hint: "Time", value: _items[index].selectedTime, items: timeSlots, displayItems: timeSlots, onChanged: (val) => setState(() => _items[index].selectedTime = val));
   
  void _showPaymentFailed(String billCode) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => Container(
      height: MediaQuery.of(context).size.height * 0.5,
      decoration: const BoxDecoration(
        color:  Color.fromARGB(255, 73, 41, 29), 
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: const EdgeInsets.all(25),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 70),
          const SizedBox(height: 15),
          Text(
            "Payment Unsuccessful",
            style: GoogleFonts.raleway(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 15),
          Text(
            "Transaction was not completed. Please try again to secure your slot.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () async {
                // 1. Tutup bottom sheet gagal dahulu
                Navigator.pop(context); 

                final Uri url = Uri.parse("https://toyyibpay.com/$billCode");
                await launchUrl(
                  url,
                  mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
                  webOnlyWindowName: kIsWeb ? '_self' : null,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              child: const Text("Try Again", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    ),
  );
}

  void _showReceipt(String id) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        padding: const EdgeInsets.all(25),
        child: Column(children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 60),
          Text("Reservation Logged!", style: GoogleFonts.raleway(fontSize: 20, fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 73, 41, 29))),
          const Divider(height: 30),
          QrImageView(data: id, size: 180, eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: const Color.fromARGB(255, 73, 41, 29)),
          dataModuleStyle: QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: const Color.fromARGB(255, 73, 41, 29))),

          const SizedBox(height: 10),
          Text("Reservation ID: $id", style: const TextStyle(fontWeight: FontWeight.bold)),

         const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                final currentUser = FirebaseAuth.instance.currentUser;

                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 73, 41, 29) ,
              ),
              child: const Text(
                "Back to Home",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ], // Tutup Column children
      ), 
    )// Tutup Container
  ); // Tutup showModalBottomSheet
} 
}// Tutup function _showReceipt

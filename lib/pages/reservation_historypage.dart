import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class ReservationHistoryPage extends StatelessWidget {
  const ReservationHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "Reservation History",
          style: GoogleFonts.raleway(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color.fromARGB(255, 73, 41, 29),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('reservations')
            .where('userID', isEqualTo: user?.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  "Error: ${snapshot.error}\n\nSila pastikan Composite Index telah 'Enabled' di Firebase Console.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF49291D)));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.history_outlined, color: Color.fromARGB(255, 73, 41, 29), size: 60),
                  const SizedBox(height: 10),
                  Text("No reservations found.", style: GoogleFonts.raleway(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;
              String docId = doc.id;

              List<dynamic> services = data['services'] ?? [];
              String serviceName = "Service";
              String catName = "Unknown";
              String formattedDate = "TBD";

              if (services.isNotEmpty) {
                var firstService = services[0] as Map<String, dynamic>;
                serviceName = firstService['serviceName'] ?? 'Service';
                catName = firstService['catName'] ?? 'Unknown';
                
                if (firstService['date'] != null) {
                  Timestamp t = firstService['date'] as Timestamp;
                  DateTime dt = t.toDate();
                  formattedDate = "${dt.day}/${dt.month}/${dt.year} (${firstService['time'] ?? ''})";
                }
              }

              String status = data['status'] ?? 'Pending';
              double totalAmount = (data['totalAmount'] ?? 0).toDouble();
              double depositPaid = (data['depositPaid'] ?? 0).toDouble();
              String userRemarks = data.containsKey('remarks') ? data['remarks'] : "";
              
              return Card(
                color: Color.fromARGB(255, 73, 41, 29).withValues(alpha: 0.8),
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  title: Text(
                    serviceName,
                    style: GoogleFonts.raleway(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 5),
                      Text("Cat Name: $catName", style: const TextStyle(color: Color.fromARGB(255, 255, 167, 167), fontWeight: FontWeight.bold)),
                      Text("Date & Time: $formattedDate", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 8),
                      _buildStatusBadge(status),
                    ],
                  ),
                  trailing: const Icon(Icons.qr_code_2, color: Colors.white, size: 40),
                  onTap: () => _showQRDialog(
                    context, 
                    docId, 
                    serviceName, 
                    catName, 
                    formattedDate, 
                    status,
                    totalAmount, 
                    depositPaid,
                    userRemarks,
                  ),
                  ),
              );
            },
          );
        },
    ));
  }

  void _showQRDialog(BuildContext context, String id, String service, String cat, String date, String status, double total, double deposit, String? remarks) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: const Color.fromARGB(255, 104, 54, 34),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            _buildStatusBadge(status),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
              child: QrImageView(data: id, version: QrVersions.auto, size: 190.0),
            ),
            const SizedBox(height: 20),
            Text(service, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            Text(cat, style: const TextStyle(color: Color.fromARGB(255, 255, 167, 167), fontSize: 16)),
            const SizedBox(height: 5),
            Text("Date & Time: $date", style: GoogleFonts.raleway(color: Colors.white70, fontSize: 12)),

            if (remarks != null && remarks.isNotEmpty) ...[
              const SizedBox(height: 15),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 131, 76, 57),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "REMARKS",
                      style: GoogleFonts.raleway(
                        color: const Color.fromARGB(255, 255, 167, 167),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      remarks,
                      style: GoogleFonts.raleway(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ], 

            const SizedBox(height: 15),
            const Divider(color: Colors.white24),
            
            _paymentRow("Total Amount", "RM ${total.toStringAsFixed(2)}"),
            _paymentRow("Deposit Paid", "RM ${deposit.toStringAsFixed(2)}"),
            
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                "Please proceed to our counter to perform full payment.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
            
            const SizedBox(height: 15),
            const Divider(color: Colors.white24),
            const Text("Reservation ID:", style: TextStyle(color: Colors.white54, fontSize: 15)),
            SelectableText(id, style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    ),
  );
}

  Widget _paymentRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    String normalizedStatus = status.trim().toLowerCase();
    
    Color color;
    switch (normalizedStatus) {
      case 'waiting for payment': color = Colors.red; break;
      case 'paid': color = Colors.indigo; break;
      case 'booking confirmed': color =  Colors.teal; break;
      case 'in progress': color =Colors.blue; break;
      case 'completed': color = Colors.green; break;
      default: color = Colors.blueAccent;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5))
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12.0),
      ),
    );
  }
}
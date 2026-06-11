import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 1. Import Firebase Auth
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

class NotificationHistoryPage extends StatelessWidget {
  const NotificationHistoryPage({super.key});
  
  @override
  Widget build(BuildContext context) {
    // 2. Dapatkan UID pengguna yang sedang login
    final String? currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 73, 41, 29),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Notification History", 
          style: GoogleFonts.raleway(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notification_requests')
            .where('targetUid', isEqualTo: currentUid) // 3. PENTING: Filter ikut UID
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No notifications yet.'));
          }

          final docs = snapshot.data!.docs;

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              
              final createdAt = data['createdAt'];
              final formattedDate = createdAt is Timestamp
                  ? DateFormat('dd MMM yyyy, HH:mm').format(createdAt.toDate())
                  : 'Date unavailable';

              return Card(
                elevation: 2,
                child: ListTile(
                  leading: const Icon(Icons.notifications_active, color: Color.fromARGB(255, 73, 41, 29)),
                  title: Text(data['title'] ?? 'Title'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 5),
                      Text(data['body'] ?? ''),
                      const SizedBox(height: 5),
                      Text(formattedDate, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
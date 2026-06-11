import 'dart:async'; // Penting untuk membatalkan listener
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:developer';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();
  
  // Variabel untuk simpan listener agar tidak bertindan
  StreamSubscription? _reservationSubscription;

  /// 1. Initialize semua keperluan notifikasi
  Future<void> initialize(String userId) async {
    // Setup Local Notifications (Android)
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    
    await _localNotifications.initialize(initializationSettings);

    // Minta kebenaran (Penting untuk Android 13+)
    await _localNotifications.initialize(initializationSettings);


        await _localNotifications.show(
    999,
    'TEST',
    'Jika anda nampak mesej ini, enjin notifikasi BERFUNGSI.',
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'test_id', 
        'test_name',
        importance: Importance.max,
        priority: Priority.high,
      ),
    ),
  );

    // Minta kebenaran FCM & simpan token
    NotificationSettings settings = await _fcm.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      String? token = await _fcm.getToken();
      if (token != null) {
        await _saveTokenToFirestore(userId, token);
      }
      
      // Mula mendengar perubahan status tempahan
      _listenToReservationStatus(userId);
    }
  }

  /// 2. Simpan token ke Firestore
  Future<void> _saveTokenToFirestore(String userId, String token) async {
    await _firestore.collection('users').doc(userId).set({
      'fcmToken': token,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// 3. Dengar perubahan status secara real-time
  void _listenToReservationStatus(String userId) {
  _reservationSubscription?.cancel();

  log("Mula mendengar koleksi reservations untuk userID: $userId");

  _reservationSubscription = _firestore
      .collection('reservations')
      .where('userID', isEqualTo: userId)
      .snapshots()
      .listen((snapshot) {
    
    log("SNAPSHOT DITERIMA: ${snapshot.docs.length} dokumen dijumpai.");
    
    for (var doc in snapshot.docs) {
      log("Data Dokumen: ${doc.data()}");
    }

    for (var change in snapshot.docChanges) {
      if (change.type == DocumentChangeType.modified) {
        log("Perubahan dikesan pada dokumen: ${change.doc.id}");
        // ... (kod notifikasi anda)
      }
    }
  }, onError: (error) {
    log("ERROR FIRESTORE: $error");
  });
}

  /// 4. Paparkan notifikasi lokal
  Future<void> _showLocalNotification(String status, String catName) async {
    String body = "";
    
    // Tukar kepada lowercase untuk lebih selamat
    String statusLower = status.toLowerCase();

    switch (statusLower) {
      case 'waiting for payment': 
        body = "Please try again to proceed you reservation for $catName !.";
        break;
      case 'booking confirmed':
        body = "Yay! The reservation for $catName has been confirmed.";
        break;
      case 'in progress':
        body = "Meow! $catName is currently being groomed. Please be patient!";
        break;
      case 'completed':
        body = "$catName is all done! You can come and pick up your cat now.";
        break;
      default:
        log("Status '$status' tidak dijumpai dalam case, notifikasi tidak dihantar.");
        return;
    }
   

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'reservation_channel_id',
      'Reservation Updates',
      importance: Importance.max,
      priority: Priority.high,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      'Maobulous Update',
      body,
      const NotificationDetails(android: androidDetails),
    );
  }

  /// 5. Fungsi untuk membatalkan listener bila perlu (panggil dalam dispose)
  void dispose() {
    _reservationSubscription?.cancel();
  }
}
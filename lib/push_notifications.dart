import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PushNotifications {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> initializeNotification(String userId) async {
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {

      String? token = await _fcm.getToken();
      if (token != null) {
        await saveTokenToFirestore(userId, token);
      }

      _fcm.onTokenRefresh.listen((newToken) async {
        await saveTokenToFirestore(userId, newToken);
      });
    } else {
    }
  }

  Future<void> saveTokenToFirestore(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).set({
        'fcmToken': token,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)); 
    } catch (e) {
      return;
    }
  }
}
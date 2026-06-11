import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:developer';

Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  log("Background message: ${message.messageId}");
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription? _reservationSubscription;
  StreamSubscription? _tokenRefreshSubscription;
  StreamSubscription? _onMessageSubscription;
  StreamSubscription? _onMessageOpenedAppSubscription;

  final Set<String> _notifiedKeys = {};
  bool _isInitialReservationSnapshot = true;

  void Function(String title, String body)? onInAppNotification;

  Future<void> initialize(String userId) async {
    if (!kIsWeb) {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'maobulous_notifications',
        'Maobulous Notifications',
        importance: Importance.high,
        playSound: true,
      );

      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);

      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);
      await _localNotifications.initialize(initializationSettings);
    }

    _onMessageSubscription =
        FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    _onMessageOpenedAppSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen((message) {
      log("App opened from notification: ${message.messageId}");
    });

    _listenToReservationStatus(userId);

    try {
      NotificationSettings settings = await _fcm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        String? token = await _fcm.getToken();
        if (token != null) {
          await _saveTokenToFirestore(userId, token);
        }

        _tokenRefreshSubscription = _fcm.onTokenRefresh.listen((newToken) {
          _saveTokenToFirestore(userId, newToken);
        });
      }
    } catch (e) {
      log("FCM token setup skipped: $e");
    }
  }

  Future<void> _saveTokenToFirestore(String userId, String token) async {
    await _firestore.collection('users').doc(userId).set({
      'fcmToken': token,
      'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static bool _isWaitingForPayment(String status) {
    return status == 'waiting for payment';
  }

  static bool _isConfirmedStatus(String status) {
    return switch (status) {
      'confirmed' || 'booking confirmed' || 'reservation confirmed' || 'approved' => true,
      _ => false,
    };
  }

  static bool _isInProgressStatus(String status) {
    return switch (status) {
      'in progress' || 'grooming' || 'being groomed' => true,
      _ => false,
    };
  }

  static bool _isCompletedStatus(String status) {
    return switch (status) {
      'completed' || 'complete' || 'service completed' || 'ready for pickup' || 'ready to pickup' => true,
      _ => false,
    };
  }

  void _listenToReservationStatus(String userId) {
    _reservationSubscription?.cancel();
    _notifiedKeys.clear();
    _isInitialReservationSnapshot = true;

    log("listener started for userID: $userId");

    _reservationSubscription = _firestore
        .collection('reservations')
        .where('userID', isEqualTo: userId)
        .snapshots()
        .listen((snapshot) {
      if (_isInitialReservationSnapshot) {
        _isInitialReservationSnapshot = false;
        return;
      }

      log("snapshot received: ${snapshot.docs.length} docs");

      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.modified) {
          log("modified doc: ${change.doc.id}");
          final data = change.doc.data();
          if (data == null) {
            log("skipped: data null");
            continue;
          }

          final statusCandidates = [
            data['reservationStatus'],
            data['status'],
            data['paymentStatus'],
          ];

          final normalizedStatuses = statusCandidates
              .whereType<Object>()
              .map((v) => v.toString().trim().toLowerCase())
              .where((v) => v.isNotEmpty)
              .toList();

          String? matchedKind;
          if (normalizedStatuses.any(_isWaitingForPayment)) {
            matchedKind = 'waiting_for_payment';
          } else if (normalizedStatuses.any(_isConfirmedStatus)) {
            matchedKind = 'confirmed';
          } else if (normalizedStatuses.any(_isInProgressStatus)) {
            matchedKind = 'in_progress';
          } else if (normalizedStatuses.any(_isCompletedStatus)) {
            matchedKind = 'completed';
          }

          log("normalized statuses: $normalizedStatuses matched: $matchedKind");

          if (matchedKind == null) {
            log("skipped: unmatched statuses $normalizedStatuses");
            continue;
          }

          String catName;
          final services = data['services'];
          if (services is List && services.isNotEmpty) {
            catName = (services[0]['catName'] ?? services[0]['cat_name'] ?? '').toString();
          } else {
            catName = '';
          }
          catName = catName.isNotEmpty
              ? catName
              : (data['catName'] ?? data['cat_name'] ?? data['petName'] ?? data['name'] ?? 'Your cat').toString();

          final dedupKey = '${change.doc.id}:$matchedKind';
          if (_notifiedKeys.contains(dedupKey)) {
            log("skipped: duplicate $dedupKey");
            continue;
          }

          log("triggering $matchedKind notification");
          _notifiedKeys.add(dedupKey);
          _showLocalNotification(
            userId: userId,
            reservationId: change.doc.id,
            kind: matchedKind,
            catName: catName,
          );
        }
      }
    }, onError: (error) {
      log("ERROR FIRESTORE: $error");
    });
  }

  void _handleForegroundMessage(RemoteMessage message) {
    log("Foreground message: ${message.messageId}");
    if (kIsWeb) return;
    final notification = message.notification;
    if (notification != null) {
      _localNotifications.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        notification.title ?? 'Maobulous',
        notification.body ?? '',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'maobulous_notifications',
            'Maobulous Notifications',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    }
  }

  Future<void> _showLocalNotification({
    required String userId,
    required String reservationId,
    required String kind,
    required String catName,
  }) async {
    String title;
    String body;

    switch (kind) {
      case 'waiting_for_payment':
        title = 'Payment Required';
        body = 'Please try again to proceed your reservation for $catName!.';
        break;
      case 'confirmed':
        title = 'Booking Confirmed';
        body = 'Yay! The reservation for $catName has been confirmed.';
        break;
      case 'in_progress':
        title = 'Grooming in Progress';
        body = 'Meow! $catName is currently being groomed. Please be patient!';
        break;
      case 'completed':
        title = 'Service Completed';
        body = '$catName is all done! You can come and pick up your cat now.';
        break;
      default:
        return;
    }

    await _firestore.collection('notification_requests').add({
      'targetUid': userId,
      'title': title,
      'body': body,
      'createdAt': FieldValue.serverTimestamp(),
      'type': 'reservation_status',
      'reservationId': reservationId,
      'status': kind,
    });

    if (kIsWeb) {
      log("web callback exists: ${onInAppNotification != null}");
      onInAppNotification?.call(title, body);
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
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  }

  void dispose() {
    _reservationSubscription?.cancel();
    _tokenRefreshSubscription?.cancel();
    _onMessageSubscription?.cancel();
    _onMessageOpenedAppSubscription?.cancel();
  }
}
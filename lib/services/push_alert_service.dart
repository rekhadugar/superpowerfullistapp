import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const listAlertChannelId = 'list_changes';

/// Phone alerts for a shared list. The open list still updates through Firestore.
class PushAlertService extends ChangeNotifier {
  PushAlertService._();

  static final PushAlertService instance = PushAlertService._();

  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  StreamSubscription<User?>? _auth;
  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  String? pendingListId;
  bool enabled = false;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (response) => _open(response.payload),
      );
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              listAlertChannelId,
              'List changes',
              importance: Importance.high,
            ),
          );

      await _foreground?.cancel();
      await _opened?.cancel();
      await _auth?.cancel();
      _foreground = FirebaseMessaging.onMessage.listen(_showForeground);
      _opened = FirebaseMessaging.onMessageOpenedApp.listen((message) => _open(message.data['listId']));
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _open(initial.data['listId']);

      _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) enable();
      });
      if (FirebaseAuth.instance.currentUser != null) await enable();
    } catch (error, stack) {
      debugPrint('Push alerts did not start: $error\n$stack');
    }
  }

  Future<void> enable() async {
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      final allowed = settings.authorizationStatus == AuthorizationStatus.authorized
          || settings.authorizationStatus == AuthorizationStatus.provisional;
      var androidAllowed = true;
      if (defaultTargetPlatform == TargetPlatform.android) {
        androidAllowed = await _local
                .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
                ?.requestNotificationsPermission() ??
            true;
      }
      enabled = allowed && androidAllowed;
      notifyListeners();
      if (!enabled) return;

      final uid = FirebaseAuth.instance.currentUser?.uid;
      final token = await FirebaseMessaging.instance.getToken();
      if (uid == null || token == null || token.isEmpty) return;
      await _saveToken(uid, token);
      await _tokenRefresh?.cancel();
      _tokenRefresh = FirebaseMessaging.instance.onTokenRefresh.listen((next) {
        final current = FirebaseAuth.instance.currentUser?.uid;
        if (current != null) _saveToken(current, next);
      });
    } catch (error, stack) {
      debugPrint('Push alerts were not enabled: $error\n$stack');
    }
  }

  String? takePendingListId() {
    final id = pendingListId;
    pendingListId = null;
    return id;
  }

  Future<void> _saveToken(String uid, String token) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('push_tokens')
        .doc(token)
        .set({'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _local.show(
      id: message.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          listAlertChannelId,
          'List changes',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['listId'] is String ? message.data['listId'] as String : null,
    );
  }

  void _open(Object? listId) {
    if (listId is! String || listId.isEmpty) return;
    pendingListId = listId;
    notifyListeners();
  }
}

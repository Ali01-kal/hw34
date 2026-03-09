import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mvc_project_datagroup/views/item_screen.dart';
import 'package:mvc_project_datagroup/views/notification_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';



class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  late GlobalKey<NavigatorState> _navigatorKey;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important notifications.',
    importance: Importance.max,
  );

  Future<void> init(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;

    await _initLocalNotifications();
    await _requestPermission();
    await _setupForegroundPresentation();
    await _saveToken();
    _listenTokenRefresh();
    _listenForegroundMessages();
    _listenNotificationTapFromBackground();
    await _handleInitialMessage();
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings();

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          final Map<String, dynamic> data = jsonDecode(payload);
          debugPrint('LOCAL TAP: $data');
          _handleNavigationFromData(data);
        }
      },
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
    );

    debugPrint('Permission status: ${settings.authorizationStatus}');
  }

  Future<void> _setupForegroundPresentation() async {
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<bool> isNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('notifications_enabled') ?? true;
  }

  Future<void> setNotificationsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);
  }

  Future<void> _saveToken() async {
    final token = await _messaging.getToken();
    debugPrint('FCM TOKEN: $token');

    if (token == null) return;

    // В реальном проекте подставь uid текущего пользователя
    const userId = 'demo_user';

    await _firestore.collection('users').doc(userId).set({
      'fcmToken': token,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  void _listenTokenRefresh() {
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('TOKEN REFRESHED: $newToken');

      const userId = 'demo_user';

      await _firestore.collection('users').doc(userId).set({
        'fcmToken': newToken,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  void _listenForegroundMessages() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      debugPrint('FOREGROUND MESSAGE ID: ${message.messageId}');
      debugPrint('FOREGROUND DATA: ${message.data}');
      debugPrint('FOREGROUND TITLE: ${message.notification?.title}');
      debugPrint('FOREGROUND BODY: ${message.notification?.body}');

      final enabled = await isNotificationsEnabled();
      if (!enabled) {
        debugPrint('Notifications disabled locally');
        return;
      }

      await _showLocalNotification(message);
    });
  }

  void _listenNotificationTapFromBackground() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('OPENED FROM BACKGROUND: ${message.data}');
      _handleNavigationFromMessage(message);
    });
  }

  Future<void> _handleInitialMessage() async {
    final message = await _messaging.getInitialMessage();
    if (message != null) {
      debugPrint('OPENED FROM TERMINATED: ${message.data}');
      _handleNavigationFromMessage(message);
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final payload = jsonEncode(message.data);

    const androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'High Importance Notifications',
      channelDescription: 'This channel is used for important notifications.',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      notification.hashCode,
      notification.title ?? 'No title',
      notification.body ?? 'No body',
      details,
      payload: payload,
    );
  }

  void _handleNavigationFromMessage(RemoteMessage message) {
    final data = message.data;
    _handleNavigationFromData(data);
  }

  void _handleNavigationFromData(Map<String, dynamic> data) {
    final context = _navigatorKey.currentContext;
    if (context == null) return;

    final route = data['route'];
    final itemId = data['itemId'];
    final title = data['title'] ?? 'No title';
    final body = data['body'] ?? 'No body';

    debugPrint('NAVIGATE route=$route itemId=$itemId');

    if (route == 'item' && itemId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ItemScreen(itemId: itemId.toString()),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationDetailScreen(
          title: title.toString(),
          body: body.toString(),
          payload: data,
        ),
      ),
    );
  }
}
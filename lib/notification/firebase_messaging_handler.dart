import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

class FMHandler {
  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  // INITIALIZE NOTIFICATION SETTINGS
  static Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _local.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {},
    );

    // Firebase Messaging Permission
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // LISTEN FOR MESSAGES WHILE APP IS OPEN
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        showLocalNotification(notification.title, notification.body);
      }
    });

    // WHEN APP IS BACKGROUND / TERMINATED AND USER CLICKS NOTIFICATION
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      // Later: navigate automatically to emergency page or carer dashboard
    });
  }

  // SHOW LOCAL NOTIFICATION
  static Future<void> showLocalNotification(String? title, String? body) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'emergency_channel',
          'Emergencies',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _local.show(0, title, body, details);
  }
}

import 'package:firebase_messaging/firebase_messaging.dart';
import 'notification_service.dart';

class MessagingService {
  static final _fm = FirebaseMessaging.instance;

  static Future<void> initMessaging() async {
    // Request permissions
    await _fm.requestPermission(alert: true, badge: true, sound: true);

    // Listen for messages when app is open
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      NotificationService.showEmergencyNotification(
        title: message.notification?.title ?? "Emergency Alert",
        body: message.notification?.body ?? "An emergency was triggered.",
      );
    });
  }

  static Future<String?> getToken() async {
    return await _fm.getToken();
  }
}

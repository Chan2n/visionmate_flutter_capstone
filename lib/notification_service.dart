import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// ------------------------------------------------------
  /// INITIALIZE LOCAL NOTIFICATION SYSTEM
  /// ------------------------------------------------------
  @pragma('vm:entry-point') // Needed for background isolate
  static Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await _plugin.initialize(settings);
  }

  /// ------------------------------------------------------
  /// SHOW EMERGENCY NOTIFICATION
  /// ------------------------------------------------------
  @pragma('vm:entry-point') // Needed for background isolate
  static Future<void> showEmergencyNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'emergency_channel', // Channel ID
          'Emergency Alerts', // Channel name
          channelDescription:
              'Notifications for emergency events', // Description
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          ticker: 'Emergency Alert',
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _plugin.show(
      0, // Notification ID
      title, // Notification title
      body, // Notification body
      details,
    );
  }
}

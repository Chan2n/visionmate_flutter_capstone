import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'notification_service.dart';

@pragma('vm:entry-point') // REQUIRED for background isolate
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase for this isolate
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Show emergency local notification
  NotificationService.showEmergencyNotification(
    title: message.notification?.title ?? "Emergency Alert",
    body: message.notification?.body ?? "An emergency event was triggered.",
  );
}

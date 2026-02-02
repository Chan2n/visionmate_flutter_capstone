import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> sendFCMMessage({
  required String token,
  required String title,
  required String body,
}) async {
  const String serverKey = "YOUR_SERVER_KEY_HERE";

  await http.post(
    Uri.parse("https://fcm.googleapis.com/fcm/send"),
    headers: {
      "Content-Type": "application/json",
      "Authorization": "key=$serverKey",
    },
    body: jsonEncode({
      "to": token,
      "notification": {"title": title, "body": body},
      "priority": "high",
    }),
  );
}

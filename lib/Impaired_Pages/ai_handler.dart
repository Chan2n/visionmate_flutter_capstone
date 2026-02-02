import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../openai_service.dart';

class AIHandler {
  final OpenAIService openAI = OpenAIService(openAIAPIKey: '');
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> processText(String input) async {
    final response = await openAI.isArtPromptAPI(input);
    await saveHistory(input, response);
    return response;
  }

  Future<void> saveHistory(String prompt, String response) async {
    final user = _auth.currentUser;
    if (user == null) return;

    String uid = user.uid;

    // Fetch user name & email
    final userDoc = await _firestore.collection('users').doc(uid).get();
    final userData = userDoc.data() ?? {};

    final String name = userData['name'] ?? "Unknown User";
    final String email = userData['email'] ?? user.email ?? "No Email";

    // --------------------------------------------
    // ⭐ Update TOP-LEVEL history/{uid}
    // --------------------------------------------
    await _firestore.collection('history').doc(uid).set({
      'uid': uid,
      'name': name,
      'email': email,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // --------------------------------------------
    // ⭐ Add inside SUBCOLLECTION conversations
    // --------------------------------------------
    await _firestore
        .collection('history')
        .doc(uid)
        .collection('conversations')
        .add({
          'prompt': prompt,
          'response': response,
          'timestamp': FieldValue.serverTimestamp(),
          'name': name,
          'email': email,
        });
  }

  bool isWebCommand(String input) {
    final cmd = input.toLowerCase();
    return cmd == "open youtube" ||
        cmd == "open facebook" ||
        cmd == "open instagram" ||
        cmd == "open twitter";
  }

  String getWebUrl(String input) {
    switch (input.toLowerCase()) {
      case "open youtube":
        return "https://www.youtube.com";
      case "open facebook":
        return "https://www.facebook.com";
      case "open instagram":
        return "https://www.instagram.com";
      case "open twitter":
        return "https://www.twitter.com";
      default:
        return "";
    }
  }
}

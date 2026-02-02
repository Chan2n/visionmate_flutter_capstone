import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../Auth/login.dart';
import '../pallete.dart';
import 'carerhomepage.dart';
import 'carer_ocr_page.dart';
import 'package:visionmatecapstone/Impaired_Pages/faqs.dart';
import 'package:visionmatecapstone/Impaired_Pages/feedback.dart';

class CarerDrawer extends StatelessWidget {
  final String carerEmail;
  final String impairedUID;
  final String impairedName;

  const CarerDrawer({
    super.key,
    required this.carerEmail,
    required this.impairedUID,
    required this.impairedName,
  });

  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "VisionMate",
                  style: TextStyle(color: Pallete.primaryBlue, fontSize: 26),
                ),
                const SizedBox(height: 10),
                Text(
                  carerEmail,
                  style: const TextStyle(color: Pallete.primaryBlue),
                ),
              ],
            ),
          ),

          // ⭐ HOME
          ListTile(
            leading: const Icon(Icons.home, color: Pallete.primaryBlue),
            title: const Text("Home"),
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const CarerHomePage()),
              );
            },
          ),

          // ⭐ OCR
          ListTile(
            leading: const Icon(
              Icons.document_scanner,
              color: Pallete.primaryBlue,
            ),
            title: const Text("OCR Feature"),
            onTap: () {
              if (impairedUID.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("No linked impaired user.")),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CarerOCRPage(
                    impairedUID: impairedUID,
                    impairedName: impairedName,
                  ),
                ),
              );
            },
          ),

          // ⭐ FEEDBACK
          ListTile(
            leading: const Icon(Icons.feedback, color: Pallete.primaryBlue),
            title: const Text("Feedback"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FeedbackPage(
                    carerEmail: carerEmail,
                    impairedUID: impairedUID,
                    impairedName: impairedName,
                  ),
                ),
              );
            },
          ),

          // ⭐ FAQs
          ListTile(
            leading: const Icon(
              Icons.question_answer,
              color: Pallete.primaryBlue,
            ),
            title: const Text("FAQs"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FAQsPage(
                    carerEmail: carerEmail,
                    impairedUID: impairedUID,
                    impairedName: impairedName,
                  ),
                ),
              );
            },
          ),

          const Divider(),

          // ⭐ LOGOUT
          ListTile(
            leading: const Icon(Icons.logout, color: Pallete.primaryBlue),
            title: const Text("Logout"),
            onTap: () => logout(context),
          ),
        ],
      ),
    );
  }
}

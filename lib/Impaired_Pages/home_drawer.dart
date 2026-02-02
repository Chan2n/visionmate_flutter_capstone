import 'package:flutter/material.dart';

import 'package:visionmatecapstone/Impaired_Pages/Feedback.dart';
import 'package:visionmatecapstone/Impaired_Pages/Profile.dart';
import 'package:visionmatecapstone/Impaired_Pages/accessibility.dart';
import 'package:visionmatecapstone/Impaired_Pages/emergency.dart';
import 'package:visionmatecapstone/Impaired_Pages/faqs.dart';
import 'package:visionmatecapstone/Impaired_Pages/ocr.dart';
import 'package:visionmatecapstone/home_page.dart';
import 'package:visionmatecapstone/pallete.dart';

class HomeDrawer extends StatelessWidget {
  final Future<void> Function() logout;

  const HomeDrawer({super.key, required this.logout});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        color: Pallete.primaryBlue, // ONE SINGLE COLOR
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Pallete.primaryBlue),
              child: Text(
                'VisionMate',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),

            _drawerItem(
              context: context,
              icon: Icons.home,
              title: "Home",
              page: const HomePage(),
            ),

            _drawerItem(
              context: context,
              icon: Icons.camera_alt,
              title: "OCR",
              page: const OCRPage(),
            ),

            _drawerItem(
              context: context,
              icon: Icons.accessibility,
              title: "Accessibility",
              page: const AccessibilityPage(),
            ),

            _drawerItem(
              context: context,
              icon: Icons.warning,
              title: "Emergency",
              page: const EmergencyPage(),
            ),

            _drawerItem(
              context: context,
              icon: Icons.person,
              title: "Profile",
              page: const ProfilePage(),
            ),

            ListTile(
              leading: const Icon(Icons.exit_to_app, color: Colors.white),
              title: const Text(
                "Logout",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () async => await logout(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required Widget page,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => page),
        );
      },
    );
  }
}

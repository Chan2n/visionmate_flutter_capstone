import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import Firebase for logout
import 'package:visionmatecapstone/Auth/login.dart'; // LoginPage import

import 'package:visionmatecapstone/Impaired_Pages/Feedback.dart';
import 'package:visionmatecapstone/Impaired_Pages/Profile.dart';
import 'package:visionmatecapstone/Impaired_Pages/accessibility.dart';
import 'package:visionmatecapstone/Impaired_Pages/emergency.dart';
import 'package:visionmatecapstone/Impaired_Pages/faqs.dart';
import 'package:visionmatecapstone/home_page.dart';

import '../pallete.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  // Logout function
  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut(); // Firebase logout
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ), // Navigate to LoginPage
      (route) => false, // Remove all previous routes from the stack
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Notifications Page",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Pallete.primaryBlue, // Set the same color as HomePage
        centerTitle: true, // Center the title like HomePage
        iconTheme: const IconThemeData(
          color: Colors
              .white, // Set the color of the icons (menu, back, etc.) to white
        ),
      ),
      drawer: Drawer(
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
            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.home, color: Colors.white),
              title: const Text('Home', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const HomePage()),
                );
              },
            ),
            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.camera_alt, color: Colors.white),
              title: Row(
                children: const [
                  Text('OCR', style: TextStyle(color: Colors.white)),
                  SizedBox(width: 8),
                  Icon(Icons.star, color: Colors.yellow, size: 20),
                ],
              ),
              onTap: () {
                // Show AlertDialog (Pop-up)
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: const Text("Premium Feature Locked"),
                      content: const Text(
                        "The OCR feature is still under development and is locked for now. Stay tuned!",
                        style: TextStyle(color: Colors.black),
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop(); // Close the pop-up
                          },
                          child: const Text("OK"),
                        ),
                      ],
                    );
                  },
                );
              },
            ),

            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.accessibility, color: Colors.white),
              title: const Text(
                'Accessibility',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AccessibilityPage(),
                  ),
                );
              },
            ),
            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.warning, color: Colors.white),
              title: const Text(
                'Emergency',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EmergencyPage(),
                  ),
                );
              },
            ),
            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.person, color: Colors.white),
              title: const Text(
                'Profile',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfilePage()),
                );
              },
            ),
            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.feedback, color: Colors.white),
              title: const Text(
                'Feedback',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {},
            ),
            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.question_answer, color: Colors.white),
              title: const Text('FAQs', style: TextStyle(color: Colors.white)),
              onTap: () {},
            ),
            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.notifications, color: Colors.white),
              title: const Text(
                'Notifications',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationsPage(),
                  ),
                );
              },
            ),
            ListTile(
              tileColor: Pallete.primaryBlue,
              leading: const Icon(Icons.exit_to_app, color: Colors.white),
              title: const Text(
                'Logout',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () async {
                await logout(context); // Call the logout function
              },
            ),
          ],
        ),
      ),
      body: const Center(
        child: Text("Notifications Page", style: TextStyle(fontSize: 24)),
      ),
    );
  }
}

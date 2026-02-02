import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:visionmatecapstone/Impaired_Pages/home_drawer.dart';
import '../pallete.dart';

// Pages for drawer
import 'package:visionmatecapstone/home_page.dart';

class EmergencyPage extends StatefulWidget {
  const EmergencyPage({super.key});

  @override
  State<EmergencyPage> createState() => _EmergencyPageState();
}

class _EmergencyPageState extends State<EmergencyPage> {
  bool _loading = true;

  String _impairedName = '';
  String _carerId = '';
  String _carerName = '';
  String _carerPhone = '';

  @override
  void initState() {
    super.initState();
    _loadLinkedCarer();
  }

  // -------------------------------------------------------------
  // 🔵 Load impaired + linked carer
  // -------------------------------------------------------------
  Future<void> _loadLinkedCarer() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final impairedDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (impairedDoc.exists) {
      _impairedName = impairedDoc['name'];
      _carerId = impairedDoc['linkedTo'] ?? '';
    }

    if (_carerId.isNotEmpty) {
      final carerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_carerId)
          .get();

      if (carerDoc.exists) {
        _carerName = carerDoc['name'];
        _carerPhone = carerDoc['contact'] ?? '';
      }
    }

    setState(() => _loading = false);
  }

  // -------------------------------------------------------------
  // 🔴 Send emergency to Firestore
  // -------------------------------------------------------------
  Future<void> _sendEmergencyAlert() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_carerId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("No linked carer found.")));
      return;
    }

    await FirebaseFirestore.instance.collection('emergencies').add({
      'fromImpairedUID': user.uid,
      'impairedName': _impairedName,
      'keyword': "emergency",
      'timestamp': FieldValue.serverTimestamp(),
      'toCarer': _carerId,
      'status': 'active',
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("🚨 Emergency notification sent to your carer."),
      ),
    );
  }

  // -------------------------------------------------------------
  // 📞 Call carer
  // -------------------------------------------------------------
  Future<void> _callCarer() async {
    final Uri callUri = Uri(scheme: "tel", path: _carerPhone);

    if (await canLaunchUrl(callUri)) {
      await launchUrl(callUri);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Unable to open dialer.")));
    }
  }

  // -------------------------------------------------------------
  // ⭐ Drawer Item Builder
  // -------------------------------------------------------------
  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => HomePage()),
    );
  }

  Widget _drawerItem(IconData icon, String title, Widget page) {
    return ListTile(
      tileColor: Pallete.primaryBlue,
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => page),
        );
      },
    );
  }

  // -------------------------------------------------------------
  // ⭐ UI
  // -------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 🔵 HAMBURGER MENU RESTORED
      appBar: AppBar(
        title: const Text("Emergency", style: TextStyle(color: Colors.white)),
        backgroundColor: Pallete.primaryBlue,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      drawer: HomeDrawer(logout: logout),

      backgroundColor: Colors.grey[200],

      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),

                  const Text(
                    "Need Help?",
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),
                  Text(
                    "Your carer: $_carerName",
                    style: const TextStyle(fontSize: 18),
                  ),

                  const SizedBox(height: 40),

                  // 🔴 BIG EMERGENCY BUTTON
                  ElevatedButton.icon(
                    icon: const Icon(
                      Icons.warning,
                      size: 32,
                      color: Colors.white,
                    ),
                    label: const Text(
                      "Notify Carer",
                      style: TextStyle(fontSize: 24, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      minimumSize: const Size(double.infinity, 70),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: _sendEmergencyAlert,
                  ),

                  const SizedBox(height: 25),

                  // 📞 CALL BUTTON
                  if (_carerPhone.isNotEmpty)
                    ElevatedButton.icon(
                      icon: const Icon(
                        Icons.call,
                        size: 32,
                        color: Colors.white,
                      ),
                      label: const Text(
                        "Call Carer",
                        style: TextStyle(fontSize: 22, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Pallete.primaryBlue,
                        minimumSize: const Size(double.infinity, 70),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: _callCarer,
                    ),

                  const SizedBox(height: 40),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.yellow.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      "Use this page if you cannot speak or use voice commands.\n\n"
                      "Your carer will instantly receive an emergency alert.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:visionmatecapstone/Carer/locateimpairedpage.dart';
import 'package:visionmatecapstone/Impaired_Pages/faqs.dart';
import 'package:visionmatecapstone/Impaired_Pages/feedback.dart';
import 'package:visionmatecapstone/notification/local_notification_service.dart';
import 'package:visionmatecapstone/Carer/carer_ocr_page.dart';

import '../Auth/login.dart';
import '../pallete.dart';

class CarerHomePage extends StatefulWidget {
  const CarerHomePage({super.key});

  @override
  State<CarerHomePage> createState() => _CarerHomePageState();
}

class _CarerHomePageState extends State<CarerHomePage> {
  String _carerName = '';
  String _carerEmail = '';
  String _linkedImpairedUID = '';

  String _impairedName = '';
  String _impairedEmail = '';
  String _impairedPhone = '';

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    LocalNotificationService.initialize();
    _loadCarerData();
  }

  Future<void> _loadCarerData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        _carerName = data['name'];
        _carerEmail = data['email'];
        _linkedImpairedUID = data['linkedTo'] ?? '';

        if (_linkedImpairedUID.isNotEmpty) {
          await _loadImpairedData(_linkedImpairedUID);
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadImpairedData(String uid) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    if (doc.exists) {
      final data = doc.data()!;
      _impairedName = data['name'];
      _impairedEmail = data['email'];
      _impairedPhone = data['contact'] ?? '';
    }
  }

  Future<void> resolveEmergency(String id) async {
    await FirebaseFirestore.instance.collection('emergencies').doc(id).update({
      'status': 'resolved',
    });
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _roundedButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: Icon(icon, color: Colors.white),
        label: Text(label, style: const TextStyle(color: Colors.white)),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,

      appBar: AppBar(
        title: const Text(
          "Carer Dashboard",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Pallete.primaryBlue,
        centerTitle: true,
      ),

      // =====================================================================================
      // DRAWER — fully fixed with required parameters
      // =====================================================================================
      drawer: Drawer(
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
                    _carerEmail,
                    style: const TextStyle(color: Pallete.primaryBlue),
                  ),
                ],
              ),
            ),

            // HOME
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

            // OCR FEATURE
            ListTile(
              leading: const Icon(
                Icons.document_scanner,
                color: Pallete.primaryBlue,
              ),
              title: const Text("OCR Feature"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CarerOCRPage(
                      impairedUID: _linkedImpairedUID,
                      impairedName: _impairedName,
                    ),
                  ),
                );
              },
            ),

            // FEEDBACK — FIXED
            ListTile(
              leading: const Icon(Icons.feedback, color: Pallete.primaryBlue),
              title: const Text("Feedback"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FeedbackPage(
                      carerEmail: _carerEmail,
                      impairedUID: _linkedImpairedUID,
                      impairedName: _impairedName,
                    ),
                  ),
                );
              },
            ),

            // FAQs — FIXED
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
                      carerEmail: _carerEmail,
                      impairedUID: _linkedImpairedUID,
                      impairedName: _impairedName,
                    ),
                  ),
                );
              },
            ),

            const Divider(),

            ListTile(
              leading: const Icon(Icons.logout, color: Pallete.primaryBlue),
              title: const Text("Logout"),
              onTap: logout,
            ),
          ],
        ),
      ),

      // =====================================================================================
      // MAIN BODY
      // =====================================================================================
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Hello, $_carerName 👋",
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  _sectionTitle("🚨 Active Emergencies"),

                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('emergencies')
                        .where(
                          'toCarer',
                          isEqualTo: FirebaseAuth.instance.currentUser!.uid,
                        )
                        .where('status', isEqualTo: 'active')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data!.docs;

                      if (docs.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text("No active emergencies"),
                        );
                      }

                      return Column(
                        children: docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return Card(
                            color: Colors.red.shade100,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            margin: const EdgeInsets.only(bottom: 16),
                            elevation: 4,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "${data['impairedName']} needs help!",
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text("Keyword: ${data['keyword']}"),
                                  const SizedBox(height: 12),
                                  _roundedButton(
                                    label: "Mark as Resolved",
                                    icon: Icons.check_circle,
                                    color: Colors.green,
                                    onPressed: () => resolveEmergency(doc.id),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  _sectionTitle("🧑‍🦯 Your Linked Impaired"),

                  if (_linkedImpairedUID.isEmpty)
                    const Text("No impaired user linked yet.")
                  else
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _impairedName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text("Email: $_impairedEmail"),
                            Text("Phone: $_impairedPhone"),

                            const SizedBox(height: 16),

                            _roundedButton(
                              label: "Call Impaired",
                              icon: Icons.call,
                              color: Pallete.primaryBlue,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => LocateImpairedPage(
                                      impairedUID: _linkedImpairedUID,
                                      impairedName: _impairedName,
                                    ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 10),

                            _roundedButton(
                              label: "Locate Impaired",
                              icon: Icons.location_on,
                              color: Colors.deepPurple,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => LocateImpairedPage(
                                      impairedUID: _linkedImpairedUID,
                                      impairedName: _impairedName,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

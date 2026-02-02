import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:visionmatecapstone/Auth/login.dart';

import 'package:visionmatecapstone/Impaired_Pages/home_drawer.dart';
import 'package:visionmatecapstone/home_page.dart';
import '../pallete.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _loading = true;

  String _name = "";
  String _email = "";
  String _linkedCarer = "";
  String _carerName = "";
  String _carerEmail = "";
  String _carerPhone = "";

  final TextEditingController _carerEmailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // ------------------------------------------------------------
  // ✅ Load Impaired User + Linked Carer (REAL FIREBASE PATH)
  // ------------------------------------------------------------
  Future<void> _loadProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // 🔹 Load impaired user profile from /users/{uid}
      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        _name = userDoc["name"];
        _email = userDoc["email"];
        _linkedCarer = userDoc["linkedTo"] ?? "";
      }

      // 🔹 If linked carer exists, load their data
      if (_linkedCarer.isNotEmpty) {
        final carerDoc = await FirebaseFirestore.instance
            .collection("users")
            .doc(_linkedCarer)
            .get();

        if (carerDoc.exists) {
          _carerName = carerDoc["name"] ?? "";
          _carerEmail = carerDoc["email"] ?? "";
          _carerPhone = carerDoc["contact"] ?? "";
        }
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
    } finally {
      setState(() => _loading = false);
    }
  }

  // ------------------------------------------------------------
  // 📤 Send Link Request
  // ------------------------------------------------------------
  Future<void> sendLinkRequest(String email) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await FirebaseFirestore.instance.collection("linkRequests").add({
        "fromImpairedId": user.uid,
        "fromImpairedEmail": user.email,
        "toCarerEmail": email,
        "status": "pending",
        "timestamp": FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Link request sent to $email")));
      _carerEmailController.clear();
    } catch (e) {
      debugPrint("Error sending link request: $e");
    }
  }

  // ------------------------------------------------------------
  // 📞 Call Carer
  // ------------------------------------------------------------
  Future<void> _callCarer() async {
    if (_carerPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Carer has no phone number.")),
      );
      return;
    }

    final Uri uri = Uri(scheme: 'tel', path: _carerPhone);

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Unable to open dialer.")));
    }
  }

  // ------------------------------------------------------------
  // 🔐 Reset Password
  // ------------------------------------------------------------
  Future<void> _resetPassword() async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _email);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Password reset email sent!")),
      );
    } catch (e) {
      debugPrint("Error sending reset email: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to send reset email.")),
      );
    }
  }

  // ------------------------------------------------------------
  // 🚪 Logout
  // ------------------------------------------------------------
  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  // ------------------------------------------------------------
  // ⭐ UI
  // ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        title: const Text("Profile", style: TextStyle(color: Colors.white)),
        backgroundColor: Pallete.primaryBlue,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      // ⭐ Drawer
      drawer: HomeDrawer(logout: _logout),

      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _headerCard(),
                  const SizedBox(height: 20),
                  _linkedCarer.isEmpty ? _linkCarerCard() : _carerInfoCard(),
                  const SizedBox(height: 20),
                  _settingsCard(),
                ],
              ),
            ),
    );
  }

  // ------------------------------------------------------------
  // ⭐ Drawer Widget
  // ------------------------------------------------------------

  // ------------------------------------------------------------
  // ⭐ User Header Card
  // ------------------------------------------------------------
  Widget _headerCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: Pallete.primaryBlue.withOpacity(0.15),
              child: const Icon(
                Icons.person,
                color: Pallete.primaryBlue,
                size: 50,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _name,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(_email, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // ⭐ Link Carer Card
  // ------------------------------------------------------------
  Widget _linkCarerCard() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              "Link a Carer",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _carerEmailController,
              decoration: InputDecoration(
                labelText: 'Enter Carer Email',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.send),
              label: const Text("Send Link Request"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Pallete.primaryBlue,
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: () {
                final email = _carerEmailController.text.trim();
                if (email.isNotEmpty) {
                  sendLinkRequest(email);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // ⭐ Linked Carer Info Card
  // ------------------------------------------------------------
  Widget _carerInfoCard() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Linked Carer",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            Text("Name: $_carerName", style: const TextStyle(fontSize: 16)),
            Text("Email: $_carerEmail", style: const TextStyle(fontSize: 16)),
            if (_carerPhone.isNotEmpty)
              Text("Phone: $_carerPhone", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 15),
            ElevatedButton.icon(
              icon: const Icon(Icons.call),
              label: const Text("Call Carer"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Pallete.primaryGreen,
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: _callCarer,
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // ⭐ Settings Card
  // ------------------------------------------------------------
  Widget _settingsCard() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Pallete.primaryBlue.withOpacity(0.15),
          child: const Icon(Icons.lock, color: Pallete.primaryBlue),
        ),
        title: const Text(
          "Reset Password",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: _resetPassword,
      ),
    );
  }
}

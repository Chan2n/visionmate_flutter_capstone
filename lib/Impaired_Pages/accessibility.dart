import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:visionmatecapstone/Auth/login.dart';

import 'package:visionmatecapstone/Impaired_Pages/home_drawer.dart';
import 'package:visionmatecapstone/home_page.dart';
import '../pallete.dart';

class AccessibilityPage extends StatefulWidget {
  const AccessibilityPage({super.key});

  @override
  _AccessibilityPageState createState() => _AccessibilityPageState();
}

class _AccessibilityPageState extends State<AccessibilityPage> {
  // SETTINGS VARIABLES
  double _textSize = 16.0;
  double _speechSpeed = 1.0;
  String _toneMessage = "";
  String _saveStatus = "";

  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // 🔹 Load settings safely
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      _textSize = prefs.getDouble('textSize') ?? 16.0;
      _speechSpeed = prefs.getDouble('speechSpeed') ?? 1.0;
      _toneMessage = prefs.getString('toneMessage') ?? '';
      _loaded = true; // UI ready
    });
  }

  // 🔹 Save settings
  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble('textSize', _textSize);
    await prefs.setDouble('speechSpeed', _speechSpeed);
    await prefs.setString('toneMessage', _toneMessage);

    setState(() {
      _saveStatus = "Saved!";
    });

    Future.delayed(const Duration(seconds: 2), () {
      setState(() => _saveStatus = "");
    });
  }

  // 🔹 Logout function
  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // DO NOT RENDER UI UNTIL SETTINGS LOADED
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Accessibility",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Pallete.primaryBlue,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      // -------------------------
      // 🔹 DRAWER
      // -------------------------
      drawer: HomeDrawer(logout: () => logout(context)),

      body: Container(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Text(
                _toneMessage,
                style: TextStyle(
                  fontSize: _textSize,
                  fontStyle: FontStyle.italic,
                ),
              ),

              const SizedBox(height: 20),

              // -------------------------
              // ⭐ Adjustments
              // -------------------------
              const Text(
                "Adjust Settings",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),
              const Text("Speech Speed"),
              Slider(
                value: _speechSpeed,
                min: 0.5,
                max: 1.5,
                onChanged: (v) => setState(() => _speechSpeed = v),
              ),

              const SizedBox(height: 12),
              const Text("Text Size"),
              Slider(
                value: _textSize,
                min: 12,
                max: 24,
                onChanged: (v) => setState(() => _textSize = v),
              ),

              const SizedBox(height: 20),

              // -------------------------
              // ⭐ Save Button
              // -------------------------
              ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Pallete.primaryGreen,
                  foregroundColor: Pallete.primaryBlue,
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text("Save Changes"),
              ),

              const SizedBox(height: 10),

              if (_saveStatus.isNotEmpty)
                Text(
                  _saveStatus,
                  style: const TextStyle(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                    color: Colors.green,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------
  // 🔹 Drawer Item Builder
  // -------------------------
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

  // -------------------------
  // 🔹 Tone Button Builder
  // -------------------------
  Widget _toneButton(String label, Color color, String message) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _toneMessage = message;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: (color == Colors.yellow) ? Colors.black : Colors.white,
      ),
      child: Text(label),
    );
  }
}

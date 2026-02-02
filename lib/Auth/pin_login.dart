import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:visionmatecapstone/home_page.dart';

class ImpairedPinLoginPage extends StatefulWidget {
  final String? voiceLoginCode;
  final String? pinFromVoice;

  const ImpairedPinLoginPage({
    super.key,
    this.voiceLoginCode,
    this.pinFromVoice,
  });

  @override
  State<ImpairedPinLoginPage> createState() => _ImpairedPinLoginPageState();
}

class _ImpairedPinLoginPageState extends State<ImpairedPinLoginPage> {
  final TextEditingController loginCodeController = TextEditingController();
  final TextEditingController pinController = TextEditingController();

  bool loading = false;
  String? errorText;

  final String defaultPassword = "VMdefaultPass123!";

  @override
  void initState() {
    super.initState();

    // Auto-fill login code from voice
    if (widget.voiceLoginCode != null &&
        widget.voiceLoginCode!.trim().length == 3) {
      loginCodeController.text = widget.voiceLoginCode!.toUpperCase();
    }

    // Auto-fill PIN from voice
    if (widget.pinFromVoice != null &&
        widget.pinFromVoice!.trim().length == 4) {
      pinController.text = widget.pinFromVoice!;
    }

    // If BOTH are provided → auto-login
    if (widget.voiceLoginCode != null &&
        widget.voiceLoginCode!.length == 3 &&
        widget.pinFromVoice != null &&
        widget.pinFromVoice!.length == 4) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _loginWithCredentials();
      });
    }
  }

  // ------------------------------------------------------
  // LOGIN USING loginCode + PIN + Default Password
  // ------------------------------------------------------
  Future<void> _loginWithCredentials() async {
    final loginCode = loginCodeController.text.trim().toUpperCase();
    final pin = pinController.text.trim();

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(loginCode)) {
      setState(() => errorText = "Login Code must be 3 letters (A–Z).");
      return;
    }

    if (!RegExp(r'^[0-9]{4}$').hasMatch(pin)) {
      setState(() => errorText = "PIN must be 4 digits.");
      return;
    }

    setState(() {
      loading = true;
      errorText = null;
    });

    try {
      // STEP 1: Find impaired user
      final snap = await FirebaseFirestore.instance
          .collection("users")
          .where("role", isEqualTo: "Impaired")
          .where("loginCode", isEqualTo: loginCode)
          .where("pin", isEqualTo: pin)
          .limit(1)
          .get();

      if (snap.docs.isEmpty) {
        setState(() {
          loading = false;
          errorText = "Invalid Login Code or PIN.";
        });
        return;
      }

      final data = snap.docs.first.data();
      final email = data["email"];

      // STEP 2: Login with Firebase Auth
      try {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: defaultPassword,
        );
      } on FirebaseAuthException catch (e) {
        setState(() {
          loading = false;
          errorText =
              "Password mismatch for impaired account.\nThis account must use the default password.";
        });
        return;
      }

      if (!mounted) return;

      // STEP 3: Redirect to home
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } catch (e) {
      setState(() {
        loading = false;
        errorText = "Login failed: $e";
      });
    }
  }

  // ------------------------------------------------------
  // UI
  // ------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          width: 320,
          decoration: BoxDecoration(
            color: Colors.grey[850],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Impaired Login",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              // Login Code
              TextField(
                controller: loginCodeController,
                maxLength: 3,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "3-Letter Login Code (ABC)",
                  labelStyle: const TextStyle(color: Colors.white70),
                  counterText: "",
                  filled: true,
                  fillColor: Colors.grey[800],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (value) {
                  loginCodeController.value = loginCodeController.value
                      .copyWith(
                        text: value.toUpperCase(),
                        selection: TextSelection.collapsed(
                          offset: value.length,
                        ),
                      );
                },
              ),

              const SizedBox(height: 12),

              // PIN
              TextField(
                controller: pinController,
                maxLength: 4,
                obscureText: true,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "4-Digit PIN",
                  labelStyle: const TextStyle(color: Colors.white70),
                  counterText: "",
                  filled: true,
                  fillColor: Colors.grey[800],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              if (errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorText!,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                ),
              ],

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : _loginWithCredentials,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "Login",
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

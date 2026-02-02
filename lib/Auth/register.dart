import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:visionmatecapstone/Auth/login.dart';
import 'package:visionmatecapstone/pallete.dart';

// NEW imports for location
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  // ---------------------- CONTROLLERS ----------------------
  final TextEditingController emailController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController contactController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  final TextEditingController impairedEmailController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  final TextEditingController loginCodeController = TextEditingController();
  final TextEditingController pinController = TextEditingController();
  final TextEditingController confirmPinController = TextEditingController();

  bool _loading = false;
  bool _linking = false;

  String? userType = "Impaired";

  bool checkSuccess = false;
  String? checkError;
  bool checking = false;

  String? linkedToUID;
  bool linkSuccess = false;
  String? linkError;

  final String impairedDefaultPassword = "VMdefaultPass123!";

  // --------------------------------------------------------------
  // CHECK LOGIN CODE + PIN
  // --------------------------------------------------------------
  Future<void> checkLoginCodePin() async {
    final code = loginCodeController.text.trim().toUpperCase();
    final pin = pinController.text.trim();

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) {
      setState(() {
        checkError = "Login Code must be exactly 3 letters (A–Z).";
        checkSuccess = false;
      });
      return;
    }

    if (!RegExp(r'^[0-9]{4}$').hasMatch(pin)) {
      setState(() {
        checkError = "PIN must be exactly 4 digits.";
        checkSuccess = false;
      });
      return;
    }

    setState(() {
      checking = true;
      checkError = null;
      checkSuccess = false;
    });

    try {
      final snap = await FirebaseFirestore.instance
          .collection("users")
          .where("role", isEqualTo: "Impaired")
          .where("loginCode", isEqualTo: code)
          .where("pin", isEqualTo: pin)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        setState(() {
          checkError = "This login code + PIN is already taken.";
          checking = false;
        });
        return;
      }

      setState(() {
        checkSuccess = true;
        checkError = null;
        checking = false;
        loginCodeController.text = code;
      });
    } catch (e) {
      setState(() {
        checkError = "Error: $e";
        checking = false;
      });
    }
  }

  // --------------------------------------------------------------
  // CARER LINK IMPAIRED USER
  // --------------------------------------------------------------
  Future<void> _linkImpairedEmail() async {
    final impairedEmail = impairedEmailController.text.trim();

    if (impairedEmail.isEmpty) {
      setState(() {
        linkError = "Please enter the impaired user's email.";
        linkSuccess = false;
      });
      return;
    }

    setState(() {
      _linking = true;
      linkError = null;
      linkSuccess = false;
    });

    try {
      final snap = await FirebaseFirestore.instance
          .collection("users")
          .where("email", isEqualTo: impairedEmail)
          .where("role", isEqualTo: "Impaired")
          .limit(1)
          .get();

      if (snap.docs.isEmpty) {
        setState(() {
          linkError = "❌ No impaired user found with that email.";
          _linking = false;
        });
        return;
      }

      linkedToUID = snap.docs.first.id;

      setState(() {
        linkSuccess = true;
        linkError = null;
        _linking = false;
      });
    } catch (e) {
      setState(() {
        linkError = "Error: $e";
        _linking = false;
      });
    }
  }

  // --------------------------------------------------------------
  // NEW: GET IMPAIRED LOCATION DURING REGISTRATION
  // --------------------------------------------------------------
  Future<Map<String, dynamic>?> _getCurrentLocation() async {
    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      final place = placemarks.first;

      String address =
          "${place.street}, ${place.subLocality}, ${place.locality}, ${place.country}";

      return {
        "latitude": pos.latitude,
        "longitude": pos.longitude,
        "address": address,
        "timestamp": FieldValue.serverTimestamp(),
      };
    } catch (e) {
      return null;
    }
  }

  // --------------------------------------------------------------
  // REGISTER
  // --------------------------------------------------------------
  Future<void> _register() async {
    final name = nameController.text.trim();
    final contact = contactController.text.trim();
    final email = emailController.text.trim();
    final address = addressController.text.trim();

    if (name.isEmpty || contact.isEmpty) {
      _showSnack("Please fill all required fields.");
      return;
    }

    if (!RegExp(r'^[0-9]{11}$').hasMatch(contact)) {
      _showSnack("Contact number must be exactly 11 digits.");
      return;
    }

    // ===============================================================
    // IMPAIRED REGISTRATION
    // ===============================================================
    if (userType == "Impaired") {
      final loginCode = loginCodeController.text.trim().toUpperCase();
      final pin = pinController.text.trim();
      final confirmPin = confirmPinController.text.trim();

      if (email.isEmpty) {
        _showSnack("Please enter your email.");
        return;
      }

      if (!checkSuccess) {
        _showSnack("Please press CHECK to validate your login code + PIN.");
        return;
      }

      if (pin != confirmPin) {
        _showSnack("PINs do not match.");
        return;
      }

      setState(() => _loading = true);

      try {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: impairedDefaultPassword,
        );

        final uid = cred.user!.uid;

        // ⭐ NEW: get current location
        final locationData = await _getCurrentLocation();

        await FirebaseFirestore.instance.collection("users").doc(uid).set({
          "uid": uid,
          "email": email,
          "name": name,
          "contact": contact,
          "role": "Impaired",
          "loginCode": loginCode,
          "pin": pin,
          "active": true,
          "premium": true,
          "linkedTo": null,
          "createdAt": FieldValue.serverTimestamp(),
          "location": locationData, // ⭐ SAVED HERE
        });

        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginPage()),
          (_) => false,
        );
      } catch (e) {
        _showSnack("Error: $e");
      } finally {
        setState(() => _loading = false);
      }

      return;
    }

    // ===============================================================
    // CARER REGISTRATION
    // ===============================================================
    final pass = passwordController.text;
    final confirm = confirmPasswordController.text;

    if (email.isEmpty || pass.isEmpty || confirm.isEmpty) {
      _showSnack("Please fill all fields.");
      return;
    }
    if (pass.length < 6) {
      _showSnack("Password must be at least 6 characters.");
      return;
    }
    if (pass != confirm) {
      _showSnack("Passwords do not match.");
      return;
    }
    if (linkedToUID == null || !linkSuccess) {
      _showSnack("Please LINK an impaired user first.");
      return;
    }

    setState(() => _loading = true);

    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: pass,
      );

      await FirebaseFirestore.instance
          .collection("users")
          .doc(cred.user!.uid)
          .set({
            "uid": cred.user!.uid,
            "email": email,
            "name": name,
            "contact": contact,
            "address": address,
            "active": true,
            "role": "Carer",
            "linkedTo": linkedToUID,
            "createdAt": FieldValue.serverTimestamp(),
          });

      await FirebaseFirestore.instance
          .collection("users")
          .doc(linkedToUID)
          .update({"linkedTo": cred.user!.uid});

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    } catch (e) {
      _showSnack("Error: $e");
    } finally {
      setState(() => _loading = false);
    }
  }

  // --------------------------------------------------------------
  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  InputDecoration _field(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.blueGrey[300],
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  // --------------------------------------------------------------
  // UI
  // --------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Container(
            width: 350,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: emailController,
                  decoration: _field("Email"),
                ),
                const SizedBox(height: 20),

                TextField(
                  controller: nameController,
                  decoration: _field("Name"),
                ),
                const SizedBox(height: 20),

                TextField(
                  controller: contactController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                  ],
                  decoration: _field("Contact Number (11 digits)"),
                ),
                const SizedBox(height: 20),

                if (userType == "Carer")
                  TextField(
                    controller: addressController,
                    decoration: _field("Address"),
                  ),
                const SizedBox(height: 20),

                if (userType == "Impaired") ...[
                  TextField(
                    controller: loginCodeController,
                    maxLength: 3,
                    enabled: !checkSuccess,
                    onChanged: (v) {
                      loginCodeController.value = loginCodeController.value
                          .copyWith(
                            text: v.toUpperCase(),
                            selection: TextSelection.collapsed(
                              offset: v.length,
                            ),
                          );
                    },
                    decoration: _field("3-Letter Login Code (ABC)"),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: pinController,
                    maxLength: 4,
                    enabled: !checkSuccess,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _field("4-Digit PIN"),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: confirmPinController,
                    maxLength: 4,
                    enabled: !checkSuccess,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _field("Confirm PIN"),
                  ),
                  const SizedBox(height: 10),

                  ElevatedButton(
                    onPressed: checking ? null : checkLoginCodePin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Pallete.primaryBlue,
                    ),
                    child: checking
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("CHECK"),
                  ),

                  if (checkError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        checkError!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),

                  if (checkSuccess)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        "✔ Available! Fields locked.",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),
                ],

                if (userType == "Carer") ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: impairedEmailController,
                          decoration: _field("Impaired Email"),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _linking ? null : _linkImpairedEmail,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Pallete.primaryBlue,
                        ),
                        child: _linking
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text("Link"),
                      ),
                    ],
                  ),

                  if (linkError != null)
                    Text(linkError!, style: const TextStyle(color: Colors.red)),
                  if (linkSuccess)
                    const Text(
                      "✔ Linked!",
                      style: TextStyle(color: Colors.green),
                    ),
                  const SizedBox(height: 20),
                ],

                if (userType == "Carer") ...[
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: _field("Password"),
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: confirmPasswordController,
                    obscureText: true,
                    decoration: _field("Confirm Password"),
                  ),
                  const SizedBox(height: 20),
                ],

                _userTypeSelector(),
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: _loading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Pallete.primaryBlue,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "Sign Up",
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------- USER TYPE SWITCH ----------------------
  Widget _userTypeSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            "Select User Type",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _userTypeBox(
                type: "Impaired",
                icon: Icons.visibility_off_outlined,
              ),
              const SizedBox(width: 20),
              _userTypeBox(type: "Carer", icon: Icons.volunteer_activism),
            ],
          ),
        ],
      ),
    );
  }

  Widget _userTypeBox({required String type, required IconData icon}) {
    final selected = (userType == type);

    return GestureDetector(
      onTap: () => setState(() => userType = type),
      child: Container(
        padding: const EdgeInsets.all(15),
        width: 120,
        height: 80,
        decoration: BoxDecoration(
          color: selected ? Pallete.primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              type,
              style: TextStyle(fontSize: 14, color: Pallete.primaryBlue),
            ),
          ],
        ),
      ),
    );
  }
}

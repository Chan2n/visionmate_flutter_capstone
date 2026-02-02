import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:visionmatecapstone/pallete.dart';

class CarerOCRPage extends StatefulWidget {
  final String impairedUID;
  final String impairedName;

  const CarerOCRPage({
    super.key,
    required this.impairedUID,
    required this.impairedName,
  });

  @override
  State<CarerOCRPage> createState() => _CarerOCRPageState();
}

class _CarerOCRPageState extends State<CarerOCRPage> {
  bool _loading = false;
  bool _updating = false;

  // -------------------------------------------------------------------
  // Update premium to TRUE
  // -------------------------------------------------------------------
  Future<void> _activatePremium() async {
    setState(() => _updating = true);

    try {
      await FirebaseFirestore.instance
          .collection("users")
          .doc(widget.impairedUID)
          .update({"premium": true});

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Premium OCR activated!")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Premium OCR Feature",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Pallete.primaryBlue,
        centerTitle: true,
      ),

      body: Padding(
        padding: const EdgeInsets.all(18.0),

        // -------------------------------------------------------------------
        // FETCH REALTIME PREMIUM STATUS
        // -------------------------------------------------------------------
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection("users")
              .doc(widget.impairedUID)
              .snapshots(),

          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data!.data() as Map<String, dynamic>;
            final premium = data["premium"] ?? false;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Linked Impaired User:",
                  style: TextStyle(fontSize: 18, color: Colors.grey[800]),
                ),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blueGrey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.person,
                        color: Pallete.primaryBlue,
                        size: 30,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.impairedName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                Text(
                  "Premium OCR Status:",
                  style: TextStyle(fontSize: 18, color: Colors.grey[800]),
                ),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: premium ? Colors.green[50] : Colors.red[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        premium ? Icons.check_circle : Icons.cancel,
                        color: premium ? Colors.green : Colors.red,
                        size: 30,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          premium ? "Premium Activated" : "Not Activated",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: premium ? Colors.green : Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // -------------------------------------------------------------------
                // BUTTON TO ACTIVATE PREMIUM
                // -------------------------------------------------------------------
                if (!premium)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _updating ? null : _activatePremium,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Pallete.primaryBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _updating
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Activate Premium OCR",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                              ),
                            ),
                    ),
                  ),

                if (premium)
                  const Text(
                    "Premium OCR is already active. 🎉",
                    style: TextStyle(fontSize: 16, color: Colors.green),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

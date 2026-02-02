// --------------------------------------------------------------
// VISIONMATE HOME — Tap-to-Speak Assistant (Emergency + Fake Call + OCR)
// --------------------------------------------------------------

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:visionmatecapstone/Carer/locateimpairedpage.dart';

import 'package:visionmatecapstone/Impaired_Pages/ai_handler.dart';
import 'package:visionmatecapstone/Impaired_Pages/webview_page.dart';
import 'package:visionmatecapstone/Impaired_Pages/ocr.dart';

import '../Auth/login.dart';
import '../pallete.dart';

class HomePage extends StatefulWidget {
  final String? impairedUserId;

  const HomePage({super.key, this.impairedUserId});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  // --------------------------------------------------------------
  // ENGINES
  // --------------------------------------------------------------
  final SpeechToText stt = SpeechToText();
  final FlutterTts tts = FlutterTts();
  final AudioPlayer player = AudioPlayer();
  final AIHandler aiHandler = AIHandler();

  bool isListening = false;
  bool isAssistantTalking = false;
  bool idle = true;

  bool awaitingEmergencyChoice = false;
  bool micLocked = false;
  bool ttsDone = false;

  String lastWords = "";
  String? displayedResponse;
  String? locationText;

  // --------------------------------------------------------------
  // Animation
  // --------------------------------------------------------------
  late AnimationController pulseController;
  late Animation<double> pulseAnimation;

  @override
  void initState() {
    super.initState();

    pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    pulseAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: pulseController, curve: Curves.easeInOut),
    );

    _initTTS();
    _initSTT();

    Future.delayed(const Duration(milliseconds: 600), () {
      _assistantSpeak(
        "Welcome to VisionMate. Tap anywhere when you're ready to speak.",
      );
    });
  }

  // --------------------------------------------------------------
  // SAVE HISTORY
  // --------------------------------------------------------------
  Future<void> _saveToHistory(String sender, String message) async {
    if (widget.impairedUserId == null) return;

    await FirebaseFirestore.instance
        .collection("history")
        .doc(widget.impairedUserId)
        .collection("conversations")
        .add({
          "sender": sender,
          "message": message,
          "timestamp": FieldValue.serverTimestamp(),
        });
  }

  // --------------------------------------------------------------
  // INIT TTS
  // --------------------------------------------------------------
  Future<void> _initTTS() async {
    await tts.setSharedInstance(true);
    await tts.setSpeechRate(0.50);

    tts.setCompletionHandler(() {
      setState(() {
        isAssistantTalking = false;
        idle = true;
        ttsDone = true;

        displayedResponse = null;
        locationText = null;
      });
    });
  }

  // --------------------------------------------------------------
  // INIT STT
  // --------------------------------------------------------------
  Future<void> _initSTT() async {
    await stt.initialize(
      onStatus: (s) => print("STT STATUS: $s"),
      onError: (e) => print("STT ERROR: $e"),
    );
  }

  // --------------------------------------------------------------
  // SAFE LISTEN
  // --------------------------------------------------------------
  Future<void> safeListen(Function(String result) onDone) async {
    lastWords = "";

    bool ok = await stt.initialize();
    if (!ok) return;

    setState(() {
      isListening = true;
      idle = false;
    });

    await stt.listen(
      onResult: (SpeechRecognitionResult result) {
        lastWords = result.recognizedWords;
      },
      listenFor: const Duration(seconds: 5),
      pauseFor: const Duration(seconds: 2),
      partialResults: true,
      cancelOnError: true,
    );

    await Future.delayed(const Duration(seconds: 5));
    await stt.stop();

    setState(() {
      isListening = false;
      idle = true;
    });

    if (lastWords.trim().isEmpty && !awaitingEmergencyChoice) {
      _assistantSpeak("I did not hear anything. Tap again when you're ready.");
      return;
    }

    onDone(lastWords.trim().toLowerCase());
  }

  // --------------------------------------------------------------
  // TAP TO LISTEN
  // --------------------------------------------------------------
  Future<void> _onTap() async {
    if (isAssistantTalking || micLocked) return;

    micLocked = true;

    await player.stop();
    await player.play(AssetSource("sounds/ding.wav"));
    await Future.delayed(const Duration(milliseconds: 900));

    safeListen((speech) {
      if (awaitingEmergencyChoice) {
        _handleEmergencyChoice(speech);
      } else {
        _processCommand(speech);
      }
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (!awaitingEmergencyChoice) micLocked = false;
    });
  }

  // --------------------------------------------------------------
  // EMERGENCY AUTO LISTEN
  // --------------------------------------------------------------
  Future<void> _autoListenForEmergency() async {
    await player.play(AssetSource("sounds/ding.wav"));
    await Future.delayed(const Duration(milliseconds: 600));

    safeListen((speech) => _handleEmergencyChoice(speech));
  }

  // --------------------------------------------------------------
  // FIRESTORE EMERGENCY SEND
  // --------------------------------------------------------------
  Future<void> _sendEmergencyToCarer() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    final impairedName = userDoc["name"];
    final linkedCarer = userDoc["linkedTo"];

    if (linkedCarer == null || linkedCarer == "") {
      return _assistantSpeak("You do not have a linked carer.");
    }

    final existing = await FirebaseFirestore.instance
        .collection("emergencies")
        .where("impairedUID", isEqualTo: user.uid)
        .where("status", isEqualTo: "active")
        .get();

    if (existing.docs.isNotEmpty) {
      return _assistantSpeak(
        "An emergency alert has already been sent. Your carer has been notified.",
      );
    }

    await FirebaseFirestore.instance.collection("emergencies").add({
      "impairedUID": user.uid,
      "impairedName": impairedName,
      "toCarer": linkedCarer,
      "keyword": "voice-trigger",
      "timestamp": FieldValue.serverTimestamp(),
      "status": "active",
      "notified": false,
    });

    return _assistantSpeak("Emergency alert sent to your carer.");
  }

  // --------------------------------------------------------------
  // HANDLE EMERGENCY CHOICE
  // --------------------------------------------------------------
  Future<void> _handleEmergencyChoice(String cmd) async {
    awaitingEmergencyChoice = true;
    cmd = cmd.trim().toLowerCase();

    if (cmd.contains("stop") || cmd.contains("cancel")) {
      awaitingEmergencyChoice = false;
      micLocked = false;
      return _assistantSpeak("Emergency cancelled.");
    }

    if (cmd.contains("yes")) {
      awaitingEmergencyChoice = false;
      micLocked = false;
      return _sendEmergencyToCarer();
    }

    if (cmd.contains("911")) {
      awaitingEmergencyChoice = false;
      micLocked = false;
      return _assistantSpeak("Calling emergency services now.");
    }

    await _assistantSpeak(
      "I did not understand. Say yes for your carer, 911 for emergency services, or stop to cancel.",
    );

    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 100));
      return !ttsDone;
    }).then((_) => _autoListenForEmergency());
  }

  // --------------------------------------------------------------
  // ⭐ NEW FEATURE — Fake Call Command
  // --------------------------------------------------------------
  Future<void> _startCarerCallSequence() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    final carerId = doc["linkedTo"];
    if (carerId == null || carerId == "") {
      return _assistantSpeak("You do not have a linked carer.");
    }

    final carerDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(carerId)
        .get();

    final carerName = carerDoc["name"] ?? "your carer";
    final carerPhone = carerDoc["contact"] ?? "No number available";

    micLocked = true;

    await _assistantSpeak("Do you want me to call your carer? Yes or no.");

    // wait until TTS finishes
    await Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 120));
      return !ttsDone;
    });

    _listenForCarerCallConfirm(carerName, carerPhone);
  }

  Future<void> _listenForCarerCallConfirm(String name, String phone) async {
    final sttTemp = SpeechToText();
    await sttTemp.initialize();

    await player.play(AssetSource("sounds/ding.wav"));
    await Future.delayed(const Duration(milliseconds: 500));

    lastWords = "";

    await sttTemp.listen(
      listenFor: const Duration(seconds: 4),
      onResult: (result) {
        lastWords = result.recognizedWords.toLowerCase();
      },
    );

    await Future.delayed(const Duration(seconds: 4));
    await sttTemp.stop();

    final response = lastWords.trim();

    if (response.contains("yes")) {
      micLocked = false;

      Navigator.push(context, MaterialPageRoute(builder: (_) => HomePage()));
      return;
    }

    if (response.contains("no")) {
      micLocked = false;
      return _assistantSpeak("Okay, cancelling the call.");
    }

    // Did not understand
    micLocked = false;
    return _assistantSpeak("I did not understand. Please say yes or no.");
  }

  // --------------------------------------------------------------
  // PROCESS MAIN VOICE COMMANDS (INCLUDES OCR + FAKE CALL)
  // --------------------------------------------------------------
  Future<void> _processCommand(String cmd) async {
    if (cmd.isNotEmpty) _saveToHistory("user", cmd);

    // ⭐ Fake Call Trigger
    if (cmd.contains("please call") ||
        cmd.contains("call carer") ||
        cmd.contains("call my carer")) {
      return _startCarerCallSequence();
    }

    // 🔥 Emergency trigger
    if (cmd.contains("emergency")) {
      awaitingEmergencyChoice = true;
      micLocked = true;

      await _assistantSpeak(
        "This sounds like an emergency. Say yes to contact your carer. Say 911 for emergency services. Say stop to cancel.",
      );

      await Future.doWhile(() async {
        await Future.delayed(const Duration(milliseconds: 100));
        return !ttsDone;
      });

      return _autoListenForEmergency();
    }

    // 📌 LOCATION
    if (cmd.contains("where am i")) {
      return _handleLocation();
    }

    // ⭐ OCR
    if (cmd.contains("open ocr")) {
      return _startOCR();
    }

    // WEB COMMANDS
    if (aiHandler.isWebCommand(cmd)) {
      final url = aiHandler.getWebUrl(cmd);
      _assistantSpeak("Opening page.");
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => WebViewPage(url: url)),
      );
      return;
    }

    // AI response
    final reply = await aiHandler.processText(cmd);
    displayedResponse = reply;
    _saveToHistory("assistant", reply);

    return _assistantSpeak(reply);
  }

  // --------------------------------------------------------------
  // ⭐ OCR STARTER
  // --------------------------------------------------------------
  Future<void> _startOCR() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    final premium = doc.data()?["premium"] ?? false;

    if (!premium) {
      return _assistantSpeak(
        "OCR is a premium feature. Please ask your carer to activate it.",
      );
    }

    await _assistantSpeak(
      "Opening OCR reader. Tap the screen and say stop to exit.",
    );
    Navigator.push(context, MaterialPageRoute(builder: (_) => const OCRPage()));
  }

  // --------------------------------------------------------------
  // 📌 LOCATION HANDLER — NOW SAVES TO FIRESTORE
  // --------------------------------------------------------------
  Future<void> _handleLocation() async {
    bool enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      return _assistantSpeak("Location unavailable. Please enable GPS.");
    }

    LocationPermission p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final placemark = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      final place = placemark.first;
      final address =
          "${place.street}, ${place.subLocality}, ${place.locality}, ${place.country}";

      // Save to Firestore for carer tracking
      final user = FirebaseAuth.instance.currentUser!;
      await FirebaseFirestore.instance.collection("users").doc(user.uid).update(
        {
          "location": {
            "latitude": pos.latitude,
            "longitude": pos.longitude,
            "address": address,
            "timestamp": FieldValue.serverTimestamp(),
          },
        },
      );

      locationText = address;

      _saveToHistory("assistant", "Your location is $address");

      return _assistantSpeak("You are currently at $address");
    } catch (e) {
      return _assistantSpeak("Location unavailable. Please try again.");
    }
  }

  // --------------------------------------------------------------
  Future<void> _assistantSpeak(String msg) async {
    setState(() {
      isAssistantTalking = true;
      idle = false;
      ttsDone = false;
    });

    await tts.stop();
    await tts.speak(msg);
  }

  // --------------------------------------------------------------
  Color _circleColor() {
    if (isAssistantTalking) return Colors.greenAccent;
    if (isListening) return Colors.yellowAccent;
    return const Color(0xFF4A90E2);
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _onTap,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: pulseAnimation,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _circleColor().withOpacity(0.7),
                      boxShadow: [
                        BoxShadow(
                          color: _circleColor().withOpacity(0.7),
                          blurRadius: 40,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.mic, size: 65, color: Colors.white),
                  ),
                ),

                const SizedBox(height: 35),
                const Text(
                  "Tap anywhere to speak",
                  style: TextStyle(color: Colors.white70, fontSize: 18),
                ),

                if (locationText != null) ...[
                  const SizedBox(height: 15),
                  Text(
                    locationText!,
                    style: const TextStyle(color: Colors.white60, fontSize: 14),
                  ),
                ],

                if (displayedResponse != null) ...[
                  const SizedBox(height: 25),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Text(
                      displayedResponse!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:visionmatecapstone/home_page.dart';
import 'package:visionmatecapstone/pallete.dart';

import '../Auth/login.dart';

class VoiceEntryPage extends StatefulWidget {
  const VoiceEntryPage({super.key});

  @override
  State<VoiceEntryPage> createState() => _VoiceEntryPageState();
}

class _VoiceEntryPageState extends State<VoiceEntryPage> {
  final SpeechToText stt = SpeechToText();
  final FlutterTts tts = FlutterTts();

  bool isListening = false;
  bool isSpeaking = false;

  String lastWords = "";
  bool awaitingYesNo = true;
  bool awaitingPin = false;

  @override
  void initState() {
    super.initState();
    initSTT();
    initTTS();

    // Start the flow
    Future.delayed(const Duration(milliseconds: 500), () {
      speak(
        "Welcome to VisionMate. Are you an impaired user? Please say yes or no.",
      );
    });
  }

  Future<void> initSTT() async {
    await stt.initialize(
      onStatus: (s) => print("STT STATUS: $s"),
      onError: (e) => print("STT ERROR: $e"),
    );
  }

  Future<void> initTTS() async {
    await tts.setSharedInstance(true);
    await tts.setSpeechRate(1.0);

    tts.setCompletionHandler(() {
      setState(() => isSpeaking = false);
      print("TTS DONE");

      // When AI finishes talking → listen
      if (!isListening) {
        listen();
      }
    });
  }

  Future<void> speak(String text) async {
    print("TTS SAY: $text");
    setState(() => isSpeaking = true);
    await tts.speak(text);
  }

  void listen() {
    setState(() => isListening = true);

    stt.listen(
      partialResults: false,
      onResult: (SpeechRecognitionResult result) {
        lastWords = result.recognizedWords.toLowerCase().trim();
        print("USER SAID: $lastWords");

        if (awaitingYesNo)
          processYesNo(lastWords);
        else if (awaitingPin)
          processPin(lastWords);
      },
    );
  }

  void stopListening() {
    stt.stop();
    setState(() => isListening = false);
  }

  // -------------------------------------------------------
  // YES / NO HANDLER
  // -------------------------------------------------------
  void processYesNo(String words) {
    stopListening();

    if (words.contains("yes")) {
      awaitingYesNo = false;
      awaitingPin = true;

      speak("Okay. Please say your four digit pin.");
      return;
    }

    if (words.contains("no")) {
      awaitingYesNo = false;
      awaitingPin = false;

      speak("Redirecting to login page.");
      Future.delayed(const Duration(seconds: 2), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      });
      return;
    }

    // If unclear
    speak("Sorry, I did not catch that. Please say yes or no.");
  }

  // -------------------------------------------------------
  // PIN HANDLER
  // -------------------------------------------------------
  Future<void> processPin(String words) async {
    stopListening();

    // extract numbers only
    String pin = words.replaceAll(RegExp(r'[^0-9]'), "");

    print("EXTRACTED PIN = $pin");

    if (pin.length != 4) {
      speak("I did not hear a four digit pin. Please try again.");
      return;
    }

    // Check Firestore
    final snap = await FirebaseFirestore.instance
        .collection("users")
        .where("role", isEqualTo: "Impaired")
        .where("pin", isEqualTo: pin)
        .get();

    if (snap.docs.isEmpty) {
      speak("Pin not found. Please try again.");
      return;
    }

    // FOUND USER → LOGIN
    speak("Pin correct. Logging you in now.");

    Future.delayed(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    });
  }

  // -------------------------------------------------------
  // UI
  // -------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Text(
          "Voice Login",
          style: TextStyle(color: Colors.white, fontSize: 22),
        ),
      ),
    );
  }
}

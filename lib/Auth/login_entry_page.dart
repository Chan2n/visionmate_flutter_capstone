import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import 'package:visionmatecapstone/Auth/login.dart';
import 'package:visionmatecapstone/Auth/pin_login.dart';

class LoginEntryPage extends StatefulWidget {
  const LoginEntryPage({super.key});

  @override
  State<LoginEntryPage> createState() => _LoginEntryPageState();
}

class _LoginEntryPageState extends State<LoginEntryPage> {
  final FlutterTts tts = FlutterTts();
  final SpeechToText stt = SpeechToText();
  final AudioPlayer player = AudioPlayer();

  bool busy = false;
  bool ttsDone = false;

  String lastWords = "";
  String? detectedLoginCode;
  String? detectedPin;

  @override
  void initState() {
    super.initState();
    initializeEngines();
  }

  // -------------------------
  // WAIT TTS COMPLETE
  // -------------------------
  Future<void> waitForTts() async {
    int waited = 0;
    while (!ttsDone && waited < 8000) {
      await Future.delayed(const Duration(milliseconds: 100));
      waited += 100;
    }
  }

  // -------------------------
  // INITIALIZE
  // -------------------------
  Future<void> initializeEngines() async {
    await stt.initialize(
      onStatus: (status) => print("STT STATUS: $status"),
      onError: (err) => print("STT ERROR: $err"),
    );

    tts.setCompletionHandler(() {
      ttsDone = true;
    });

    Future.delayed(const Duration(seconds: 1), askYesNo);
  }

  // -------------------------
  Future<void> speak(String message) async {
    ttsDone = false;
    await tts.stop();
    await tts.speak(message);
  }

  Future<void> playDing() async {
    await player.stop();
    await player.play(AssetSource("sounds/ding.wav"));
  }

  Future<void> safeListen(Function(String result) onDone) async {
    lastWords = "";

    bool initialized = await stt.initialize();
    if (!initialized) {
      print("❌ STT could not initialize");
      return;
    }

    await stt.listen(
      onResult: (SpeechRecognitionResult result) {
        lastWords = result.recognizedWords;
        print("🗣 Heard: $lastWords");
      },
      listenFor: const Duration(seconds: 5),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      cancelOnError: true,
    );

    await Future.delayed(const Duration(seconds: 5));
    await stt.stop();

    onDone(lastWords.trim().toLowerCase());
  }

  bool isYes(String txt) =>
      ["yes", "yeah", "yep", "oo", "opo"].any((w) => txt.contains(w));

  bool isNo(String txt) => ["no", "hindi", "nope"].any((w) => txt.contains(w));

  // -----------------------------------------------------
  // STEP 1 — ASK YES OR NO
  // -----------------------------------------------------
  Future<void> askYesNo() async {
    if (busy) return;
    busy = true;

    await speak(
      "Welcome to VisionMate. Are you an impaired user? Say yes or no.",
    );
    await waitForTts();

    await playDing();
    await Future.delayed(const Duration(milliseconds: 900));

    safeListen(handleYesNo);
  }

  void handleYesNo(String result) async {
    print("YES/NO RESULT → $result");

    if (isYes(result)) {
      busy = false;
      return askLoginCode();
    }

    if (isNo(result)) {
      busy = false;
      await speak("Redirecting to carer login.");
      await waitForTts();

      if (!mounted) return;

      // -----------------------------
      // ⭐ FIXED: Use push() not pushReplacement()
      // -----------------------------
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );

      return;
    }

    // Retry
    busy = false;
    await speak("I did not catch that. Please say yes or no.");
    await waitForTts();

    await playDing();
    await Future.delayed(const Duration(milliseconds: 900));

    safeListen(handleYesNo);
  }

  // -----------------------------------------------------
  // STEP 2 — LOGIN CODE
  // -----------------------------------------------------
  Future<void> askLoginCode() async {
    await speak("Please say your three letter login code.");
    await waitForTts();

    await playDing();
    await Future.delayed(const Duration(milliseconds: 900));

    safeListen(handleLoginCode);
  }

  void handleLoginCode(String raw) async {
    print("RAW LOGIN CODE → $raw");

    final letters = raw.replaceAll(RegExp(r'[^a-zA-Z]'), "").toUpperCase();

    if (letters.length >= 3) {
      detectedLoginCode = letters.substring(0, 3);
      print("FINAL LOGIN CODE → $detectedLoginCode");
      return askPin();
    }

    await speak("Invalid login code. Please say three letters.");
    await waitForTts();

    await playDing();
    await Future.delayed(const Duration(milliseconds: 900));

    safeListen(handleLoginCode);
  }

  // -----------------------------------------------------
  // STEP 3 — PIN
  // -----------------------------------------------------
  Future<void> askPin() async {
    await speak("Now say your four digit pin code.");
    await waitForTts();

    await playDing();
    await Future.delayed(const Duration(milliseconds: 900));

    safeListen(handlePin);
  }

  void handlePin(String raw) async {
    print("RAW PIN → $raw");

    final digits = raw.replaceAll(RegExp(r'[^0-9]'), "");

    if (digits.length == 4) {
      detectedPin = digits;
      print("FINAL PIN → $detectedPin");

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ImpairedPinLoginPage(
            voiceLoginCode: detectedLoginCode,
            pinFromVoice: detectedPin,
          ),
        ),
      );
      return;
    }

    await speak("Invalid pin. Please repeat four digits.");
    await waitForTts();

    await playDing();
    await Future.delayed(const Duration(milliseconds: 900));

    safeListen(handlePin);
  }

  @override
  void dispose() {
    tts.stop();
    stt.stop();
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Text(
          "Voice Login Active...",
          style: TextStyle(color: Colors.white, fontSize: 22),
        ),
      ),
    );
  }
}

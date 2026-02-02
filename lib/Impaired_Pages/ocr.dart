import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../pallete.dart';
import '../home_page.dart';

class OCRPage extends StatefulWidget {
  const OCRPage({super.key});

  @override
  State<OCRPage> createState() => _OCRPageState();
}

class _OCRPageState extends State<OCRPage> {
  CameraController? _cameraController;
  bool _isProcessing = false;

  String _recognizedText = "";
  String _lastSpokenText = "";

  final textRecognizer = TextRecognizer();
  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();

  bool listeningForStop = false;

  // ⭐ Cooldown to prevent spamming
  DateTime lastSpeakTime = DateTime.now().subtract(const Duration(seconds: 3));

  @override
  void initState() {
    super.initState();
    _setupTTS();
    _initializeCamera();

    Future.delayed(const Duration(milliseconds: 600), () {
      _flutterTts.speak(
        "OCR reader active. Tap the screen and say stop to exit.",
      );
    });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    textRecognizer.close();
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _setupTTS() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.4);
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    final camera = cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    _cameraController = CameraController(
      camera,
      ResolutionPreset.low,
      enableAudio: false,
    );

    await _cameraController?.initialize();
    await _cameraController?.startImageStream(_processCameraImage);
    setState(() {});
  }

  /// 🧠 OCR PROCESSING WITH ANTI-SPAM
  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessing || listeningForStop) return;
    _isProcessing = true;

    try {
      // Convert to bytes
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: InputImageRotation.rotation0deg,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );

      final recognized = await textRecognizer.processImage(inputImage);
      final text = recognized.text.trim();

      // FILTER OUT NONSENSE / SPAM
      if (text.isEmpty) return;
      if (text.length < 4) return;
      if (text == _recognizedText) return;

      setState(() => _recognizedText = text);

      // SPEAK ONLY IF DIFFERENT + COOLDOWN
      final now = DateTime.now();
      if (now.difference(lastSpeakTime).inMilliseconds < 1500) return;
      lastSpeakTime = now;

      if (text.toLowerCase() != _lastSpokenText.toLowerCase()) {
        _lastSpokenText = text;
        await _flutterTts.stop();
        await _flutterTts.speak(text);
      }
    } catch (e) {
      if (kDebugMode) print("OCR error: $e");
    } finally {
      _isProcessing = false;
    }
  }

  /// LISTEN FOR STOP COMMAND
  Future<void> _listenForStop() async {
    listeningForStop = true;

    await _player.play(AssetSource("sounds/ding.wav"));
    await Future.delayed(const Duration(milliseconds: 700));

    final stt = SpeechToText();
    await stt.initialize();

    await stt.listen(
      listenFor: const Duration(seconds: 3),
      onResult: (result) {
        final words = result.recognizedWords.toLowerCase();
        if (words.contains("stop")) {
          stt.stop();
          _closeOCR();
        }
      },
    );

    await Future.delayed(const Duration(seconds: 3));
    await stt.stop();

    listeningForStop = false;
  }

  Future<void> _closeOCR() async {
    await _flutterTts.stop();
    _cameraController?.dispose();

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Scaffold(body: const Center(child: CircularProgressIndicator()));
    }

    return WillPopScope(
      onWillPop: () async => false, // ❌ DISABLE BACK BUTTON
      child: GestureDetector(
        onTap: _listenForStop,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              CameraPreview(_cameraController!),

              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.black54,
                  width: double.infinity,
                  child: Text(
                    _recognizedText.isEmpty
                        ? "OCR ready. Tap and say stop to exit."
                        : _recognizedText,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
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

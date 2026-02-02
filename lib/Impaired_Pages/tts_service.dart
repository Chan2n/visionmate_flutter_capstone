import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  final FlutterTts flutterTts = FlutterTts();
  bool isSpeaking = false;

  Future<void> initTTS(void Function() onComplete) async {
    await flutterTts.setSharedInstance(true);

    flutterTts.setCompletionHandler(() {
      isSpeaking = false;
      onComplete();
    });
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;

    isSpeaking = true;
    await flutterTts.speak(text);
    isSpeaking = false;
  }

  Future<void> stop() async {
    await flutterTts.stop();
    isSpeaking = false;
  }
}

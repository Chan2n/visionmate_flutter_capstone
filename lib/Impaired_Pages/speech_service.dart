import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

class SpeechService {
  final SpeechToText speechToText = SpeechToText();
  bool isListening = false;
  String lastWords = '';

  Future<void> initSpeech(void Function(String words) onResult) async {
    await speechToText.initialize(
      onStatus: (status) => print("Speech status: $status"),
      onError: (error) => print("Speech error: $error"),
    );
  }

  Future<void> startListening(
    Function(SpeechRecognitionResult) onSpeechResult,
  ) async {
    if (isListening) return;

    isListening = true;

    await speechToText.listen(
      onResult: onSpeechResult,
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
    );
  }

  Future<void> stopListening() async {
    if (!isListening) return;
    isListening = false;
    await speechToText.stop();
  }
}

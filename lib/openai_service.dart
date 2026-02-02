import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class OpenAIService {
  final String openAIAPIKey;

  OpenAIService({required this.openAIAPIKey});

  final List<Map<String, String>> messages = [];

  bool _looksLikeArtPrompt(String text) {
    final t = text.toLowerCase();
    const keywords = [
      'draw',
      'sketch',
      'illustration',
      'image',
      'photo',
      'logo',
      'art',
      'painting',
      'sticker',
      'render',
      'design',
      'concept art',
      'album cover',
    ];
    final visualNouns = ['logo', 'poster', 'image', 'picture'];

    final hasKeyword = keywords.any((k) => t.contains(k));
    final showMeVisual =
        t.contains('show me') && visualNouns.any((n) => t.contains(n));

    return hasKeyword || showMeVisual;
  }

  Future<bool> _modelThinksArt(String prompt) async {
    try {
      final res = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $openAIAPIKey',
        },
        body: jsonEncode({
          "model": "gpt-3.5-turbo",
          "messages": [
            {
              'role': 'system',
              'content': 'Respond with YES if user wants an image.',
            },
            {'role': 'user', 'content': prompt},
          ],
        }),
      );

      if (res.statusCode == 200) {
        final content = jsonDecode(
          res.body,
        )['choices'][0]['message']['content'].trim();
        return content == "YES";
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<String> isArtPromptAPI(String prompt) async {
    final cleaned = prompt.trim();
    if (cleaned.isEmpty) return "I didn’t catch that.";

    try {
      final localYes = _looksLikeArtPrompt(cleaned);
      final modelYes = await _modelThinksArt(cleaned);

      if (localYes && modelYes) {
        return await dallEAPI(cleaned);
      } else {
        return await chatGPTAPI(cleaned);
      }
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> chatGPTAPI(String prompt) async {
    messages.add({'role': 'user', 'content': prompt});

    try {
      final res = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $openAIAPIKey',
        },
        body: jsonEncode({
          "model": "gpt-3.5-turbo",
          "messages": [
            {'role': 'system', 'content': 'Give short simple answers.'},
            ...messages,
          ],
          "max_tokens": 100,
        }),
      );

      if (res.statusCode == 200) {
        final content = jsonDecode(
          res.body,
        )['choices'][0]['message']['content'].trim();
        messages.add({'role': 'assistant', 'content': content});
        return content;
      }

      return "Chat failed (${res.statusCode})";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> dallEAPI(String prompt) async {
    try {
      final res = await http.post(
        Uri.parse('https://api.openai.com/v1/images/generations'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $openAIAPIKey',
        },
        body: jsonEncode({"prompt": prompt, "n": 1, "size": "1024x1024"}),
      );

      if (res.statusCode == 200) {
        return jsonDecode(res.body)["data"][0]["url"];
      }
      return "Image generation failed (${res.statusCode})";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> transcribeWhisper(File audioFile) async {
    try {
      final request =
          http.MultipartRequest(
              "POST",
              Uri.parse("https://api.openai.com/v1/audio/transcriptions"),
            )
            ..headers["Authorization"] = "Bearer $openAIAPIKey"
            ..files.add(
              await http.MultipartFile.fromPath("file", audioFile.path),
            )
            ..fields["model"] = "whisper-1"
            ..fields["response_format"] = "text";

      final streamed = await request.send();
      final res = await http.Response.fromStream(streamed);

      if (res.statusCode == 200) {
        return res.body.trim();
      } else {
        print("Whisper failed: ${res.body}");
        return "";
      }
    } catch (e) {
      print("Whisper error: $e");
      return "";
    }
  }
}

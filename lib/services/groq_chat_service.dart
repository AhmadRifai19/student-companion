import 'dart:convert';

import 'package:http/http.dart' as http;

/// Pesan chat sederhana untuk Groq API.
class ChatMessage {
  final String role; // 'user' | 'assistant' | 'system'
  final String content;

  ChatMessage(this.role, this.content);
}

/// Service untuk chat dengan Groq LLaMA 3.3 70B.
class GroqChatService {
  static const _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';

  /// Kirim pesan ke Groq dan kembalikan respons teks.
  /// [history] opsional: daftar pesan sebelumnya untuk konteks.
  Future<String> chat(
    String userMessage, {
    required String apiKey,
    List<ChatMessage> history = const [],
  }) async {
    if (apiKey.isEmpty) {
      throw StateError('Groq API key tidak tersedia. '
          'Pastikan GROQ_API_KEY ada di assets/env.config.');
    }

    // Bangun daftar pesan: system prompt + history + pesan baru
    final messages = <Map<String, String>>[
      {
        'role': 'system',
        'content':
            'Kamu adalah asisten kampus yang ramah. '
            'Bantu mahasiswa mengelola tugas, keuangan, dan catatan. '
            'Jawab dalam Bahasa Indonesia dengan ringkas dan jelas.',
      },
      for (final msg in history)
        {'role': msg.role, 'content': msg.content},
      {'role': 'user', 'content': userMessage},
    ];

    final response = await http
        .post(
          Uri.parse(_baseUrl),
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': 'llama-3.3-70b-versatile',
            'messages': messages,
            'temperature': 0.7,
            'max_tokens': 512,
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception(
          'Groq API error: ${response.statusCode} ${response.body}');
    }

    final Map<String, dynamic> data =
        jsonDecode(utf8.decode(response.bodyBytes));
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) {
      throw Exception('Respons Groq kosong.');
    }
    return (choices[0]['message']['content'] as String?) ?? '';
  }
}

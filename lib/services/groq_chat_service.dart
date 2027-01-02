import 'dart:convert';
import 'package:http/http.dart' as http;

class GroqChatService {
  static const String _url = 'https://api.groq.com/openai/v1/chat/completions';

  /// Mengirim pesan chat ke Groq (model teks) dengan system prompt asisten
  /// mahasiswa. Mengembalikan teks balasan atau null jika gagal.
  static Future<String?> chat(
    String userMessage, {
    required String apiKey,
    List<Map<String, dynamic>> history = const [],
  }) async {
    if (apiKey.isEmpty || apiKey == 'GROQ_API_KEY_PLACEHOLDER') {
      return null;
    }
    try {
      final payload = {
        "model": "llama-3.3-70b-versatile",
        "messages": [
          {
            "role": "system",
            "content":
                "Kamu adalah asisten AI mahasiswa Indonesia. Bantu pengguna dengan: "
                "(1) menyusun dan mengatur tugas kuliah, (2) mencatat serta menganalisis transaksi keuangan, "
                "(3) membuat catatan kuliah yang rapi, dan (4) memberikan saran belajar. "
                "Gunakan bahasa Indonesia yang sopan, ramah, dan ringkas. Jika pengguna meminta data baru "
                "(misalnya 'buatkan transaksi makan siang 25rb'), balas dengan ringkasan data yang bisa langsung "
                "disimpan. Jangan mengarang data yang tidak disebutkan pengguna."
          },
          for (final msg in history) {
            {
              "role": msg['role'],
              "content": msg['content'],
            }
          },
          {
            "role": "user",
            "content": userMessage,
          },
        ],
        "temperature": 0.4,
        "max_tokens": 512,
      };

      final response = await http.post(
        Uri.parse(_url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final reply = data['choices'][0]['message']['content'] as String? ?? '';
        return reply.trim();
      }
      print("Groq chat error: ${response.statusCode} ${response.body}");
      return null;
    } catch (e) {
      print("Groq chat exception: $e");
      return null;
    }
  }
}

class ChatMessage {
  final String role; // 'user' | 'assistant'
  final String content;
  const ChatMessage(this.role, this.content);
}

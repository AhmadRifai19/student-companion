import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class GroqVisionService {
  static const String _url = 'https://api.groq.com/openai/v1/chat/completions';

  static Future<Map<String, dynamic>?> extractTransactionFromReceipt(File imageFile, {required String apiKey}) async {
    if (apiKey == 'GROQ_API_KEY_PLACEHOLDER' || apiKey.isEmpty) {
      print('Groq: API key kosong/placeholder, skip.');
      return null;
    }
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      final extension = imageFile.path.split('.').last.toLowerCase();
      final mimeType = extension == 'png' ? 'image/png' : 'image/jpeg';

      final payload = {
        "model": "qwen/qwen3.8-27b",
        "messages": [
          {
            "role": "user",
            "content": [
              {
                "type": "text",
                "text": "Analisis struk ini dan ekstrak datanya dalam format JSON (tanpa markdown/teks lain). "
                    "Gunakan key: 'title' (nama toko/item), 'amount' (total uang, angka saja tanpa Rp atau titik), "
                    "'category' (salah satu dari: Makanan, Transportasi, Belanja, Lainnya — tulis dengan huruf kapital di awal)."
              },
              {
                "type": "image_url",
                "image_url": {"url": "data:$mimeType;base64,$base64Image"}
              }
            ]
          }
        ],
        "response_format": {"type": "json_object"},
        "temperature": 0.1
      };

      final response = await http.post(
        Uri.parse(_url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(payload),
      );

      print("Groq Response: status=${response.statusCode} body=${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final contentString = data['choices'][0]['message']['content'];
        print("Groq Content: $contentString");
        return jsonDecode(contentString);
      }

      print("Groq HTTP Error: status=${response.statusCode} body=${response.body}");
      return null;
    } catch (e, stack) {
      print("Groq Exception: $e");
      print(stack.toString());
      return null;
    }
  }
}

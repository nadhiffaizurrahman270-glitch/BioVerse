import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class AITutorService {
  /// Mengirim pertanyaan ke BioBot. Selalu mengembalikan teks yang aman
  /// ditampilkan (jawaban atau pesan error), tidak pernah melempar exception.
  static Future<String> askBioBot(String pertanyaan) async {
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.aiTutorUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'pertanyaan': pertanyaan}),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final answer = data is Map ? data['jawaban'] : null;
        if (answer is String && answer.trim().isNotEmpty) return answer;
        return 'BioBot tidak memberikan jawaban. Coba ulangi pertanyaanmu.';
      }
      if (response.statusCode == 429) {
        return 'Terlalu banyak pertanyaan. Tunggu sebentar lalu coba lagi.';
      }
      return 'BioBot belum bisa dihubungi (HTTP ${response.statusCode}).';
    } on TimeoutException {
      return 'BioBot terlalu lama menjawab. Coba lagi sebentar lagi.';
    } catch (_) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internetmu.';
    }
  }
}

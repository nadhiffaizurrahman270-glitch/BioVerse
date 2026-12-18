import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// Reset password lewat email (kode 6 digit). Semua fungsi mengembalikan
/// null bila sukses, atau pesan error yang aman ditampilkan ke pengguna.
class PasswordResetService {
  const PasswordResetService._();

  /// Langkah 1: minta kode dikirim ke email.
  static Future<String?> requestCode(String email) {
    return _post('/auth/reset-password', {'email': email.trim()});
  }

  /// Langkah 2: kirim kode + password baru.
  static Future<String?> confirm({
    required String email,
    required String code,
    required String newPassword,
  }) {
    return _post('/auth/reset-password/confirm', {
      'email': email.trim(),
      'code': code.trim(),
      'new_password': newPassword,
    });
  }

  static Future<String?> _post(String path, Map<String, dynamic> body) async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) return null;

      final detail = _detail(response);
      switch (response.statusCode) {
        case 422:
          return 'Data tidak valid. Periksa email, kode, dan password.';
        case 429:
          return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
        default:
          return detail ?? 'Permintaan gagal (HTTP ${response.statusCode}).';
      }
    } on TimeoutException {
      return 'Server tidak merespons. Coba lagi nanti.';
    } catch (_) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internetmu.';
    }
  }

  static String? _detail(http.Response response) {
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is Map && data['detail'] is String) return data['detail'] as String;
    } catch (_) {}
    return null;
  }
}

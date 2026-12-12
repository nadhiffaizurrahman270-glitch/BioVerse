import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/leaderboard_entry.dart';
import 'api_service.dart' show ApiException;
import 'auth_service.dart';

/// Mengambil papan peringkat dari backend FastAPI.
class LeaderboardService {
  /// Daftar pemain teratas (publik, tanpa login).
  Future<List<LeaderboardEntry>> fetchTop({
    LeaderboardPeriod period = LeaderboardPeriod.all,
    int limit = 50,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/leaderboard').replace(
      queryParameters: {'period': period.apiValue, 'limit': '$limit'},
    );
    final response = await _get(uri);
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! List) return const [];

    return data
        .whereType<Map>()
        .map((e) => LeaderboardEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Peringkat pengguna yang login. Mengembalikan null bila belum login atau
  /// gagal dimuat (kegagalan di sini tidak boleh merusak seluruh halaman).
  Future<MyRank?> fetchMyRank({
    LeaderboardPeriod period = LeaderboardPeriod.all,
  }) async {
    try {
      final token = await AuthService.getToken();
      if (token == null) return null;

      final uri = Uri.parse('${ApiConfig.baseUrl}/leaderboard/me')
          .replace(queryParameters: {'period': period.apiValue});
      final response = await _get(uri, token: token);
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map) return null;
      return MyRank.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {
      return null;
    }
  }

  Future<http.Response> _get(Uri uri, {String? token}) async {
    try {
      final response = await http.get(uri, headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      }).timeout(ApiConfig.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }
      throw ApiException(
        _detail(response) ?? 'Server menjawab HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Server tidak merespons. Coba lagi nanti.');
    } catch (_) {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internetmu.',
      );
    }
  }

  String? _detail(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map && body['detail'] is String) {
        return body['detail'] as String;
      }
    } catch (_) {}
    return null;
  }
}

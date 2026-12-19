import 'dart:async';
import 'dart:convert';
import '../models/quiz_question.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/biology_topic.dart';
import '../models/user_profile.dart';
import 'auth_service.dart';

/// Error API dengan pesan yang aman ditampilkan ke pengguna.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class ApiService {
  Future<Map<String, String>> _headers({bool auth = false}) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final token = await AuthService.getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Menjalankan request, mengubah error jaringan/HTTP menjadi [ApiException].
  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(ApiConfig.timeout);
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

  dynamic _json(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));

  // ------------------------------------------------------------------ materi
  Future<List<BiologyTopic>> fetchMateri() async {
    final response = await _send(
      () async => http.get(Uri.parse(ApiConfig.materiUrl), headers: await _headers()),
    );

    final data = _json(response);
    final List list = data is List
        ? data
        : (data is Map && data['data'] is List)
            ? data['data'] as List
            : (data is Map && data['materi'] is List)
                ? data['materi'] as List
                : const [];

    return list
        .whereType<Map>()
        .map((e) => BiologyTopic.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<QuizQuestion>> fetchQuestions(dynamic materiId) async {
    if (materiId == null) return [];
    final response = await _send(
      () async => http.get(
        Uri.parse('${ApiConfig.baseUrl}/materi/$materiId/questions'),
        headers: await _headers(),
      ),
    );

    final data = _json(response);
    if (data is! List) return [];

    return data.whereType().map((item) {
      final rawAnswers = item['answers'];
      final answers = rawAnswers is List
          ? rawAnswers.map((e) => e.toString()).toList()
          : <String>[];

      return QuizQuestion(
        question: item['question']?.toString() ?? '',
        answers: answers,
        correctAnswer: (item['correct_answer'] as num?)?.toInt() ?? 0,
        explanation: item['explanation']?.toString(),
      );
    }).toList();
  }

  // ------------------------------------------------------------------ profil
  Future<UserProfile> getUserProfile() async {
    final response = await _send(
      () async => http.get(
        Uri.parse('${ApiConfig.baseUrl}/users/me'),
        headers: await _headers(auth: true),
      ),
    );
    return UserProfile.fromJson(Map<String, dynamic>.from(_json(response) as Map));
  }

  Future<UserProfile> updateProfile({String? name, int? avatarIndex}) async {
    final response = await _send(
      () async => http.patch(
        Uri.parse('${ApiConfig.baseUrl}/users/me'),
        headers: await _headers(auth: true),
        body: jsonEncode({
          if (name != null) 'nama': name,
          if (avatarIndex != null) 'avatar_index': avatarIndex,
        }),
      ),
    );
    return UserProfile.fromJson(Map<String, dynamic>.from(_json(response) as Map));
  }

  // -------------------------------------------------------------------- skor
  /// Mengirim skor kuis ke server (best effort; kegagalan tidak mengganggu UI).
  Future<void> submitScore({required int score, required String category}) async {
    if (!await AuthService.isLoggedIn()) return;
    try {
      await _send(
        () async => http.post(
          Uri.parse('${ApiConfig.baseUrl}/scores'),
          headers: await _headers(auth: true),
          body: jsonEncode({'skor': score, 'kategori_quiz': category}),
        ),
      );
    } catch (_) {
      // Skor tetap tersimpan lokal.
    }
  }
}

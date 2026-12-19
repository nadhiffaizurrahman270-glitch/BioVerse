import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class AuthService {
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.timeout,
      receiveTimeout: ApiConfig.timeout,
      sendTimeout: ApiConfig.timeout,
    ),
  );

  /// Satu-satunya key token di seluruh aplikasi.
  static const String _tokenKey = 'jwt_token';

  // ------------------------------------------------------------- util error
  static String _detailOf(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] is String) return data['detail'] as String;
    return '';
  }

  static String _networkMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Server tidak merespons. Coba lagi nanti.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server. Periksa koneksi internetmu.';
      default:
        return 'Terjadi kesalahan jaringan.';
    }
  }

  static Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  // --------------------------------------------------------------- register
  /// Mengembalikan null jika sukses, atau pesan error.
  static Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      await _dio.post('/auth/register', data: {
        'nama': name.trim(),
        'email': email.trim(),
        'password': password,
      });
      return null;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400) {
        final d = _detailOf(e);
        return d.isNotEmpty ? d : 'Email sudah terdaftar.';
      }
      if (status == 422) return 'Data tidak valid. Periksa nama, email, dan password.';
      if (status == 429) return 'Terlalu banyak percobaan. Tunggu sebentar.';
      if (status != null) return 'Registrasi gagal (HTTP $status).';
      return _networkMessage(e);
    } catch (_) {
      return 'Terjadi kesalahan saat registrasi.';
    }
  }

  // ------------------------------------------------------------------ login
  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      // Backend memakai OAuth2PasswordRequestForm: form-urlencoded,
      // email dikirim lewat field 'username'.
      final response = await _dio.post(
        '/auth/login',
        data: {'username': email.trim(), 'password': password},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final token = response.data is Map ? response.data['access_token'] : null;
      if (token is String && token.isNotEmpty) {
        await _saveToken(token);
        return null;
      }
      return 'Token tidak ditemukan dari server.';
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 404) return 'Email atau password salah.';
      if (status == 403) return 'Akun dinonaktifkan.';
      if (status == 429) return 'Terlalu banyak percobaan. Tunggu sebentar.';
      if (status == 503) return 'Server sedang bermasalah. Coba lagi nanti.';
      if (status != null) return 'Login gagal (HTTP $status).';
      return _networkMessage(e);
    } catch (_) {
      return 'Terjadi kesalahan saat login.';
    }
  }

  // ----------------------------------------------------------------- google
  static Future<void>? _googleInit;

  /// Inisialisasi Google Sign-In satu kali saja.
  /// Web: Client ID dibaca dari <meta name="google-signin-client_id">.
  static Future<void> ensureGoogleInitialized() {
    return _googleInit ??= GoogleSignIn.instance.initialize(
      serverClientId: (!kIsWeb && ApiConfig.googleServerClientId.isNotEmpty)
          ? ApiConfig.googleServerClientId
          : null,
    );
  }

  /// Di Flutter Web, hasil login tombol resmi Google masuk lewat stream ini.
  static Future<Stream<GoogleSignInAuthenticationEvent>>
      googleAuthEvents() async {
    await ensureGoogleInitialized();
    return GoogleSignIn.instance.authenticationEvents;
  }

  /// Tukar id_token Google dengan JWT BioVerse. Null jika sukses.
  static Future<String?> loginWithGoogleIdToken(String idToken) async {
    try {
      final response = await _dio.post('/auth/google', data: {'id_token': idToken});
      final token = response.data is Map ? response.data['access_token'] : null;
      if (token is String && token.isNotEmpty) {
        await _saveToken(token);
        return null;
      }
      return 'Token tidak ditemukan dari server.';
    } on DioException catch (e) {
      final detail = _detailOf(e);
      if (detail.isNotEmpty) return 'Login Google gagal: $detail';
      if (e.response == null) return _networkMessage(e);
      return 'Login Google gagal (HTTP ${e.response?.statusCode}).';
    } catch (e) {
      return 'Terjadi kesalahan saat login dengan Google.';
    }
  }

  /// Login Google untuk Android/iOS/desktop. Di web pakai tombol resmi.
  static Future<String?> signInWithGoogle() async {
    if (kIsWeb) return 'Di web, gunakan tombol resmi Google.';
    try {
      await ensureGoogleInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        return 'Platform ini belum mendukung login Google.';
      }
      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate();
      final String? idToken = googleUser.authentication.idToken;
      if (idToken == null) return 'Gagal mendapatkan token Google.';
      return await loginWithGoogleIdToken(idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return 'Login Google dibatalkan.';
      }
      return 'Login Google gagal: ${e.description ?? e.code.name}';
    } catch (_) {
      return 'Terjadi kesalahan saat login dengan Google.';
    }
  }

  // --------------------------------------------------------- reset password
  static Future<String?> resetPassword({required String email}) async {
    try {
      await _dio.post('/auth/reset-password', data: {'email': email.trim()});
      return null;
    } on DioException catch (e) {
      final detail = _detailOf(e);
      if (detail.isNotEmpty) return detail; // mis. 501: belum diaktifkan
      if (e.response == null) return _networkMessage(e);
      return 'Gagal mengirim permintaan reset password.';
    } catch (_) {
      return 'Terjadi kesalahan. Periksa koneksi internetmu.';
    }
  }

  // ------------------------------------------------------------------ sesi
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  /// True hanya jika ada token yang BELUM kedaluwarsa (dicek lokal dari klaim
  /// `exp`). Token kedaluwarsa dihapus otomatis.
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return false;
    if (_isExpired(token)) {
      await logout();
      return false;
    }
    return true;
  }

  static bool _isExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final exp = (jsonDecode(payload) as Map)['exp'];
      if (exp is! num) return false;
      final expiry = DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true);
      return DateTime.now().toUtc().isAfter(expiry.subtract(const Duration(seconds: 30)));
    } catch (_) {
      return true;
    }
  }
}

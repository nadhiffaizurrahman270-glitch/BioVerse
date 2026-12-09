import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/avatar_storage.dart';

/// Menyimpan profil pengguna yang sedang login (nama, avatar, XP).
class UserController extends ChangeNotifier {
  static const String _cacheKey = 'bioverse_profile_cache';

  final ApiService _api = ApiService();

  UserProfile? profile;
  Uint8List? customPhoto;
  bool isLoading = false;

  /// True bila server menolak token (kedaluwarsa). Shell akan mengarahkan
  /// pengguna kembali ke halaman login.
  bool sessionExpired = false;

  String get displayName => profile?.name ?? 'Explorer';
  String get email => profile?.email ?? '';
  int get avatarIndex => profile?.avatarIndex ?? 0;

  /// Muat dari cache lokal (instan, bisa offline) lalu segarkan dari server.
  Future<void> load() async {
    sessionExpired = false;
    customPhoto = await AvatarStorage.load();
    await _readCache();
    notifyListeners();

    isLoading = true;
    notifyListeners();
    try {
      profile = await _api.getUserProfile();
      await _writeCache();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await AuthService.logout();
        sessionExpired = true;
      } else {
        debugPrint('Profil dari cache (server: ${e.message})');
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Menyimpan perubahan ke server. Mengembalikan null bila sukses.
  Future<String?> update({String? name, int? avatarIndex}) async {
    try {
      profile = await _api.updateProfile(name: name, avatarIndex: avatarIndex);
      await _writeCache();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await AuthService.logout();
        sessionExpired = true;
        notifyListeners();
        return 'Sesi berakhir. Silakan login kembali.';
      }
      return e.message;
    }
  }

  Future<void> reloadPhoto() async {
    customPhoto = await AvatarStorage.load();
    notifyListeners();
  }

  Future<void> clear() async {
    profile = null;
    sessionExpired = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    notifyListeners();
  }

  Future<void> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null) {
        profile = UserProfile.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      }
    } catch (_) {}
  }

  Future<void> _writeCache() async {
    if (profile == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(profile!.toJson()));
  }
}

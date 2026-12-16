import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../controllers/bookmark_controller.dart';
import '../controllers/learning_stats_controller.dart';
import '../controllers/path_progress_controller.dart';
import '../controllers/progress_controller.dart';
import '../controllers/reading_controller.dart';
import '../models/quiz_progress.dart';
import 'auth_service.dart';
import 'progress_merge.dart';

/// Menyinkronkan progres belajar (kuis, XP, streak, aktivitas harian, bookmark)
/// ke akun di server (`GET/PUT /api/v1/progress`).

class ProgressSyncService {
  ProgressSyncService._();

  static final ProgressSyncService instance = ProgressSyncService._();

  // Kunci SharedPreferences yang dipakai controller yang ada.
  static const String _kProgress = 'bioverse_quiz_progress';
  static const String _kXp = 'bioverse_total_xp';
  static const String _kStreak = 'bioverse_streak';
  static const String _kCompletedQuizzes = 'bioverse_completed_quizzes';
  static const String _kTopics = 'bioverse_completed_topics';
  static const String _kLastStudy = 'bioverse_last_study_date';
  static const String _kDaily = 'bioverse_daily_activity';
  static const String _kBookmarks = 'bioverse_bookmarks';
  // Milik layanan ini: kapan bookmark terakhir diubah (ms).
  static const String _kBookmarksTs = 'bioverse_sync_bookmarks_ts';

  static const Duration _debounce = Duration(seconds: 3);

  bool _started = false;
  bool _applying = false; // true saat kita sendiri yang mengubah data lokal
  bool _running = false;
  bool _dirty = false;
  bool _lastOk = true;
  Timer? _timer;

  // ----------------------------------------------------------- siklus hidup
  /// Mulai memantau perubahan + sinkronkan sekarang. Aman dipanggil berulang.
  void start() {
    if (_started) return;
    _started = true;
    ProgressController.changes.addListener(_onProgressChanged);
    LearningStatsController.changes.addListener(_onProgressChanged);
    PathProgressController.changes.addListener(_onProgressChanged);
    BookmarkController.bookmarkedTopicTitles.addListener(_onBookmarksChanged);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (_started) syncNow();
    });
  }

  /// Berhenti memantau (mis. sesi berakhir).
  void stop() {
    _started = false;
    _timer?.cancel();
    ProgressController.changes.removeListener(_onProgressChanged);
    LearningStatsController.changes.removeListener(_onProgressChanged);
    PathProgressController.changes.removeListener(_onProgressChanged);
    BookmarkController.bookmarkedTopicTitles.removeListener(_onBookmarksChanged);
  }

  /// Dipanggil sebelum logout: simpan perubahan terakhir ke server.
  /// Mengembalikan true jika semuanya sudah tersimpan (atau memang tidak ada).
  Future<bool> flushAndStop() async {
    stop();
    for (var i = 0; _running && i < 100; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return syncNow(timeout: const Duration(seconds: 8));
  }

  /// Hapus data belajar di perangkat (dipanggil saat logout) agar akun lain
  /// yang login di perangkat ini tidak mewarisi progres akun sebelumnya.
  Future<void> clearLocal() async {
    _applying = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final k in [
        _kProgress, _kXp, _kStreak, _kCompletedQuizzes, _kTopics,
        _kLastStudy, _kDaily, _kBookmarks, _kBookmarksTs,
      ]) {
        await prefs.remove(k);
      }
      await PathProgressController.clear();
      ProgressController.getAllProgress().clear();
      await ReadingController.clear();
      await LearningStatsController.init();
      BookmarkController.bookmarkedTopicTitles.value = [];
      ProgressController.changes.value++;
      LearningStatsController.changes.value++;
    } finally {
      _applying = false;
    }
  }

  // ---------------------------------------------------------- pemicu lokal
  void _onProgressChanged() {
    if (_applying || !_started) return;
    _schedule();
  }

  void _onBookmarksChanged() {
    if (_applying || !_started) return;
    SharedPreferences.getInstance().then(
      (p) => p.setInt(_kBookmarksTs, DateTime.now().millisecondsSinceEpoch),
    );
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(_debounce, syncNow);
  }

  // -------------------------------------------------------------- sinkron
  /// Ambil -> gabung -> simpan. Aman dipanggil bersamaan (digabung).
  Future<bool> syncNow({Duration timeout = ApiConfig.timeout}) async {
    if (_running) {
      _dirty = true;
      return _lastOk;
    }
    _running = true;
    try {
      do {
        _dirty = false;
        _lastOk = await _syncOnce(timeout);
      } while (_dirty && _started);
    } finally {
      _running = false;
    }
    return _lastOk;
  }

  Future<bool> _syncOnce(Duration timeout) async {
    try {
      if (!await AuthService.isLoggedIn()) return true; // tamu: tak ada yang disinkronkan
      final token = await AuthService.getToken();
      if (token == null) return true;

      for (var attempt = 0; attempt < 3; attempt++) {
        final remote = await _fetch(token, timeout);
        final local = await _readLocal();

        final merged = remote.data == null
            ? local
            : ProgressMerge.merge(local, remote.data!);
        final mergedText = ProgressMerge.canonical(merged);

        // 1) perangkat belum sama dengan hasil gabungan -> perbarui perangkat
        if (mergedText != ProgressMerge.canonical(local)) {
          await _applyLocal(merged);
        }

        // 2) server sudah sama -> selesai
        if (remote.data != null &&
            ProgressMerge.canonical(remote.data!) == mergedText) {
          return true;
        }

        // 3) akun baru & belum ada progres sama sekali -> tidak perlu baris kosong
        if (remote.data == null && ProgressMerge.isEmpty(merged)) return true;

        // 4) simpan ke server; 409 = perangkat lain lebih dulu -> ulangi
        final saved = await _put(token, merged, remote.rev, timeout);
        if (saved) return true;
      }
      return false;
    } catch (e) {
      debugPrint('Sinkronisasi progres gagal: $e');
      return false;
    }
  }

  // ------------------------------------------------------------- jaringan
  Future<_Remote> _fetch(String token, Duration timeout) async {
    final response = await http
        .get(Uri.parse('${ApiConfig.baseUrl}/progress'), headers: _headers(token))
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception('GET progress HTTP ${response.statusCode}');
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map) throw Exception('format respons tidak dikenal');
    final data = body['data'];
    final rev = body['rev'];
    return _Remote(
      data: data is Map ? Map<String, dynamic>.from(data) : null,
      rev: rev is num ? rev.toInt() : 0,
    );
  }

  /// true = tersimpan; false = konflik (ulangi dari awal).
  Future<bool> _put(
    String token,
    Map<String, dynamic> data,
    int baseRev,
    Duration timeout,
  ) async {
    final response = await http
        .put(
          Uri.parse('${ApiConfig.baseUrl}/progress'),
          headers: _headers(token),
          body: jsonEncode({'data': data, 'base_rev': baseRev}),
        )
        .timeout(timeout);
    if (response.statusCode == 200) return true;
    if (response.statusCode == 409) return false;
    throw Exception('PUT progress HTTP ${response.statusCode}');
  }

  Map<String, String> _headers(String token) => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  // ------------------------------------------------------- data di perangkat
  Future<Map<String, dynamic>> _readLocal() async {
    final prefs = await SharedPreferences.getInstance();

    final progress = <String, dynamic>{};
    ProgressController.getAllProgress().forEach((title, p) {
      progress[title] = {'score': p.score, 'totalQuestions': p.totalQuestions};
    });

    final stats = LearningStatsController.stats;
    final topics = List<String>.of(prefs.getStringList(_kTopics) ?? const [])..sort();

    return {
      'v': 1,
      'progress': progress,
      'stats': {
        'totalXp': stats.totalXp,
        'streak': stats.streak,
        'completedQuizzes': stats.completedQuizzes,
        'lastStudyDate': prefs.getString(_kLastStudy) ?? '',
        'completedTopics': topics,
        'daily': _decodeMap(prefs.getString(_kDaily)),
      },
      'bookmarks': {
        'items': List<String>.of(BookmarkController.bookmarkedTopicTitles.value),
        'updatedAt': prefs.getInt(_kBookmarksTs) ?? 0,
      },
      'path' : PathProgressController.exportJson(),
    };
  }

  Future<void> _applyLocal(Map<String, dynamic> merged) async {
    _applying = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final progress = _asMap(merged['progress']);
      final stats = _asMap(merged['stats']);
      final bookmarks = _asMap(merged['bookmarks']);

      // progres kuis (map yang dipakai controller diisi ulang langsung)
      await prefs.setString(_kProgress, jsonEncode(progress));
      final live = ProgressController.getAllProgress()..clear();
      progress.forEach((title, v) {
        if (v is Map) {
          live[title] = QuizProgress(
            score: _int(v['score']),
            totalQuestions: _int(v['totalQuestions']),
          );
        }
      });

      // statistik, lalu minta controller membaca ulang dari prefs
      await prefs.setInt(_kXp, _int(stats['totalXp']));
      await prefs.setInt(_kStreak, _int(stats['streak']));
      await prefs.setInt(_kCompletedQuizzes, _int(stats['completedQuizzes']));
      await prefs.setStringList(
        _kTopics,
        (stats['completedTopics'] is List)
            ? (stats['completedTopics'] as List).whereType<String>().toList()
            : <String>[],
      );
      final last = stats['lastStudyDate'];
      if (last is String && last.isNotEmpty) {
        await prefs.setString(_kLastStudy, last);
      } else {
        await prefs.remove(_kLastStudy);
      }
      await prefs.setString(_kDaily, jsonEncode(_asMap(stats['daily'])));
      await LearningStatsController.init();

      // bookmark
      final items = (bookmarks['items'] is List)
          ? (bookmarks['items'] as List).whereType<String>().toList()
          : <String>[];
      await prefs.setString(_kBookmarks, jsonEncode(items));
      await prefs.setInt(_kBookmarksTs, _int(bookmarks['updatedAt']));
      BookmarkController.bookmarkedTopicTitles.value = items;

      //Jalur Belajar
      await PathProgressController.importJson(_asMap(merged['path']));

      // kabari UI
      ProgressController.changes.value++;
      LearningStatsController.changes.value++;
      PathProgressController.changes.value++;
    } finally {
      _applying = false;
    }
  }

  // ---------------------------------------------------------------- util
  Map<String, dynamic> _decodeMap(String? raw) {
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final v = jsonDecode(raw);
      return v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  int _int(dynamic v) => v is num ? v.toInt() : 0;
}

class _Remote {
  const _Remote({required this.data, required this.rev});

  final Map<String, dynamic>? data;
  final int rev;
}

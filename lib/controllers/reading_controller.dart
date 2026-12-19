import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReadingMark {
  const ReadingMark({required this.progress, required this.updatedAt});

  /// Bagian materi terjauh yang sudah dibaca, 0.0 - 1.0.
  final double progress;
  final DateTime updatedAt;

  int get percent => (progress * 100).floor();
  bool get finished => progress >= ReadingController.finishedAt;
  bool get inProgress => !finished;
}

/// Penanda "lanjutkan membaca" per materi. Tersimpan di perangkat.
class ReadingController {
  static const String _key = 'bioverse_reading_progress';

  static const double startedAt = 0.05;
  static const double finishedAt = 0.98;

  static final Map<String, ReadingMark> _marks = {};

  /// Naik setiap kali penanda berubah; UI memakainya untuk refresh otomatis.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static Future<void>? _initFuture;

  static Future<void> init() => _initFuture ??= _load();

  static Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final data = entry.value as Map<String, dynamic>;
        _marks[entry.key] = ReadingMark(
          progress: (data['progress'] as num).toDouble().clamp(0.0, 1.0),
          updatedAt:
              DateTime.fromMillisecondsSinceEpoch(data['updatedAt'] as int),
        );
      }
    } catch (e) {
      debugPrint('Gagal memuat penanda baca: $e');
    }
  }

  /// Hapus semua penanda (mis. saat berganti akun).
  static Future<void> clear() async {
    _marks.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    changes.value++;
  }

  static const String _stageSeparator = '::tahap:';

  /// Kunci penanda untuk materi satu tahap di Jalur Belajar.
  static String stageKey(String topicTitle, int stageIndex) =>
      '$topicTitle$_stageSeparator$stageIndex';

  /// Kebalikan [stageKey]; `stage` null berarti halaman materi lengkap.
  static ({String title, int? stage}) parseKey(String key) {
    final at = key.lastIndexOf(_stageSeparator);
    if (at < 0) return (title: key, stage: null);
    return (
      title: key.substring(0, at),
      stage: int.tryParse(key.substring(at + _stageSeparator.length)),
    );
  }

  static ReadingMark? get(String topicTitle) => _marks[topicTitle];

  /// Judul materi yang belum selesai dibaca, yang terakhir dibuka lebih dulu.
  static List<String> unfinishedTitles() {
    final entries = _marks.entries.where((e) => e.value.inProgress).toList()
      ..sort((a, b) => b.value.updatedAt.compareTo(a.value.updatedAt));
    return [for (final e in entries) e.key];
  }

  /// Progres hanya bisa maju: menggulir ke atas tidak menghapus penanda.
  static Future<void> save(String topicTitle, double progress) async {
    await init();
    final old = _marks[topicTitle]?.progress ?? 0;
    final next = progress.clamp(0.0, 1.0);
    _marks[topicTitle] = ReadingMark(
      progress: next > old ? next : old,
      updatedAt: DateTime.now(),
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          for (final e in _marks.entries)
            e.key: {
              'progress': e.value.progress,
              'updatedAt': e.value.updatedAt.millisecondsSinceEpoch,
            },
        }),
      );
    } catch (e) {
      debugPrint('Gagal menyimpan penanda baca: $e');
    }
    changes.value++;
  }
}

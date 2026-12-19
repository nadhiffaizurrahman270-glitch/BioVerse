import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/biology_topic.dart';
import '../models/learning_path.dart';
import '../services/api_service.dart';
import 'learning_stats_controller.dart';
import 'progress_controller.dart';

/// Hasil menyelesaikan kuis sebuah tahap.
class StageSubmitResult {
  const StageSubmitResult({
    required this.passed,
    required this.stageXp,
    required this.topicCompleted,
    required this.topicXp,
  });

  final bool passed;

  /// true = tahap ini baru pertama kali lulus (XP diberikan).
  final bool stageXp;

  /// true = tahap terakhir baru saja lulus sehingga seluruh topik tuntas.
  final bool topicCompleted;
  final bool topicXp;
}

class _TopicPath {
  final Set<int> read = {};
  final Map<int, StageRecord> quiz = {};
  bool done = false;
}

/// Menyimpan kemajuan jalur belajar per topik (di perangkat, ikut
/// disinkronkan ke akun lewat ProgressSyncService).
class PathProgressController {
  const PathProgressController._();

  static const String _key = 'bioverse_path_progress';

  /// Naik setiap kali progres jalur berubah.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static final Map<String, _TopicPath> _data = {};
  static Future<void>? _initFuture;

  static Future<void> init() => _initFuture ??= reload();

  /// Membaca ulang dari penyimpanan (dipakai juga setelah sinkronisasi).
  static Future<void> reload() async {
    final prefs = await SharedPreferences.getInstance();
    _load(_decode(prefs.getString(_key)));
    _stageCounts
      ..clear()
      ..addAll(_decodeCounts(prefs.getString(_countsKey)));
  }

  // ---------------------------------------------------- persen progres topik
  static const String _countsKey = 'bioverse_path_stage_counts';

  /// Jumlah tahap tiap topik. Diisi saat Jalur Belajar dibuka (angka pastinya
  /// bergantung pada jumlah soal); sebelum itu dipakai perkiraan dari materi.
  static final Map<String, int> _stageCounts = {};

  static Future<void> rememberStageCount(String title, int count) async {
    if (_stageCounts[title] == count) return;
    _stageCounts[title] = count;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_countsKey, jsonEncode(_stageCounts));
    changes.value++;
  }

  static int stageCount(BiologyTopic topic) =>
      _stageCounts[topic.title] ??
      (_stageCounts[topic.title] = math.max(
        1,
        math.min(LearningPath.maxStages, LearningPath.unitsFor(topic).length),
      ));

  /// Progres topik 0.0 - 1.0. Tiap tahap punya 2 langkah: materi dibaca dan
  /// kuis lulus, jadi selesai Materi 1 + Kuis 1 dari 2 tahap = 50%.
  static double fraction(BiologyTopic topic) {
    final title = topic.title;
    if (isTopicDone(title)) return 1;
    final stages = stageCount(topic);
    final read = readStages(title).where((s) => s < stages).length;
    final passed = results(title)
        .entries
        .where((e) =>
            e.key < stages && LearningPath.isPassed(e.value.score, e.value.total))
        .length;
    return ((read + passed) / (stages * 2)).clamp(0.0, 1.0);
  }

  static Map<String, int> _decodeCounts(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final v = jsonDecode(raw);
      if (v is! Map) return {};
      return {
        for (final e in v.entries)
          if (e.value is num) e.key.toString(): (e.value as num).toInt(),
      };
    } catch (_) {
      return {};
    }
  }

  // --------------------------------------------------------------- baca
  static Set<int> readStages(String title) =>
      Set<int>.of(_data[title]?.read ?? const <int>{});

  static Map<int, StageRecord> results(String title) =>
      Map<int, StageRecord>.of(_data[title]?.quiz ?? const <int, StageRecord>{});

  static bool isTopicDone(String title) => _data[title]?.done ?? false;

  /// Judul "topik" semu untuk statistik/XP/peringkat per kuis tahap.
  static String stageKey(String topicTitle, int stageIndex) =>
      '$topicTitle \u00b7 Tahap ${stageIndex + 1}';

  // -------------------------------------------------------------- tulis
  static Future<void> markRead(String title, int stage) async {
    final topic = _data.putIfAbsent(title, _TopicPath.new);
    if (topic.read.add(stage)) await _save();
  }

  /// Menyimpan skor terbaik (skor lebih rendah tidak menimpa).
  static Future<void> saveQuizResult(
    String title,
    int stage,
    int score,
    int total,
  ) async {
    final topic = _data.putIfAbsent(title, _TopicPath.new);
    final current = topic.quiz[stage];
    final next = StageRecord(score, total);
    if (current == null || next.percent > current.percent) {
      topic.quiz[stage] = next;
      await _save();
    }
  }

  static Future<void> _markTopicDone(String title) async {
    final topic = _data.putIfAbsent(title, _TopicPath.new);
    if (!topic.done) {
      topic.done = true;
      await _save();
    }
  }

  /// Dipanggil saat kuis sebuah tahap selesai: simpan skor, beri XP, kirim
  /// skor ke peringkat, dan tuntaskan topik bila semua tahap sudah lulus.
  static Future<StageSubmitResult> submitStageQuiz({
    required BiologyTopic topic,
    required LearningPath path,
    required int stageIndex,
    required int score,
    required int total,
    required bool isGuest,
  }) async {
    final title = topic.title;
    await saveQuizResult(title, stageIndex, score, total);

    final passed = LearningPath.isPassed(score, total);
    final stageTitle = stageKey(title, stageIndex);

    // Skor tiap percobaan masuk peringkat (server hanya menghitung yang terbaik).
    if (!isGuest && total > 0) {
      ApiService().submitScore(
        score: ((score / total) * 100).round(),
        category: stageTitle.length > 100 ? stageTitle.substring(0, 100) : stageTitle,
      );
    }

    // XP & streak hanya untuk tahap yang LULUS.
    var stageXp = false;
    if (passed) {
      try {
        stageXp = await LearningStatsController.recordQuizCompletion(
          topicTitle: stageTitle,
          score: score,
          totalQuestions: total,
        );
      } catch (_) {}
    }

    final completion = passed ? await _completeTopicIfReady(topic, path) : null;
    return StageSubmitResult(
      passed: passed,
      stageXp: stageXp,
      topicCompleted: completion != null,
      topicXp: completion ?? false,
    );
  }

  /// Dipanggil saat tahap TANPA kuis selesai dibaca.
  static Future<bool> finishReadOnlyStage({
    required BiologyTopic topic,
    required LearningPath path,
  }) async {
    final completion = await _completeTopicIfReady(topic, path);
    return completion != null;
  }

  /// null = belum tuntas; true/false = tuntas (nilainya: XP penyelesaian diberikan?).
  static Future<bool?> _completeTopicIfReady(
    BiologyTopic topic,
    LearningPath path,
  ) async {
    final title = topic.title;
    if (isTopicDone(title)) return null;

    final read = readStages(title);
    final res = results(title);
    final statuses = path.evaluate(read: read, results: res);
    if (!LearningPath.isFinished(statuses)) return null;

    var sum = 0;
    var total = 0;
    for (final stage in path.stages) {
      final r = res[stage.index];
      if (r != null) {
        sum += r.score;
        total += r.total;
      }
    }

    await _markTopicDone(title);

    var xp = false;
    if (total > 0) {
      await ProgressController.saveProgress(title, sum, total);
      try {
        xp = await LearningStatsController.recordQuizCompletion(
          topicTitle: title,
          score: sum,
          totalQuestions: total,
        );
      } catch (_) {}
    }
    return xp;
  }

  // --------------------------------------------- sinkronisasi / penyimpanan
  static Map<String, dynamic> exportJson() {
    final out = <String, dynamic>{};
    _data.forEach((title, t) {
      out[title] = {
        'read': (t.read.toList()..sort()),
        'quiz': {
          for (final e in t.quiz.entries) '${e.key}': [e.value.score, e.value.total],
        },
        'done': t.done,
      };
    });
    return out;
  }

  /// Mengganti seluruh data dengan [json] (hasil gabungan sinkronisasi).
  static Future<void> importJson(Map<String, dynamic> json) async {
    _load(json);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(exportJson()));
  }

  /// Menghapus semua data jalur belajar di perangkat (saat logout).
  static Future<void> clear() async {
    _data.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    changes.value++;
  }

  static Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(exportJson()));
    changes.value++;
  }

  static Map<String, dynamic> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final v = jsonDecode(raw);
      return v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static void _load(Map<String, dynamic> json) {
    _data.clear();
    json.forEach((title, value) {
      if (value is! Map) return;
      final t = _TopicPath();

      final read = value['read'];
      if (read is List) t.read.addAll(read.whereType<num>().map((n) => n.toInt()));

      final quiz = value['quiz'];
      if (quiz is Map) {
        quiz.forEach((k, v) {
          final index = int.tryParse(k.toString());
          if (index != null && v is List && v.length >= 2 && v[0] is num && v[1] is num) {
            t.quiz[index] = StageRecord((v[0] as num).toInt(), (v[1] as num).toInt());
          }
        });
      }

      t.done = value['done'] == true;
      _data[title] = t;
    });
  }
}

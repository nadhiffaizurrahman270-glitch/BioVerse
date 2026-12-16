import 'dart:convert';

/// Aturan menggabungkan progres di perangkat dengan progres di server.
///
/// Fungsi murni (tanpa I/O) sehingga mudah diuji. Bentuk snapshot:
/// ```
/// {
///   "v": 1,
///   "progress": { "<judul topik>": {"score": 3, "totalQuestions": 3} },
///   "stats": {
///     "totalXp": 75, "streak": 2, "completedQuizzes": 1,
///     "lastStudyDate": "2026-12-12",
///     "completedTopics": ["<judul topik>"],
///     "daily": { "2026-12-12": {"xp": 75, "quizzes": 1} }
///   },
///   "bookmarks": { "items": ["<judul topik>"], "updatedAt": 1765500000000 }
/// }
/// ```
///
/// Prinsip: tidak ada data yang hilang karena login di perangkat lain.
class ProgressMerge {
  const ProgressMerge._();

  static const int maxDailyHistory = 60;

  static Map<String, dynamic> merge(
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) {
    return {
      'v': 1,
      'progress': _mergeProgress(_map(local['progress']), _map(server['progress'])),
      'stats': _mergeStats(_map(local['stats']), _map(server['stats'])),
      'bookmarks': _mergeBookmarks(_map(local['bookmarks']), _map(server['bookmarks'])),
      'path': _mergePath(_map(local['path']), _map(server['path'])),
    };
  }

  /// True bila snapshot belum berisi apa pun (pengguna baru).
  static bool isEmpty(Map<String, dynamic> snapshot) {
    final stats = _map(snapshot['stats']);
    return _map(snapshot['progress']).isEmpty &&
        _strings(stats['completedTopics']).isEmpty &&
        _int(stats['totalXp']) == 0 &&
        _map(stats['daily']).isEmpty &&
        _map(snapshot['path']).isEmpty &&
        _strings(_map(snapshot['bookmarks'])['items']).isEmpty;
  }

  /// Bentuk teks baku (kunci diurutkan) untuk membandingkan dua snapshot.
  static String canonical(dynamic value) => jsonEncode(_sorted(value));

  // ------------------------------------------------------------ progres
  /// Per topik dipilih skor terbaik (persentase tertinggi). Seri -> lokal.
  static Map<String, dynamic> _mergeProgress(
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) {
    final result = <String, dynamic>{};
    for (final key in {...local.keys, ...server.keys}) {
      final l = _validProgress(local[key]);
      final s = _validProgress(server[key]);
      if (l == null && s == null) continue;
      if (l == null) {
        result[key] = s;
      } else if (s == null) {
        result[key] = l;
      } else {
        result[key] = _percentage(l) >= _percentage(s) ? l : s;
      }
    }
    return result;
  }

  static Map<String, dynamic>? _validProgress(dynamic v) {
    if (v is! Map) return null;
    final total = _int(v['totalQuestions']);
    final score = _int(v['score']);
    if (total <= 0 || score < 0 || score > total) return null;
    return {'score': score, 'totalQuestions': total};
  }

  static double _percentage(Map<String, dynamic> p) =>
      _int(p['score']) / _int(p['totalQuestions']);

  // ----------------------------------------------------------- statistik
  static Map<String, dynamic> _mergeStats(
    Map<String, dynamic> l,
    Map<String, dynamic> s,
  ) {
    final topics = <String>{
      ..._strings(l['completedTopics']),
      ..._strings(s['completedTopics']),
    }.toList()
      ..sort();

    final lastL = _text(l['lastStudyDate']);
    final lastS = _text(s['lastStudyDate']);

    // Streak diambil dari sisi yang belajarnya paling baru (format ISO,
    // jadi urutan teks = urutan tanggal).
    String last;
    int streak;
    if (lastL.compareTo(lastS) > 0) {
      last = lastL;
      streak = _int(l['streak']);
    } else if (lastS.compareTo(lastL) > 0) {
      last = lastS;
      streak = _int(s['streak']);
    } else {
      last = lastL;
      streak = _max(_int(l['streak']), _int(s['streak']));
    }

    final completed = _max(
      _max(_int(l['completedQuizzes']), _int(s['completedQuizzes'])),
      topics.length,
    );

    return {
      // XP per topik tidak disimpan terpisah, jadi diambil yang terbesar.
      'totalXp': _max(_int(l['totalXp']), _int(s['totalXp'])),
      'streak': streak,
      'completedQuizzes': completed,
      'lastStudyDate': last,
      'completedTopics': topics,
      'daily': _mergeDaily(_map(l['daily']), _map(s['daily'])),
    };
  }

  /// Per hari diambil nilai terbesar (bukan dijumlah) agar data yang sama di
  /// dua perangkat tidak terhitung dua kali.
  static Map<String, dynamic> _mergeDaily(
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) {
    final days = {...local.keys, ...server.keys}.toList()..sort();
    final kept = days.length > maxDailyHistory
        ? days.sublist(days.length - maxDailyHistory)
        : days;

    final result = <String, dynamic>{};
    for (final day in kept) {
      final l = _map(local[day]);
      final s = _map(server[day]);
      result[day] = {
        'xp': _max(_int(l['xp']), _int(s['xp'])),
        'quizzes': _max(_int(l['quizzes']), _int(s['quizzes'])),
      };
    }
    return result;
  }

  // ------------------------------------------------------------ bookmark
  /// Yang terakhir diubah menang (agar penghapusan di satu perangkat ikut
  /// ke perangkat lain). Jika sama-sama belum pernah diubah -> gabungan.
  static Map<String, dynamic> _mergeBookmarks(
    Map<String, dynamic> l,
    Map<String, dynamic> s,
  ) {
    final lt = _int(l['updatedAt']);
    final st = _int(s['updatedAt']);
    final li = _strings(l['items']);
    final si = _strings(s['items']);

    if (lt > st) return {'items': li, 'updatedAt': lt};
    if (st > lt) return {'items': si, 'updatedAt': st};
    return {
      'items': <String>{...si, ...li}.toList(),
      'updatedAt': lt,
    };
  }

  // --------------------------------------------------------- jalur belajar
  /// Per topik: materi yang sudah dibaca digabung, skor terbaik tiap tahap
  /// menang, dan "tuntas" bila salah satu sisi sudah tuntas.
  static Map<String, dynamic> _mergePath(
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) {
    final result = <String, dynamic>{};
    for (final title in {...local.keys, ...server.keys}) {
      final l = _map(local[title]);
      final s = _map(server[title]);

      final read = <int>{..._ints(l['read']), ..._ints(s['read'])}.toList()..sort();

      final lq = _map(l['quiz']);
      final sq = _map(s['quiz']);
      final quiz = <String, dynamic>{};
      for (final key in {...lq.keys, ...sq.keys}) {
        final a = _pair(lq[key]);
        final b = _pair(sq[key]);
        if (a == null && b == null) continue;
        if (a == null) {
          quiz[key] = b;
        } else if (b == null) {
          quiz[key] = a;
        } else {
          quiz[key] = (a[0] / a[1]) >= (b[0] / b[1]) ? a : b;
        }
      }

      result[title] = {
        'read': read,
        'quiz': quiz,
        'done': l['done'] == true || s['done'] == true,
      };
    }
    return result;
  }

  static List<int>? _pair(dynamic v) {
    if (v is List && v.length >= 2 && v[0] is num && v[1] is num && (v[1] as num) > 0) {
      return [(v[0] as num).toInt(), (v[1] as num).toInt()];
    }
    return null;
  }

  static List<int> _ints(dynamic v) =>
      v is List ? v.whereType<num>().map((n) => n.toInt()).toList() : <int>[];

  // --------------------------------------------------------------- util
  static Map<String, dynamic> _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  static List<String> _strings(dynamic v) =>
      v is List ? v.whereType<String>().toList() : <String>[];

  static String _text(dynamic v) => v is String ? v : '';

  static int _int(dynamic v) => v is num ? v.toInt() : 0;

  static int _max(int a, int b) => a > b ? a : b;

  static dynamic _sorted(dynamic v) {
    if (v is Map) {
      final keys = v.keys.map((k) => k.toString()).toList()..sort();
      return {for (final k in keys) k: _sorted(v[k])};
    }
    if (v is List) return v.map(_sorted).toList();
    return v;
  }
}

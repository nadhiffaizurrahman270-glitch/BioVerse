import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/biology_topic.dart';
import '../views/pages/learning_path_page.dart';
import '../views/pages/topic_detail_page.dart';

// nyimpen tab terakhir + materi yang lagi kebuka, biar pas refresh
// (browser / hot restart) balik lagi ke situ, bukan ke Beranda.
// disimpen di perangkat (localStorage kalau di web)
class LastPageController {
  static const String _key = 'bioverse_last_page';

  static int _tab = 0;
  static String? _topicTitle;
  static bool _readMode = false;

  // dipanggil sekali sebelum app tampil
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final tab = data['tab'];
      _tab = tab is int && tab >= 0 && tab <= 4 ? tab : 0;
      _topicTitle = data['topic'] as String?;
      _readMode = data['read'] == true;
    } catch (e) {
      debugPrint('Gagal memuat halaman terakhir: $e');
    }
  }

  // 0 = Beranda ... 4 = Profil
  static int get tab => _tab;

  static void setTab(int index) {
    _tab = index;
    unawaited(_save());
  }

  // buka materi sekaligus dicatat sebagai halaman terakhir.
  // catatannya dihapus lagi pas user balik dari materi itu
  static Future<void> openTopic(
    BuildContext context,
    BiologyTopic topic, {
    bool readMode = false,
    bool fade = false,
  }) async {
    _topicTitle = topic.title;
    _readMode = readMode;
    unawaited(_save());

    final page = readMode
        ? TopicDetailPage(topic: topic, showQuiz: false)
        : LearningPathPage(topic: topic);

    // fade cuma dipakai pas restore otomatis, biar nggak kaget
    final Route<void> route = fade
        ? PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 400),
            pageBuilder: (_, _, _) => page,
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          )
        : MaterialPageRoute<void>(builder: (_) => page);

    await Navigator.of(context).push(route);

    _topicTitle = null;
    unawaited(_save());
  }

  // materi yang perlu dibuka lagi abis refresh. null kalau nggak ada,
  // atau materinya nggak ketemu di daftar yang udah ke-load
  static ({BiologyTopic topic, bool readMode})? resumeFor(
    List<BiologyTopic> topics,
  ) {
    final title = _topicTitle;
    if (title == null) return null;
    for (final topic in topics) {
      if (topic.title == title) return (topic: topic, readMode: _readMode);
    }
    return null;
  }

  // dipanggil pas logout
  static Future<void> reset() async {
    _tab = 0;
    _topicTitle = null;
    _readMode = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (e) {
      debugPrint('Gagal menghapus halaman terakhir: $e');
    }
  }

  static Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({'tab': _tab, 'topic': _topicTitle, 'read': _readMode}),
      );
    } catch (e) {
      debugPrint('Gagal menyimpan halaman terakhir: $e');
    }
  }
}

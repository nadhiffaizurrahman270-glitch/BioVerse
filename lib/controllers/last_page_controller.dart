import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/biology_topic.dart';
import '../views/pages/learning_path_page.dart';
import '../views/pages/topic_detail_page.dart';
import '../views/pages/user_profile_page.dart';

// nyimpen tab + halaman yang lagi kebuka sampai ke dalam-dalamnya
// (materi, tahap, kuis, edit profil), biar pas refresh balik persis
// ke situ. disimpen di perangkat (localStorage kalau di web)
class LastPageController {
  static const String _key = 'bioverse_last_page';

  static int _tab = 0;
  static String? _topicTitle;
  static bool _readMode = false;
  static int? _stage;
  static bool _quiz = false;
  static bool _profileOpen = false;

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
      final stage = data['stage'];
      _stage = stage is int ? stage : null;
      _quiz = data['quiz'] == true;
      _profileOpen = data['profile'] == true;
    } catch (e) {
      debugPrint('Gagal memuat halaman terakhir: $e');
    }
  }

  // 0 = Beranda ... 4 = Profil
  static int get tab => _tab;

  static bool get profileOpen => _profileOpen;

  static void setTab(int index) {
    _tab = index;
    unawaited(_save());
  }

  // dipanggil LearningPathPage tiap buka tahap / kuis.
  // stage null = lagi di daftar tahap
  static void setStage(int? stage, {bool quiz = false}) {
    _stage = stage;
    _quiz = stage != null && quiz;
    unawaited(_save());
  }

  // buka materi (daftar tahap, atau baca langsung). catatannya dihapus
  // lagi pas user balik dari materi itu
  static Future<void> openTopic(
    BuildContext context,
    BiologyTopic topic, {
    bool readMode = false,
    bool fade = false,
    int? stage,
    bool quiz = false,
  }) async {
    _topicTitle = topic.title;
    _readMode = readMode;
    _stage = stage;
    _quiz = stage != null && quiz;
    unawaited(_save());

    final page = readMode
        ? TopicDetailPage(topic: topic, showQuiz: false)
        : LearningPathPage(
            topic: topic,
            restoreStage: stage,
            restoreQuiz: _quiz,
          );

    await Navigator.of(context).push(_route(page, fade));

    _topicTitle = null;
    _stage = null;
    _quiz = false;
    unawaited(_save());
  }

  // buka edit profil, dicatat juga biar bisa dibuka lagi abis refresh
  static Future<void> openProfile(
    BuildContext context, {
    bool fade = false,
  }) async {
    _profileOpen = true;
    unawaited(_save());

    await Navigator.of(context).push(_route(const UserProfilePage(), fade));

    _profileOpen = false;
    unawaited(_save());
  }

  // materi yang perlu dibuka lagi abis refresh. null kalau nggak ada
  static ({BiologyTopic topic, bool readMode, int? stage, bool quiz})?
      resumeFor(List<BiologyTopic> topics) {
    final title = _topicTitle;
    if (title == null) return null;
    for (final topic in topics) {
      if (topic.title == title) {
        return (topic: topic, readMode: _readMode, stage: _stage, quiz: _quiz);
      }
    }
    return null;
  }

  // dipanggil pas logout
  static Future<void> reset() async {
    _tab = 0;
    _topicTitle = null;
    _readMode = false;
    _stage = null;
    _quiz = false;
    _profileOpen = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (e) {
      debugPrint('Gagal menghapus halaman terakhir: $e');
    }
  }

  // fade cuma dipakai pas restore otomatis, biar nggak kaget
  static Route<void> _route(Widget page, bool fade) {
    if (!fade) return MaterialPageRoute<void>(builder: (_) => page);
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  static Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'tab': _tab,
          'topic': _topicTitle,
          'read': _readMode,
          'stage': _stage,
          'quiz': _quiz,
          'profile': _profileOpen,
        }),
      );
    } catch (e) {
      debugPrint('Gagal menyimpan halaman terakhir: $e');
    }
  }
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Daftar materi yang disimpan (bookmark). Tersimpan di perangkat.
///
/// File ini murni logika: halamannya ada di views/pages/bookmark_page.dart.
class BookmarkController {
  static const String _key = 'bioverse_bookmarks';

  static final ValueNotifier<List<String>> bookmarkedTopicTitles =
      ValueNotifier<List<String>>([]);

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        bookmarkedTopicTitles.value = decoded.whereType<String>().toList();
      }
    } catch (e) {
      debugPrint('Gagal memuat bookmark: $e');
    }
  }

  static Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(bookmarkedTopicTitles.value));
    } catch (e) {
      debugPrint('Gagal menyimpan bookmark: $e');
    }
  }

  static bool isBookmarked(String topicTitle) =>
      bookmarkedTopicTitles.value.contains(topicTitle);

  static void toggleBookmark(String topicTitle) {
    final list = List<String>.from(bookmarkedTopicTitles.value);
    if (!list.remove(topicTitle)) list.add(topicTitle);
    bookmarkedTopicTitles.value = list;
    _persist();
  }

  static void removeBookmark(String topicTitle) {
    final list = List<String>.from(bookmarkedTopicTitles.value);
    if (list.remove(topicTitle)) {
      bookmarkedTopicTitles.value = list;
      _persist();
    }
  }
}

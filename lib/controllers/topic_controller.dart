import 'package:flutter/material.dart';

import '../models/biology_topic.dart';
import '../services/topic_service.dart';

class TopicController extends ChangeNotifier {
  final TopicService _topicService = TopicService();

  List<BiologyTopic> topics = [];
  bool isLoading = false;
  bool hasLoaded = false;
  String? errorMessage;

  /// Memuat materi hanya jika belum pernah berhasil dimuat. Aman dipanggil
  /// dari banyak halaman sekaligus (tidak membuat request ganda).
  Future<void> ensureLoaded() async {
    if (hasLoaded || isLoading) return;
    await fetchTopics();
  }

  /// Memuat ulang dari server (pull-to-refresh / tombol "Coba lagi").
  Future<void> fetchTopics() async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      topics = await _topicService.getAllTopics();
      hasLoaded = true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('Gagal mengambil topik: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

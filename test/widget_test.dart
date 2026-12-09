import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_projek_1/controllers/learning_stats_controller.dart';
import 'package:flutter_projek_1/models/biology_topic.dart';
import 'package:flutter_projek_1/models/user_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BiologyTopic.fromJson', () {
    test('membaca field bahasa Indonesia dari backend FastAPI', () {
      final topic = BiologyTopic.fromJson({
        'id': 1,
        'judul': 'DNA & Genetics',
        'deskripsi': 'Dasar genetika',
        'kategori': 'Genetics',
        'level': 'Beginner',
        'konten': '# DNA',
        'video_id': 'abc123',
      });

      expect(topic.title, 'DNA & Genetics');
      expect(topic.category, 'Genetics');
      expect(topic.content, '# DNA');
      expect(topic.videoId, 'abc123');
    });

    test('memakai nilai bawaan jika field kosong', () {
      final topic = BiologyTopic.fromJson({'id': 2});
      expect(topic.title, isNotEmpty);
      expect(topic.level, 'Beginner');
    });
  });

  group('UserProfile.fromJson', () {
    test('membaca alias nama/avatar dari /users/me', () {
      final p = UserProfile.fromJson({
        'id': 7,
        'nama': 'Sari',
        'email': 'sari@mail.com',
        'avatar_index': 3,
        'xp': 120,
      });
      expect(p.name, 'Sari');
      expect(p.avatarIndex, 3);
      expect(p.xp, 120);
    });

    test('nama kosong menjadi Explorer', () {
      expect(UserProfile.fromJson({'name': '  '}).name, 'Explorer');
    });
  });

  group('LearningStatsController (grafik harian)', () {
    test('kuis yang selesai tercatat pada hari ini', () async {
      SharedPreferences.setMockInitialValues({});
      await LearningStatsController.init();

      await LearningStatsController.recordQuizCompletion(
        topicTitle: 'Topik Uji',
        score: 3,
        totalQuestions: 3,
      );

      final days = LearningStatsController.lastDays(7);
      expect(days.length, 7);
      expect(days.last.quizzes, 1);
      expect(days.last.xp, 75); // 50 dasar + 25 bonus nilai sempurna
      expect(days.first.isEmpty, isTrue);
    });
  });
}

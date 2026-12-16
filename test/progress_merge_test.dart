import 'package:flutter_projek_1/services/progress_merge.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> snap({
  Map<String, dynamic> progress = const {},
  int xp = 0,
  int streak = 0,
  int quizzes = 0,
  String last = '',
  List<String> topics = const [],
  Map<String, dynamic> daily = const {},
  List<String> bookmarks = const [],
  int bookmarksTs = 0,
}) =>
    {
      'v': 1,
      'progress': progress,
      'stats': {
        'totalXp': xp,
        'streak': streak,
        'completedQuizzes': quizzes,
        'lastStudyDate': last,
        'completedTopics': topics,
        'daily': daily,
      },
      'bookmarks': {'items': bookmarks, 'updatedAt': bookmarksTs},
    };

void main() {
  group('ProgressMerge', () {
    test('snapshot kosong dikenali', () {
      expect(ProgressMerge.isEmpty(snap()), isTrue);
      expect(ProgressMerge.isEmpty(snap(xp: 10)), isFalse);
    });

    test('progres per topik: skor terbaik menang, topik berbeda digabung', () {
      final local = snap(progress: {
        'DNA': {'score': 1, 'totalQuestions': 3},
        'Sel': {'score': 2, 'totalQuestions': 4},
      });
      final server = snap(progress: {
        'DNA': {'score': 3, 'totalQuestions': 3},
        'Virus': {'score': 1, 'totalQuestions': 2},
      });

      final merged = ProgressMerge.merge(local, server);
      final p = merged['progress'] as Map;
      expect((p['DNA'] as Map)['score'], 3);
      expect(p.keys.toSet(), {'DNA', 'Sel', 'Virus'});
    });

    test('data tidak valid dibuang', () {
      final merged = ProgressMerge.merge(
        snap(progress: {'X': {'score': 5, 'totalQuestions': 3}}),
        snap(),
      );
      expect(merged['progress'], isEmpty);
    });

    test('topik selesai digabung, XP & kuis memakai nilai terbesar', () {
      final merged = ProgressMerge.merge(
        snap(xp: 75, quizzes: 1, topics: ['DNA']),
        snap(xp: 150, quizzes: 2, topics: ['DNA', 'Sel']),
      );
      final stats = merged['stats'] as Map;
      expect(stats['totalXp'], 150);
      expect(stats['completedQuizzes'], 2);
      expect(stats['completedTopics'], ['DNA', 'Sel']);
    });

    test('streak diambil dari sisi yang belajar paling baru', () {
      final merged = ProgressMerge.merge(
        snap(streak: 9, last: '2026-12-10'),
        snap(streak: 2, last: '2026-12-12'),
      );
      final stats = merged['stats'] as Map;
      expect(stats['streak'], 2);
      expect(stats['lastStudyDate'], '2026-12-12');
    });

    test('aktivitas harian: nilai terbesar per hari (tidak dijumlah)', () {
      final merged = ProgressMerge.merge(
        snap(daily: {'2026-12-12': {'xp': 75, 'quizzes': 1}}),
        snap(daily: {
          '2026-12-12': {'xp': 75, 'quizzes': 2},
          '2026-12-11': {'xp': 50, 'quizzes': 1},
        }),
      );
      final daily = (merged['stats'] as Map)['daily'] as Map;
      expect(daily['2026-12-12'], {'xp': 75, 'quizzes': 2});
      expect(daily['2026-12-11'], {'xp': 50, 'quizzes': 1});
    });

    test('riwayat harian dibatasi 60 hari terbaru', () {
      String day(int i) => DateTime(2026, 1, 1)
          .add(Duration(days: i))
          .toIso8601String()
          .substring(0, 10);
      final many = {
        for (var i = 0; i < 90; i++) day(i): {'xp': i, 'quizzes': 1},
      };

      final merged = ProgressMerge.merge(snap(daily: many), snap());
      final daily = (merged['stats'] as Map)['daily'] as Map;

      expect(daily.length, ProgressMerge.maxDailyHistory);
      expect(daily.containsKey(day(89)), isTrue); // hari terbaru dipertahankan
      expect(daily.containsKey(day(0)), isFalse); // yang tertua dibuang
    });

    test('bookmark: yang terakhir diubah menang (penghapusan ikut)', () {
      final merged = ProgressMerge.merge(
        snap(bookmarks: ['DNA'], bookmarksTs: 200), // dihapus Sel di sini
        snap(bookmarks: ['DNA', 'Sel'], bookmarksTs: 100),
      );
      expect((merged['bookmarks'] as Map)['items'], ['DNA']);
    });

    test('bookmark: sama-sama belum pernah diubah -> gabungan', () {
      final merged = ProgressMerge.merge(
        snap(bookmarks: ['Virus']),
        snap(bookmarks: ['DNA']),
      );
      expect((merged['bookmarks'] as Map)['items'], ['DNA', 'Virus']);
    });

    test('menggabungkan dua kali hasilnya sama (idempoten)', () {
      final a = snap(
        progress: {'DNA': {'score': 2, 'totalQuestions': 3}},
        xp: 50, quizzes: 1, topics: ['DNA'], last: '2026-12-12', streak: 1,
        daily: {'2026-12-12': {'xp': 50, 'quizzes': 1}},
      );
      final b = snap(progress: {'Sel': {'score': 1, 'totalQuestions': 2}}, xp: 75);
      final once = ProgressMerge.merge(a, b);
      final twice = ProgressMerge.merge(once, b);
      expect(ProgressMerge.canonical(twice), ProgressMerge.canonical(once));
    });

    test('canonical tidak peduli urutan kunci', () {
      expect(
        ProgressMerge.canonical({'b': 1, 'a': {'y': 2, 'x': 3}}),
        ProgressMerge.canonical({'a': {'x': 3, 'y': 2}, 'b': 1}),
      );
    });

    test('jalur belajar: baca digabung, skor terbaik menang, tuntas bila salah satu', () {
      final local = snap();
      local['path'] = {
        'DNA': {'read': [0], 'quiz': {'0': [1, 3]}, 'done': false},
      };
      final server = snap();
      server['path'] = {
        'DNA': {
          'read': [0, 1],
          'quiz': {'0': [3, 3], '1': [2, 4]},
          'done': true,
        },
        'Sel': {'read': [0], 'quiz': {}, 'done': false},
      };

      final merged = ProgressMerge.merge(local, server);
      final path = merged['path'] as Map;
      final dna = path['DNA'] as Map;
      expect(dna['read'], [0, 1]);
      expect((dna['quiz'] as Map)['0'], [3, 3]);
      expect((dna['quiz'] as Map)['1'], [2, 4]);
      expect(dna['done'], isTrue);
      expect(path.containsKey('Sel'), isTrue);
    });

    test('snapshot dengan jalur belajar tidak dianggap kosong', () {
      final s = snap();
      s['path'] = {
        'DNA': {'read': [0], 'quiz': {}, 'done': false},
      };
      expect(ProgressMerge.isEmpty(s), isFalse);
    });
  });
}

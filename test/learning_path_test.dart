import 'package:flutter_projek_1/models/biology_topic.dart';
import 'package:flutter_projek_1/models/learning_path.dart';
import 'package:flutter_projek_1/models/quiz_question.dart';
import 'package:flutter_test/flutter_test.dart';

BiologyTopic topic(String content, {Map<String, dynamic>? detail}) =>
    BiologyTopic.fromJson({
      'id': 1,
      'judul': 'Topik Uji',
      'deskripsi': 'Deskripsi',
      'kategori': 'Uji',
      'level': 'Beginner',
      'konten': content,
      if (detail != null) 'detail_interaktif': detail,
    });

List<QuizQuestion> questions(int n) => [
      for (var i = 0; i < n; i++)
        QuizQuestion(
          question: 'Soal $i?',
          answers: const ['A', 'B', 'C', 'D'],
          correctAnswer: 0,
        ),
    ];

String paragraph(int words) => List.filled(words, 'kata').join(' ');

void main() {
  group('LearningPath.build', () {
    test('3 sub-bab + 6 soal -> 3 tahap, masing-masing 1 materi & 2 soal', () {
      final path = LearningPath.build(
        topic: topic('# Judul\n\n## Satu\nisi 1\n\n## Dua\nisi 2\n\n## Tiga\nisi 3'),
        questions: questions(6),
      );
      expect(path.stages.length, 3);
      for (final s in path.stages) {
        expect(s.units.length, 1);
        expect(s.questions.length, 2);
      }
      expect(path.stages.map((s) => s.title), ['Satu', 'Dua', 'Tiga']);
    });

    test('2 sub-bab + 10 soal -> 2 tahap, soal dibagi 5 dan 5', () {
      final path = LearningPath.build(
        topic: topic('## A\nisi\n\n## B\nisi'),
        questions: questions(10),
      );
      expect(path.stages.length, 2);
      expect(path.stages.map((s) => s.questions.length), [5, 5]);
      expect(path.totalQuestions, 10);
    });

    test('soal sedikit -> tahap dikurangi (minimal 2 soal per tahap)', () {
      final path = LearningPath.build(
        topic: topic('## A\nisi\n\n## B\nisi\n\n## C\nisi'),
        questions: questions(3),
      );
      expect(path.stages.length, 1);
      expect(path.stages.first.units.length, 3);
      expect(path.stages.first.questions.length, 3);
    });

    test('maksimal 3 tahap walau sub-bab banyak; sisa dibagi merata', () {
      final content = [for (var i = 1; i <= 5; i++) '## Bab $i\nisi $i'].join('\n\n');
      final path = LearningPath.build(topic: topic(content), questions: questions(10));
      expect(path.stages.length, 3);
      expect(path.stages.map((s) => s.units.length), [2, 2, 1]);
      expect(path.stages.map((s) => s.questions.length), [4, 3, 3]);
    });

    test('materi pendek 1 sub-bab -> 1 tahap', () {
      final path = LearningPath.build(
        topic: topic('# J\n\n## Satu\nsingkat saja'),
        questions: questions(4),
      );
      expect(path.stages.length, 1);
    });

    test('teks panjang tanpa sub-bab dipecah per paragraf', () {
      final content = [for (var i = 0; i < 6; i++) paragraph(60)].join('\n\n');
      final path = LearningPath.build(topic: topic(content), questions: questions(6));
      expect(path.stages.length, greaterThanOrEqualTo(2));
      // semua paragraf tetap ada (tidak ada teks yang hilang)
      final all = path.stages.expand((s) => s.units).map((u) => u.markdown).join('\n\n');
      expect(RegExp('kata').allMatches(all).length, 360);
    });

    test('detail_interaktif menambah potongan materi', () {
      final path = LearningPath.build(
        topic: topic('## Inti\nisi', detail: {
          'konsep_utama': 'konsep',
          'fakta_menarik': 'fakta',
          'hubungan_biologis': 'hubungan',
          'penerapan': 'penerapan',
          'ringkasan_poin': 'ringkasan',
        }),
        questions: questions(6),
      );
      final titles = path.stages.expand((s) => s.units).map((u) => u.title).toList();
      expect(titles, ['Inti', 'Konsep utama', 'Hubungan biologis', 'Penerapan & ringkasan']);
    });

    test('tanpa soal -> 1 tahap tanpa kuis', () {
      final path = LearningPath.build(topic: topic('## A\nisi\n\n## B\nisi'), questions: []);
      expect(path.stages.length, 1);
      expect(path.stages.first.hasQuiz, isFalse);
    });
  });

  group('LearningPath.evaluate (buka-kunci)', () {
    LearningPath twoStages() => LearningPath.build(
          topic: topic('## A\nisi\n\n## B\nisi'),
          questions: questions(6),
        );

    test('awal: hanya Materi 1 yang terbuka', () {
      final s = twoStages().evaluate(read: {}, results: {});
      expect(s[0].materi, NodeState.available);
      expect(s[0].quiz, NodeState.locked);
      expect(s[1].materi, NodeState.locked);
      expect(s[1].quiz, NodeState.locked);
    });

    test('setelah Materi 1 dibaca, Quiz 1 terbuka', () {
      final s = twoStages().evaluate(read: {0}, results: {});
      expect(s[0].materi, NodeState.done);
      expect(s[0].quiz, NodeState.available);
      expect(s[1].materi, NodeState.locked);
    });

    test('quiz tidak lulus -> Materi 2 tetap terkunci', () {
      final s = twoStages().evaluate(
        read: {0},
        results: {0: const StageRecord(1, 3)},
      );
      expect(s[0].quiz, NodeState.available);
      expect(s[1].materi, NodeState.locked);
    });

    test('quiz lulus -> Materi 2 terbuka', () {
      final s = twoStages().evaluate(
        read: {0},
        results: {0: const StageRecord(2, 3)},
      );
      expect(s[0].quiz, NodeState.done);
      expect(s[1].materi, NodeState.available);
      expect(LearningPath.currentStage(s), 1);
    });

    test('semua tahap lulus -> jalur selesai', () {
      final s = twoStages().evaluate(
        read: {0, 1},
        results: {0: const StageRecord(3, 3), 1: const StageRecord(2, 3)},
      );
      expect(LearningPath.isFinished(s), isTrue);
      expect(LearningPath.currentStage(s), -1);
    });

    test('tahap tanpa kuis selesai cukup dengan membaca', () {
      final path = LearningPath.build(topic: topic('## A\nisi'), questions: []);
      expect(LearningPath.isFinished(path.evaluate(read: {}, results: {})), isFalse);
      expect(LearningPath.isFinished(path.evaluate(read: {0}, results: {})), isTrue);
    });

    test('batas lulus: 50% lulus, di bawahnya tidak', () {
      expect(LearningPath.isPassed(1, 2), isTrue);
      expect(LearningPath.isPassed(2, 3), isTrue);
      expect(LearningPath.isPassed(1, 3), isFalse);
      expect(LearningPath.isPassed(0, 0), isFalse);
    });
  });
}

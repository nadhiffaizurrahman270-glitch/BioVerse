import 'dart:math';

import 'package:flutter_projek_1/models/quiz_question.dart';
import 'package:flutter_test/flutter_test.dart';

QuizQuestion q(List<String> answers, int correct, {String? explanation}) =>
    QuizQuestion(
      question: 'Soal?',
      answers: answers,
      correctAnswer: correct,
      explanation: explanation,
    );

void main() {
  group('QuizQuestion.shuffled', () {
    test('jawaban benar tetap menunjuk teks yang sama setelah diacak', () {
      final original = q(['Segregasi bebas', 'Asortasi bebas', 'Dominansi', 'Interaksi'], 0);
      for (var seed = 0; seed < 50; seed++) {
        final s = original.shuffled(Random(seed));
        expect(s.answers.toSet(), original.answers.toSet());
        expect(s.correctText, 'Segregasi bebas');
        expect(s.isCorrectAnswer(s.answers.indexOf('Segregasi bebas')), isTrue);
      }
    });

    test('urutan benar-benar berubah pada sebagian pengacakan', () {
      final original = q(['A1', 'B1', 'C1', 'D1'], 0);
      final positions = {
        for (var seed = 0; seed < 40; seed++) original.shuffled(Random(seed)).correctAnswer,
      };
      expect(positions.length, greaterThan(1)); // tidak selalu di indeks 0
    });

    test('penjelasan ikut terbawa', () {
      final s = q(['a', 'b', 'c'], 1, explanation: 'Karena...').shuffled(Random(1));
      expect(s.explanation, 'Karena...');
      expect(s.hasExplanation, isTrue);
    });

    test('pilihan yang merujuk pilihan lain tidak diacak', () {
      final s = q(['Hanya X', 'Hanya Y', 'Semua benar'], 2);
      expect(s.canShuffle, isFalse);
      expect(identical(s.shuffled(Random(3)), s), isTrue);

      expect(q(['A', 'B', 'A dan B benar'], 2).canShuffle, isFalse);
      expect(q(['Satu', 'Dua', 'Tidak ada yang benar'], 2).canShuffle, isFalse);
    });

    test('data tidak valid tidak diacak dan tidak error', () {
      expect(q(['satu'], 0).canShuffle, isFalse);
      expect(q(['a', 'b'], 5).canShuffle, isFalse);
      expect(q(['a', 'b'], 5).correctText, '');
    });

    test('penjelasan kosong/spasi dianggap tidak ada', () {
      expect(q(['a', 'b'], 0, explanation: '   ').hasExplanation, isFalse);
      expect(q(['a', 'b'], 0).hasExplanation, isFalse);
    });
  });
}

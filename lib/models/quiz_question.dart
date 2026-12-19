import 'dart:math';

class QuizQuestion {
  final String question;
  final List<String> answers;
  final int correctAnswer;

  /// Penjelasan jawaban yang benar (opsional, bisa dari server).
  final String? explanation;

  QuizQuestion({
    required this.question,
    required this.answers,
    required this.correctAnswer,
    this.explanation,
  });

  bool isCorrectAnswer(int answerIndex) {
    return answerIndex == correctAnswer;
  }

  bool get hasExplanation =>
      explanation != null && explanation!.trim().isNotEmpty;

  /// Teks jawaban yang benar ('' bila indeksnya tidak valid).
  String get correctText =>
      (correctAnswer >= 0 && correctAnswer < answers.length)
          ? answers[correctAnswer]
          : '';

  // Pilihan seperti "Semua benar", "A dan B", "Keduanya", atau "Tidak ada
  // jawaban di atas" bergantung pada urutan pilihan, jadi tidak boleh diacak.
  static final RegExp _orderDependent = RegExp(
    r'(semua|seluruh)\s+(jawaban\s+)?(di\s+atas|benar|salah)'
    r'|tidak\s+ada\s+(jawaban\s+)?(di\s+atas|yang\s+benar)'
    r'|keduanya|kedua[- ]duanya'
    r'|\b[a-e]\s*(,|dan|&|serta|atau)\s*[a-e]\b'
    r'|\bjawaban\s+[a-e]\b',
    caseSensitive: false,
  );

  bool get canShuffle =>
      answers.length > 1 && !answers.any(_orderDependent.hasMatch);

  /// Salinan soal dengan urutan pilihan diacak; [correctAnswer] ikut
  /// disesuaikan. Bila [canShuffle] false, soal dikembalikan apa adanya.
  QuizQuestion shuffled([Random? random]) {
    if (!canShuffle) return this;
    final order = List<int>.generate(answers.length, (i) => i)
      ..shuffle(random);
    return QuizQuestion(
      question: question,
      answers: [for (final i in order) answers[i]],
      correctAnswer: order.indexOf(correctAnswer),
      explanation: explanation,
    );
  }
}

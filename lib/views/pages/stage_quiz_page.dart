import 'package:flutter/material.dart';

import '../../controllers/path_progress_controller.dart';
import '../../models/biology_topic.dart';
import '../../models/learning_path.dart';
import '../../models/quiz_question.dart';
import '../../theme/bio_theme.dart';
import 'quiz_review_page.dart';

/// Ke mana pengguna pergi setelah menutup kuis tahap.
enum QuizExit { backToHub, nextStage, rereadMateri }

/// Kuis satu tahap. Progress bar BARU bergerak setelah sebuah soal dijawab
/// (bukan saat soal ditampilkan).
class StageQuizPage extends StatefulWidget {
  const StageQuizPage({
    super.key,
    required this.topic,
    required this.path,
    required this.stageIndex,
    this.isGuest = false,
  });

  final BiologyTopic topic;
  final LearningPath path;
  final int stageIndex;
  final bool isGuest;

  @override
  State<StageQuizPage> createState() => _StageQuizPageState();
}

class _StageQuizPageState extends State<StageQuizPage> {
  static const Color _green = Color(0xFF166534);
  static const Color _dark = Color(0xFF12372A);
  static const Color _light = Color(0xFFF0FDF4);

  int _current = 0;
  int _selected = -1;
  int _score = 0;
  bool _answered = false;
  bool _submitting = false;
  StageSubmitResult? _result;

  PathStage get _stage => widget.path.stages[widget.stageIndex];

  // Urutan pilihan diacak tiap kuis dimulai (soal "Semua benar" dkk. tidak).
  late List<QuizQuestion> _questions = _shuffleAll();

  /// Jawaban yang sudah dipilih pada percobaan ini, untuk halaman tinjau.
  final List<AnsweredQuestion> _answers = [];

  List<QuizQuestion> _shuffleAll() => [
    for (final q in _stage.questions) q.shuffled(),
  ];
  bool get _isLastStage => widget.stageIndex == widget.path.stages.length - 1;

  /// Jumlah soal yang SUDAH dijawab. Soal yang sedang tampil belum dihitung.
  double get _progress {
    if (_result != null) return 1;
    final answered = _current + (_answered ? 1 : 0);
    return answered / _questions.length;
  }

  void _select(int index) {
    if (_answered) return;
    setState(() => _selected = index);
  }

  void _check() {
    if (_selected == -1 || _answered) return;
    setState(() {
      _answered = true;
      final q = _questions[_current];
      _answers.add(AnsweredQuestion(question: q, selectedIndex: _selected));
      if (q.isCorrectAnswer(_selected)) _score++;
    });
  }

  Future<void> _next() async {
    if (_current < _questions.length - 1) {
      setState(() {
        _current++;
        _selected = -1;
        _answered = false;
      });
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final result = await PathProgressController.submitStageQuiz(
      topic: widget.topic,
      path: widget.path,
      stageIndex: widget.stageIndex,
      score: _score,
      total: _questions.length,
      isGuest: widget.isGuest,
    );
    if (!mounted) return;
    setState(() {
      _result = result;
      _submitting = false;
    });
  }

  void _retry() {
    setState(() {
      _current = 0;
      _selected = -1;
      _score = 0;
      _answered = false;
      _result = null;
      _answers.clear();
      _questions = _shuffleAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.path.stages.length;

    return Scaffold(
      backgroundColor: context.bg(_light),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('Quiz Tahap ${widget.stageIndex + 1} dari $total'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.bg(Colors.white),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.line(Color(0xFFE4EFE7))),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.topic.title,
                      style: TextStyle(
                        color: context.fg(Color(0xFF68766D)),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: _progress),
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        backgroundColor: context.bg(Color(0xFFE6EEE8)),
                        color: context.fg(_green),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_result != null)
                      _buildResult(_result!)
                    else
                      ..._buildQuestion(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ soal
  List<Widget> _buildQuestion() {
    final q = _questions[_current];
    final isLastQuestion = _current == _questions.length - 1;

    return [
      Text(
        'Soal ${_current + 1} dari ${_questions.length}',
        style: TextStyle(
          color: context.fg(Colors.black54),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 12),
      Text(
        q.question,
        style: TextStyle(
          color: context.fg(_dark),
          fontSize: 17,
          height: 1.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < q.answers.length; i++) _answerOption(q, i),
      if (_answered && q.hasExplanation) _explanationBox(q),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: (_selected == -1 || _submitting)
              ? null
              : (_answered ? _next : _check),
          style: ElevatedButton.styleFrom(
            backgroundColor: _green,
            foregroundColor: Colors.white,
            disabledBackgroundColor: context.bg(const Color(0xFFE5EAE6)),
            disabledForegroundColor: context.fg(Colors.black38),
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _submitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  _answered
                      ? (isLastQuestion ? 'Lihat Hasil' : 'Soal Berikutnya')
                      : 'Periksa Jawaban',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
      ),
    ];
  }

  Widget _explanationBox(QuizQuestion q) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.bg(const Color(0xFFFFF8E1)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Penjelasan',
            style: TextStyle(
              color: context.fg(const Color(0xFF7A5A12)),
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            q.explanation!.trim(),
            style: TextStyle(
              color: context.fg(const Color(0xFF405247)),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _answerOption(QuizQuestion q, int index) {
    final isSelected = _selected == index;
    final isCorrect = q.correctAnswer == index;

    var border = const Color(0xFFE2E8E4);
    var background = Colors.white;
    var text = const Color(0xFF26352C);

    if (_answered && isCorrect) {
      border = const Color(0xFF16A34A);
      background = const Color(0xFFF0FDF4);
      text = const Color(0xFF166534);
    } else if (_answered && isSelected) {
      border = const Color(0xFFDC2626);
      background = const Color(0xFFFEF2F2);
      text = const Color(0xFF991B1B);
    } else if (isSelected) {
      border = _green;
      background = _light;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _select(index),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: context.bg(background),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.line(border), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? _green : context.bg(Color(0xFFF1F5F2)),
                ),
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : context.fg(Colors.black54),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  q.answers[index],
                  style: TextStyle(
                    color: context.fg(text),
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ),
              if (_answered && isCorrect)
                Icon(
                  Icons.check_circle_rounded,
                  color: context.fg(Color(0xFF16A34A)),
                ),
              if (_answered && isSelected && !isCorrect)
                Icon(
                  Icons.cancel_rounded,
                  color: context.fg(Color(0xFFDC2626)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------- hasil
  Widget _buildResult(StageSubmitResult r) {
    final total = _questions.length;
    final percent = (_score / total * 100).round();
    final perfect = _score == total;
    final stageXpAmount = perfect ? 75 : 50;

    return Column(
      children: [
        Icon(
          r.passed
              ? Icons.emoji_events_rounded
              : Icons.sentiment_neutral_rounded,
          color: r.passed
              ? context.fg(Color(0xFFF59E0B))
              : context.fg(Colors.black45),
          size: 58,
        ),
        const SizedBox(height: 10),
        Text(
          r.topicCompleted
              ? 'Topik Tuntas! \u{1F389}'
              : (r.passed
                    ? 'Lulus Tahap ${widget.stageIndex + 1}!'
                    : 'Belum lulus'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.fg(_dark),
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Skor kamu: $_score dari $total ($percent%)',
          style: TextStyle(
            color: context.fg(Color(0xFF405247)),
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (!r.passed) ...[
          const SizedBox(height: 6),
          Text(
            'Butuh minimal ${(LearningPath.passPercent * 100).round()}% untuk lanjut. '
            'Baca materinya lagi lalu coba kembali.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.fg(Colors.black54),
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
        ],
        if (r.stageXp) _xpChip('+$stageXpAmount XP tahap ini'),
        if (r.topicCompleted && r.topicXp) _xpChip('+ bonus XP topik tuntas'),
        const SizedBox(height: 18),
        if (r.passed && !r.topicCompleted && !_isLastStage)
          _primary(
            'Lanjut ke Materi Tahap ${widget.stageIndex + 2}',
            Icons.arrow_forward_rounded,
            () => Navigator.pop(context, QuizExit.nextStage),
          ),
        if (r.passed && (r.topicCompleted || _isLastStage))
          _primary(
            'Kembali ke Jalur Belajar',
            Icons.flag_rounded,
            () => Navigator.pop(context, QuizExit.backToHub),
          ),
        if (!r.passed)
          _primary(
            'Baca Materi Lagi',
            Icons.menu_book_rounded,
            () => Navigator.pop(context, QuizExit.rereadMateri),
          ),
        if (_answers.any((a) => !a.isCorrect)) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openReview,
              icon: const Icon(Icons.fact_check_outlined),
              label: Text(
                'Tinjau jawaban salah (${_answers.where((a) => !a.isCorrect).length})',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.fg(_green),
                side: const BorderSide(color: _green),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _retry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(
              r.passed ? 'Ulangi untuk skor lebih baik' : 'Ulangi Quiz',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.fg(_green),
              side: const BorderSide(color: _green),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openReview() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizReviewPage(
          items: [
            for (final a in _answers)
              if (!a.isCorrect) a,
          ],
          title: 'Tinjau Quiz Tahap ${widget.stageIndex + 1}',
        ),
      ),
    );
  }

  Widget _xpChip(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: context.bg(Color(0xFFFFF8E1)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: context.fg(Color(0xFF7A5A12)),
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _primary(String label, IconData icon, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        style: FilledButton.styleFrom(
          backgroundColor: _green,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

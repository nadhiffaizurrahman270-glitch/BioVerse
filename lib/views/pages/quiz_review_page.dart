import 'package:flutter/material.dart';

import '../../models/quiz_question.dart';
import '../../theme/bio_theme.dart';

/// Satu soal yang sudah dijawab (urutan pilihan = urutan yang tampil ke pengguna).
class AnsweredQuestion {
  const AnsweredQuestion({required this.question, required this.selectedIndex});

  final QuizQuestion question;
  final int selectedIndex;

  bool get isCorrect => question.isCorrectAnswer(selectedIndex);

  String get selectedText =>
      (selectedIndex >= 0 && selectedIndex < question.answers.length)
      ? question.answers[selectedIndex]
      : '';
}

/// Daftar soal yang salah: jawabanmu, jawaban yang benar, dan penjelasannya.
class QuizReviewPage extends StatelessWidget {
  const QuizReviewPage({
    super.key,
    required this.items,
    this.title = 'Tinjau Jawaban',
  });

  final List<AnsweredQuestion> items;
  final String title;

  static const Color _green = Color(0xFF166534);
  static const Color _dark = Color(0xFF12372A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF0FDF4)),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(title),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.bg(Color(0xFFFFF8E1)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: context.fg(Color(0xFFB7791F)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${items.length} jawaban perlu diperbaiki. '
                        'Pelajari jawaban yang benar lalu coba quiz lagi.',
                        style: TextStyle(
                          color: context.fg(Color(0xFF7A5A12)),
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < items.length; i++) ...[
                _ReviewCard(number: i + 1, item: items[i]),
                const SizedBox(height: 12),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Selesai',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.number, required this.item});

  final int number;
  final AnsweredQuestion item;

  @override
  Widget build(BuildContext context) {
    final q = item.question;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.line(Color(0xFFE4EFE7))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Soal $number',
            style: TextStyle(
              color: context.fg(Colors.black45),
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            q.question,
            style: TextStyle(
              color: context.fg(QuizReviewPage._dark),
              fontSize: 16,
              height: 1.45,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _line(
            context,
            icon: Icons.cancel_rounded,
            color: const Color(0xFFDC2626),
            background: const Color(0xFFFEF2F2),
            label: 'Jawabanmu',
            text: item.selectedText,
          ),
          const SizedBox(height: 8),
          _line(
            context,
            icon: Icons.check_circle_rounded,
            color: const Color(0xFF16A34A),
            background: const Color(0xFFF0FDF4),
            label: 'Jawaban benar',
            text: q.correctText,
          ),
          if (q.hasExplanation) ...[
            const SizedBox(height: 12),
            Text(
              'Penjelasan',
              style: TextStyle(
                color: context.fg(QuizReviewPage._green),
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              q.explanation!.trim(),
              style: TextStyle(
                color: context.fg(Color(0xFF3B4A41)),
                fontSize: 14,
                height: 1.55,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _line(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required Color background,
    required String label,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.bg(background),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: context.fg(color),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(fontSize: 14, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

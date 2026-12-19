import 'package:flutter/material.dart';

import '../../controllers/last_page_controller.dart';
import '../../controllers/path_progress_controller.dart';
import '../../models/biology_topic.dart';
import '../../models/learning_path.dart';
import '../../models/question_bank.dart';
import '../../models/quiz_question.dart';
import '../../services/api_service.dart';
import '../widgets/bio_logo.dart';
import '../widgets/display_settings.dart';
import '../widgets/motion.dart';
import '../widgets/topic_icon.dart';
import 'login_page.dart';
import 'stage_quiz_page.dart';
import 'stage_reader_page.dart';
import 'topic_detail_page.dart';
import '../../theme/bio_theme.dart';

/// Jalur belajar sebuah topik:
/// Materi 1 -> Quiz 1 -> Materi 2 -> Quiz 2 -> ... -> Topik tuntas.
/// Tahap berikutnya terbuka setelah kuis tahap sebelumnya LULUS.
class LearningPathPage extends StatefulWidget {
  const LearningPathPage({
    super.key,
    required this.topic,
    this.isGuest = false,
    this.restoreStage,
    this.restoreQuiz = false,
    this.resumeStage,
  });

  final BiologyTopic topic;
  final bool isGuest;
  // dipakai pas restore: tahap & kuis yang terakhir kebuka
  final int? restoreStage;
  final bool restoreQuiz;

  /// Langsung buka materi tahap ini (dari kartu "Lanjutkan membaca").
  final int? resumeStage;

  @override
  State<LearningPathPage> createState() => _LearningPathPageState();
}

class _LearningPathPageState extends State<LearningPathPage> {
  static const Color _green = Color(0xFF166534);
  static const Color _dark = Color(0xFF12372A);

  LearningPath? _path;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await PathProgressController.init();

    // Urutan sumber soal sama seperti sebelumnya: server -> bank cadangan.
    var questions = <QuizQuestion>[];
    try {
      questions = await ApiService().fetchQuestions(widget.topic.id);
    } catch (_) {}
    if (questions.isEmpty) {
      questions = QuestionBank.fallbackFor(widget.topic.title);
    }

    if (!mounted) return;
    setState(() {
      _path = LearningPath.build(topic: widget.topic, questions: questions);
      _loading = false;
    });
    _restoreStep();
  }

  // Membuka tahap otomatis: dari kartu "Lanjutkan membaca" di Beranda
  // (resumeStage), atau setelah refresh halaman (restoreStage / restoreQuiz).
  void _restoreStep() {
    final path = _path;
    if (path == null) return;
    PathProgressController.rememberStageCount(
      widget.topic.title,
      path.stages.length,
    );

    final stage = widget.resumeStage ?? widget.restoreStage;
    if (stage == null || stage < 0 || stage >= path.stages.length) return;
    final quiz = widget.resumeStage == null &&
        widget.restoreQuiz &&
        path.stages[stage].hasQuiz;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (quiz) {
        _openQuiz(stage);
      } else {
        _openMateri(stage);
      }
    });
  }

  // ------------------------------------------------------------ navigasi
  Future<void> _openMateri(int stageIndex) async {
    final path = _path!;
    LastPageController.setStage(stageIndex);
    final finished = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StageReaderPage(
          topic: widget.topic,
          path: path,
          stageIndex: stageIndex,
        ),
      ),
    );
    LastPageController.setStage(null);
    if (finished != true || !mounted) return;

    if (path.stages[stageIndex].hasQuiz) {
      await _openQuiz(stageIndex);
    } else {
      final done = await PathProgressController.finishReadOnlyStage(
        topic: widget.topic,
        path: path,
      );
      if (done && mounted) _snack('Topik tuntas! \u{1F389}');
    }
  }

  Future<void> _openQuiz(int stageIndex) async {
    final path = _path!;
    LastPageController.setStage(stageIndex, quiz: true);
    final exit = await Navigator.push<QuizExit>(
      context,
      MaterialPageRoute(
        builder: (_) => StageQuizPage(
          topic: widget.topic,
          path: path,
          stageIndex: stageIndex,
          isGuest: widget.isGuest,
        ),
      ),
    );
    LastPageController.setStage(null);
    if (!mounted) return;
    if (exit == QuizExit.nextStage && stageIndex + 1 < path.stages.length) {
      await _openMateri(stageIndex + 1);
    } else if (exit == QuizExit.rereadMateri) {
      await _openMateri(stageIndex);
    }
  }

  /// Tombol "Mulai / Lanjutkan": langsung ke langkah berikutnya.
  void _continue(List<StageStatus> statuses) {
    final current = LearningPath.currentStage(statuses);
    if (current == -1) {
      _snack('Topik ini sudah tuntas. Kamu bisa mengulang tahap mana pun.');
      return;
    }
    if (statuses[current].materi != NodeState.done) {
      _openMateri(current);
    } else {
      _openQuiz(current);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ));
  }

  // --------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF0FDF4)),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(widget.topic.title),
        actions: [
          IconButton(
            tooltip: 'Tampilan',
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: () => showDisplaySettings(context),
          ),
        ],
      ),
      body: _loading || _path == null
          ? const BioLoadingView(label: 'Menyiapkan jalur belajar...')
          : ValueListenableBuilder<int>(
              valueListenable: PathProgressController.changes,
              builder: (context, _, _) => _buildContent(_path!),
            ),
    );
  }

  Widget _buildContent(LearningPath path) {
    final title = widget.topic.title;
    final read = PathProgressController.readStages(title);
    final results = PathProgressController.results(title);
    final statuses = path.evaluate(read: read, results: results);

    final doneStages = statuses.where((s) => s.isComplete).length;
    final finished = LearningPath.isFinished(statuses);

    final items = <Widget>[];
    for (final stage in path.stages) {
      final status = statuses[stage.index];
      final record = results[stage.index];

      items.add(_TimelineItem(
        icon: Icons.menu_book_rounded,
        title: 'Materi ${stage.index + 1}: ${stage.title}',
        subtitle: [
          if (stage.units.length > 1) stage.outline,
          '\u00b1${stage.readMinutes} menit baca',
        ].join('\n'),
        state: status.materi,
        onTap: () => status.materi == NodeState.locked
            ? _snack('Selesaikan Quiz Tahap ${stage.index} dulu untuk membuka materi ini.')
            : _openMateri(stage.index),
      ));

      if (stage.hasQuiz) {
        final passed = status.quiz == NodeState.done;
        items.add(_TimelineItem(
          icon: Icons.quiz_rounded,
          title: 'Quiz Tahap ${stage.index + 1}',
          subtitle: record == null
              ? '${stage.questions.length} soal \u2022 lulus minimal ${(LearningPath.passPercent * 100).round()}%'
              : (passed
                  ? 'Lulus \u2022 skor terbaik ${record.score}/${record.total}'
                  : 'Skor terbaik ${record.score}/${record.total} \u2022 belum lulus, coba lagi'),
          state: status.quiz,
          accent: const Color(0xFF7C3AED),
          onTap: () => status.quiz == NodeState.locked
              ? _snack('Baca Materi ${stage.index + 1} sampai selesai dulu.')
              : _openQuiz(stage.index),
        ));
      }
    }

    var totalScore = 0;
    var totalQuestions = 0;
    for (final r in results.values) {
      totalScore += r.score;
      totalQuestions += r.total;
    }
    items.add(_TimelineItem(
      icon: Icons.emoji_events_rounded,
      title: 'Topik Tuntas',
      subtitle: finished
          ? 'Selamat! Skor total $totalScore/$totalQuestions'
          : 'Selesaikan semua tahap untuk menuntaskan topik',
      state: finished ? NodeState.done : NodeState.locked,
      accent: const Color(0xFFF59E0B),
      isLast: true,
      onTap: () => finished
          ? _snack('Topik ini sudah tuntas \u{1F389}')
          : _snack('Selesaikan semua tahap untuk menuntaskan topik.'),
    ));

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Reveal(
              child: _Header(
                topic: widget.topic,
                doneStages: doneStages,
                totalStages: path.stages.length,
                finished: finished,
                started: read.isNotEmpty || results.isNotEmpty,
                onContinue: () => _continue(statuses),
              ),
            ),
            if (widget.isGuest) ...[
              const SizedBox(height: 12),
              _GuestBanner(
                onSignIn: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'Jalur Belajar',
              style: TextStyle(color: context.fg(_dark), fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 2),
            Text(
              'Selesaikan quiz tiap tahap untuk membuka materi berikutnya.',
              style: TextStyle(color: context.fg(Color(0xFF68766D)), fontSize: 13),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < items.length; i++)
              Reveal(
                delay: Duration(milliseconds: 40 * (i % 6)),
                offsetY: 14,
                child: items[i],
              ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TopicDetailPage(
                    topic: widget.topic,
                    isGuest: widget.isGuest,
                    showQuiz: false,
                  ),
                ),
              ),
              icon: const Icon(Icons.article_outlined),
              label: const Text('Baca materi lengkap (bebas)'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.fg(_green),
                side: const BorderSide(color: _green),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// KOMPONEN
// ======================================================================
class _Header extends StatelessWidget {
  const _Header({
    required this.topic,
    required this.doneStages,
    required this.totalStages,
    required this.finished,
    required this.started,
    required this.onContinue,
  });

  final BiologyTopic topic;
  final int doneStages;
  final int totalStages;
  final bool finished;
  final bool started;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final visual = topicVisual(topic);
    final progress = totalStages == 0 ? 0.0 : doneStages / totalStages;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12372A), Color(0xFF166534)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(visual.icon, color: visual.color, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${topic.category} \u2022 ${topic.level}',
                      style: const TextStyle(color: Color(0xFFCDE8D6), fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progress),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: context.bg(Colors.white.withValues(alpha: 0.2)),
                color: const Color(0xFFB4F25A),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            finished
                ? 'Semua tahap selesai \u{1F389}'
                : '$doneStages dari $totalStages tahap selesai',
            style: const TextStyle(color: Color(0xFFCDE8D6), fontSize: 13),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: Pressable(
              child: FilledButton.icon(
                onPressed: onContinue,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB4F25A),
                  foregroundColor: const Color(0xFF0B3D1F),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: Icon(finished ? Icons.replay_rounded : Icons.play_arrow_rounded),
                label: Text(
                  finished ? 'Ulangi dari tahap yang kamu mau' : (started ? 'Lanjutkan' : 'Mulai Belajar'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestBanner extends StatelessWidget {
  const _GuestBanner({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.bg(Color(0xFFFFF8E1)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: context.fg(Color(0xFFB7791F)), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Progresmu hanya tersimpan di perangkat ini. Masuk agar tersimpan di akun.',
              style: TextStyle(fontSize: 12.5, height: 1.35, color: context.fg(Color(0xFF7A5A12))),
            ),
          ),
          TextButton(onPressed: onSignIn, child: const Text('Masuk')),
        ],
      ),
    );
  }
}

/// Satu simpul pada jalur: lingkaran status + garis penghubung + kartu.
class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.state,
    required this.onTap,
    this.accent = const Color(0xFF16804A),
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final NodeState state;
  final VoidCallback onTap;
  final Color accent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final locked = state == NodeState.locked;
    final done = state == NodeState.done;

    final circleColor = done
        ? const Color(0xFF16A34A)
        : (locked ? const Color(0xFFE5EAE6) : Colors.white);
    final borderColor = done
        ? const Color(0xFF16A34A)
        : (locked ? const Color(0xFFE5EAE6) : accent);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 46,
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.bg(circleColor),
                    border: Border.all(color: context.line(borderColor), width: 2.2),
                  ),
                  child: Icon(
                    done ? Icons.check_rounded : (locked ? Icons.lock_rounded : icon),
                    size: 20,
                    color: done
                        ? Colors.white
                        : (locked ? context.fg(Colors.black38) : context.fg(accent)),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: done ? const Color(0xFF16A34A) : context.bg(Color(0xFFDCE6DF)),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: Pressable(
                hoverScale: 1.01,
                pressScale: 0.98,
                hoverLift: 2,
                child: Material(
                  color: locked ? context.bg(Color(0xFFF5F7F5)) : context.bg(Colors.white),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onTap,
                    child: Ink(
                      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: state == NodeState.available
                              ? accent.withValues(alpha: 0.6)
                              : context.line(Color(0xFFE3ECE5)),
                          width: state == NodeState.available ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: locked ? context.fg(Colors.black45) : context.fg(Color(0xFF12372A)),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  subtitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: locked ? context.fg(Colors.black38) : context.fg(Color(0xFF68766D)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StateChip(state: state, accent: accent),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StateChip extends StatelessWidget {
  const _StateChip({required this.state, required this.accent});

  final NodeState state;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case NodeState.done:
        return Icon(Icons.replay_rounded, color: context.fg(Color(0xFF16A34A)), size: 20);
      case NodeState.available:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Mulai',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
          ),
        );
      case NodeState.locked:
        return const SizedBox.shrink();
    }
  }
}

import 'package:flutter/material.dart';
import '../widgets/bio_logo.dart';
import '../widgets/learning_chart.dart';
import 'package:flutter_projek_1/controllers/learning_stats_controller.dart';
import 'package:flutter_projek_1/controllers/progress_controller.dart';
import 'package:flutter_projek_1/models/quiz_progress.dart';
import '../widgets/leaderboard_preview_card.dart';
import '../../theme/bio_theme.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  static const Color darkGreen = Color(0xFF12372A);
  static const Color green = Color(0xFF16804A);

  Map<String, QuizProgress> _userProgress = {};
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadProgressData();
  }

  Future<void> _loadProgressData() async {
    await ProgressController.init();
    final data = ProgressController.getAllProgress();
    if (mounted) {
      setState(() {
        _userProgress = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Refresh otomatis setiap kali kuis selesai / XP berubah.
    return AnimatedBuilder(
      animation: Listenable.merge([
        ProgressController.changes,
        LearningStatsController.changes,
      ]),
      builder: (context, _) => _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final stats = LearningStatsController.stats;
    _userProgress = ProgressController.getAllProgress();

    final filteredProgress = _userProgress.entries.where((entry) {
      return entry.key.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF8FBF8)),
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Text(
          'Progres Belajar',
          style: TextStyle(color: context.fg(darkGreen), fontWeight: FontWeight.w800),
        ),
        backgroundColor: context.bg(Colors.white),
        foregroundColor: context.fg(darkGreen),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          // KONTEN UTAMA
          Expanded(
            child: _isLoading
                ? const BioLoadingView(label: 'Memuat progres...')
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // STATISTIK KUIS
                        Row(
                          children: [
                            Expanded(
                              child: _statBox(
                                icon: Icons.stars_rounded,
                                color: const Color(0xFFFFC36A),
                                value: '${stats.totalXp} XP',
                                label: 'Total XP',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _statBox(
                                icon: Icons.local_fire_department_rounded,
                                color: const Color(0xFFFF6B6B),
                                value: '${stats.streak} Hari',
                                label: 'Streak Belajar',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _statBox(
                                icon: Icons.check_circle_rounded,
                                color: green,
                                value: '${stats.completedQuizzes}',
                                label: 'Kuis Selesai',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // GRAFIK AKTIVITAS 7 HARI (data nyata)
                        const LearningChart(),
                        const SizedBox(height: 14),

                        const LeaderboardPreviewCard(),
                        const SizedBox(height: 14),

                        // HEADER RIWAYAT & SEARCH BAR
                        Text(
                          'Riwayat Pembelajaran',
                          style: TextStyle(
                            color: context.fg(darkGreen),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: context.bg(Colors.white),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: context.line(Color(0xFFE3ECE5))),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.search_rounded,
                                  color: context.fg(Color(0xFF68766D)), size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  keyboardType: TextInputType.text,
                                  textInputAction: TextInputAction.search,
                                  onChanged: (val) =>
                                      setState(() => _searchQuery = val),
                                  decoration: const InputDecoration(
                                    hintText: 'Cari riwayat kuis...',
                                    hintStyle: TextStyle(
                                        color: Color(0xFF9EAFA4), fontSize: 13),
                                    border: InputBorder.none,
                                    isCollapsed: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // DAFTAR RIWAYAT
                        if (filteredProgress.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                vertical: 40, horizontal: 16),
                            decoration: BoxDecoration(
                              color: context.bg(Colors.white),
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: context.line(Color(0xFFE3ECE5))),
                            ),
                            child: Column(
                              children: [
                                Icon(Icons.history_edu_rounded,
                                    size: 40, color: context.fg(Colors.grey)),
                                const SizedBox(height: 12),
                                Text(
                                  _searchQuery.isNotEmpty
                                      ? 'Riwayat kuis tidak ditemukan.'
                                      : 'Belum ada materi yang kamu kerjakan.',
                                  style: TextStyle(
                                      color: context.fg(Colors.black54), fontSize: 14),
                                ),
                              ],
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filteredProgress.length,
                            itemBuilder: (context, index) {
                              final entry = filteredProgress[index];
                              final topicTitle = entry.key;
                              final prog = entry.value;
                              final isDone = prog.score == prog.totalQuestions;

                              return _progressItem(
                                title: topicTitle,
                                percent: prog.percentage,
                                scoreText:
                                    'Skor Kuis: ${prog.score}/${prog.totalQuestions}',
                                isCompleted: isDone,
                              );
                            },
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statBox({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.line(Color(0xFFE3ECE5))),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: context.fg(darkGreen),
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.fg(Color(0xFF68766D)), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _progressItem({
    required String title,
    required double percent,
    required String scoreText,
    required bool isCompleted,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.line(Color(0xFFE3ECE5))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.fg(darkGreen),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (isCompleted)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.bg(Color(0xFFE8F5EC)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Selesai',
                    style: TextStyle(
                      color: context.fg(green),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            scoreText,
            style: TextStyle(color: context.fg(Color(0xFF68766D)), fontSize: 12),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 6,
              backgroundColor: context.bg(Color(0xFFEEF4F0)),
              valueColor: AlwaysStoppedAnimation<Color>(
                isCompleted ? green : const Color(0xFF22C55E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
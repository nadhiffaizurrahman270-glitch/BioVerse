import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/learning_stats_controller.dart';
import '../../models/leaderboard_entry.dart';
import '../../services/auth_service.dart';
import '../../services/leaderboard_service.dart';
import '../pages/leaderboard_page.dart';
import 'motion.dart';
import '../../theme/bio_theme.dart';

/// Kartu ringkas "Papan Peringkat" (dipasang di tab Progres).
/// Menampilkan peringkat pengguna dan membuka [LeaderboardPage] saat diketuk.
class LeaderboardPreviewCard extends StatefulWidget {
  const LeaderboardPreviewCard({super.key});

  @override
  State<LeaderboardPreviewCard> createState() => _LeaderboardPreviewCardState();
}

class _LeaderboardPreviewCardState extends State<LeaderboardPreviewCard> {
  final LeaderboardService _service = LeaderboardService();

  MyRank? _me;
  bool _loggedIn = false;
  bool _loading = true;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
    // Setelah kuis selesai, skor dikirim ke server; tunggu sebentar lalu segarkan.
    LearningStatsController.changes.addListener(_onStatsChanged);
  }

  @override
  void dispose() {
    LearningStatsController.changes.removeListener(_onStatsChanged);
    _debounce?.cancel();
    super.dispose();
  }

  void _onStatsChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), _load);
  }

  Future<void> _load() async {
    final loggedIn = await AuthService.isLoggedIn();
    final me = loggedIn ? await _service.fetchMyRank() : null;
    if (!mounted) return;
    setState(() {
      _loggedIn = loggedIn;
      _me = me;
      _loading = false;
    });
  }

  String get _subtitle {
    if (_loading) return 'Memuat peringkat...';
    if (!_loggedIn) return 'Masuk untuk melihat peringkatmu';
    final me = _me;
    if (me?.rank != null) {
      return 'Kamu di peringkat #${me!.rank} dari ${me.totalPlayers} pemain '
          '• ${me.totalScore} poin';
    }
    return 'Selesaikan kuis untuk masuk peringkat';
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      hoverScale: 1.015,
      pressScale: 0.98,
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LeaderboardPage()),
        );
        _load();
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF12372A), Color(0xFF166534)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: context.bg(Colors.white.withValues(alpha: 0.14)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: Color(0xFFFFC857),
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Papan Peringkat',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFCDE8D6), fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/user_controller.dart';
import '../../models/leaderboard_entry.dart';
import '../../services/api_service.dart' show ApiException;
import '../../services/auth_service.dart';
import '../../services/leaderboard_service.dart';
import '../widgets/bio_avatar.dart';
import '../widgets/bio_logo.dart';
import '../widgets/motion.dart';
import 'login_page.dart';
import '../../theme/bio_theme.dart';

/// Papan peringkat: podium 3 teratas, daftar pemain, dan bar "peringkat kamu".
class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  static const Color _green = Color(0xFF16804A);
  static const Color _dark = Color(0xFF12372A);

  final LeaderboardService _service = LeaderboardService();

  LeaderboardPeriod _period = LeaderboardPeriod.all;
  List<LeaderboardEntry> _entries = const [];
  MyRank? _me;
  bool _loggedIn = false;
  bool _loading = true;
  String? _error;
  int _requestId = 0; // abaikan respons lama bila periode diganti cepat

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });

    final loggedIn = await AuthService.isLoggedIn();
    try {
      final topFuture = _service.fetchTop(period: _period);
      final meFuture = loggedIn
          ? _service.fetchMyRank(period: _period)
          : Future<MyRank?>.value(null);
      final top = await topFuture;
      final me = await meFuture;

      if (!mounted || id != _requestId) return;
      setState(() {
        _entries = top;
        _me = me;
        _loggedIn = loggedIn;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = e.message;
        _loggedIn = loggedIn;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = context.watch<UserController>();
    final myId = users.profile?.id;

    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF4F8F5)),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emoji_events_rounded, color: context.fg(Color(0xFFF59E0B))),
            SizedBox(width: 8),
            Text(
              'Peringkat',
              style: TextStyle(fontWeight: FontWeight.w800, color: context.fg(_dark)),
            ),
          ],
        ),
        backgroundColor: context.bg(Colors.white),
        foregroundColor: context.fg(_dark),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: context.fg(_green),
        onRefresh: _load,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: _buildChildren(myId, users),
            ),
          ),
        ),
      ),
      bottomNavigationBar: (_loading && _entries.isEmpty)
          ? null
          : _MyRankBar(
              loggedIn: _loggedIn,
              me: _me,
              onLogin: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              ),
            ),
    );
  }

  List<Widget> _buildChildren(int? myId, UserController users) {
    final children = <Widget>[
      SegmentedButton<LeaderboardPeriod>(
        showSelectedIcon: false,
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : context.fg(_dark),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? _green : context.bg(Colors.white),
          ),
        ),
        segments: [
          for (final p in LeaderboardPeriod.values)
            ButtonSegment(value: p, label: Text(p.label)),
        ],
        selected: {_period},
        onSelectionChanged: (s) {
          setState(() => _period = s.first);
          _load();
        },
      ),
      const SizedBox(height: 16),
    ];

    if (_loading && _entries.isEmpty) {
      children.add(const Padding(
        padding: EdgeInsets.only(top: 80),
        child: BioLoadingView(label: 'Memuat peringkat...'),
      ));
      return children;
    }

    if (_error != null && _entries.isEmpty) {
      children.add(_InfoBox(
        icon: Icons.cloud_off_rounded,
        title: 'Peringkat belum bisa dimuat',
        message: _error!,
        actionLabel: 'Coba lagi',
        onAction: _load,
      ));
      return children;
    }

    if (_entries.isEmpty) {
      children.add(const _InfoBox(
        icon: Icons.emoji_events_outlined,
        title: 'Belum ada peringkat',
        message: 'Jadilah yang pertama! Selesaikan sebuah kuis untuk masuk '
            'papan peringkat.',
      ));
      return children;
    }

    final top = _entries.take(3).toList();
    children
      ..add(_Podium(top: top, myId: myId, myPhoto: users.customPhoto))
      ..add(const SizedBox(height: 14))
      ..add(const _RulesNote())
      ..add(const SizedBox(height: 10));

    final rest = _entries.skip(3).toList();
    for (var i = 0; i < rest.length; i++) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Reveal(
            delay: Duration(milliseconds: 30 * (i % 8)),
            offsetY: 14,
            child: _RankRow(
              entry: rest[i],
              isMe: rest[i].userId == myId,
              myPhoto: users.customPhoto,
            ),
          ),
        ),
      );
    }
    return children;
  }
}

// ======================================================================
// PODIUM
// ======================================================================
const _gold = Color(0xFFFFB300);
const _silver = Color(0xFF9FB1BC);
const _bronze = Color(0xFFCD7F32);

class _Podium extends StatelessWidget {
  const _Podium({required this.top, required this.myId, required this.myPhoto});

  final List<LeaderboardEntry> top;
  final int? myId;
  final Uint8List? myPhoto;

  @override
  Widget build(BuildContext context) {
    // urutan tampil: peringkat 2 - 1 - 3
    final order = <int>[if (top.length > 1) 1, 0, if (top.length > 2) 2];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final index in order)
          Expanded(
            child: _PodiumSpot(
              entry: top[index],
              place: index + 1,
              isMe: top[index].userId == myId,
              photo: top[index].userId == myId ? myPhoto : null,
            ),
          ),
      ],
    );
  }
}

class _PodiumSpot extends StatelessWidget {
  const _PodiumSpot({
    required this.entry,
    required this.place,
    required this.isMe,
    required this.photo,
  });

  final LeaderboardEntry entry;
  final int place;
  final bool isMe;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    final first = place == 1;
    final color = place == 1 ? _gold : (place == 2 ? _silver : _bronze);
    final pedestal = place == 1 ? 96.0 : (place == 2 ? 72.0 : 56.0);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 650 + place * 120),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (first)
              const Icon(Icons.workspace_premium_rounded, color: _gold, size: 30)
            else
              const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              child: BioVerseAvatar(
                avatarIndex: entry.avatarIndex,
                radius: first ? 34 : 28,
                photoBytes: photo,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                isMe ? '${entry.name} (Kamu)' : entry.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: isMe ? context.fg(Color(0xFF0B5A32)) : context.fg(Color(0xFF12372A)),
                ),
              ),
            ),
            Text(
              '${entry.totalScore} poin',
              style: TextStyle(fontSize: 12, color: context.fg(Color(0xFF68766D))),
            ),
            const SizedBox(height: 6),
            Container(
              height: pedestal * t,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color, color.withValues(alpha: 0.65)],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: pedestal * t > 30
                  ? Text(
                      '${entry.rank}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// DAFTAR
// ======================================================================
class _RankRow extends StatelessWidget {
  const _RankRow({required this.entry, required this.isMe, required this.myPhoto});

  final LeaderboardEntry entry;
  final bool isMe;
  final Uint8List? myPhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isMe ? context.bg(Color(0xFFE8F8EC)) : context.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMe ? const Color(0xFF16804A) : context.line(Color(0xFFE3ECE5)),
          width: isMe ? 1.6 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: context.fg(Color(0xFF68766D)),
              ),
            ),
          ),
          BioVerseAvatar(
            avatarIndex: entry.avatarIndex,
            radius: 20,
            photoBytes: isMe ? myPhoto : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: context.fg(Color(0xFF12372A)),
                        ),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16804A),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Kamu',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.quizzesDone} kuis selesai',
                  style: TextStyle(fontSize: 11.5, color: context.fg(Color(0xFF68766D))),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry.totalScore}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: context.fg(Color(0xFF16804A)),
                ),
              ),
              Text('poin', style: TextStyle(fontSize: 10.5, color: context.fg(Color(0xFF68766D)))),
            ],
          ),
        ],
      ),
    );
  }
}

class _RulesNote extends StatelessWidget {
  const _RulesNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.bg(Color(0xFFFFF8E1)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: context.fg(Color(0xFFB7791F))),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Poin = skor terbaik dari setiap kuis (maks. 100 per kuis). '
              'Mengulang kuis yang sama tidak menumpuk poin.',
              style: TextStyle(fontSize: 12, height: 1.4, color: context.fg(Color(0xFF7A5A12))),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.line(Color(0xFFE3ECE5))),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: context.fg(Color(0xFF16804A))),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.fg(Colors.black54), fontSize: 13.5),
          ),
          if (onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel ?? 'Coba lagi'),
            ),
          ],
        ],
      ),
    );
  }
}

// ======================================================================
// BAR "PERINGKAT KAMU"
// ======================================================================
class _MyRankBar extends StatelessWidget {
  const _MyRankBar({
    required this.loggedIn,
    required this.me,
    required this.onLogin,
  });

  final bool loggedIn;
  final MyRank? me;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (!loggedIn) {
      content = Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: context.fg(Color(0xFF16804A))),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Masuk untuk ikut papan peringkat.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          FilledButton(
            onPressed: onLogin,
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16804A)),
            child: const Text('Masuk'),
          ),
        ],
      );
    } else if (me?.rank != null) {
      content = Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF16804A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '#${me!.rank}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Peringkat kamu',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  'dari ${me!.totalPlayers} pemain • ${me!.quizzesDone} kuis',
                  style: TextStyle(fontSize: 12, color: context.fg(Color(0xFF68766D))),
                ),
              ],
            ),
          ),
          Text(
            '${me!.totalScore} poin',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 17,
              color: context.fg(Color(0xFF16804A)),
            ),
          ),
        ],
      );
    } else {
      content = Row(
        children: [
          Icon(Icons.flag_rounded, color: context.fg(Color(0xFF16804A))),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Kamu belum punya poin. Selesaikan kuis untuk masuk peringkat!',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: content,
        ),
      ),
    );
  }
}

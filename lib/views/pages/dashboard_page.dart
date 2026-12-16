import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../controllers/bookmark_controller.dart';
import '../../controllers/learning_stats_controller.dart';
import '../../controllers/display_controller.dart';
import '../../controllers/progress_controller.dart';
import '../../controllers/reading_controller.dart';
import '../../controllers/topic_controller.dart';
import '../../controllers/user_controller.dart';
import '../../models/biology_topic.dart';
import '../widgets/bio_avatar.dart';
import '../widgets/bio_logo.dart';
import '../widgets/motion.dart';
import '../widgets/cell_background.dart';
import '../widgets/topic_icon.dart';
import 'app_shell.dart';
import 'learning_path_page.dart';
import '../../theme/bio_theme.dart';
import 'topic_detail_page.dart';
export '../widgets/bio_avatar.dart' show BioVerseAvatar;

/// Tab "Beranda": sapaan, statistik belajar, dan daftar materi.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  static const Color primaryColor = Color(0xFF166534);
  static const Color darkColor = Color(0xFF12372A);

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserController>();

    return Scaffold(
      backgroundColor: const Color(0xFF052E16),
      body: Stack(
        children: [
          const Positioned.fill(child: CellBackground()),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final compact = width < 600;
                final hPad = compact ? 16.0 : (width < 1000 ? 32.0 : 56.0);

                return RefreshIndicator(
                  color: context.fg(DashboardPage.primaryColor),
                  onRefresh: () => context.read<TopicController>().fetchTopics(),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    child: SmoothScroll(
                      controller: _scroll,
                      child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _TopBar(user: user, compact: compact),
                              SizedBox(height: compact ? 14 : 22),
                              Reveal(child: _Hero(user: user, width: width)),
                              SizedBox(height: compact ? 18 : 28),
                              Reveal(delay: const Duration(milliseconds: 90), child: _Stats(compact: compact)),
                              SizedBox(height: compact ? 22 : 34),
                              const _ContinueReading(),
                              _TopicSections(width: width - hPad * 2),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// LANJUTKAN MEMBACA
// ======================================================================
class _ContinueReading extends StatelessWidget {
  const _ContinueReading();

  @override
  Widget build(BuildContext context) {
    final topics = context.watch<TopicController>().topics;

    return ValueListenableBuilder<int>(
      valueListenable: ReadingController.changes,
      builder: (context, _, _) {
        for (final key in ReadingController.unfinishedTitles()) {
          final parts = key.split('|');
          final title = parts.first;
          final stage = parts.length > 1 ? int.tryParse(parts[1]) : null;
          final matches = topics.where((t) => t.title == title);
          if (matches.isEmpty) continue;
          final topic = matches.first;
          final mark = ReadingController.get(key)!;
          final visual = topicVisual(topic);

          return Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Material(
              color: context.bg(Colors.white),
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => stage == null
                      ? TopicDetailPage(topic: topic, showQuiz: false)
                      : LearningPathPage(topic: topic),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(visual.icon,
                          color: context.fg(visual.color), size: 34),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stage == null
                                  ? 'Lanjutkan membaca • ${mark.percent}%'
                                  : 'Lanjutkan Materi ${stage + 1} • ${mark.percent}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: context.fg(DashboardPage.primaryColor),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              topic.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: context.fg(DashboardPage.darkColor),
                              ),
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: mark.progress,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(6),
                              color: context.fg(DashboardPage.primaryColor),
                              backgroundColor:
                                  context.bg(const Color(0xFFE8F5EC)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right_rounded,
                          color: context.fg(DashboardPage.primaryColor)),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

// ======================================================================
// TOP BAR
// ======================================================================
class _TopBar extends StatelessWidget {
  const _TopBar({required this.user, required this.compact});

  final UserController user;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.bg(Colors.white.withValues(alpha: 0.95)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const BioLogo(size: 38),
          const SizedBox(width: 10),
          Text(
            'BioVerse',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: context.fg(DashboardPage.darkColor),
            ),
          ),
          const Spacer(),
          // Tombol cepat: bulan = ke mode gelap, matahari = ke mode terang.
          IconButton(
            tooltip: context.isDark ? 'Mode terang' : 'Mode gelap',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              context.isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              color: context.fg(DashboardPage.darkColor),
            ),
            onPressed: () => DisplayController.setThemeMode(
              context.isDark ? ThemeMode.light : ThemeMode.dark,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: () => AppShell.goToTab(context, AppShell.tabProfile),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BioVerseAvatar(
                    avatarIndex: user.avatarIndex,
                    photoBytes: user.customPhoto,
                    radius: 16,
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: context.fg(DashboardPage.darkColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// HERO
// ======================================================================
class _Hero extends StatelessWidget {
  const _Hero({required this.user, required this.width});

  final UserController user;
  final double width;

  @override
  Widget build(BuildContext context) {
    final stacked = width < 900;
    final compact = width < 600;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: DashboardPage.primaryColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome, color: context.fg(DashboardPage.primaryColor), size: 15),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'BIOLOGY LEARNING PLATFORM',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.fg(DashboardPage.primaryColor),
                    fontSize: compact ? 10 : 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Hi, ${user.displayName}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: compact ? 26 : 38,
            fontWeight: FontWeight.bold,
            color: context.fg(DashboardPage.darkColor),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Jelajahi dunia biologi yang memukau melalui pembelajaran interaktif, '
          'eksplorasi visual, dan eksperimen yang menarik.',
          style: TextStyle(
            fontSize: compact ? 13 : 16,
            color: context.fg(Colors.black87),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => AppShell.goToTab(context, AppShell.tabLearn),
              style: FilledButton.styleFrom(
                backgroundColor: context.isDark
                    ? const Color(0xFF15803D)
                    : DashboardPage.darkColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 18 : 24,
                  vertical: compact ? 12 : 14,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Continue Learning'),
            ),
            OutlinedButton.icon(
              onPressed: () => AppShell.goToTab(context, AppShell.tabAi),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.fg(DashboardPage.darkColor),
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 18 : 24,
                  vertical: compact ? 12 : 14,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.smart_toy_outlined),
              label: const Text('Tanya BioBot'),
            ),
          ],
        ),
      ],
    );

    final avatar = _HeroAvatar(
      avatarIndex: user.avatarIndex,
      photoBytes: user.customPhoto,
      height: compact ? 210 : (stacked ? 280 : 380),
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 18 : 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [context.bg(Colors.white.withValues(alpha: 0.96)), context.bg(Color(0xFFE5F6E9))],
        ),
        borderRadius: BorderRadius.circular(compact ? 24 : 30),
        border: Border.all(color: context.line(Color(0xFFE5F6E9))),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [text, const SizedBox(height: 18), avatar],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 6, child: text),
                const SizedBox(width: 24),
                Expanded(flex: 4, child: avatar),
              ],
            ),
    );
  }
}

/// Avatar melayang. State hover & animasi hidup di sini saja, sehingga tidak
/// membangun ulang seluruh dashboard (penyebab refetch API di versi lama).
class _HeroAvatar extends StatefulWidget {
  const _HeroAvatar({
    required this.avatarIndex,
    required this.photoBytes,
    required this.height,
  });

  final int avatarIndex;
  final Uint8List? photoBytes;
  final double height;

  @override
  State<_HeroAvatar> createState() => _HeroAvatarState();
}

class _HeroAvatarState extends State<_HeroAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  bool _hovered = false;

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  Widget _cell(Alignment alignment, double size, double phase) {
    return AnimatedBuilder(
      animation: _float,
      builder: (context, child) {
        final dy = math.sin(_float.value * math.pi * 2 + phase) * 8;
        return Align(
          alignment: alignment,
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.bg(Colors.white.withValues(alpha: 0.9)),
          border: Border.all(
            color: DashboardPage.primaryColor.withValues(alpha: 0.25),
            width: 2,
          ),
        ),
        child: Icon(
          Icons.circle,
          size: size * 0.35,
          color: context.fg(DashboardPage.primaryColor.withValues(alpha: 0.65)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final glow = h * 0.64;
    final radius = h * 0.18;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: SizedBox(
        height: h,
        child: AnimatedScale(
          scale: _hovered ? 1.06 : 1.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: glow,
                height: glow,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.bg(Colors.white.withValues(alpha: 0.9)),
                  boxShadow: [
                    BoxShadow(
                      color: DashboardPage.primaryColor
                          .withValues(alpha: _hovered ? 0.25 : 0.12),
                      blurRadius: 30,
                    ),
                  ],
                ),
              ),
              BioVerseAvatar(
                avatarIndex: widget.avatarIndex,
                photoBytes: widget.photoBytes,
                radius: radius,
              ),
              _cell(const Alignment(0.8, -0.7), h * 0.09, 0),
              _cell(const Alignment(-0.8, 0.6), h * 0.07, 1.2),
              _cell(const Alignment(-0.9, -0.3), h * 0.05, 2.4),
              _cell(const Alignment(0.75, 0.75), h * 0.06, 3.6),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// STATISTIK
// ======================================================================
class _Stats extends StatelessWidget {
  const _Stats({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'YOUR LEARNING PROGRESS',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<int>(
          valueListenable: LearningStatsController.changes,
          builder: (context, _, _) {
            final s = LearningStatsController.stats;
            final cards = [
              _StatCard(
                compact: compact,
                icon: Icons.bolt_rounded,
                title: 'Total XP',
                value: '${s.totalXp}',
                subtitle: 'Experience Points earned',
                color: const Color(0xFFFFC857),
              ),
              _StatCard(
                compact: compact,
                icon: Icons.local_fire_department_rounded,
                title: 'Streak',
                value: '${s.streak} hari',
                subtitle: 'Keep learning every day',
                color: const Color(0xFFFF8A65),
              ),
              _StatCard(
                compact: compact,
                icon: Icons.workspace_premium_rounded,
                title: 'Level ${s.level}',
                value: '${s.xpInCurrentLevel}/${s.xpForNextLevel}',
                subtitle: '${s.completedQuizzes} quizzes completed',
                color: const Color(0xFF66BB6A),
                progress: s.levelProgress,
              ),
            ];

            // IntrinsicHeight: agar ketiga kartu sama tinggi tanpa memaksa
            // tinggi tak terbatas di dalam area scroll.
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) SizedBox(width: compact ? 8 : 14),
                    Expanded(child: cards[i]),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.compact,
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    this.progress,
  });

  final bool compact;
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 20),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(compact ? 16 : 20),
        border: Border.all(color: context.line(Color(0xFFE1EFE4))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 32 : 42,
                height: compact ? 32 : 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: compact ? 19 : 24),
              ),
              if (!compact) ...[
                const Spacer(),
                Text(
                  title,
                  style: TextStyle(
                    color: context.fg(Color(0xFF64748B)),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: compact ? 10 : 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: context.fg(DashboardPage.darkColor),
                fontSize: compact ? 18 : 25,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            compact ? title : subtitle,
            maxLines: compact ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.fg(Color(0xFF64748B)), fontSize: compact ? 11 : 11.5),
          ),
          if (progress != null) ...[
            SizedBox(height: compact ? 8 : 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: context.bg(Color(0xFFE8F1E9)),
                valueColor: const AlwaysStoppedAnimation<Color>(DashboardPage.primaryColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ======================================================================
// DAFTAR MATERI
// ======================================================================
class _TopicSections extends StatelessWidget {
  const _TopicSections({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TopicController>();
    final compact = width < 560;

    if (controller.isLoading && controller.topics.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
            decoration: BoxDecoration(
              color: context.bg(Colors.white.withValues(alpha: 0.96)),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const BioLoader(size: 54, label: 'Memuat materi...'),
          ),
        ),
      );
    }

    if (controller.errorMessage != null && controller.topics.isEmpty) {
      return _MessageBox(
        icon: Icons.cloud_off_rounded,
        title: 'Materi belum bisa dimuat',
        message: controller.errorMessage!,
        actionLabel: 'Coba lagi',
        onAction: controller.fetchTopics,
      );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([
        ProgressController.changes,
        LearningStatsController.changes,
        BookmarkController.bookmarkedTopicTitles,
      ]),
      builder: (context, _) {
        final topics = controller.topics;
        final inProgress = topics.where((t) {
          return ProgressController.getProgress(t.title) != null &&
              !LearningStatsController.isTopicCompleted(t.title);
        }).toList();
        final completed = topics
            .where((t) => LearningStatsController.isTopicCompleted(t.title))
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Reveal(child: _SectionHeader(
              title: 'Continue Learning',
              subtitle: 'Pick up where you left off and keep exploring.',
              compact: compact,
            )),
            Reveal(child: _TopicGrid(
              topics: inProgress,
              width: width,
              emptyTitle: 'Belum ada materi yang sedang dipelajari',
              emptyMessage: 'Mulai satu topik dan progresmu akan muncul di sini.',
            )),
            SizedBox(height: compact ? 28 : 40),
            Reveal(child: _SectionHeader(
              title: 'Recommended Topics',
              subtitle: 'Discover new topics and expand your biology knowledge.',
              compact: compact,
            )),
            Reveal(child: _TopicGrid(
              topics: topics,
              width: width,
              emptyTitle: 'Belum ada topik materi biologi',
              emptyMessage: 'Materi akan muncul di sini setelah dimuat dari server.',
            )),
            SizedBox(height: compact ? 28 : 40),
            Reveal(child: _SectionHeader(
              title: 'Completed Learning',
              subtitle: 'Review the biology topics you have completed.',
              compact: compact,
            )),
            Reveal(child: _TopicGrid(
              topics: completed,
              width: width,
              emptyTitle: 'Belum ada topik yang selesai',
              emptyMessage: 'Selesaikan kuis untuk melihat pencapaianmu di sini.',
            )),
          ],
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.compact,
  });

  final String title;
  final String subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: compact ? 22 : 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: compact ? 13 : 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({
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
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: context.bg(Colors.white.withValues(alpha: 0.95)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: context.fg(DashboardPage.primaryColor)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: context.fg(DashboardPage.darkColor),
            ),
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

class _TopicGrid extends StatelessWidget {
  const _TopicGrid({
    required this.topics,
    required this.width,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final List<BiologyTopic> topics;
  final double width;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (topics.isEmpty) {
      return _MessageBox(
        icon: Icons.menu_book_outlined,
        title: emptyTitle,
        message: emptyMessage,
      );
    }

    final compact = width < 560;
    final columns = width < 640 ? 1 : (width < 1000 ? 2 : 3);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: (compact ? 114 : 216) * context.textGrowth,
        crossAxisSpacing: 14,
        mainAxisSpacing: compact ? 10 : 14,
      ),
      itemCount: topics.length,
      itemBuilder: (context, index) => _TopicCard(
        topic: topics[index],
        compact: compact,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => LearningPathPage(topic: topics[index])),
        ),
      ),
    );
  }
}

class _TopicCard extends StatefulWidget {
  const _TopicCard({
    required this.topic,
    required this.compact,
    required this.onTap,
  });

  final BiologyTopic topic;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_TopicCard> createState() => _TopicCardState();
}

class _TopicCardState extends State<_TopicCard> {
  void _share() {
    SharePlus.instance.share(
      ShareParams(
        text:
            'Yuk pelajari materi "${widget.topic.title}" di aplikasi BioVerse!\n\n${widget.topic.description}',
        subject: widget.topic.title,
      ),
    );
  }

  Widget _chips() {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        _Chip(
          widget.topic.category.toUpperCase(),
          bg: const Color(0xFFE8F5EC),
          fg: DashboardPage.primaryColor,
        ),
        _Chip(
          widget.topic.level,
          bg: Colors.blue.withValues(alpha: 0.1),
          fg: const Color(0xFF1E88E5),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;
    final progress = ProgressController.getProgress(topic.title);
    final saved = BookmarkController.isBookmarked(topic.title);
    final compact = widget.compact;
    final visual = topicVisual(topic);

    final actions = [
      IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        tooltip: 'Bagikan materi',
        icon: Icon(Icons.share_outlined, color: context.fg(Colors.grey), size: 19),
        onPressed: _share,
      ),
      IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        tooltip: saved ? 'Hapus bookmark' : 'Simpan materi',
        icon: Icon(
          saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          color: context.fg(saved ? DashboardPage.primaryColor : Colors.grey),
          size: 21,
        ),
        onPressed: () => BookmarkController.toggleBookmark(topic.title),
      ),
    ];

    final progressBar = progress == null
        ? null
        : ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress.percentage.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(DashboardPage.primaryColor),
            ),
          );

    final content = compact
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(visual.icon, color: context.fg(visual.color), size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: context.fg(DashboardPage.darkColor),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      topic.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: context.fg(Color(0xFF68766D)),
                      ),
                    ),
                    const SizedBox(height: 7),
                    _chips(),
                    if (progressBar != null) ...[
                      const SizedBox(height: 7),
                      progressBar,
                    ],
                  ],
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: actions,
              ),
            ],
          )
        : Stack(
            children: [
              Positioned(
                top: -8,
                right: -8,
                child: Row(children: actions),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(visual.icon, color: context.fg(visual.color), size: 38),
                  const SizedBox(height: 8),
                  Text(
                    topic.title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: context.fg(DashboardPage.darkColor),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    topic.description,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: context.fg(Color(0xFF68766D)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.center,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _Chip(
                          topic.category.toUpperCase(),
                          bg: const Color(0xFFE8F5EC),
                          fg: DashboardPage.primaryColor,
                        ),
                        _Chip(
                          topic.level,
                          bg: Colors.blue.withValues(alpha: 0.1),
                          fg: const Color(0xFF1E88E5),
                        ),
                      ],
                    ),
                  ),
                  if (progressBar != null) ...[
                    const SizedBox(height: 10),
                    progressBar,
                  ],
                ],
              ),
            ],
          );

    return Pressable(
      onTap: widget.onTap,
      hoverScale: 1.015,
      pressScale: 0.975,
      hoverLift: 3,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 18,
          vertical: compact ? 8 : 18,
        ),
        decoration: BoxDecoration(
          color: context.bg(Colors.white.withValues(alpha: 0.96)),
          borderRadius: BorderRadius.circular(compact ? 16 : 20),
          border: Border.all(color: context.line(Color(0xFFE3ECE5)), width: 1.5),
        ),
        child: content,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: context.bg(bg), borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: context.fg(fg),
        ),
      ),
    );
  }
}

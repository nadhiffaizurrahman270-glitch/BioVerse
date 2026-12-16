import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/topic_controller.dart';
import '../../models/biology_topic.dart';
import '../../screens/ai_tutor_screen.dart';
import '../widgets/bio_logo.dart';
import '../widgets/motion.dart';
import '../widgets/topic_icon.dart';
import 'login_page.dart';
import 'learning_path_page.dart';
import '../../theme/bio_theme.dart';
import '../widgets/display_settings.dart';

/// Landing page BioVerse (tamu / belum login).
///
/// * Header menjadi bar pencarian saat halaman di-scroll.
/// * "Start Learning" meluncur halus ke daftar materi.
/// * Daftar materi dibuat padat (satu baris per materi).
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  static const green = Color(0xFF16804A);
  static const darkGreen = Color(0xFF12372A);
  static const paleGreen = Color(0xFFE8F5EC);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const double _wideBreakpoint = 900;
  static const double _headerHeight = 64;

  final ScrollController _scroll = ScrollController();
  final GlobalKey _materiKey = GlobalKey();
  final TextEditingController _search = TextEditingController();
  final FocusNode _headerFocus = FocusNode();
  final FocusNode _sectionFocus = FocusNode();

  bool _scrolled = false;
  bool _autoJumped = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TopicController>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _search.dispose();
    _headerFocus.dispose();
    _sectionFocus.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final scrolled = _scroll.offset > 120;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
  }

  // ------------------------------------------------------------- aksi
  void _login() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );

  void _openAiTutor() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AiTutorScreen()),
      );

  void _openTopic(BiologyTopic topic) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LearningPathPage(topic: topic, isGuest: true),
        ),
      );

  Future<void> _goToMateri({bool focusSearch = false}) async {
    await scrollToKey(_materiKey);
    if (focusSearch && mounted) _sectionFocus.requestFocus();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    if (value.trim().isEmpty) {
      _autoJumped = false;
    } else if (!_autoJumped) {
      _autoJumped = true;
      scrollToKey(_materiKey, duration: const Duration(milliseconds: 650));
    }
  }

  void _onSubmitted(String _) {
    FocusScope.of(context).unfocus();
    scrollToKey(_materiKey, duration: const Duration(milliseconds: 650));
  }

  void _clearSearch() {
    _search.clear();
    _onQueryChanged('');
  }

  // ------------------------------------------------------------ build
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= _wideBreakpoint;
    final topInset = MediaQuery.paddingOf(context).top;
    final hPad = width < 600 ? 16.0 : 24.0;

    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF4F8F5)),
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scroll,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            child: SmoothScroll(
              controller: _scroll,
              child: Column(
                children: [
                  _Hero(
                    wide: wide,
                    topInset: topInset + _headerHeight,
                    hPad: hPad,
                    onStart: () => _goToMateri(),
                    onAi: _openAiTutor,
                    onSearchTap: () => _goToMateri(focusSearch: true),
                  ),
                  _Constrained(
                    hPad: hPad,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 22),
                        const Reveal(child: _FeatureStrip()),
                        _buildMateriSection(wide, topInset),
                        const SizedBox(height: 22),
                        Reveal(child: _AiBanner(onTap: _openAiTutor)),
                        const SizedBox(height: 14),
                        Reveal(child: _BenefitsCard(onSignUp: _login)),
                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                  const _Footer(),
                ],
              ),
            ),
          ),
          _buildHeader(wide, topInset, hPad),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- header
  Widget _buildHeader(bool wide, double topInset, double hPad) {
    final solid = _scrolled;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(top: topInset),
        decoration: BoxDecoration(
          color: solid ? context.bg(Colors.white.withValues(alpha: 0.97)) : Colors.transparent,
          boxShadow: solid
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: SizedBox(
          height: _headerHeight,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.25),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: solid
                      ? _searchRow(wide, key: const ValueKey('search'))
                      : _brandRow(wide, key: const ValueKey('brand')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandRow(bool wide, {Key? key}) {
    return Row(
      key: key,
      children: [
        const BioLogoBadge(size: 38),
        const SizedBox(width: 10),
        const Text(
          'BioVerse',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        const Spacer(),
        Pressable(
          child: FilledButton(
            onPressed: _login,
            style: FilledButton.styleFrom(
              backgroundColor: context.bg(Colors.white),
              foregroundColor: context.fg(HomePage.darkGreen),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            ),
            child: const Text('Sign in', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  Widget _searchRow(bool wide, {Key? key}) {
    return Row(
      key: key,
      children: [
        GestureDetector(
          onTap: () => _scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeInOutCubic,
          ),
          child: const BioLogo(size: 34),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SearchField(
            controller: _search,
            focusNode: _headerFocus,
            hint: 'Cari materi biologi...',
            showClear: _query.isNotEmpty,
            onClear: _clearSearch,
            onChanged: _onQueryChanged,
            onSubmitted: _onSubmitted,
            fill: context.bg(const Color(0xFFF0F5F1)),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Tampilan',
          onPressed: () => showDisplaySettings(context),
          icon: const Icon(Icons.text_fields_rounded),
          color: context.fg(HomePage.green),
        ),
        IconButton(
          tooltip: 'Sign in',
          onPressed: _login,
          icon: const Icon(Icons.account_circle_rounded, size: 30),
          color: context.fg(HomePage.green),
        ),
      ],
    );
  }

  // ----------------------------------------------------- bagian materi
  Widget _buildMateriSection(bool wide, double topInset) {
    final controller = context.watch<TopicController>();
    final q = _query.trim().toLowerCase();
    final all = controller.topics;
    final topics = all.where((t) {
      return q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q);
    }).toList();

    Widget content;
    if (controller.isLoading && all.isEmpty) {
      content = const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: BioLoadingView(label: 'Memuat materi...'),
      );
    } else if (controller.errorMessage != null && all.isEmpty) {
      content = _StateBox(
        icon: Icons.cloud_off_rounded,
        title: 'Materi belum bisa dimuat',
        message: controller.errorMessage!,
        actionLabel: 'Coba lagi',
        onAction: controller.fetchTopics,
      );
    } else if (topics.isEmpty) {
      content = _StateBox(
        icon: Icons.search_off_rounded,
        title: q.isEmpty ? 'Belum ada materi' : 'Materi tidak ditemukan',
        message: q.isEmpty
            ? 'Materi akan muncul di sini setelah dimuat dari server.'
            : 'Tidak ada materi yang cocok dengan "$_query".',
      );
    } else {
      final rows = <Widget>[
        for (var i = 0; i < topics.length; i++)
          Reveal(
            delay: Duration(milliseconds: 45 * (i % 8)),
            offsetY: 18,
            child: _TopicRow(topic: topics[i], onTap: () => _openTopic(topics[i])),
          ),
      ];

      if (!wide) {
        content = Column(
          children: [
            for (final r in rows) Padding(padding: const EdgeInsets.only(bottom: 8), child: r),
          ],
        );
      } else {
        content = Column(
          children: [
            for (var i = 0; i < rows.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(child: rows[i]),
                    const SizedBox(width: 12),
                    Expanded(child: i + 1 < rows.length ? rows[i + 1] : const SizedBox()),
                  ],
                ),
              ),
          ],
        );
      }
    }

    return Container(
      key: _materiKey,
      // ruang di atas agar judul tidak tertutup header saat scroll otomatis
      padding: EdgeInsets.only(top: topInset + _headerHeight + 12, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EXPLORE & DISCOVER',
                        style: TextStyle(
                          color: context.fg(HomePage.green),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Materi Biologi',
                        style: TextStyle(
                          color: context.fg(HomePage.darkGreen),
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (all.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: context.bg(HomePage.paleGreen),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${topics.length} materi',
                      style: TextStyle(
                        color: context.fg(HomePage.green),
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Reveal(
            delay: const Duration(milliseconds: 80),
            child: _SearchField(
              controller: _search,
              focusNode: _sectionFocus,
              hint: 'Cari materi biologi...',
              showClear: _query.isNotEmpty,
              onClear: _clearSearch,
              onChanged: _onQueryChanged,
              onSubmitted: _onSubmitted,
              fill: context.bg(Colors.white),
              bordered: true,
            ),
          ),
          const SizedBox(height: 14),
          content,
        ],
      ),
    );
  }
}

// ======================================================================
// KOMPONEN
// ======================================================================
class _Constrained extends StatelessWidget {
  const _Constrained({required this.child, required this.hPad});

  final Widget child;
  final double hPad;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: child,
        ),
      ),
    );
  }
}

/// Kolom pencarian: keyboard teks dengan tombol "cari".
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.showClear,
    required this.fill,
    this.bordered = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final bool showClear;
  final Color fill;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(26),
      borderSide: bordered
          ? BorderSide(color: context.line(Color(0xFFE0EAE3)))
          : BorderSide.none,
    );

    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.search,
        textCapitalization: TextCapitalization.none,
        autocorrect: false,
        enableSuggestions: true,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: const TextStyle(fontSize: 14.5),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF8DA295), fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded, color: context.fg(Color(0xFF5E7467))),
          suffixIcon: showClear
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: onClear,
                )
              : null,
          filled: true,
          fillColor: fill,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: border,
          enabledBorder: border,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(26),
            borderSide: const BorderSide(color: HomePage.green, width: 1.6),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.wide,
    required this.topInset,
    required this.hPad,
    required this.onStart,
    required this.onAi,
    required this.onSearchTap,
  });

  final bool wide;
  final double topInset;
  final double hPad;
  final VoidCallback onStart;
  final VoidCallback onAi;
  final VoidCallback onSearchTap;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Reveal(
          offsetY: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: context.bg(Colors.white.withValues(alpha: 0.14)),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.line(Colors.white.withValues(alpha: 0.2))),
            ),
            child: const Text(
              'INTERACTIVE BIOLOGY LEARNING',
              style: TextStyle(
                color: Color(0xFFD6F5DF),
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Reveal(
          delay: const Duration(milliseconds: 90),
          child: Text(
            'Explore the Wonders\nof Biology.',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 33 : 46,
              height: 1.08,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 170),
          child: Text(
            'Belajar biologi lewat materi ringkas, kuis interaktif, '
            'dan BioBot AI Tutor. Gratis, kapan saja.',
            style: TextStyle(
              color: const Color(0xFFCDE8D6),
              fontSize: compact ? 14.5 : 16.5,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Reveal(
          delay: const Duration(milliseconds: 250),
          child: Pressable(
            hoverScale: 1.015,
            pressScale: 0.98,
            child: Material(
              color: context.bg(Colors.white),
              borderRadius: BorderRadius.circular(28),
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: onSearchTap,
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: context.fg(HomePage.green)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Cari materi biologi...',
                          style: TextStyle(color: context.fg(Color(0xFF7C9185)), fontSize: 14.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Reveal(
          delay: const Duration(milliseconds: 330),
          child: Row(
            children: [
              Expanded(
                child: Pressable(
                  child: FilledButton.icon(
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB4F25A),
                      foregroundColor: const Color(0xFF0B3D1F),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.south_rounded, size: 20),
                    label: const Text(
                      'Start Learning',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Pressable(
                  child: OutlinedButton.icon(
                    onPressed: onAi,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: context.line(Colors.white.withValues(alpha: 0.7))),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.smart_toy_outlined, size: 20),
                    label: const Text(
                      'Tanya BioBot',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF052E16), Color(0xFF166534), Color(0xFF1FA34F)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Stack(
        children: [
          // dekorasi parallax
          Positioned(
            top: -70,
            right: -60,
            child: ParallaxBox(
              factor: 0.28,
              child: Opacity(
                opacity: 0.22,
                child: BioLogo(size: wide ? 380 : 250),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -60,
            child: ParallaxBox(
              factor: -0.2,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.bg(Colors.white.withValues(alpha: 0.07)),
                ),
              ),
            ),
          ),
          Positioned(
            top: 150,
            left: -30,
            child: ParallaxBox(
              factor: 0.12,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: context.line(Colors.white.withValues(alpha: 0.15)), width: 2),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, topInset + 22, hPad, 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(flex: 6, child: copy),
                          const SizedBox(width: 40),
                          const Expanded(flex: 4, child: _FloatingLogo()),
                        ],
                      )
                    : copy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingLogo extends StatefulWidget {
  const _FloatingLogo();

  @override
  State<_FloatingLogo> createState() => _FloatingLogoState();
}

class _FloatingLogoState extends State<_FloatingLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.translate(
          offset: Offset(0, -12 + 24 * t),
          child: Container(
            padding: const EdgeInsets.all(34),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.bg(Colors.white),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 40,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: const AspectRatio(aspectRatio: 1, child: FittedBox(child: BioLogo(size: 300))),
          ),
        );
      },
    );
  }
}

/// Fitur ringkas yang bisa digeser (horizontal) agar hemat ruang.
class _FeatureStrip extends StatelessWidget {
  const _FeatureStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.menu_book_rounded, 'Learning Center', 'Materi terstruktur', Color(0xFF16A34A)),
      (Icons.quiz_rounded, 'Interactive Quiz', 'Uji pemahamanmu', Color(0xFF7C3AED)),
      (Icons.trending_up_rounded, 'Progress & XP', 'Pantau perkembangan', Color(0xFFF59E0B)),
      (Icons.smart_toy_rounded, 'BioBot AI', 'Tutor 24 jam', Color(0xFF0EA5E9)),
    ];

    return SizedBox(
      height: 76 * context.textGrowth,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final (icon, title, subtitle, color) = items[i];
          return Pressable(
            hoverScale: 1.03,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: context.bg(Colors.white),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.line(Color(0xFFE3ECE5))),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: context.fg(color), size: 22),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: context.fg(HomePage.darkGreen),
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 11.5, color: context.fg(Color(0xFF68766D))),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Baris materi yang padat: ikon unik, judul, deskripsi 1 baris, level.
class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.topic, required this.onTap});

  final BiologyTopic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = topicVisual(topic);

    return Pressable(
      hoverScale: 1.012,
      pressScale: 0.975,
      hoverLift: 2,
      child: Material(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.line(Color(0xFFE3ECE5))),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: visual.color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(visual.icon, color: context.fg(visual.color), size: 27),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        topic.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: context.fg(HomePage.darkGreen),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        topic.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: context.fg(Color(0xFF68766D))),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _MiniChip(topic.category, visual.color),
                          const SizedBox(width: 6),
                          _MiniChip(topic.level, const Color(0xFF64748B)),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFFB0BEB5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.fg(color),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _StateBox extends StatelessWidget {
  const _StateBox({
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
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.line(Color(0xFFE3ECE5))),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: context.fg(HomePage.green)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.fg(HomePage.darkGreen),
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

class _AiBanner extends StatelessWidget {
  const _AiBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      hoverScale: 1.015,
      pressScale: 0.98,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [context.bg(Color(0xFFE8F8EC)), context.bg(Color(0xFFD3F0DC))],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.line(Color(0xFFBFE5CB))),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: HomePage.green,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bingung dengan materinya?',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.fg(HomePage.darkGreen),
                      fontSize: 14.5,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Tanya BioBot, tutor AI biologi gratis.',
                    style: TextStyle(color: context.fg(Color(0xFF4B6355)), fontSize: 12.5),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: context.fg(HomePage.green)),
          ],
        ),
      ),
    );
  }
}

class _BenefitsCard extends StatelessWidget {
  const _BenefitsCard({required this.onSignUp});

  final VoidCallback onSignUp;

  @override
  Widget build(BuildContext context) {
    const checks = [
      'Progress tracking',
      'XP & Streaks',
      'Interactive Quizzes',
      'Ad-free learning',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF12372A), Color(0xFF166534)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FREE ACCOUNT',
            style: TextStyle(
              color: Color(0xFFB4F25A),
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Simpan progressmu.\nKapan saja, di mana saja.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              height: 1.2,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Belajar biologi 100% gratis. Buat akun untuk menyimpan XP, '
            'mempertahankan streak harian, dan melihat statistik belajarmu.',
            style: TextStyle(color: Color(0xFFCDE8D6), fontSize: 13.5, height: 1.45),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in checks)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.bg(Colors.white.withValues(alpha: 0.12)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          color: Color(0xFFB4F25A), size: 16),
                      const SizedBox(width: 6),
                      Text(c, style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: Pressable(
              child: FilledButton(
                onPressed: onSignUp,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB4F25A),
                  foregroundColor: const Color(0xFF0B3D1F),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text(
                  'Buat Akun Gratis',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        22,
        20,
        22 + MediaQuery.paddingOf(context).bottom,
      ),
      color: HomePage.darkGreen,
      child: Column(
        children: const [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              BioLogoBadge(size: 34),
              SizedBox(width: 10),
              Text(
                'BioVerse',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Explore life. Understand science. Grow your curiosity.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFB8CEC0), fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

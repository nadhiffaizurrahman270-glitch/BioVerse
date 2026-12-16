import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'leaderboard_page.dart';
import '../../controllers/bookmark_controller.dart';
import '../../controllers/learning_stats_controller.dart';
import '../../controllers/last_page_controller.dart';
import '../../controllers/user_controller.dart';
import '../widgets/bio_avatar.dart';
import '../widgets/display_settings.dart';
import 'about_page.dart';
import 'achievement_page.dart';
import 'app_shell.dart';
import 'bookmark_page.dart';
import '../../theme/bio_theme.dart';

/// Tab "Profil": ringkasan akun + akses ke Edit Profil, Bookmark,
/// Pencapaian, Tentang, dan Keluar.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  static const Color _dark = Color(0xFF12372A);
  static const Color _green = Color(0xFF166534);

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Progres belajarmu di perangkat ini tetap tersimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) await AppShell.logout(context);
  }

  void _push(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserController>();

    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF1F5F2)),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'Profil',
          style: TextStyle(color: context.fg(_dark), fontWeight: FontWeight.w800),
        ),
        backgroundColor: context.bg(Colors.white),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ----- kartu profil
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF12372A), Color(0xFF166534)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      BioVerseAvatar(
                        avatarIndex: user.avatarIndex,
                        photoBytes: user.customPhoto,
                        radius: 34,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (user.email.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFC9F5D8),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            ValueListenableBuilder<int>(
                              valueListenable: LearningStatsController.changes,
                              builder: (_, _, _) {
                                final s = LearningStatsController.stats;
                                return Text(
                                  'Level ${s.level} • ${s.totalXp} XP',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ----- menu
                _MenuCard(children: [
                  _MenuTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Edit Profil',
                    onTap: () => LastPageController.openProfile(context),
                  ),
                  ValueListenableBuilder<List<String>>(
                    valueListenable: BookmarkController.bookmarkedTopicTitles,
                    builder: (_, list, _) => _MenuTile(
                      icon: Icons.bookmark_outline_rounded,
                      title: 'Bookmark',
                      trailingText: list.isEmpty ? null : '${list.length}',
                      onTap: () => _push(context, const BookmarkPage()),
                    ),
                  ),
                                    _MenuTile(  
                    icon: Icons.emoji_events_outlined,
                    title: 'Papan Peringkat',
                    onTap: () => _push(context, const LeaderboardPage()),
                  ),
                  _MenuTile(
                    icon: Icons.workspace_premium_outlined,
                    title: 'Pencapaian',
                    onTap: () => _push(context, const AchievementPage()),
                  ),
                  _MenuTile(
                    icon: Icons.palette_outlined,
                    title: 'Tampilan',
                    onTap: () => showDisplaySettings(context),
                  ),
                  _MenuTile(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang BioVerse',
                    onTap: () => _push(context, const AboutPage()),
                    last: true,
                  ),
                ]),
                const SizedBox(height: 16),
                _MenuCard(children: [
                  _MenuTile(
                    icon: Icons.logout_rounded,
                    title: 'Keluar',
                    danger: true,
                    onTap: () => _confirmLogout(context),
                    last: true,
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.line(Color(0xFFE3ECE5))),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
    this.danger = false,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final bool danger;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final color = context.fg(danger ? Colors.red.shade600 : AccountPage._green);
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          leading: Icon(icon, color: color),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: danger ? context.fg(Colors.red.shade600) : context.fg(AccountPage._dark),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trailingText != null)
                Text(trailingText!, style: TextStyle(color: context.fg(Colors.black45))),
              if (!danger) Icon(Icons.chevron_right_rounded, color: context.fg(Colors.black38)),
            ],
          ),
        ),
        if (!last) const Divider(height: 1, indent: 56),
      ],
    );
  }
}

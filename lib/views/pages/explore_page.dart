import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/topic_controller.dart';
import '../../models/biology_topic.dart';
import '../widgets/bio_logo.dart';
import '../widgets/motion.dart';
import '../widgets/topic_icon.dart';
import 'learning_path_page.dart';
import '../../theme/bio_theme.dart';
import '../../controllers/path_progress_controller.dart';

/// Daftar semua materi. Dipakai sebagai tab "Materi" (embedded) maupun
/// halaman biasa (dengan tombol kembali).
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  static const Color primaryColor = Color(0xFF166534);
  static const Color darkColor = Color(0xFF12372A);

  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TopicController>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TopicController>();
    final q = _query.trim().toLowerCase();
    final topics = controller.topics.where((t) {
      return q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF1F5F2)),
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Text(
          'Explore Biology',
          style: TextStyle(fontWeight: FontWeight.w800, color: context.fg(darkColor)),
        ),
        backgroundColor: context.bg(Colors.white),
        foregroundColor: context.fg(darkColor),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.search,
                  textCapitalization: TextCapitalization.none,
                  decoration: InputDecoration(
                    hintText: 'Cari materi biologi...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: context.bg(Colors.white),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: context.line(Color(0xFFE3ECE5))),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: context.line(Color(0xFFE3ECE5))),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: primaryColor, width: 1.6),
                    ),
                  ),
                ),
              ),
              Expanded(child: _buildBody(controller, topics)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(TopicController controller, List<BiologyTopic> topics) {
    if (controller.isLoading && controller.topics.isEmpty) {
      return const BioLoadingView(label: 'Memuat materi...');
    }

    if (controller.errorMessage != null && controller.topics.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 52, color: context.fg(primaryColor)),
              const SizedBox(height: 12),
              const Text(
                'Materi belum bisa dimuat',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                controller.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.fg(Colors.black54)),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: controller.fetchTopics,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (topics.isEmpty) {
      return Center(
        child: Text(
          _query.isEmpty
              ? 'Belum ada materi di database.'
              : 'Tidak ada materi yang cocok dengan "$_query".',
          style: TextStyle(color: context.fg(Colors.black54)),
        ),
      );
    }

    return RefreshIndicator(
      color: context.fg(primaryColor),
      onRefresh: controller.fetchTopics,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: topics.length,
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 420,
          mainAxisExtent: 98 * context.textGrowth,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
        ),
        itemBuilder: (context, index) {
          final topic = topics[index];
          final visual = topicVisual(topic);
          return Reveal(
            delay: Duration(milliseconds: 40 * (index % 6)),
            offsetY: 16,
            child: Pressable(
            hoverScale: 1.012,
            pressScale: 0.975,
            hoverLift: 2,
            child: Card(
            color: context.bg(Colors.white),
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: context.line(Color(0xFFE3ECE5))),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => LearningPathPage(topic: topic),),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: visual.color.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(visual.icon, size: 26, color: context.fg(visual.color)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            topic.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: context.fg(darkColor),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            topic.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: context.fg(Colors.black54)),
                          ),
                          ValueListenableBuilder<int>(
                            valueListenable: PathProgressController.changes,
                            builder: (context, _, _) {
                              final p = PathProgressController.fraction(topic);
                              if (p <= 0) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: LinearProgressIndicator(
                                  value: p,
                                  minHeight: 4,
                                  borderRadius: BorderRadius.circular(4),
                                  color: context.fg(primaryColor),
                                  backgroundColor:
                                      context.bg(const Color(0xFFE8F5EC)),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: context.fg(Colors.black38)),
                  ],
                ),
              ),
            ),
          )),
          );
        },
      ),
    );
  }
}

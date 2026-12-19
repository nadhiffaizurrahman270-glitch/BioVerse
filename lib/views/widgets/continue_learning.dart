import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/learning_stats_controller.dart';
import '../../controllers/path_progress_controller.dart';
import '../../controllers/reading_controller.dart';
import '../../controllers/topic_controller.dart';
import '../../models/biology_topic.dart';
import '../../theme/bio_theme.dart';
import '../pages/learning_path_page.dart';
import '../pages/topic_detail_page.dart';
import 'topic_icon.dart';

/// Topik yang sudah dimulai tetapi belum tamat, yang terakhir dibuka di atas.
class ContinueLearning extends StatefulWidget {
  const ContinueLearning({super.key});

  @override
  State<ContinueLearning> createState() => _ContinueLearningState();
}

class _ContinueLearningState extends State<ContinueLearning> {
  @override
  void initState() {
    super.initState();
    Future.wait([PathProgressController.init(), ReadingController.init()])
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  @override
  Widget build(BuildContext context) {
    final topics = context.watch<TopicController>().topics;

    return ListenableBuilder(
      listenable: Listenable.merge([
        ReadingController.changes,
        PathProgressController.changes,
        LearningStatsController.changes,
      ]),
      builder: (context, _) {
        final items = _startedTopics(topics);
        if (items.isEmpty) {
          return _box(
            context,
            child: Text(
              'Belum ada materi yang sedang dipelajari. '
              'Buka satu topik, nanti muncul di sini.',
              style: TextStyle(
                fontSize: 13,
                color: context.fg(const Color(0xFF68766D)),
              ),
            ),
          );
        }
        return Column(
          children: [for (final item in items) _card(context, item)],
        );
      },
    );
  }

  List<({BiologyTopic topic, int? stage, ReadingMark? mark})> _startedTopics(
    List<BiologyTopic> topics,
  ) {
    bool done(String title) =>
        PathProgressController.isTopicDone(title) ||
        LearningStatsController.isTopicCompleted(title);

    final byTitle = {for (final t in topics) t.title: t};
    final result =
        <String, ({BiologyTopic topic, int? stage, ReadingMark? mark})>{};

    // 1. Materi yang bacaannya belum selesai (urut dari yang terbaru).
    for (final key in ReadingController.unfinishedTitles()) {
      final (:title, :stage) = ReadingController.parseKey(key);
      final topic = byTitle[title];
      if (topic == null || done(title) || result.containsKey(title)) continue;
      result[title] = (
        topic: topic,
        stage: stage,
        mark: ReadingController.get(key),
      );
    }

    // 2. Topik yang sudah punya materi/quiz tahap selesai, tapi belum tamat.
    for (final topic in topics) {
      final title = topic.title;
      if (result.containsKey(title) || done(title)) continue;
      if (PathProgressController.readStages(title).isNotEmpty ||
          PathProgressController.results(title).isNotEmpty) {
        result[title] = (topic: topic, stage: null, mark: null);
      }
    }
    return result.values.toList();
  }

  Widget _box(BuildContext context, {required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    );
  }

  Widget _card(
    BuildContext context,
    ({BiologyTopic topic, int? stage, ReadingMark? mark}) item,
  ) {
    final (:topic, :stage, :mark) = item;
    final visual = topicVisual(topic);
    final read = PathProgressController.readStages(topic.title).length;
    final accent = context.fg(const Color(0xFF166534));

    final status = mark != null
        ? '${stage == null ? 'Materi' : 'Materi ${stage + 1}'}'
              ' • ${mark.percent}% dibaca'
        : (read > 0 ? '$read materi selesai dibaca' : 'Quiz belum lulus');

    void open() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => mark != null && stage == null
              ? TopicDetailPage(topic: topic, showQuiz: false)
              : LearningPathPage(topic: topic, resumeStage: stage),
        ),
      );
    }

    return GestureDetector(
      onTap: open,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: _box(
          context,
          child: Row(
            children: [
              Icon(visual.icon, color: context.fg(visual.color), size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.fg(const Color(0xFF12372A)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(status, style: TextStyle(fontSize: 12, color: accent)),
                    if (mark != null) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: mark.progress,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(5),
                        color: accent,
                        backgroundColor: context.bg(const Color(0xFFE8F5EC)),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

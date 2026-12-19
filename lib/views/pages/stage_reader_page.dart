import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../controllers/path_progress_controller.dart';
import '../../controllers/reading_controller.dart';
import '../../models/biology_topic.dart';
import '../../models/learning_path.dart';
import '../widgets/display_settings.dart';
import '../widgets/path_markdown.dart';
import '../widgets/reading_tracker.dart';
import '../../theme/bio_theme.dart';

/// Membaca materi satu tahap. Menutup dengan `true` bila pembaca menekan
/// "Selesai membaca" (hub lalu membuka kuis tahap itu).
class StageReaderPage extends StatefulWidget {
  const StageReaderPage({
    super.key,
    required this.topic,
    required this.path,
    required this.stageIndex,
  });

  final BiologyTopic topic;
  final LearningPath path;
  final int stageIndex;

  @override
  State<StageReaderPage> createState() => _StageReaderPageState();
}

class _StageReaderPageState extends State<StageReaderPage>
    with ReadingTracker<StageReaderPage> {
  @override
  String get readingKey =>
      ReadingController.stageKey(widget.topic.title, widget.stageIndex);

  static const Color _green = Color(0xFF166534);
  static const Color _dark = Color(0xFF12372A);

  YoutubePlayerController? _video;
  bool _saving = false;

  PathStage get _stage => widget.path.stages[widget.stageIndex];
  bool get _isLast => widget.stageIndex == widget.path.stages.length - 1;

  @override
  void initState() {
    super.initState();
    // Video pengantar ditampilkan di tahap pertama.
    final id = widget.topic.videoId;
    if (widget.stageIndex == 0 && id != null && id.isNotEmpty) {
      _video = YoutubePlayerController.fromVideoId(
        videoId: id,
        autoPlay: false,
        params: const YoutubePlayerParams(
          showControls: true,
          mute: false,
          showFullscreenButton: true,
          loop: false,
        ),
      );
    }
  }

  @override
  void dispose() {
    _video?.close();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    markReadingDone();
    await PathProgressController.markRead(
      widget.topic.title,
      widget.stageIndex,
    );
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  String get _buttonLabel {
    if (_stage.hasQuiz) {
      return 'Selesai membaca \u2022 Mulai Quiz Tahap ${widget.stageIndex + 1}';
    }
    return _isLast
        ? 'Selesai membaca \u2022 Tuntaskan topik'
        : 'Selesai membaca';
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.path.stages.length;
    final stage = _stage;

    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF0FDF4)),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('Materi Tahap ${widget.stageIndex + 1} dari $total'),
        actions: [
          IconButton(
            tooltip: 'Tampilan',
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: () => showDisplaySettings(context),
          ),
        ],
        bottom: readingBar,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            controller: readScroll,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            child: KeyedSubtree(
              key: materialKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.topic.title,
                    style: TextStyle(
                      color: context.fg(Color(0xFF68766D)),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stage.title,
                    style: TextStyle(
                      color: context.fg(_dark),
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: context.fg(Color(0xFF68766D)),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '\u00b1${stage.readMinutes} menit baca',
                        style: TextStyle(
                          color: context.fg(Color(0xFF68766D)),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < stage.units.length; i++) ...[
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Judul unit pertama sudah tampil sebagai judul tahap.
                          if (i > 0) ...[
                            Text(
                              stage.units[i].title,
                              style: TextStyle(
                                color: context.fg(Color(0xFF16804A)),
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          PathMarkdown(stage.units[i].markdown),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_video != null)
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Video Pembelajaran',
                            style: TextStyle(
                              color: context.fg(_dark),
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: YoutubePlayer(
                              controller: _video!,
                              aspectRatio: 16 / 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _saving ? null : _finish,
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                _buttonLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.line(Color(0xFFE4EFE7))),
      ),
      child: child,
    );
  }
}

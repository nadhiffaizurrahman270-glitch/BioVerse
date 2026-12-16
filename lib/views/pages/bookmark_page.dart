import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_projek_1/controllers/topic_controller.dart';
import 'package:flutter_projek_1/controllers/bookmark_controller.dart';
import '../../theme/bio_theme.dart';
import 'package:flutter_projek_1/views/pages/learning_path_page.dart';

class BookmarkPage extends StatefulWidget {
  const BookmarkPage({super.key});

  @override
  State<BookmarkPage> createState() => _BookmarkPageState();
}

class _BookmarkPageState extends State<BookmarkPage> {
  static const Color darkGreen = Color(0xFF12372A);
  static const Color green = Color(0xFF16804A);

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TopicController>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final allTopics = Provider.of<TopicController>(context).topics;

    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF8FBF8)),
      appBar: AppBar(
        title: Text(
          'Bookmark',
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ValueListenableBuilder<List<String>>(
                valueListenable: BookmarkController.bookmarkedTopicTitles,
                builder: (context, savedTitles, _) {
                  final savedTopics = allTopics.where((topic) {
                    final isSaved = savedTitles.contains(topic.title);
                    final matchesSearch = topic.title
                            .toLowerCase()
                            .contains(_searchQuery.toLowerCase()) ||
                        topic.description
                            .toLowerCase()
                            .contains(_searchQuery.toLowerCase());
                    return isSaved && matchesSearch;
                  }).toList();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HEADER & SEARCH BAR PRESISI
                      Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Saved Topics',
                                style: TextStyle(
                                  color: context.fg(darkGreen),
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Materi yang kamu simpan untuk dipelajari nanti.',
                                style: TextStyle(
                                  color: context.fg(Color(0xFF68766D)),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          // SEARCH BAR
                          Container(
                            width: 260,
                            height: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: context.bg(Colors.white),
                              borderRadius: BorderRadius.circular(21),
                              border: Border.all(color: context.line(Color(0xFFE3ECE5))),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_rounded,
                                  color: context.fg(Color(0xFF68766D)),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                  keyboardType: TextInputType.text,
                                  textInputAction: TextInputAction.search,
                                    onChanged: (val) {
                                      setState(() => _searchQuery = val);
                                    },
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.fg(darkGreen),
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'Cari materi simpanan...',
                                      hintStyle: TextStyle(
                                        color: Color(0xFF9EAFA4),
                                        fontSize: 13,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // DAFTAR BOOKMARK
                      if (savedTopics.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 60),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.bookmark_border_rounded,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchQuery.isNotEmpty
                                      ? 'Materi tidak ditemukan'
                                      : 'Belum ada materi yang disimpan',
                                  style: TextStyle(
                                    color: context.fg(darkGreen),
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _searchQuery.isNotEmpty
                                      ? 'Coba gunakan kata kunci pencarian yang lain.'
                                      : 'Simpan materi dari Dashboard untuk mempermudah akses belajar.',
                                  style: TextStyle(
                                    color: context.fg(Colors.black45),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: savedTopics.length,
                          itemBuilder: (context, index) {
                            final topic = savedTopics[index];

                            return Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: context.bg(Colors.white),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: context.line(Color(0xFFE3ECE5))),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => LearningPathPage(
                                              topic: topic,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: context.bg(Color(0xFFE8F5EC)),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  topic.category.toUpperCase(),
                                                  style: TextStyle(
                                                    color: context.fg(green),
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.blue
                                                      .withValues(alpha: 0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  topic.level,
                                                  style: TextStyle(
                                                    color: context.fg(Color(0xFF1E88E5)),
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            topic.title,
                                            style: TextStyle(
                                              color: context.fg(darkGreen),
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            topic.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: context.fg(Color(0xFF68766D)),
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.bookmark_rounded,
                                      color: context.fg(green),
                                    ),
                                    onPressed: () {
                                      BookmarkController.removeBookmark(
                                        topic.title,
                                      );
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${topic.title} dihapus dari simpanan',
                                          ),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

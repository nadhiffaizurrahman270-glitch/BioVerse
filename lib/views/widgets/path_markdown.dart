import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

/// Markdown dengan gaya yang sama seperti materi di halaman detail topik.
class PathMarkdown extends StatelessWidget {
  const PathMarkdown(this.data, {super.key});

  final String data;

  @override
  Widget build(BuildContext context) {
    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        p: const TextStyle(color: Color(0xFF26352C), fontSize: 15, height: 1.8),
        h1: const TextStyle(
          color: Color(0xFF16804A),
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
        h2: const TextStyle(
          color: Color(0xFF16804A),
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        h3: const TextStyle(
          color: Color(0xFF12372A),
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
        listBullet: const TextStyle(color: Color(0xFF166534), fontSize: 15),
        blockquote: const TextStyle(color: Colors.black54, fontSize: 14, height: 1.6),
      ),
    );
  }
}

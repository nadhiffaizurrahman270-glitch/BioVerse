import 'dart:math' as math;

import 'biology_topic.dart';
import 'quiz_question.dart';

/// Satu potongan materi (biasanya satu sub-bab).
class PathUnit {
  const PathUnit({required this.title, required this.markdown});

  final String title;
  final String markdown;
}

/// Satu tahap: materi (beberapa potongan) + kuis tahap itu.
class PathStage {
  const PathStage({
    required this.index,
    required this.units,
    required this.questions,
  });

  final int index;
  final List<PathUnit> units;
  final List<QuizQuestion> questions;

  String get title => units.isEmpty ? 'Materi' : units.first.title;

  /// Daftar judul potongan (untuk tahap yang berisi lebih dari satu bagian).
  String get outline => units.map((u) => u.title).join(' \u2022 ');

  bool get hasQuiz => questions.isNotEmpty;

  /// Perkiraan menit baca (\u2248180 kata per menit).
  int get readMinutes {
    final words = units
        .map((u) => u.markdown.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length)
        .fold<int>(0, (a, b) => a + b);
    return math.max(1, (words / 180).ceil());
  }
}

/// Skor terbaik pada kuis sebuah tahap.
class StageRecord {
  const StageRecord(this.score, this.total);

  final int score;
  final int total;

  double get percent => total == 0 ? 0 : score / total;
}

enum NodeState { locked, available, done }

/// Status penguncian satu tahap.
class StageStatus {
  const StageStatus({required this.materi, required this.quiz});

  final NodeState materi;
  final NodeState quiz;

  /// Tahap dianggap selesai jika kuisnya lulus (atau materinya dibaca bila
  /// tahap itu tidak punya kuis).
  bool get isComplete => quiz == NodeState.done;
}

/// Jalur belajar sebuah topik: Materi 1 -> Kuis 1 -> Materi 2 -> Kuis 2 -> ...
///
/// Dibangun otomatis dari data yang sudah ada (materi Markdown, kolom
/// `detail_interaktif`, dan soal), jadi berlaku untuk SEMUA topik tanpa
/// mengubah database.
class LearningPath {
  const LearningPath(this.stages);

  final List<PathStage> stages;

  /// Maksimal tahap per topik.
  static const int maxStages = 3;

  /// Batas lulus kuis tahap (0.5 = minimal separuh benar). Isi 0 jika ingin
  /// tahap berikutnya terbuka hanya dengan menyelesaikan kuis, berapa pun skornya.
  static const double passPercent = 0.5;

  static const String _placeholder = 'Materi belum tersedia';

  static bool isPassed(int score, int total) =>
      total > 0 && score / total >= passPercent;

  int get totalQuestions =>
      stages.fold<int>(0, (sum, s) => sum + s.questions.length);

  // ------------------------------------------------------------ membangun
  static LearningPath build({
    required BiologyTopic topic,
    required List<QuizQuestion> questions,
  }) {
    final units = unitsFor(topic);

    // Minimal 2 soal per tahap, maksimal [maxStages] tahap, dan tidak lebih
    // banyak dari jumlah potongan materi.
    final byQuestions = math.max(1, questions.length ~/ 2);
    final count = math.max(1, math.min(maxStages, math.min(units.length, byQuestions)));

    final unitGroups = _distribute<PathUnit>(units, count);
    final questionGroups = _distribute<QuizQuestion>(questions, count);

    return LearningPath([
      for (var i = 0; i < count; i++)
        PathStage(index: i, units: unitGroups[i], questions: questionGroups[i]),
    ]);
  }

  /// Membagi [items] menjadi [parts] kelompok berurutan dengan ukuran
  /// seimbang (kelompok awal mendapat sisa).
  static List<List<T>> _distribute<T>(List<T> items, int parts) {
    final base = items.length ~/ parts;
    final extra = items.length % parts;
    final result = <List<T>>[];
    var cursor = 0;
    for (var i = 0; i < parts; i++) {
      final size = base + (i < extra ? 1 : 0);
      result.add(items.sublist(cursor, cursor + size));
      cursor += size;
    }
    return result;
  }

  /// Potongan materi: sub-bab Markdown (`## ...`), lalu bagian dari
  /// `detail_interaktif` (konsep utama, hubungan, penerapan & ringkasan).
  static List<PathUnit> unitsFor(BiologyTopic topic) {
    final units = <PathUnit>[..._markdownUnits(topic)];

    final d = topic.detailInteraktif;
    if (d != null) {
      String read(String key) => (d[key] ?? '').toString().trim();

      final konsep = read('konsep_utama');
      final fakta = read('fakta_menarik');
      final hubungan = read('hubungan_biologis');
      final penerapan = read('penerapan');
      final ringkasan = read('ringkasan_poin');

      if (konsep.isNotEmpty) {
        units.add(PathUnit(
          title: 'Konsep utama',
          markdown: fakta.isEmpty ? konsep : '$konsep\n\n> **Fakta menarik:** $fakta',
        ));
      } else if (fakta.isNotEmpty) {
        units.add(PathUnit(title: 'Fakta menarik', markdown: fakta));
      }
      if (hubungan.isNotEmpty) {
        units.add(PathUnit(title: 'Hubungan biologis', markdown: hubungan));
      }
      if (penerapan.isNotEmpty || ringkasan.isNotEmpty) {
        units.add(PathUnit(
          title: 'Penerapan & ringkasan',
          markdown: [
            if (penerapan.isNotEmpty) penerapan,
            if (ringkasan.isNotEmpty) '**Ringkasan:** $ringkasan',
          ].join('\n\n'),
        ));
      }
    }

    if (units.isEmpty) {
      units.add(PathUnit(title: topic.title, markdown: topic.description));
    }
    return units;
  }

  static List<PathUnit> _markdownUnits(BiologyTopic topic) {
    final raw = topic.content.trim();
    if (raw.isEmpty || raw == _placeholder) return const [];

    final preamble = StringBuffer();
    final sections = <_Section>[];
    var titleSkipped = false;
    var inFence = false;

    for (final line in raw.replaceAll('\r\n', '\n').split('\n')) {
      if (line.trimLeft().startsWith('```')) inFence = !inFence;

      if (!inFence && line.startsWith('## ')) {
        sections.add(_Section(line.substring(3).trim()));
        continue;
      }
      // Judul utama (# ...) sudah tampil di header, jadi dilewati.
      if (!inFence && !titleSkipped && sections.isEmpty && line.startsWith('# ')) {
        titleSkipped = true;
        continue;
      }
      (sections.isEmpty ? preamble : sections.last.body).writeln(line);
    }

    final intro = preamble.toString().trim();
    if (sections.isEmpty) {
      return _splitLong(PathUnit(title: topic.title, markdown: intro));
    }

    final units = <PathUnit>[];
    var first = true;
    for (final s in sections) {
      var body = s.body.toString().trim();
      if (first && intro.isNotEmpty) {
        if (intro.length >= 120) {
          units.add(PathUnit(title: 'Pengantar', markdown: intro));
        } else {
          body = '$intro\n\n$body'.trim();
        }
      }
      first = false;
      if (body.isEmpty) continue;
      units.add(PathUnit(title: s.title.isEmpty ? topic.title : s.title, markdown: body));
    }

    // Hanya satu sub-bab tetapi panjang -> pecah per paragraf.
    if (units.length == 1) return _splitLong(units.first);
    return units;
  }

  /// Memecah teks panjang tanpa sub-bab menjadi 2-3 bagian per paragraf.
  static List<PathUnit> _splitLong(PathUnit unit) {
    final text = unit.markdown.trim();
    if (text.length <= 700) return text.isEmpty ? const [] : [unit];

    final paragraphs = text
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final parts = text.length > 1600 ? 3 : 2;
    if (paragraphs.length < parts) return [unit];

    final target = text.length / parts;
    final chunks = <List<String>>[[]];
    var size = 0;
    for (var i = 0; i < paragraphs.length; i++) {
      final remainingParagraphs = paragraphs.length - i;
      final remainingChunks = parts - chunks.length;
      final canClose = chunks.length < parts && chunks.last.isNotEmpty;
      if (canClose && (size >= target || remainingParagraphs <= remainingChunks)) {
        chunks.add([]);
        size = 0;
      }
      chunks.last.add(paragraphs[i]);
      size += paragraphs[i].length;
    }

    return [
      for (var i = 0; i < chunks.length; i++)
        PathUnit(
          title: '${unit.title} (${i + 1}/${chunks.length})',
          markdown: chunks[i].join('\n\n'),
        ),
    ];
  }

  // -------------------------------------------------------- buka-kunci
  /// Menentukan status tiap tahap dari data progres.
  ///
  /// Aturan: Materi tahap n terbuka setelah Kuis tahap n-1 LULUS; Kuis tahap n
  /// terbuka setelah Materi tahap n dibaca.
  List<StageStatus> evaluate({
    required Set<int> read,
    required Map<int, StageRecord> results,
  }) {
    final out = <StageStatus>[];
    var previousComplete = true;

    for (final stage in stages) {
      final isRead = read.contains(stage.index);
      final record = results[stage.index];

      final materi = !previousComplete
          ? NodeState.locked
          : (isRead ? NodeState.done : NodeState.available);

      NodeState quiz;
      if (materi != NodeState.done) {
        quiz = NodeState.locked;
      } else if (!stage.hasQuiz) {
        quiz = NodeState.done; // tanpa kuis: cukup membaca
      } else {
        quiz = (record != null && isPassed(record.score, record.total))
            ? NodeState.done
            : NodeState.available;
      }

      out.add(StageStatus(materi: materi, quiz: quiz));
      previousComplete = quiz == NodeState.done;
    }
    return out;
  }

  /// Indeks tahap yang sedang dikerjakan, atau -1 jika semua sudah selesai.
  static int currentStage(List<StageStatus> statuses) =>
      statuses.indexWhere((s) => !s.isComplete);

  static bool isFinished(List<StageStatus> statuses) =>
      statuses.isNotEmpty && statuses.every((s) => s.isComplete);
}

class _Section {
  _Section(this.title);

  final String title;
  final StringBuffer body = StringBuffer();
}

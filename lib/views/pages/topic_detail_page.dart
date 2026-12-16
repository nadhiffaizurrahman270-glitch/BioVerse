import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter_markdown/flutter_markdown.dart'; // Import markdown
import '../../models/biology_topic.dart';
import '../../models/quiz_data.dart';
import '../../models/quiz_question.dart';
import '../../controllers/progress_controller.dart';
import '../../controllers/learning_stats_controller.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../../services/api_service.dart';
import '../../controllers/reading_controller.dart';
import '../widgets/display_settings.dart';
import '../widgets/topic_icon.dart';
import 'login_page.dart';
import '../../theme/bio_theme.dart';

class TopicDetailPage extends StatefulWidget {
  final BiologyTopic topic;
  final bool isGuest;
  final bool showQuiz;

  const TopicDetailPage({
    super.key,
    required this.topic,
    this.isGuest = false,
    this.showQuiz = false,
  });

  @override
  State<TopicDetailPage> createState() => _TopicDetailPageState();
}

class _TopicDetailPageState extends State<TopicDetailPage> {
  static const Color primaryColor = Color(0xFF166534);
  static const Color darkColor = Color(0xFF12372A);
  static const Color lightGreen = Color(0xFFF0FDF4);

  int currentQuestion = 0;
  int selectedAnswer = -1;
  int score = 0;
  bool answered = false;
  bool quizFinished = false;
  List<QuizQuestion> _apiQuestions = [];
  bool _loadingQuestions = true;
  

List<QuizQuestion> get questions {
if (_apiQuestions.isNotEmpty) {
    return _apiQuestions;
  }

  // 1. Cadangan: cek data dari quizData bawaan jika offline
  final listSoal = quizData[widget.topic.title] ?? [];
  if (listSoal.isNotEmpty) {
    return listSoal;
  }
  
  // 2. 10 Soal Spesifik untuk Topik: Hukum Mendel dan Pewarisan Sifat
  if (widget.topic.title.contains("Mendel")) {
    return [
      QuizQuestion(question: "Hukum Mendel I dikenal juga dengan prinsip apa?", answers: ["Segregasi bebas", "Asortasi bebas", "Dominansi penuh", "Interaksi alel"], correctAnswer: 0),
      QuizQuestion(question: "Persilangan antara dua individu dengan satu sifat beda disebut...", answers: ["Monohibrid", "Dihibrid", "Test cross", "Back cross"], correctAnswer: 0),
      QuizQuestion(question: "Hukum Mendel II menyatakan tentang...", answers: ["Pengelompokan gen secara bebas", "Pemisahan alel saat meiosis", "Pewarisan sifat maternal", "Pautan gen kromosom"], correctAnswer: 0),
      QuizQuestion(question: "Genotipe heterozigot sempurna ditunjukkan oleh...", answers: ["Aa", "AA", "aa", "AABB"], correctAnswer: 0),
      QuizQuestion(question: "Sifat yang menutupi sifat resesif disebut...", answers: ["Dominan", "Intermediet", "Mutasi", "Kriptomeri"], correctAnswer: 0),
      QuizQuestion(question: "Perbandingan fenotipe F2 pada persilangan monohibrid dominansi penuh adalah...", answers: ["3 : 1", "1 : 2 : 1", "9 : 3 : 3 : 1", "1 : 1"], correctAnswer: 0),
      QuizQuestion(question: "Alat yang biasa digunakan untuk memprediksi hasil persilangan adalah...", answers: ["Papan Punnett", "Mikroskop", "Klorofil meter", "Kertas lakmus"], correctAnswer: 0),
      QuizQuestion(question: "Pewarisan sifat dari induk kepada keturunannya disebut...", answers: ["Hereditas", "Evolusi", "Adaptasi", "Metabolisme"], correctAnswer: 0),
      QuizQuestion(question: "Individu dengan genotipe homozigot resesif memiliki simbol...", answers: ["aa", "AA", "Aa", "AX"], correctAnswer: 0),
      QuizQuestion(question: "Ilmuwan penemu hukum pewarisan sifat makhluk hidup adalah...", answers: ["Gregor Mendel", "Charles Darwin", "Louis Pasteur", "Robert Hooke"], correctAnswer: 0),
    ];
  } 
  
  // 3. 10 Soal Spesifik untuk Topik: Struktur Sel Tumbuhan dan Fungsinya
  else if (widget.topic.title.contains("Sel Tumbuhan")) {
    return [
      QuizQuestion(question: "Organel sel tumbuhan yang berfungsi sebagai tempat fotosintesis adalah...", answers: ["Kloroplas", "Mitokondria", "Ribosom", "Vakuola"], correctAnswer: 0),
      QuizQuestion(question: "Bagian terluar dari sel tumbuhan yang memberikan bentuk kaku adalah...", answers: ["Dinding sel", "Membran plasma", "Sitoplasma", "Inti sel"], correctAnswer: 0),
      QuizQuestion(question: "Vakuola pada sel tumbuhan dewasa berfungsi untuk...", answers: ["Menyimpan cadangan air dan zat", "Pemberi warna daun", "Pusat respirasi sel", "Sintesis protein"], correctAnswer: 0),
      QuizQuestion(question: "Organel yang menghasilkan energi (ATP) melalui respirasi sel adalah...", answers: ["Mitokondria", "Retikulum endoplasma", "Badan Golgi", "Lisosom"], correctAnswer: 0),
      QuizQuestion(question: "Pusat pengendali seluruh aktivitas sel berada di dalam...", answers: ["Nukleus", "Ribosom", "Kloroplas", "Plastida"], correctAnswer: 0),
      QuizQuestion(question: "Jalur transportasi zat di dalam sel yang dikelilingi membran disebut...", answers: ["Retikulum Endoplasma", "Vakuola", "Sentriol", "Dinding sel"], correctAnswer: 0),
      QuizQuestion(question: "Pigmen hijau yang terdapat pada kloroplas tumbuhan dinamakan...", answers: ["Klorofil", "Karoten", "Antosianin", "Xantofil"], correctAnswer: 0),
      QuizQuestion(question: "Badan Golgi pada sel tumbuhan sering juga disebut dengan istilah...", answers: ["Diktiosom", "Kromoplas", "Leukoplas", "Tonoplas"], correctAnswer: 0),
      QuizQuestion(question: "Cairan sel tempat organel-organel sel berada disebut...", answers: ["Sitoplasma", "Nukleoplasma", "Matriks", "Serum"], correctAnswer: 0),
      QuizQuestion(question: "Bagian sel yang bersifat selektif permeabel adalah...", answers: ["Membran sel", "Dinding sel", "Kapsul", "Pori sel"], correctAnswer: 0),
    ];
  }

  // 4. 10 Soal Spesifik untuk Topik: Interaksi Komponen Ekosistem
  else if (widget.topic.title.contains("Ekosistem")) {
    return [
      QuizQuestion(question: "Komponen biotik dalam ekosistem meliputi...", answers: ["Produsen, konsumen, dan pengurai", "Suhu, tanah, dan air", "Cahaya, kelembapan, dan udara", "Batu, mineral, dan gas"], correctAnswer: 0),
      QuizQuestion(question: "Hubungan makan dan dimakan antar makhluk hidup membentuk...", answers: ["Rantai makanan", "Jaring laba-laba", "Siklus biogeokimia", "Habitat alami"], correctAnswer: 0),
      QuizQuestion(question: "Organisme yang mampu membuat makanannya sendiri melalui fotosintesis disebut...", answers: ["Produsen", "Konsumen tingkat I", "Karnivora", "Pengurai"], correctAnswer: 0),
      QuizQuestion(question: "Bakteri dan jamur di dalam ekosistem berperan sebagai...", answers: ["Pengurai (Dekomposer)", "Produsen utama", "Konsumen puncak", "Parasit"], correctAnswer: 0),
      QuizQuestion(question: "Simbiosis antara lebah dan bunga mawar termasuk dalam...", answers: ["Simbiosis mutualisme", "Simbiosis komensalisme", "Simbiosis parasitisme", "Predasi"], correctAnswer: 0),
      QuizQuestion(question: "Kumpulan dari berbagai populasi yang hidup dalam suatu daerah disebut...", answers: ["Komunitas", "Individu", "Biosfer", "Ekosistem"], correctAnswer: 0),
      QuizQuestion(question: "Interaksi antar makhluk hidup di mana satu pihak untung dan pihak lain dirugikan disebut...", answers: ["Parasitisme", "Mutualisme", "Komensalisme", "Netralisme"], correctAnswer: 0),
      QuizQuestion(question: "Peran tumbuhan hijau dalam rantai makanan adalah sebagai...", answers: ["Produsen", "Konsumen II", "Dekomposer", "Karnivora"], correctAnswer: 0),
      QuizQuestion(question: "Aliran energi dalam ekosistem diawali dari...", answers: ["Matahari", "Tanah", "Air", "Udara"], correctAnswer: 0),
      QuizQuestion(question: "Ilmu yang mempelajari hubungan timbal balik antara makhluk hidup dan lingkungannya adalah...", answers: ["Ekologi", "Anatomi", "Genetika", "Fisiologi"], correctAnswer: 0),
    ];
  }

  // 5. Soal Cadangan Umum (Jika ada topik lain)
  return [
    QuizQuestion(question: "Apa inti pembahasan utama dari topik ini?", answers: ["Konsep dan karakteristik dasar", "Hanya hafalan rumus", "Eksperimen kimia", "Sistem komputer"], correctAnswer: 0),
    QuizQuestion(question: "Manakah komponen penting yang dipelajari?", answers: ["Struktur dan fungsi", "Sejarah kuno", "Jaringan LAN", "Bahasa pemograman"], correctAnswer: 0),
    QuizQuestion(question: "Bagaimana proses dasar dari sistem tersebut?", answers: ["Berjalan secara terstruktur", "Terjadi secara acak", "Manual sepenuhnya", "Tidak ada alur"], correctAnswer: 0),
    QuizQuestion(question: "Apa fungsi dari elemen pendukung materi ini?", answers: ["Menunjang efisiensi sistem", "Memperlambat proses", "Menghilangkan fungsi", "Hiasan visual"], correctAnswer: 0),
    QuizQuestion(question: "Istilah manakah yang paling sering digunakan?", answers: ["Sistem dan Struktur", "Gravitasi", "Kompilasi", "Protokol"], correctAnswer: 0),
    QuizQuestion(question: "Mengapa pemahaman materi ini penting?", answers: ["Sebagai fondasi biologi", "Hanya syarat ujian", "Tidak berpengaruh", "Analisis angka"], correctAnswer: 0),
    QuizQuestion(question: "Karakteristik apa yang paling mencolok?", answers: ["Memiliki pola spesifik", "Berubah-ubah terus", "Tidak dapat diamati", "Statis pasif"], correctAnswer: 0),
    QuizQuestion(question: "Proses ini berhubungan langsung dengan...", answers: ["Kelangsungan fungsi biologis", "Sistem operasi", "Kabel jaringan", "Mata uang"], correctAnswer: 0),
    QuizQuestion(question: "Apa kesimpulan umum dari materi ini?", answers: ["Komponen bekerja sinergis", "Bagian berjalan sendiri", "Tidak ada hubungan", "Dibatasi waktu"], correctAnswer: 0),
    QuizQuestion(question: "Evaluasi akhir apa yang biasanya diuji?", answers: ["Analisis struktur dan fungsi", "Kecepatan mengetik", "Perhitungan IP", "Desain UI"], correctAnswer: 0),
  ];
}
  void selectAnswer(int index) {
    if (answered) return;

    setState(() {
      selectedAnswer = index;
    });
  }

  void checkAnswer() {
    if (selectedAnswer == -1) return;

    setState(() {
      answered = true;

      if (questions[currentQuestion].isCorrectAnswer(selectedAnswer)) {
        score++;
      }
    });
  }

  Future<void> nextQuestion() async {
    if (currentQuestion < questions.length - 1) {
      setState(() {
        currentQuestion++;
        selectedAnswer = -1;
        answered = false;
      });
      return;
    }

    ScaffoldMessenger.of(context).clearSnackBars();

    try {
      // Simpan hasil kuis, baik guest maupun user yang login.
      await ProgressController.saveProgress(
        widget.topic.title,
        score,
        questions.length,
      );

      // Simpan XP dan statistik k secara lokal.
      final xpEarned =
          await LearningStatsController.recordQuizCompletion(
        topicTitle: widget.topic.title,
        score: score,
        totalQuestions: questions.length,
      );

      // Kirim skor ke server (leaderboard). Best effort: gagal = tetap lokal.
      if (!widget.isGuest) {
        ApiService().submitScore(
          score: score * 10,
          category: widget.topic.title,
        );
      }

      if (!mounted) return;

      setState(() {
        quizFinished = true;
      });

      if (xpEarned) {
        final perfectScore = score == questions.length;
        final earnedXp = perfectScore ? 75 : 50;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Keren! Kamu mendapatkan $earnedXp XP!',
            ),
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      // Beri tahu guest bahwa hasilnya tersimpan di perangkat.
      if (widget.isGuest) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Hasil kuis tersimpan di perangkat! Login untuk melihat progresmu.',
            ),
            duration: const Duration(seconds: 4),
            backgroundColor: const Color(0xFF12372A),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Sign In',
              textColor: const Color(0xFF8BE0A7),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginPage(),
                  ),
                );
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        quizFinished = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kuis selesai, tetapi progres gagal disimpan.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void resetQuiz() {
    setState(() {
      currentQuestion = 0;
      selectedAnswer = -1;
      score = 0;
      answered = false;
      quizFinished = false;
    });
  }

  YoutubePlayerController? _youtubeController;

  // ---------------------------------------------------- penanda baca
  final ScrollController _scroll = ScrollController();
  final GlobalKey _materialKey = GlobalKey();
  late final ValueNotifier<double> _readProgress = ValueNotifier<double>(
    ReadingController.get(widget.topic.title)?.progress ?? 0,
  );
  Timer? _saveTimer;
  bool _tracking = false;

  /// Posisi scroll saat ujung bawah materi terlihat (materi habis dibaca).
  double? _materialEnd() {
    final box = _materialKey.currentContext?.findRenderObject();
    if (box == null || !_scroll.hasClients) return null;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 1).offset;
  }

  void _onScroll() {
    if (!_tracking) return;
    final end = _materialEnd();
    if (end == null) return;
    final now = end <= 0 ? 1.0 : (_scroll.offset / end).clamp(0.0, 1.0);
    if (now > _readProgress.value) _readProgress.value = now;

    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), _saveMark);
  }

  void _saveMark() {
    ReadingController.save(widget.topic.title, _readProgress.value);
  }

  /// Saat materi dibuka lagi, lompat ke bagian terakhir yang dibaca.
  void _resumeReading() {
    if (!mounted) return;
    final mark = ReadingController.get(widget.topic.title);
    final end = _materialEnd();
    _tracking = true;
    if (mark == null || !mark.inProgress || end == null || end <= 0) return;

    _scroll.jumpTo(
      (end * mark.progress).clamp(0.0, _scroll.position.maxScrollExtent),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Melanjutkan dari ${mark.percent}% materi.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        persist: false,
        action: SnackBarAction(
          label: 'Dari awal',
          onPressed: () {
            if (!_scroll.hasClients) return;
            _scroll.animateTo(
              0,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
            );
          },
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _resumeReading());
    _loadQuestionsFromApi();
    if (widget.topic.videoId != null && widget.topic.videoId!.isNotEmpty) {
      _youtubeController = YoutubePlayerController.fromVideoId(
        videoId: widget.topic.videoId!,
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

  Future<void> _loadQuestionsFromApi() async {
    try {
      final fetched = await ApiService().fetchQuestions(widget.topic.id);
      if (!mounted) return;
      setState(() {
        _apiQuestions = fetched;
        _loadingQuestions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingQuestions = false;
      });
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_tracking) _saveMark();
    _scroll.dispose();
    _readProgress.dispose();
    _youtubeController?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg(lightGreen),
      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(widget.topic.title),
        actions: [
          IconButton(
            tooltip: 'Tampilan',
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: () => showDisplaySettings(context),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: ValueListenableBuilder<double>(
            valueListenable: _readProgress,
            builder: (_, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 4,
              color: const Color(0xFFB4F25A),
              backgroundColor: Colors.white24,
              semanticsLabel: 'Progres membaca materi',
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        controller: _scroll,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
                vertical: MediaQuery.sizeOf(context).width < 600 ? 18 : 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildBiologyIllustration(),
                  const SizedBox(height: 24),
                  KeyedSubtree(key: _materialKey, child: _buildMaterial()),
                  const SizedBox(height: 24),
                  _buildVideoSection(),
                  const SizedBox(height: 24),
                  if (widget.showQuiz && _loadingQuestions)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (widget.showQuiz && questions.isNotEmpty)
                    _buildQuiz(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _topicIcon() => topicVisual(widget.topic).icon;

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF12372A),
            Color(0xFF166534),
            Color(0xFF22A06B),
          ],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;

          final topicArtwork = Container(
            width: compact ? 72 : 104,
            height: compact ? 72 : 104,
            decoration: BoxDecoration(
              color: context.bg(Colors.white.withValues(alpha: 0.13)),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: context.line(Colors.white.withValues(alpha: 0.22)),
              ),
            ),
            child: Icon(
              _topicIcon(),
              size: compact ? 40 : 58,
              color: Colors.white,
            ),
          );

          final topicText = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.topic.category.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFFC9F5D8),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.topic.title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 25 : 34,
                  fontWeight: FontWeight.w800,
                  height: 1.12,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.topic.description,
                style: const TextStyle(
                  color: Color(0xFFE5F5E9),
                  fontSize: 15,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _headerBadge(
                    Icons.signal_cellular_alt_rounded,
                    'Level: ${widget.topic.level}',
                  ),
                  _headerBadge(
                    Icons.menu_book_rounded,
                    'Materi & Quiz',
                  ),
                ],
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                topicArtwork,
                const SizedBox(height: 22),
                topicText,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              topicArtwork,
              const SizedBox(width: 24),
              Expanded(child: topicText),
            ],
          );
        },
      ),
    );
  }

  String _resolveVisualType() {
    final fromDb =
        widget.topic.detailInteraktif?['visual_type']?.toString().toLowerCase();
    if (fromDb != null && fromDb.isNotEmpty) return fromDb;

    final title = widget.topic.title.toLowerCase();
    final cat = widget.topic.category.toLowerCase();
    if (title.contains('tumbuhan') || title.contains('dinding sel')) {
      return 'plant_cell';
    }
    if (title.contains('mitosis') || title.contains('pembelahan')) {
      return 'mitosis';
    }
    if (title.contains('mendel') || title.contains('pewarisan')) {
      return 'mendel';
    }
    if (title.contains('crispr') || title.contains('rekayasa')) {
      return 'crispr';
    }
    if (title.contains('dna') || cat.contains('genetika')) {
      return 'dna';
    }
    if (title.contains('peredaran') || title.contains('jantung')) {
      return 'heart';
    }
    if (title.contains('pernapasan') || title.contains('gas')) {
      return 'lungs';
    }
    if (title.contains('virus')) {
      return 'virus';
    }
    if (title.contains('imun') || cat.contains('imunologi')) {
      return 'immune';
    }
    if (title.contains('energi') || title.contains('biogeokimia')) {
      return 'ecology';
    }
    if (title.contains('ekosistem') || cat.contains('ekologi')) {
      return 'ecosystem';
    }
    if (title.contains('sel') || cat.contains('sel')) {
      return 'cell';
    }
    return 'dna';
  }

  Widget _buildBiologyIllustration() {
    final visualType = _resolveVisualType();
    final dbCaption =
        widget.topic.detailInteraktif?['visual_caption']?.toString();

    String visualTitle;
    String visualDescription;
    IconData visualIcon;

    switch (visualType) {
      case 'cell':
        visualTitle = 'Struktur Internal Sel Eukariotik';
        visualDescription = dbCaption ??
            'Sel memiliki membran plasma, nukleus sebagai pusat kendali, serta organel bermembran.';
        visualIcon = Icons.grain_rounded;
        break;
      case 'plant_cell':
        visualTitle = 'Anatomi Sel Tumbuhan';
        visualDescription = dbCaption ??
            'Dilengkapi dinding sel selulosa kaku, vakuola sentral besar, dan kloroplas untuk fotosintesis.';
        visualIcon = Icons.spa_rounded;
        break;
      case 'mitosis':
        visualTitle = 'Pembelahan Sel & Kromosom';
        visualDescription = dbCaption ??
            'Kromatid ditarik benang spindel menuju kutub berlawanan untuk membagi materi genetik.';
        visualIcon = Icons.call_split_rounded;
        break;
      case 'dna':
        visualTitle = 'Heliks Ganda DNA';
        visualDescription = dbCaption ??
            'Dua untai DNA antiparalel terhubung oleh pasangan basa nitrogen A–T dan G–C.';
        visualIcon = Icons.biotech_rounded;
        break;
      case 'mendel':
        visualTitle = 'Segregasi Alel & Hukum Mendel';
        visualDescription = dbCaption ??
            'Pemisahan alel dominan dan resesif membentuk kombinasi genotipe keturunan.';
        visualIcon = Icons.account_tree_rounded;
        break;
      case 'crispr':
        visualTitle = 'Penyuntingan Genom CRISPR-Cas9';
        visualDescription = dbCaption ??
            'Guide RNA (gRNA) memandu enzim Cas9 memotong urutan DNA target secara presisi.';
        visualIcon = Icons.content_cut_rounded;
        break;
      case 'ecology':
        visualTitle = 'Piramida Energi & Trofik';
        visualDescription = dbCaption ??
            'Aliran energi mengalir dari produsen ke konsumen dengan efisiensi sekitar 10% tiap tingkat.';
        visualIcon = Icons.change_history_rounded;
        break;
      case 'ecosystem':
        visualTitle = 'Jejaring Interaksi Ekosistem';
        visualDescription = dbCaption ??
            'Produsen, konsumen, dan dekomposer saling terhubung menjaga keseimbangan alam.';
        visualIcon = Icons.eco_rounded;
        break;
      case 'heart':
        visualTitle = 'Sirkulasi Peredaran Darah Ganda';
        visualDescription = dbCaption ??
            'Jantung memompa darah kaya CO2 ke paru-paru dan darah kaya O2 ke seluruh tubuh.';
        visualIcon = Icons.favorite_rounded;
        break;
      case 'lungs':
        visualTitle = 'Pertukaran Gas di Alveolus';
        visualDescription = dbCaption ??
            'Difusi oksigen (O2) masuk ke kapiler darah dan karbon dioksida (CO2) dilepaskan ke alveolus.';
        visualIcon = Icons.air_rounded;
        break;
      case 'virus':
        visualTitle = 'Struktur Partikel Virus (Virion)';
        visualDescription = dbCaption ??
            'Asam nukleat (DNA/RNA) dilindungi selubung protein kapsid dan protein paku penempel.';
        visualIcon = Icons.coronavirus_rounded;
        break;
      case 'immune':
        visualTitle = 'Antibodi & Pertahanan Imun';
        visualDescription = dbCaption ??
            'Antibodi berbentuk huruf Y mengenali dan mengikat antigen spesifik untuk menetralkan patogen.';
        visualIcon = Icons.shield_rounded;
        break;
      default:
        visualTitle = 'Biology Visual Lab';
        visualDescription = dbCaption ??
            'Amati gambaran sederhana konsep biologi pada topik ini.';
        visualIcon = Icons.science_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.line(Color(0xFFE4EFE7))),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF12372A).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.bg(lightGreen),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(visualIcon, color: context.fg(primaryColor), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visualTitle,
                      style: TextStyle(
                        color: context.fg(darkColor),
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Biology Visual Lab • Ilustrasi Konsep',
                      style: TextStyle(color: context.fg(Colors.black54), fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.auto_awesome_rounded, color: context.fg(Color(0xFF65A30D))),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            height: 210,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                // Kanvas ilustrasi sengaja tetap terang: garis diagramnya
                // digambar dengan warna untuk latar terang.
                colors: [Color(0xFFF0FDF4), Color(0xFFE7F7EC)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              painter: _BiologyIllustrationPainter(visualType: visualType),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            visualDescription,
            style: TextStyle(
              color: context.fg(Color(0xFF405247)),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Skema ilustratif untuk membantu memahami konsep, bukan gambar mikroskopis berskala.',
            style: TextStyle(color: context.fg(Colors.black45), fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _headerBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.bg(Colors.white.withValues(alpha: 0.14)),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: context.line(Colors.white.withValues(alpha: 0.18)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuiz() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.line(Color(0xFFE4EFE7))),
        boxShadow: [
          BoxShadow(
            color: darkColor.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.quiz_rounded, color: context.fg(primaryColor), size: 27),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Kuis Pemahaman',
                  style: TextStyle(
                    color: context.fg(darkColor),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (quizFinished)
            _buildQuizResult()
          else ...[
            TweenAnimationBuilder<double>(
              tween: Tween<double>(
                end: (currentQuestion + (answered ? 1 : 0)) / questions.length,
              ),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: const Color(0xFFE6EEE8),
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Soal ${currentQuestion + 1} dari ${questions.length}',
              style: TextStyle(
                color: context.fg(Colors.black54),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              questions[currentQuestion].question,
              style: TextStyle(
                color: context.fg(darkColor),
                fontSize: 17,
                height: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            for (int i = 0; i < questions[currentQuestion].answers.length; i++)
              _buildAnswerOption(i),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: selectedAnswer == -1
                    ? null
                    : (answered ? nextQuestion : checkAnswer),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: context.bg(const Color(0xFFE5EAE6)),
                  disabledForegroundColor: context.fg(Colors.black38),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  answered
                      ? (currentQuestion == questions.length - 1
                          ? 'Lihat Hasil'
                          : 'Soal Berikutnya')
                      : 'Periksa Jawaban',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnswerOption(int index) {
    final question = questions[currentQuestion];
    final isSelected = selectedAnswer == index;
    final isCorrect = question.correctAnswer == index;

    Color borderColor = const Color(0xFFE2E8E4);
    Color backgroundColor = Colors.white;
    Color textColor = const Color(0xFF26352C);

    if (answered && isCorrect) {
      borderColor = const Color(0xFF16A34A);
      backgroundColor = const Color(0xFFF0FDF4);
      textColor = const Color(0xFF166534);
    } else if (answered && isSelected) {
      borderColor = const Color(0xFFDC2626);
      backgroundColor = const Color(0xFFFEF2F2);
      textColor = const Color(0xFF991B1B);
    } else if (isSelected) {
      borderColor = primaryColor;
      backgroundColor = lightGreen;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => selectAnswer(index),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: context.bg(backgroundColor),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.line(borderColor), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? primaryColor : context.bg(Color(0xFFF1F5F2)),
                ),
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    color: isSelected ? Colors.white : context.fg(Colors.black54),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  question.answers[index],
                  style: TextStyle(
                    color: context.fg(textColor),
                    fontSize: 14,
                    height: 1.4,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
              if (answered && isCorrect)
                Icon(Icons.check_circle_rounded,
                    color: context.fg(Color(0xFF16A34A))),
              if (answered && isSelected && !isCorrect)
                Icon(Icons.cancel_rounded, color: context.fg(Color(0xFFDC2626))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuizResult() {
    final percentage = (score / questions.length * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.bg(Color(0xFFF7FCF8)),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.line(Color(0xFFD8EADF))),
      ),
      child: Column(
        children: [
          Icon(Icons.emoji_events_rounded,
              color: context.fg(Color(0xFFF59E0B)), size: 54),
          const SizedBox(height: 10),
          Text(
            'Kuis Selesai!',
            style: TextStyle(
              color: context.fg(darkColor),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Skor kamu: $score dari ${questions.length} ($percentage%)',
            style: TextStyle(
              color: context.fg(Color(0xFF405247)),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: resetQuiz,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Ulangi Kuis'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.fg(primaryColor),
                side: const BorderSide(color: primaryColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoSection() {
    final controller = _youtubeController;
    if (controller == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.line(Color(0xFFE4EFE7))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Video Pembelajaran',
            style: TextStyle(
              color: context.fg(darkColor),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: YoutubePlayer(
              controller: controller,
              aspectRatio: 16 / 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaterial() {
    final detail = widget.topic.detailInteraktif;
    final visualType = _resolveVisualType();

    const emojiMap = {
      'cell': '🔬',
      'plant_cell': '🌿',
      'mitosis': '🧬',
      'dna': '🧬',
      'mendel': '🌱',
      'crispr': '✂️',
      'ecology': '♻️',
      'ecosystem': '🌍',
      'heart': '🫀',
      'lungs': '🫁',
      'virus': '🦠',
      'immune': '🛡️',
    };

    final String topicEmoji = emojiMap[visualType] ?? '🔬';
    final String topicFact = detail?['fakta_menarik']?.toString() ??
        'Setiap organisme memiliki karakteristik biologis yang membantu kita memahami kehidupan.';

    final List<Map<String, String>> infoCards = [
      {
        'title': 'Konsep utama',
        'subtitle': 'Pahami dasar materi',
        'description': detail?['konsep_utama']?.toString() ??
            'Baca materi utama untuk memahami konsep dasar dari topik ini.',
        'icon': '📖',
      },
      {
        'title': 'Hubungan biologis',
        'subtitle': 'Pelajari keterkaitannya',
        'description': detail?['hubungan_biologis']?.toString() ??
            'Perhatikan bagaimana konsep yang dipelajari berhubungan dengan struktur, fungsi, atau proses kehidupan.',
        'icon': '🔬',
      },
      {
        'title': 'Penerapan',
        'subtitle': 'Hubungkan dengan kehidupan',
        'description': detail?['penerapan']?.toString() ??
            'Cobalah menghubungkan konsep dalam materi dengan fenomena biologis di sekitar kita.',
        'icon': '🌱',
      },
    ];

    final List<Map<String, String>> summaries = [
      {
        'title': 'Apa inti utama dari ${widget.topic.title}?',
        'content': detail?['ringkasan_poin']?.toString() ??
            widget.topic.description,
      },
      {
        'title': 'Bagaimana penerapan konsep ini dalam kehidupan nyata?',
        'content': detail?['penerapan']?.toString() ??
            'Pelajari penjelasan utama di bagian materi pembelajaran untuk melihat keterkaitannya.',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // HEADER MATERI
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.bg(Colors.white),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.line(Color(0xFFE4EFE7))),
            boxShadow: [
              BoxShadow(
                color: darkColor.withValues(alpha: 0.05),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: context.bg(lightGreen),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: context.fg(primaryColor),
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Materi Pembelajaran',
                          style: TextStyle(
                            color: context.fg(darkColor),
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Jelajahi dan pahami setiap konsep',
                          style: TextStyle(
                            color: context.fg(Colors.black54),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.bg(Color(0xFFFAFCFA)),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.line(Color(0xFFE6EEE8)),
                  ),
                ),
                child: widget.topic.content.trim().isEmpty
                    ? Text(
                        'Materi belum tersedia.',
                        style: TextStyle(
                          color: context.fg(Colors.black54),
                          fontSize: 15,
                        ),
                      )
                    : MarkdownBody(
                        data: widget.topic.content,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet(
                          p: TextStyle(
                            color: context.fg(Color(0xFF26352C)),
                            fontSize: 15,
                            height: 1.8,
                          ),
                          h1: TextStyle(
                            color: context.fg(Color(0xFF16804A)),
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                          h2: TextStyle(
                            color: context.fg(Color(0xFF16804A)),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          h3: TextStyle(
                            color: context.fg(darkColor),
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                          listBullet: TextStyle(
                            color: context.fg(primaryColor),
                            fontSize: 15,
                          ),
                          blockquote: TextStyle(
                            color: context.fg(Colors.black54),
                            fontSize: 14,
                            height: 1.6,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        // KARTU INFORMASI INTERAKTIF
        Row(
          children: [
            Icon(
              Icons.explore_rounded,
              color: context.fg(primaryColor),
              size: 25,
            ),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Jelajahi Konsep',
                style: TextStyle(
                  color: context.fg(darkColor),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        ...infoCards.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              color: context.bg(Colors.white),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: context.line(Color(0xFFE4EFE7)),
                ),
              ),
              child: ExpansionTile(
                initiallyExpanded: item['title'] == 'Konsep utama',
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                childrenPadding: const EdgeInsets.fromLTRB(
                  18,
                  0,
                  18,
                  18,
                ),
                leading: Text(
                  item['icon']!,
                  style: const TextStyle(fontSize: 27),
                ),
                title: Text(
                  item['title']!,
                  style: TextStyle(
                    color: context.fg(darkColor),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(item['subtitle']!),
                iconColor: context.fg(primaryColor),
                collapsedIconColor: context.fg(Colors.black54),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      item['description']!,
                      style: TextStyle(
                        color: context.fg(Color(0xFF37443A)),
                        fontSize: 14,
                        height: 1.7,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // FAKTA MENARIK
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.bg(Color(0xFFE8F8ED)),
                context.bg(Color(0xFFF5FCF6)),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: context.line(Color(0xFFD2EED9)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    topicEmoji,
                    style: const TextStyle(fontSize: 27),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Fakta Menarik',
                      style: TextStyle(
                        color: context.fg(darkColor),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.lightbulb_rounded,
                    color: context.fg(Color(0xFFB7791F)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                topicFact,
                style: TextStyle(
                  color: context.fg(Color(0xFF37443A)),
                  fontSize: 14,
                  height: 1.7,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        // RINGKASAN BUKA-TUTUP
        Row(
          children: [
            Icon(
              Icons.checklist_rounded,
              color: context.fg(primaryColor),
              size: 25,
            ),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Ringkasan Materi',
                style: TextStyle(
                  color: context.fg(darkColor),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(
            color: context.bg(Colors.white),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: context.line(Color(0xFFE4EFE7)),
            ),
          ),
          child: Column(
            children: [
              for (int i = 0; i < summaries.length; i++) ...[
                ExpansionTile(
                  initiallyExpanded: i == 0,
                  leading: CircleAvatar(
                    radius: 17,
                    backgroundColor: context.bg(lightGreen),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: context.fg(primaryColor),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    summaries[i]['title']!,
                    style: TextStyle(
                      color: context.fg(darkColor),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    20,
                    0,
                    20,
                    18,
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        summaries[i]['content']!,
                        style: TextStyle(
                          color: context.fg(Color(0xFF37443A)),
                          height: 1.7,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                if (i < summaries.length - 1)
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _BiologyIllustrationPainter extends CustomPainter {
  final String visualType;

  _BiologyIllustrationPainter({required this.visualType});

  @override
  void paint(Canvas canvas, Size size) {
    switch (visualType) {
      case 'cell':
        _drawCell(canvas, size);
        break;
      case 'plant_cell':
        _drawPlantCell(canvas, size);
        break;
      case 'mitosis':
        _drawMitosis(canvas, size);
        break;
      case 'mendel':
        _drawMendel(canvas, size);
        break;
      case 'crispr':
        _drawCrispr(canvas, size);
        break;
      case 'ecology':
        _drawEnergyPyramid(canvas, size);
        break;
      case 'ecosystem':
        _drawEcosystem(canvas, size);
        break;
      case 'heart':
        _drawCirculation(canvas, size);
        break;
      case 'lungs':
        _drawAlveolus(canvas, size);
        break;
      case 'virus':
        _drawVirus(canvas, size);
        break;
      case 'immune':
        _drawImmune(canvas, size);
        break;
      case 'dna':
      default:
        _drawDna(canvas, size);
        break;
    }
  }

  void _drawDna(Canvas canvas, Size size) {
    final center = size.width / 2;
    final strandA = Paint()
      ..color = const Color(0xFF15803D)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final strandB = Paint()
      ..color = const Color(0xFF0EA5E9)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final rung = Paint()
      ..color = const Color(0xFF86B99A)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final pointsA = <Offset>[];
    final pointsB = <Offset>[];
    for (int i = 0; i <= 80; i++) {
      final y = 16 + (size.height - 32) * i / 80;
      final angle = i / 80 * 2 * math.pi * 2.2;
      pointsA.add(Offset(center - 48 + 42 * math.sin(angle), y));
      pointsB.add(Offset(center + 48 - 42 * math.sin(angle), y));
    }
    for (int i = 0; i < pointsA.length - 1; i++) {
      canvas.drawLine(pointsA[i], pointsA[i + 1], strandA);
      canvas.drawLine(pointsB[i], pointsB[i + 1], strandB);
    }
    for (int i = 3; i < pointsA.length; i += 8) {
      canvas.drawLine(pointsA[i], pointsB[i], rung);
      canvas.drawCircle(
          pointsA[i], 3.2, Paint()..color = const Color(0xFF166534));
      canvas.drawCircle(
          pointsB[i], 3.2, Paint()..color = const Color(0xFF0284C7));
    }
    _label(canvas, 'A', Offset(center - 108, 30), const Color(0xFF166534));
    _label(canvas, 'T', Offset(center + 92, 58), const Color(0xFF0284C7));
    _label(canvas, 'G', Offset(center - 110, size.height - 42),
        const Color(0xFF166534));
    _label(canvas, 'C', Offset(center + 92, size.height - 36),
        const Color(0xFF0284C7));
  }

  void _drawCell(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawOval(
      Rect.fromCenter(
          center: center, width: size.width * 0.62, height: size.height * 0.72),
      Paint()..color = const Color(0xFF65A30D).withValues(alpha: 0.20),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: center, width: size.width * 0.62, height: size.height * 0.72),
      Paint()
        ..color = const Color(0xFF4D8B50)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final nucleus = Offset(center.dx - 12, center.dy - 5);
    canvas.drawCircle(nucleus, 28,
        Paint()..color = const Color(0xFF8B5CF6).withValues(alpha: 0.85));
    canvas.drawCircle(nucleus, 10, Paint()..color = const Color(0xFFC4B5FD));
    _organelle(canvas, Offset(center.dx + 52, center.dy - 34), 22,
        const Color(0xFFF59E0B));
    _organelle(canvas, Offset(center.dx + 55, center.dy + 34), 18,
        const Color(0xFF0EA5E9));
    _organelle(canvas, Offset(center.dx - 65, center.dy + 38), 16,
        const Color(0xFFEC4899));
    _label(canvas, 'Nukleus', const Offset(16, 14), const Color(0xFF6D28D9));
    _label(canvas, 'Mitokondria', Offset(size.width - 115, 16),
        const Color(0xFFB45309));
  }

  void _drawPlantCell(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: center, width: size.width * 0.66, height: size.height * 0.76),
      const Radius.circular(24),
    );
    canvas.drawRRect(
        outerRect, Paint()..color = const Color(0xFF15803D).withValues(alpha: 0.16));
    canvas.drawRRect(
      outerRect,
      Paint()
        ..color = const Color(0xFF166534)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    // Vakuola sentral besar
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(center.dx - 18, center.dy),
          width: size.width * 0.30,
          height: size.height * 0.48),
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.35),
    );
    // Kloroplas hijau
    _organelle(canvas, Offset(center.dx + 58, center.dy - 36), 20,
        const Color(0xFF16A34A));
    _organelle(canvas, Offset(center.dx + 60, center.dy + 36), 20,
        const Color(0xFF16A34A));
    // Nukleus
    canvas.drawCircle(Offset(center.dx + 48, center.dy), 18,
        Paint()..color = const Color(0xFF7C3AED));
    _label(
        canvas, 'Dinding Sel', const Offset(14, 14), const Color(0xFF166534));
    _label(canvas, 'Vakuola Sentral', Offset(14, size.height - 26),
        const Color(0xFF0284C7));
    _label(canvas, 'Kloroplas', Offset(size.width - 102, 14),
        const Color(0xFF15803D));
  }

  void _drawMitosis(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final leftPole = Offset(size.width * 0.24, cy);
    final rightPole = Offset(size.width * 0.76, cy);
    final spindle = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.6;
    for (int i = -2; i <= 2; i++) {
      final targetY = cy + i * 24;
      canvas.drawLine(leftPole, Offset(size.width * 0.43, targetY), spindle);
      canvas.drawLine(rightPole, Offset(size.width * 0.57, targetY), spindle);
      canvas.drawCircle(Offset(size.width * 0.43, targetY), 6,
          Paint()..color = const Color(0xFF16A34A));
      canvas.drawCircle(Offset(size.width * 0.57, targetY), 6,
          Paint()..color = const Color(0xFF0284C7));
    }
    canvas.drawCircle(leftPole, 8, Paint()..color = const Color(0xFFF59E0B));
    canvas.drawCircle(rightPole, 8, Paint()..color = const Color(0xFFF59E0B));
    _label(canvas, 'Sentrosom', const Offset(18, 16), const Color(0xFFB45309));
    _label(canvas, 'Pemisahan Kromatid',
        Offset(size.width * 0.34, size.height - 26), const Color(0xFF166534));
  }

  void _drawMendel(Canvas canvas, Size size) {
    final cx = size.width / 2;
    _pillNode(canvas, Offset(cx - 75, 42), 'Parent: Aa', const Color(0xFF166534));
    _pillNode(canvas, Offset(cx + 75, 42), 'Parent: Aa', const Color(0xFF0284C7));
    final line = Paint()
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(cx - 75, 60), Offset(cx - 115, 138), line);
    canvas.drawLine(Offset(cx - 75, 60), Offset(cx - 38, 138), line);
    canvas.drawLine(Offset(cx + 75, 60), Offset(cx + 38, 138), line);
    canvas.drawLine(Offset(cx + 75, 60), Offset(cx + 115, 138), line);
    _pillNode(canvas, Offset(cx - 115, 154), 'AA (25%)', const Color(0xFF15803D));
    _pillNode(canvas, Offset(cx - 38, 154), 'Aa (25%)', const Color(0xFF22C55E));
    _pillNode(canvas, Offset(cx + 38, 154), 'Aa (25%)', const Color(0xFF22C55E));
    _pillNode(canvas, Offset(cx + 115, 154), 'aa (25%)', const Color(0xFFEA580C));
  }

  void _drawCrispr(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final dnaPaint = Paint()
      ..color = const Color(0xFF166534)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(35, cy - 12), Offset(size.width * 0.47, cy - 12), dnaPaint);
    canvas.drawLine(Offset(size.width * 0.53, cy - 12), Offset(size.width - 35, cy - 12), dnaPaint);
    canvas.drawLine(Offset(35, cy + 12), Offset(size.width * 0.47, cy + 12), dnaPaint);
    canvas.drawLine(Offset(size.width * 0.53, cy + 12), Offset(size.width - 35, cy + 12), dnaPaint);
    // Kompleks Cas9
    canvas.drawCircle(Offset(size.width / 2, cy), 44,
        Paint()..color = const Color(0xFF0EA5E9).withValues(alpha: 0.22));
    canvas.drawCircle(
      Offset(size.width / 2, cy),
      44,
      Paint()
        ..color = const Color(0xFF0284C7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    _label(canvas, 'Enzim Cas9 + gRNA', Offset(size.width / 2 - 58, 18),
        const Color(0xFF0369A1));
    _label(canvas, 'Pemotongan Target DNA',
        Offset(size.width / 2 - 72, size.height - 26), const Color(0xFFDC2626));
  }

  void _drawEnergyPyramid(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final levels = [
      {'w1': 35.0, 'w2': 75.0, 'y1': 24.0, 'y2': 66.0, 'c': const Color(0xFFEA580C), 't': 'Konsumen III (0.1%)'},
      {'w1': 75.0, 'w2': 115.0, 'y1': 68.0, 'y2': 108.0, 'c': const Color(0xFFF59E0B), 't': 'Konsumen II (1%)'},
      {'w1': 115.0, 'w2': 155.0, 'y1': 110.0, 'y2': 148.0, 'c': const Color(0xFF22C55E), 't': 'Konsumen I (10%)'},
      {'w1': 155.0, 'w2': 195.0, 'y1': 150.0, 'y2': 188.0, 'c': const Color(0xFF166534), 't': 'Produsen (100%)'},
    ];
    for (final lv in levels) {
      final path = Path()
        ..moveTo(cx - (lv['w1'] as double), lv['y1'] as double)
        ..lineTo(cx + (lv['w1'] as double), lv['y1'] as double)
        ..lineTo(cx + (lv['w2'] as double), lv['y2'] as double)
        ..lineTo(cx - (lv['w2'] as double), lv['y2'] as double)
        ..close();
      canvas.drawPath(path, Paint()..color = lv['c'] as Color);
      _label(canvas, lv['t'] as String,
          Offset(cx - 52, (lv['y1'] as double) + 12), Colors.white);
    }
  }

  void _drawCirculation(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    // Paru-paru kiri, Jantung tengah, Tubuh kanan
    _pillNode(canvas, Offset(cx - 125, cy), 'Paru-paru', const Color(0xFF0284C7));
    _pillNode(canvas, Offset(cx, cy), 'Jantung', const Color(0xFFDC2626));
    _pillNode(canvas, Offset(cx + 125, cy), 'Seluruh Tubuh', const Color(0xFF166534));
    final oxy = Paint()
      ..color = const Color(0xFFDC2626)
      ..strokeWidth = 3.5;
    final deoxy = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 3.5;
    canvas.drawLine(Offset(cx - 80, cy - 16), Offset(cx - 42, cy - 16), oxy);
    canvas.drawLine(Offset(cx + 42, cy - 16), Offset(cx + 75, cy - 16), oxy);
    canvas.drawLine(Offset(cx + 75, cy + 16), Offset(cx + 42, cy + 16), deoxy);
    canvas.drawLine(Offset(cx - 42, cy + 16), Offset(cx - 80, cy + 16), deoxy);
    _label(canvas, 'Darah Kaya O2', Offset(cx - 45, 22), const Color(0xFFDC2626));
    _label(canvas, 'Darah Kaya CO2', Offset(cx - 48, size.height - 30),
        const Color(0xFF2563EB));
  }

  void _drawAlveolus(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 6);
    canvas.drawCircle(center, 54,
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.25));
    canvas.drawCircle(
      center,
      54,
      Paint()
        ..color = const Color(0xFF0284C7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    // Kapiler darah di bawah alveolus
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(center.dx, center.dy + 66),
              width: 220,
              height: 24),
          const Radius.circular(12)),
      Paint()..color = const Color(0xFFDC2626).withValues(alpha: 0.85),
    );
    _label(canvas, 'Alveolus (O2 masuk)', Offset(center.dx - 55, center.dy - 10),
        const Color(0xFF0369A1));
    _label(canvas, 'Kapiler Darah (Eritrosit)',
        Offset(center.dx - 68, center.dy + 58), Colors.white);
  }

  void _drawImmune(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    // Antibodi berbentuk Y
    final ab = Paint()
      ..color = const Color(0xFF166534)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - 25, cy + 50), Offset(cx - 25, cy), ab);
    canvas.drawLine(Offset(cx - 25, cy), Offset(cx - 65, cy - 42), ab);
    canvas.drawLine(Offset(cx - 25, cy), Offset(cx + 15, cy - 42), ab);
    // Antigen patogen
    canvas.drawCircle(Offset(cx + 42, cy - 46), 24,
        Paint()..color = const Color(0xFFDC2626).withValues(alpha: 0.85));
    _label(canvas, 'Antibodi (IgG)', Offset(cx - 110, cy + 46),
        const Color(0xFF166534));
    _label(canvas, 'Antigen Patogen', Offset(cx + 74, cy - 54),
        const Color(0xFFDC2626));
  }

  void _drawVirus(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.height * 0.28;
    final spikePaint = Paint()
      ..color = const Color(0xFFEA580C)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 18; i++) {
      final angle = i * 2 * math.pi / 18;
      final inner = Offset(center.dx + radius * math.cos(angle),
          center.dy + radius * math.sin(angle));
      final outer = Offset(center.dx + (radius + 18) * math.cos(angle),
          center.dy + (radius + 18) * math.sin(angle));
      canvas.drawLine(inner, outer, spikePaint);
      canvas.drawCircle(outer, 4, Paint()..color = const Color(0xFFEA580C));
    }
    canvas.drawCircle(center, radius,
        Paint()..color = const Color(0xFFFB923C).withValues(alpha: 0.75));
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFB45309)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    _label(canvas, 'Kapsid Protein', const Offset(18, 18),
        const Color(0xFF9A3412));
    _label(canvas, 'Materi Genetik', Offset(size.width - 135, size.height - 28),
        const Color(0xFF9A3412));
  }

  void _drawEcosystem(Canvas canvas, Size size) {
    final ground = Paint()
      ..color = const Color(0xFF86B77A)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(20, size.height - 30),
        Offset(size.width - 20, size.height - 30), ground);
    final sunCenter = Offset(size.width - 55, 42);
    canvas.drawCircle(sunCenter, 20, Paint()..color = const Color(0xFFFBBF24));
    final plant = Paint()
      ..color = const Color(0xFF15803D)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(size.width * 0.28, size.height - 30),
        Offset(size.width * 0.28, size.height * 0.43), plant);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(size.width * 0.23, size.height * 0.55),
            width: 35,
            height: 16),
        Paint()..color = const Color(0xFF22C55E));
    final animal = Paint()..color = const Color(0xFFB77945);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(size.width * 0.56, size.height * 0.67),
            width: 62,
            height: 34),
        animal);
    final mushroomX = size.width * 0.79;
    canvas.drawRect(
        Rect.fromCenter(
            center: Offset(mushroomX, size.height - 43), width: 10, height: 22),
        Paint()..color = const Color(0xFFD6B58B));
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(mushroomX, size.height - 55), width: 32, height: 17),
        Paint()..color = const Color(0xFFDC7865));
    _label(canvas, 'Produsen', Offset(size.width * 0.12, 18),
        const Color(0xFF166534));
    _label(canvas, 'Konsumen', Offset(size.width * 0.43, 18),
        const Color(0xFF8A4B20));
    _label(canvas, 'Dekomposer', Offset(size.width * 0.69, size.height - 22),
        const Color(0xFF9A3412));
  }

  void _pillNode(Canvas canvas, Offset center, String text, Color color) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 88, height: 34),
      const Radius.circular(17),
    );
    canvas.drawRRect(rect, Paint()..color = color);
    _label(canvas, text, Offset(center.dx - 34, center.dy - 7), Colors.white);
  }

  void _organelle(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawOval(
      Rect.fromCenter(
          center: center, width: radius * 2.1, height: radius * 1.35),
      Paint()..color = color.withValues(alpha: 0.82),
    );
  }

  void _label(Canvas canvas, String text, Offset offset, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 150);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _BiologyIllustrationPainter oldDelegate) {
    return oldDelegate.visualType != visualType;
  }
}

  
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../services/ai_tutor_service.dart';
import '../views/widgets/bio_logo.dart';
import '../theme/bio_theme.dart';

/// Layar chat BioBot (AI Tutor).
///
/// Semua pertanyaan dikirim ke backend FastAPI (`POST /api/v1/ai/tutor`),
/// sehingga API key Gemini tetap aman di server dan tidak pernah ikut
/// ter-bundle ke aplikasi web.
class AiTutorScreen extends StatefulWidget {
  const AiTutorScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _ChatMessage {
  const _ChatMessage({required this.fromUser, required this.text});

  final bool fromUser;
  final String text;
}

class _AiTutorScreenState extends State<AiTutorScreen> {
  static const Color _primary = Color(0xFF166534);

  static const List<String> _suggestions = [
    'Apa itu DNA dan mengapa penting?',
    'Apa perbedaan sel hewan dan sel tumbuhan?',
    'Bagaimana virus bereproduksi?',
    'Jelaskan rantai makanan di ekosistem.',
  ];

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _messages.add(_ChatMessage(fromUser: true, text: text));
      _isSending = true;
    });
    _controller.clear();
    // Pertahankan fokus agar keyboard Android TIDAK menutup setelah kirim.
    if (preset == null) _focus.requestFocus();
    _scrollToBottom();

    String reply;
    try {
      reply = await AITutorService.askBioBot(text);
    } catch (error) {
      reply = 'Maaf, BioBot tidak bisa dihubungi saat ini. ($error)';
    }

    if (!mounted) return;
    setState(() {
      _messages.add(_ChatMessage(fromUser: false, text: reply));
      _isSending = false;
    });
    if (preset == null) _focus.requestFocus();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg(Color(0xFFF3F8F4)),
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'BioBot AI Tutor',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Tutor biologi pribadi kamu',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessages()),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    if (_messages.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: _messages.length + (_isSending ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return _buildTypingBubble();
        }
        return _buildBubble(_messages[index]);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.smart_toy, color: context.fg(_primary), size: 38),
              ),
              const SizedBox(height: 16),
              Text(
                'Halo, saya BioBot!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.fg(Color(0xFF12372A)),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tanyakan apa saja tentang biologi: DNA & genetika, sel, '
                'virus, atau ekosistem.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.fg(Colors.black54), height: 1.5),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: _suggestions
                    .map(
                      (suggestion) => ActionChip(
                        label: Text(suggestion),
                        backgroundColor: context.bg(Colors.white),
                        side: BorderSide(
                          color: _primary.withValues(alpha: 0.25),
                        ),
                        onPressed: () => _send(suggestion),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBubble(_ChatMessage message) {
    final isUser = message.fromUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 680),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? _primary : context.bg(Colors.white),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
            ),
          ],
        ),
        child: isUser
            ? Text(
                message.text,
                style: const TextStyle(color: Colors.white, height: 1.4),
              )
            : MarkdownBody(
                data: message.text,
                styleSheet: MarkdownStyleSheet(
                  p: TextStyle(height: 1.5, color: context.fg(Color(0xFF1F2937))),
                ),
              ),
      ),
    );
  }

  Widget _buildTypingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: context.bg(Colors.white),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BioLoader(size: 30),
            const SizedBox(width: 10),
            Text(
              'BioBot sedang menulis...',
              style: TextStyle(color: context.fg(Colors.grey.shade600), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: context.bg(Colors.white),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                // readOnly (bukan enabled:false) supaya fokus & keyboard
                // tidak hilang saat BioBot sedang menjawab.
                readOnly: _isSending,
                minLines: 1,
                maxLines: 4,
                // keyboard teks + tombol "kirim" (bukan Enter baris baru)
                keyboardType: TextInputType.text,
                textCapitalization: TextCapitalization.sentences,
                enableSuggestions: true,
                autocorrect: true,
                textInputAction: TextInputAction.send,
                onEditingComplete: () {}, // jangan unfocus otomatis
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Tanya sesuatu tentang biologi...',
                  filled: true,
                  fillColor: context.bg(Color(0xFFF3F8F4)),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _isSending ? null : () => _send(),
              style: IconButton.styleFrom(
                backgroundColor: _primary,
                disabledBackgroundColor: Colors.grey.shade400,
                padding: const EdgeInsets.all(12),
              ),
              icon: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

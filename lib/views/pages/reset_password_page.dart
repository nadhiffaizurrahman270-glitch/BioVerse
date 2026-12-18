import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/password_reset_service.dart';
import '../widgets/bio_logo.dart';

/// Reset password dua langkah: (1) email -> kode 6 digit dikirim,
/// (2) masukkan kode + password baru. Menutup dengan email bila berhasil.
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  static const Color _green = Color(0xFF166534);
  static const Color _dark = Color(0xFF12372A);
  static const int _cooldownSeconds = 60;

  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);
  final TextEditingController _code = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  final GlobalKey<FormState> _emailForm = GlobalKey<FormState>();
  final GlobalKey<FormState> _resetForm = GlobalKey<FormState>();

  int _step = 0; // 0 = email, 1 = kode + password baru
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _sendCode() async {
    if (_step == 0 && !(_emailForm.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    final error = await PasswordResetService.requestCode(_email.text);
    if (!mounted) return;

    setState(() => _busy = false);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _step = 1);
    _startCooldown();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Jika email terdaftar, kode sudah dikirim. Cek inbox/spam.'),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_resetForm.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    final error = await PasswordResetService.confirm(
      email: _email.text,
      code: _code.text,
      newPassword: _password.text,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context, _email.text.trim());
  }

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFD9E5DC)),
    );
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _green, width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDF4),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Reset Password'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE4EFE7)),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _step == 0 ? _buildEmailStep() : _buildResetStep(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------- langkah 1
  Widget _buildEmailStep() {
    return Form(
      key: _emailForm,
      child: Column(
        key: const ValueKey('step-email'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BioLogo(size: 64)),
          const SizedBox(height: 14),
          const Text(
            'Lupa password?',
            textAlign: TextAlign.center,
            style: TextStyle(color: _dark, fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Masukkan email akunmu. Kami kirim kode 6 digit untuk mengatur password baru.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF68766D), fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            onFieldSubmitted: (_) => _sendCode(),
            decoration: _decoration('Email', Icons.alternate_email_rounded),
            validator: (v) {
              final value = (v ?? '').trim();
              if (value.isEmpty) return 'Email wajib diisi';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
                return 'Format email tidak valid';
              }
              return null;
            },
          ),
          ..._errorBox(),
          const SizedBox(height: 18),
          _primaryButton('Kirim Kode', _busy ? null : _sendCode),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- langkah 2
  Widget _buildResetStep() {
    return Form(
      key: _resetForm,
      child: Column(
        key: const ValueKey('step-reset'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.mark_email_read_rounded, color: _green, size: 52),
          const SizedBox(height: 10),
          const Text(
            'Cek emailmu',
            textAlign: TextAlign.center,
            style: TextStyle(color: _dark, fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            'Kode 6 digit dikirim ke ${_email.text.trim()}. Berlaku 15 menit.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF68766D), fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _code,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              letterSpacing: 10,
              fontWeight: FontWeight.w800,
            ),
            decoration: _decoration('Kode 6 digit', Icons.pin_rounded).copyWith(counterText: ''),
            validator: (v) =>
                (v ?? '').trim().length == 6 ? null : 'Masukkan 6 digit kode',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _password,
            obscureText: _obscure,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            decoration: _decoration(
              'Password baru',
              Icons.lock_outline_rounded,
              suffix: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) =>
                (v ?? '').length >= 6 ? null : 'Minimal 6 karakter',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirm,
            obscureText: _obscure,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            decoration: _decoration('Ulangi password baru', Icons.lock_reset_rounded),
            validator: (v) =>
                v == _password.text ? null : 'Password tidak sama',
          ),
          ..._errorBox(),
          const SizedBox(height: 18),
          _primaryButton('Ubah Password', _busy ? null : _submit),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _step = 0;
                          _error = null;
                        }),
                child: const Text('Ganti email'),
              ),
              TextButton(
                onPressed: (_busy || _cooldown > 0) ? null : _sendCode,
                child: Text(_cooldown > 0 ? 'Kirim ulang ($_cooldown dtk)' : 'Kirim ulang kode'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _errorBox() {
    if (_error == null) return const [];
    return [
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFCA5A5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _primaryButton(String label, VoidCallback? onPressed) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _green,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: _busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
              )
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
      ),
    );
  }
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../widgets/bio_logo.dart';
import 'package:provider/provider.dart';

import '../../controllers/user_controller.dart';
import '../../services/avatar_storage.dart';
import 'avatar_page.dart';
import '../../theme/bio_theme.dart';

class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  static const Color primaryColor = Color(0xFF166534);
  static const Color darkColor = Color(0xFF12372A);
  static const Color backgroundColor = Color(0xFFF0FDF4);

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  int _selectedAvatar = 0;
  Uint8List? _customPhoto;

  bool _loading = false;
  bool _initialized = false;

  String? _loadError;

  final List<String> _avatarPaths = List.generate(
    7,
    (index) => 'assets/image/avatars/avatar_${index + 1}.png',
  );

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  // Memuat profil asli dari UserController (cache lokal + server).
  Future<void> _loadProfile() async {
    final users = context.read<UserController>();
    try {
      if (users.profile == null) await users.load();
      if (!mounted) return;
      _nameController.text = users.profile?.name ?? '';
      _emailController.text = users.profile?.email ?? '';
      _selectedAvatar = users.avatarIndex;
      _customPhoto = await AvatarStorage.load();
      if (users.profile == null) {
        _loadError = 'Profil belum bisa dimuat dari server.';
      }
    } catch (e) {
      _loadError = e.toString();
      debugPrint('Gagal memuat profil: $e');
    } finally {
      if (mounted) setState(() => _initialized = true);
    }
  }

  // Membuka halaman pemilihan avatar.
  Future<void> _changeAvatar() async {
    final result = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => ChooseAvatarPage(
          initialAvatarIndex: _selectedAvatar,
        ),
      ),
    );

    if (!mounted || result == null) return;

    // Foto custom (kalau ada) sudah disimpan oleh halaman avatar.
    final photo = await AvatarStorage.load();
    if (!mounted) return;

    setState(() {
      _selectedAvatar = result;
      _customPhoto = photo;
    });
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final users = context.read<UserController>();

    if (name.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Nama tidak boleh kosong.')),
      );
      return;
    }

    setState(() => _loading = true);

    // Menyimpan ke server (PATCH /users/me) -> tersimpan di PostgreSQL.
    final error = await users.update(name: name, avatarIndex: _selectedAvatar);
    await users.reloadPhoto();

    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red.shade700),
      );
      return;
    }

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Profil berhasil diperbarui!'),
        backgroundColor: primaryColor,
      ),
    );
    navigator.pop(true);
  }

  // Menampilkan PNG avatar.
  Widget _buildAvatar({
    required int index,
    required double size,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.bg(Colors.white),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: _customPhoto != null
          ? Image.memory(
              _customPhoto!,
              fit: BoxFit.cover,
            )
          : Image.asset(
        _avatarPaths[index],
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: primaryColor,
            alignment: Alignment.center,
            child: Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: size * 0.48,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg(backgroundColor),
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: context.bg(Colors.white),
        foregroundColor: context.fg(darkColor),
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: EdgeInsets.all(
                  MediaQuery.sizeOf(context).width < 400 ? 18 : 28,
                ),
                decoration: BoxDecoration(
                  color: context.bg(Colors.white),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Profile',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: context.fg(darkColor),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Personalisasi identitasmu di BioVerse.',
                      style: TextStyle(
                        color: context.fg(Colors.black54),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Avatar yang sedang digunakan.
                    Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: primaryColor,
                                width: 3,
                              ),
                            ),
                            child: _buildAvatar(
                              index: _selectedAvatar,
                              size: 112,
                            ),
                          ),

                          const SizedBox(height: 14),

                          Text(
                            'Your Avatar',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: context.fg(darkColor),
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            'Pilih karakter favoritmu untuk BioVerse.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: context.fg(Colors.black54),
                              fontSize: 13,
                            ),
                          ),

                          const SizedBox(height: 18),

                          OutlinedButton.icon(
                            onPressed:
                                _initialized && !_loading
                                    ? _changeAvatar
                                    : null,
                            icon: const Icon(
                              Icons.face_retouching_natural_rounded,
                            ),
                            label: const Text('Change Avatar'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: context.fg(primaryColor),
                              side: const BorderSide(
                                color: primaryColor,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Nama pengguna.
                    Text(
                      'Full Name',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.fg(darkColor),
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextField(
                      controller: _nameController,
                      enabled: _initialized && !_loading,
                      decoration: InputDecoration(
                        hintText: 'Enter your name',
                        prefixIcon: const Icon(
                          Icons.person_outline,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: primaryColor,
                            width: 2,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Email Address
                    Text(
                      'Email Address',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.fg(darkColor),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _emailController,
                      readOnly: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.email_outlined),
                        filled: true,
                        fillColor: context.bg(Color(0xFFF5F7F5)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    if (!_initialized)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: BioLoadingView(label: 'Memuat profil...', size: 48),
                      ),

                    if (_loadError != null && _initialized)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _loadError!,
                          style: TextStyle(
                            color: context.fg(Colors.red),
                            fontSize: 12,
                          ),
                        ),
                      ),

                    const SizedBox(height: 28),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed:
                            (!_initialized || _loading) ? null : _saveProfile,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(_loading ? 'Saving...' : 'Save Changes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

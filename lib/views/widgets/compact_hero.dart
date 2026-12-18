import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../pages/app_shell.dart';
import 'bio_avatar.dart';

/// Sapaan beranda versi HP: ringkas, avatar di samping nama, dua tombol sejajar.
class CompactHero extends StatelessWidget {
  const CompactHero({
    super.key,
    required this.name,
    required this.avatarIndex,
    required this.photoBytes,
  });

  final String name;
  final int avatarIndex;
  final Uint8List? photoBytes;

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF12372A), Color(0xFF166534)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, $name',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Mau belajar biologi apa hari ini?',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              BioVerseAvatar(
                avatarIndex: avatarIndex,
                photoBytes: photoBytes,
                radius: 30,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => AppShell.goToTab(context, AppShell.tabLearn),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB4F25A),
                    foregroundColor: const Color(0xFF0B3D1F),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: shape,
                  ),
                  child: const Text(
                    'Mulai Belajar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => AppShell.goToTab(context, AppShell.tabAi),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: shape,
                  ),
                  child: const Text(
                    'Tanya BioBot',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

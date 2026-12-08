import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Avatar pengguna: foto custom > URL > avatar bawaan.
class BioVerseAvatar extends StatelessWidget {
  final int avatarIndex;
  final double radius;
  final String? photoUrl;
  final Uint8List? photoBytes;

  const BioVerseAvatar({
    super.key,
    required this.avatarIndex,
    this.radius = 28,
    this.photoUrl,
    this.photoBytes,
  });

  static const Color primaryColor = Color(0xFF166534);

  static const List<String> avatars = [
    'assets/image/avatars/avatar_1.png',
    'assets/image/avatars/avatar_2.png',
    'assets/image/avatars/avatar_3.png',
    'assets/image/avatars/avatar_4.png',
    'assets/image/avatars/avatar_5.png',
    'assets/image/avatars/avatar_6.png',
    'assets/image/avatars/avatar_7.png',
  ];

  @override
  Widget build(BuildContext context) {
    final safeIndex =
        avatarIndex >= 0 && avatarIndex < avatars.length ? avatarIndex : 0;

    Widget image;
    if (photoBytes != null) {
      image = Image.memory(photoBytes!, fit: BoxFit.cover);
    } else if (photoUrl != null && photoUrl!.isNotEmpty) {
      image = Image.network(
        photoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _asset(safeIndex),
      );
    } else {
      image = _asset(safeIndex);
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: primaryColor,
      child: ClipOval(
        child: SizedBox(width: radius * 2, height: radius * 2, child: image),
      ),
    );
  }

  Widget _asset(int index) => Image.asset(
        avatars[index],
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            Icon(Icons.person_rounded, size: radius, color: Colors.white),
      );
}

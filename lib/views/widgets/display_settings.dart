import 'package:flutter/material.dart';

import '../../controllers/display_controller.dart';

/// Lembar "Tampilan": tema dan ukuran huruf. Perubahan langsung terlihat.
Future<void> showDisplaySettings(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _DisplaySettingsSheet(),
  );
}

class _DisplaySettingsSheet extends StatelessWidget {
  const _DisplaySettingsSheet();

  static const _modes = [
    (ThemeMode.light, 'Terang', Icons.light_mode_rounded),
    (ThemeMode.dark, 'Gelap', Icons.dark_mode_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tampilan', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Text('Tema', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: DisplayController.themeMode,
              builder: (_, current, _) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (mode, label, icon) in _modes)
                    ChoiceChip(
                      avatar: Icon(icon, size: 18),
                      showCheckmark: false,
                      label: Text(label),
                      selected: current == mode,
                      onSelected: (_) => DisplayController.setThemeMode(mode),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('Ukuran huruf', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            ValueListenableBuilder<double>(
              valueListenable: DisplayController.textScale,
              builder: (_, current, _) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < DisplayController.textScales.length; i++)
                    ChoiceChip(
                      label: Text(DisplayController.textScaleLabels[i]),
                      selected: current == DisplayController.textScales[i],
                      onSelected: (_) => DisplayController.setTextScale(
                        DisplayController.textScales[i],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Contoh: Sel adalah unit terkecil penyusun makhluk hidup.',
              style: TextStyle(fontSize: 15, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../models/biology_topic.dart';
import '../../theme/bio_theme.dart';

/// Cara mengurutkan daftar materi.
enum TopicSort {
  defaultOrder('Urutan bawaan', Icons.format_list_numbered_rounded),
  titleAsc('Judul A-Z', Icons.sort_by_alpha_rounded),
  easyFirst('Mudah ke sulit', Icons.trending_up_rounded),
  hardFirst('Sulit ke mudah', Icons.trending_down_rounded);

  const TopicSort(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// 0 = pemula, 1 = menengah, 2 = lanjut (mengenali istilah Inggris/Indonesia).
int levelRank(String level) {
  final l = level.toLowerCase();
  if (l.contains('begin') || l.contains('pemula') || l.contains('dasar') || l.contains('mudah')) {
    return 0;
  }
  if (l.contains('advanc') || l.contains('lanjut') || l.contains('sulit') || l.contains('expert')) {
    return 2;
  }
  return 1;
}

/// Pilihan filter & urutan materi.
class TopicFilter {
  const TopicFilter({
    this.levelRank,
    this.category,
    this.sort = TopicSort.defaultOrder,
  });

  final int? levelRank;
  final String? category;
  final TopicSort sort;

  bool get isActive =>
      levelRank != null || category != null || sort != TopicSort.defaultOrder;

  TopicFilter withLevel(int? value) =>
      TopicFilter(levelRank: value, category: category, sort: sort);

  TopicFilter withCategory(String? value) =>
      TopicFilter(levelRank: levelRank, category: value, sort: sort);

  TopicFilter withSort(TopicSort value) =>
      TopicFilter(levelRank: levelRank, category: category, sort: value);
}

/// Menerapkan pencarian + filter level/kategori + urutan.
List<BiologyTopic> applyTopicFilter(
  List<BiologyTopic> topics,
  TopicFilter filter, {
  String query = '',
}) {
  final q = query.trim().toLowerCase();

  final result = topics.where((t) {
    if (filter.levelRank != null && levelRank(t.level) != filter.levelRank) {
      return false;
    }
    if (filter.category != null &&
        t.category.toLowerCase() != filter.category!.toLowerCase()) {
      return false;
    }
    if (q.isEmpty) return true;
    return t.title.toLowerCase().contains(q) ||
        t.description.toLowerCase().contains(q) ||
        t.category.toLowerCase().contains(q);
  }).toList();

  int byTitle(BiologyTopic a, BiologyTopic b) =>
      a.title.toLowerCase().compareTo(b.title.toLowerCase());

  switch (filter.sort) {
    case TopicSort.defaultOrder:
      break;
    case TopicSort.titleAsc:
      result.sort(byTitle);
    case TopicSort.easyFirst:
      result.sort((a, b) {
        final c = levelRank(a.level).compareTo(levelRank(b.level));
        return c != 0 ? c : byTitle(a, b);
      });
    case TopicSort.hardFirst:
      result.sort((a, b) {
        final c = levelRank(b.level).compareTo(levelRank(a.level));
        return c != 0 ? c : byTitle(a, b);
      });
  }
  return result;
}

/// Baris chip filter level + kategori + tombol urutkan (hemat tempat: bisa
/// digeser horizontal).
class TopicFilterBar extends StatelessWidget {
  const TopicFilterBar({
    super.key,
    required this.topics,
    required this.filter,
    required this.onChanged,
    this.padding = EdgeInsets.zero,
  });

  final List<BiologyTopic> topics;
  final TopicFilter filter;
  final ValueChanged<TopicFilter> onChanged;
  final EdgeInsetsGeometry padding;

  static const Color _green = Color(0xFF16804A);

  @override
  Widget build(BuildContext context) {
    if (topics.isEmpty) return const SizedBox.shrink();

    // Level & kategori yang benar-benar ada pada data.
    final levels = <int, String>{};
    for (final t in topics) {
      levels.putIfAbsent(levelRank(t.level), () => t.level);
    }
    final levelKeys = levels.keys.toList()..sort();
    final categories = topics.map((t) => t.category).toSet().toList()..sort();

    Widget row(List<Widget> children) => SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: padding,
            children: children,
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row([
          _SortButton(
            current: filter.sort,
            onSelected: (s) => onChanged(filter.withSort(s)),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Semua level',
            selected: filter.levelRank == null,
            onTap: () => onChanged(filter.withLevel(null)),
          ),
          for (final k in levelKeys)
            _FilterChip(
              label: levels[k]!,
              selected: filter.levelRank == k,
              onTap: () => onChanged(filter.withLevel(k)),
            ),
        ]),
        if (categories.length > 1)
          row([
            _FilterChip(
              label: 'Semua kategori',
              selected: filter.category == null,
              onTap: () => onChanged(filter.withCategory(null)),
            ),
            for (final c in categories)
              _FilterChip(
                label: c,
                selected: filter.category?.toLowerCase() == c.toLowerCase(),
                onTap: () => onChanged(filter.withCategory(c)),
              ),
          ]),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
        selectedColor: context.bg(const Color(0xFFD9F2E1)),
        backgroundColor: context.bg(Colors.white),
        side: BorderSide(
          color: selected ? TopicFilterBar._green : context.line(Color(0xFFE0EAE3)),
        ),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
          color: selected ? context.fg(Color(0xFF0B5A32)) : context.fg(Color(0xFF3F4F45)),
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.current, required this.onSelected});

  final TopicSort current;
  final ValueChanged<TopicSort> onSelected;

  @override
  Widget build(BuildContext context) {
    final active = current != TopicSort.defaultOrder;
    return PopupMenuButton<TopicSort>(
      tooltip: 'Urutkan materi',
      initialValue: current,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final s in TopicSort.values)
          PopupMenuItem(
            value: s,
            child: Row(
              children: [
                Icon(s.icon, size: 18, color: context.fg(TopicFilterBar._green)),
                const SizedBox(width: 10),
                Expanded(child: Text(s.label)),
                if (s == current)
                  Icon(Icons.check_rounded, size: 18, color: context.fg(TopicFilterBar._green)),
              ],
            ),
          ),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? context.bg(Color(0xFFD9F2E1)) : context.bg(Colors.white),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active ? TopicFilterBar._green : context.line(Color(0xFFE0EAE3)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(current.icon, size: 16, color: context.fg(TopicFilterBar._green)),
            const SizedBox(width: 6),
            Text(
              active ? current.label : 'Urutkan',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

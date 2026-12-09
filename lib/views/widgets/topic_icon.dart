import 'package:flutter/material.dart';

import '../../models/biology_topic.dart';

/// Ikon + warna aksen sebuah materi.
class TopicVisual {
  const TopicVisual(this.icon, this.color);

  final IconData icon;
  final Color color;
}

class _Rule {
  const _Rule(this.keys, this.visual);

  final List<String> keys;
  final TopicVisual visual;
}

const List<_Rule> _rules = [
  _Rule(['dna', 'genetic', 'genetik', 'gen '], TopicVisual(Icons.biotech_rounded, Color(0xFF7C3AED))),
  _Rule(['mendel', 'heredit', 'pewarisan'], TopicVisual(Icons.account_tree_rounded, Color(0xFF4F46E5))),
  _Rule(['virus'], TopicVisual(Icons.coronavirus_rounded, Color(0xFFEF4444))),
  _Rule(['bakteri', 'bacteria', 'microb', 'mikro'], TopicVisual(Icons.bug_report_rounded, Color(0xFFF59E0B))),
  _Rule(['cell', 'sel '], TopicVisual(Icons.blur_circular_rounded, Color(0xFF0D9488))),
  _Rule(['ecosystem', 'ekosistem', 'lingkungan', 'environment'], TopicVisual(Icons.public_rounded, Color(0xFF2563EB))),
  _Rule(['plant', 'tumbuh', 'fotosintesis', 'photosynth', 'botani'], TopicVisual(Icons.park_rounded, Color(0xFF16A34A))),
  _Rule(['animal', 'hewan', 'zoolog'], TopicVisual(Icons.pets_rounded, Color(0xFFB45309))),
  _Rule(['human', 'manusia', 'anatom', 'tubuh'], TopicVisual(Icons.accessibility_new_rounded, Color(0xFFDB2777))),
  _Rule(['blood', 'darah'], TopicVisual(Icons.bloodtype_rounded, Color(0xFFDC2626))),
  _Rule(['heart', 'jantung', 'sirkulasi'], TopicVisual(Icons.favorite_rounded, Color(0xFFE11D48))),
  _Rule(['brain', 'otak', 'saraf', 'neuro'], TopicVisual(Icons.psychology_rounded, Color(0xFF9333EA))),
  _Rule(['evolusi', 'evolution'], TopicVisual(Icons.timeline_rounded, Color(0xFF0891B2))),
  _Rule(['enzim', 'enzyme', 'protein', 'metabol'], TopicVisual(Icons.science_rounded, Color(0xFFEA580C))),
  _Rule(['water', 'air '], TopicVisual(Icons.water_drop_rounded, Color(0xFF0EA5E9))),
  _Rule(['digest', 'pencernaan'], TopicVisual(Icons.restaurant_rounded, Color(0xFF65A30D))),
  _Rule(['respir', 'pernapasan'], TopicVisual(Icons.air_rounded, Color(0xFF38BDF8))),
  _Rule(['imun', 'immune'], TopicVisual(Icons.shield_rounded, Color(0xFF059669))),
  _Rule(['reproduk'], TopicVisual(Icons.child_care_rounded, Color(0xFFF472B6))),
  _Rule(['hormon', 'hormone'], TopicVisual(Icons.bolt_rounded, Color(0xFFEAB308))),
  _Rule(['fungi', 'jamur'], TopicVisual(Icons.grass_rounded, Color(0xFF92400E))),
  _Rule(['life', 'kehidupan'], TopicVisual(Icons.spa_rounded, Color(0xFF15803D))),
];

/// Cadangan bila tidak ada kata kunci yang cocok / ikon sudah dipakai topik lain.
const List<TopicVisual> _extras = [
  TopicVisual(Icons.local_florist_rounded, Color(0xFFD946EF)),
  TopicVisual(Icons.emoji_nature_rounded, Color(0xFFCA8A04)),
  TopicVisual(Icons.travel_explore_rounded, Color(0xFF0284C7)),
  TopicVisual(Icons.hub_rounded, Color(0xFF7E22CE)),
  TopicVisual(Icons.lightbulb_rounded, Color(0xFFF59E0B)),
  TopicVisual(Icons.extension_rounded, Color(0xFF0F766E)),
  TopicVisual(Icons.explore_rounded, Color(0xFF1D4ED8)),
  TopicVisual(Icons.eco_rounded, Color(0xFF22C55E)),
];

final List<TopicVisual> _pool = [..._extras, ..._rules.map((r) => r.visual)];
final Map<String, TopicVisual> _assigned = {};
final Set<IconData> _used = {};

int _stableHash(String s) =>
    s.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0x7fffffff);

/// Setiap materi mendapat ikon & warna BERBEDA. Dipilih dari kata kunci judul/
/// kategori; jika ikonnya sudah dipakai materi lain, dipilih ikon cadangan.
TopicVisual topicVisual(BiologyTopic topic) {
  final key = '${topic.id}|${topic.title}';
  final cached = _assigned[key];
  if (cached != null) return cached;

  final text = ' ${topic.title} ${topic.category} '.toLowerCase();
  TopicVisual? chosen;

  for (final rule in _rules) {
    if (rule.keys.any(text.contains) && !_used.contains(rule.visual.icon)) {
      chosen = rule.visual;
      break;
    }
  }

  if (chosen == null) {
    final start = _stableHash(topic.title);
    for (var i = 0; i < _pool.length; i++) {
      final candidate = _pool[(start + i) % _pool.length];
      if (!_used.contains(candidate.icon)) {
        chosen = candidate;
        break;
      }
    }
  }

  chosen ??= _pool[_stableHash(topic.title) % _pool.length];
  _used.add(chosen.icon);
  _assigned[key] = chosen;
  return chosen;
}

/// Kompatibilitas dengan kode lama.
IconData topicIcon(BiologyTopic topic) => topicVisual(topic).icon;

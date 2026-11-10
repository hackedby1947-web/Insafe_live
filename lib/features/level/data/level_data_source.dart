import 'package:flutter/material.dart';

import '../../../core/api/api_client.dart';
import '../models/level_models.dart';

/// Source of the My Level data. [ApiLevelDataSource] is used by default;
/// [MockLevelDataSource] can be swapped in for UI work.
abstract class LevelDataSource {
  Future<LevelInfo> fetch();
}

/// Reads the existing `GET /level/info` endpoint (same one the old Level
/// screen uses). Field mapping:
///   current_level, next_level, max_level, progress (0…1),
///   coins_into_level / coins_for_level → EXP, motivation_quote,
///   milestones[] {label, emoji, color "#RRGGBB", min_level, max_level,
///   frame_svga}. No milestones → [kDefaultLevelTiers].
class ApiLevelDataSource implements LevelDataSource {
  ApiLevelDataSource(this._client);

  final ApiClient _client;

  @override
  Future<LevelInfo> fetch() async {
    final raw  = await _client.get('/level/info');
    final data = Map<String, dynamic>.from(raw as Map);
    final level = (data['current_level'] as num?)?.toInt() ?? 1;

    final milestones = (data['milestones'] as List?)
            ?.whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList() ??
        const <Map<String, dynamic>>[];

    return LevelInfo(
      level:     level,
      nextLevel: (data['next_level'] as num?)?.toInt() ?? level + 1,
      maxLevel:  (data['max_level'] as num?)?.toInt() ?? 0,
      expInto:   (data['coins_into_level'] as num?)?.toInt() ?? 0,
      expFor:    (data['coins_for_level'] as num?)?.toInt() ?? 1,
      progress:  ((data['progress'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
      quote:     data['motivation_quote'] as String? ??
          'Keep going! Every live moment makes you stronger.',
      tiers: milestones.isEmpty
          ? kDefaultLevelTiers
          : [for (var i = 0; i < milestones.length; i++) _tier(milestones[i], i)],
    );
  }

  /// API milestone → tier. The frame is the milestone's own `frame_svga`
  /// URL (used as-is, exactly like the old Level screen); the icon comes
  /// from the matching default tier (by name, else by position).
  static LevelTier _tier(Map<String, dynamic> m, int index) {
    final name = m['label'] as String? ?? '';
    final base = kDefaultLevelTiers.firstWhere(
      (t) => t.name.toLowerCase() == name.toLowerCase(),
      orElse: () => kDefaultLevelTiers[index.clamp(0, kDefaultLevelTiers.length - 1)],
    );
    final hex   = (m['color'] as String?)?.replaceFirst('#', '');
    final color = hex != null && hex.length == 6
        ? Color(int.tryParse('FF$hex', radix: 16) ?? base.color.toARGB32())
        : base.color;
    return LevelTier(
      name:           name.isEmpty ? base.name : name,
      emoji:          m['emoji'] as String? ?? base.emoji,
      useDiamondIcon: name.isEmpty ? base.useDiamondIcon : name.toLowerCase() == 'explorer',
      color:          color,
      minLevel:       (m['min_level'] as num?)?.toInt() ?? base.minLevel,
      maxLevel:       (m['max_level'] as num?)?.toInt() ?? base.maxLevel,
      frameUrl:       (m['frame_svga'] as String?)?.trim(),
    );
  }
}

/// Fixed sample data (the reference design's values).
class MockLevelDataSource implements LevelDataSource {
  const MockLevelDataSource();

  @override
  Future<LevelInfo> fetch() async => const LevelInfo(
        level:     7,
        nextLevel: 8,
        expInto:   239000,
        expFor:    300000,
        progress:  0.80,
        quote:     'Keep going! Every live moment makes you stronger.',
        tiers:     kDefaultLevelTiers,
      );
}

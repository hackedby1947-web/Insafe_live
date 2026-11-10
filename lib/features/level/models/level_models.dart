import 'package:flutter/material.dart';

/// One level tier (Seedling, Explorer, …).
class LevelTier {
  const LevelTier({
    required this.name,
    required this.emoji,
    required this.color,
    required this.minLevel,
    required this.maxLevel,
    this.frameUrl,
    this.useDiamondIcon = false,
  });

  final String name;
  /// Small icon shown before the name (🌱, ⭐, 👑).
  final String emoji;
  /// Explorer uses assets/images/diamond.png instead of [emoji].
  final bool   useDiamondIcon;
  final Color  color;
  final int    minLevel;
  /// 0 = no upper limit.
  final int    maxLevel;
  /// Animated SVGA frame from the backend (`milestones[].frame_svga` of
  /// GET /level/info) — the same field the old Level screen used. Null /
  /// empty → a glowing ring is drawn instead.
  final String? frameUrl;

  bool get hasAnimatedFrame => frameUrl?.trim().isNotEmpty ?? false;

  bool contains(int level) =>
      level >= minLevel && (maxLevel == 0 || level <= maxLevel);

  String get rangeLabel =>
      maxLevel > 0 ? 'Lv.$minLevel-$maxLevel' : 'Lv.$minLevel+';
}

enum TierStatus { current, unlocked, locked }

/// Default tiers — used when the API sends no milestones (and as the
/// source of icons for the API tiers, matched by name). They have no
/// frames: frames only come from the backend.
const kDefaultLevelTiers = <LevelTier>[
  LevelTier(
    name: 'Seedling', emoji: '🌱', color: Color(0xFF34D399),
    minLevel: 1, maxLevel: 19,
  ),
  LevelTier(
    name: 'Explorer', emoji: '💎', useDiamondIcon: true, color: Color(0xFF60A5FA),
    minLevel: 20, maxLevel: 39,
  ),
  LevelTier(
    name: 'Rising', emoji: '⭐', color: Color(0xFFFBBF24),
    minLevel: 40, maxLevel: 59,
  ),
  LevelTier(
    name: 'Champion', emoji: '👑', color: Color(0xFFC084FC),
    minLevel: 60, maxLevel: 79,
  ),
];

/// Everything the My Level screen shows.
class LevelInfo {
  const LevelInfo({
    required this.level,
    required this.nextLevel,
    required this.expInto,
    required this.expFor,
    required this.progress,
    required this.quote,
    required this.tiers,
    this.maxLevel = 0,
  });

  final int    level;
  final int    nextLevel;
  /// EXP earned inside the current level.
  final int    expInto;
  /// EXP needed for the whole current level.
  final int    expFor;
  /// 0 … 1.
  final double progress;
  final String quote;
  final List<LevelTier> tiers;
  /// 0 = unknown.
  final int    maxLevel;

  bool get isMax => maxLevel > 0 && level >= maxLevel;
  int  get expLeft => (expFor - expInto).clamp(0, 1 << 31);

  LevelTier? get currentTier {
    for (final t in tiers) {
      if (t.contains(level)) return t;
    }
    return tiers.isEmpty ? null : tiers.last;
  }

  /// The next tier to unlock (the "Next Level" badge in the hero card).
  LevelTier? get nextTier {
    for (final t in tiers) {
      if (t.minLevel > level) return t;
    }
    return null;
  }

  TierStatus statusOf(LevelTier t) {
    if (identical(t, currentTier)) return TierStatus.current;
    return t.minLevel <= level ? TierStatus.unlocked : TierStatus.locked;
  }
}

/// 239000 → "239.0K", 1500000 → "1.5M", 950 → "950".
String formatExp(num n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
  return n.toInt().toString();
}

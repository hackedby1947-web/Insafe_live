import 'dart:async';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:dexo_live/core/widgets/framed_avatar.dart';

import '../../core/api/leaderboard_api.dart';
import '../../core/di/injection.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// Redesigned to match the provided reference screenshot:
///   • Header — back button, title + crown badge, period dropdown, help icon
///   • Pill-style type tabs (icon + label, first one filled when selected)
///   • "Ranking updates in HH:MM:SS" banner + Rewards button
///   • Crowned podium (top 3) with colored glow rings per rank + laurel
///     branches around the #1 spot
///   • Ranked list rows with level tag + diamond score + chevron
///   • Sticky "My Rank" bar at the bottom (shown only when the fetched
///     data contains an entry flagged as the current user — see _Entry.isMe)
///
/// Overflow-safety pass: every Row that mixes fixed-width chips/icons with
/// user-generated text (names, level tags, score labels) is now wrapped in
/// Flexible/FittedBox with ellipsis, so long names, big numbers, or narrow
/// screens degrade gracefully instead of throwing a RenderFlex overflow.
///
/// Data source, API call and field-mapping logic are unchanged from the
/// original implementation.
/// ─────────────────────────────────────────────────────────────────────────

class _Palette {
  static const bg0 = Color(0xFF0A0714);
  static const bg1 = Color(0xFF150B28);
  static const glass = Color(0x14FFFFFF);
  static const glassBorder = Color(0x1FFFFFFF);
  static const ink = Color(0xFFF5F3FF);
  static const sub = Color(0xFF9490B5);
  static const diamond = Color(0xFF4FC3F7);
  static const purpleChip = Color(0xFF2F1F52);
  static const purpleChipText = Color(0xFFC9AEFF);

  static const gold = [Color(0xFFFFE9A8), Color(0xFFFFC24B), Color(0xFFB8760F)];
  static const blue = [Color(0xFFAFD9FF), Color(0xFF4E8FE0), Color(0xFF2C5FA8)];
  static const rust = [Color(0xFFE8A374), Color(0xFFC0552E), Color(0xFF8A3418)];
  static const violet = [Color(0xFFB98BFF), Color(0xFF8B5CF6), Color(0xFF5B2FD1)];

  static List<Color> rankGradient(int rank) {
    if (rank == 1) return gold;
    if (rank == 2) return blue;
    if (rank == 3) return rust;
    return violet;
  }
}

/// Normalized view of a leaderboard row, keeping the original field-mapping
/// rules (gifting vs agency payload shapes) in one place.
class _Entry {
  final String name;
  final String? avatarUrl;
  final String? frameUrl;
  final int score;
  final String sub;
  final bool isMe;

  _Entry({
    required this.name,
    required this.avatarUrl,
    required this.frameUrl,
    required this.score,
    required this.sub,
    required this.isMe,
  });

  factory _Entry.from(Map<String, dynamic> item, bool isAgency) {
    final name = isAgency
        ? item['name'] as String? ?? ''
        : item['display_name'] as String? ?? item['username'] as String? ?? '';
    final avatar = isAgency ? item['logo_url'] as String? : item['avatar_url'] as String?;
    final frameUrl = isAgency ? null : item['frame_url'] as String?;
    final score = item['score'] as int? ?? item['total_diamonds'] as int? ?? 0;
    final sub = isAgency ? '${item['member_count'] ?? 0} members' : 'Lv. ${item['level'] ?? 1}';
    final isMe = item['is_me'] == true || item['isMe'] == true || item['is_current_user'] == true;
    return _Entry(name: name, avatarUrl: avatar, frameUrl: frameUrl, score: score, sub: sub, isMe: isMe);
  }
}

class LeaderboardScreen extends StatefulWidget {
  /// Optional hooks — the original screen had no navigation/side-effects,
  /// so these default to safe no-ops and never break existing call sites.
  final VoidCallback? onBack;
  final VoidCallback? onRewardsTap;
  final VoidCallback? onGoLive;
  final ValueChanged<Map<String, dynamic>>? onEntryTap;

  const LeaderboardScreen({
    super.key,
    this.onBack,
    this.onRewardsTap,
    this.onGoLive,
    this.onEntryTap,
  });

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final _api = getIt<LeaderboardApi>();

  static const _types = ['gifting', 'agency', 'income'];
  static const _periods = ['daily', 'weekly', 'monthly'];
  static const _typeLabels = ['Gifting', 'Agency', 'Income'];
  static const _typeIcons = [
    Icons.card_giftcard_rounded,
    Icons.apartment_rounded,
    Icons.diamond_rounded,
  ];
  static const _periodLabels = ['Today', 'This Week', 'This Month'];
  static const _periodSubtitles = [
    'Top creators today',
    'Top creators this week',
    'Top creators this month',
  ];

  int _typeIndex = 0;
  int _periodIndex = 1;

  List<Map<String, dynamic>> _data = [];
  bool _loading = true;
  String? _error;

  Timer? _clock;
  Duration _timeLeft = Duration.zero;

  bool get _isAgency => _typeIndex == 1;

  @override
  void initState() {
    super.initState();
    _load();
    _startClock();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getLeaderboard(
        type: _types[_typeIndex],
        period: _periods[_periodIndex],
      );
      if (mounted) setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _onTypeChanged(int i) {
    if (i == _typeIndex) return;
    setState(() => _typeIndex = i);
    _load();
  }

  void _onPeriodChanged(int i) {
    if (i == _periodIndex) return;
    setState(() => _periodIndex = i);
    _load();
    _tickClock();
  }

  // Purely local/decorative countdown to the next period boundary — does
  // not depend on any server data, so it can't misrepresent real state.
  void _startClock() {
    _tickClock();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tickClock());
  }

  void _tickClock() {
    final now = DateTime.now();
    late DateTime target;
    switch (_periodIndex) {
      case 0:
        target = DateTime(now.year, now.month, now.day + 1);
        break;
      case 2:
        target = DateTime(now.year, now.month + 1, 1);
        break;
      case 1:
      default:
        final daysUntilMonday = (8 - now.weekday) % 7;
        final addDays = daysUntilMonday == 0 ? 7 : daysUntilMonday;
        target = DateTime(now.year, now.month, now.day + addDays);
        break;
    }
    if (mounted) setState(() => _timeLeft = target.difference(now));
  }

  void _openPeriodPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _PeriodSheet(
        labels: _periodLabels,
        selected: _periodIndex,
        onSelect: (i) {
          Navigator.pop(context);
          _onPeriodChanged(i);
        },
      ),
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: _GlassPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC24B), size: 20),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'How ranking works',
                      style: TextStyle(color: _Palette.ink, fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Rankings are based on activity for the selected category and time '
                    'period, and refresh automatically when the countdown ends.',
                style: TextStyle(color: _Palette.sub, fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: _GradientButton(label: 'Got it', onTap: () => Navigator.pop(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myEntryIndex = _data.indexWhere((e) => _Entry.from(e, _isAgency).isMe);

    return Scaffold(
      backgroundColor: _Palette.bg0,
      body: Stack(
        children: [
          const _AmbientBackground(),
          SafeArea(
            child: Column(
              children: [
                _Header(
                  subtitle: _periodSubtitles[_periodIndex],
                  periodLabel: _periodLabels[_periodIndex],
                  onBack: widget.onBack,
                  onPeriodTap: _openPeriodPicker,
                  onHelpTap: _showHelp,
                ),
                _TypeTabs(
                  labels: _typeLabels,
                  icons: _typeIcons,
                  selected: _typeIndex,
                  onChanged: _onTypeChanged,
                ),
                const SizedBox(height: 12),
                _CountdownBanner(timeLeft: _timeLeft, onRewardsTap: widget.onRewardsTap),
                const SizedBox(height: 6),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
          if (myEntryIndex != -1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _MyRankBar(
                rank: myEntryIndex + 1,
                entry: _Entry.from(_data[myEntryIndex], _isAgency),
                onGoLive: widget.onGoLive,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 40,
          height: 40,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            valueColor: AlwaysStoppedAnimation(Color(0xFFB98BFF)),
          ),
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: _GlassPanel(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.satellite_alt_rounded, color: Color(0xFFB98BFF), size: 34),
              const SizedBox(height: 12),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _Palette.sub, fontSize: 12.5)),
              const SizedBox(height: 16),
              _GradientButton(label: 'Retry', onTap: _load),
            ],
          ),
        ),
      );
    }
    if (_data.isEmpty) {
      return Center(
        child: _GlassPanel(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC24B), size: 40),
              SizedBox(height: 10),
              Text('No rankings yet',
                  style: TextStyle(color: _Palette.ink, fontSize: 15, fontWeight: FontWeight.w700)),
              SizedBox(height: 4),
              Text('Go live and climb the board',
                  style: TextStyle(color: _Palette.sub, fontSize: 12)),
            ],
          ),
        ),
      );
    }

    final top3 = _data.take(3).toList();
    final rest = _data.skip(3).toList();
    final hasMyBar = _data.any((e) => _Entry.from(e, _isAgency).isMe);

    return RefreshIndicator(
      onRefresh: _load,
      color: const Color(0xFFB98BFF),
      backgroundColor: const Color(0xFF1A1030),
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, hasMyBar ? 100 : 24),
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        children: [
          if (top3.isNotEmpty) _Podium(items: top3, isAgency: _isAgency),
          const SizedBox(height: 22),
          ...rest.asMap().entries.map(
                (e) => _RankTile(
              rank: e.key + 4,
              entry: _Entry.from(e.value, _isAgency),
              onTap: widget.onEntryTap == null ? null : () => widget.onEntryTap!(e.value),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Ambient background: gradient + soft glow blobs + faint stars ───────────

class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground();

  static const _stars = <Offset>[
    Offset(0.08, 0.06), Offset(0.22, 0.14), Offset(0.4, 0.05), Offset(0.62, 0.1),
    Offset(0.78, 0.04), Offset(0.9, 0.18), Offset(0.15, 0.28), Offset(0.5, 0.22),
    Offset(0.85, 0.3), Offset(0.05, 0.45), Offset(0.3, 0.5), Offset(0.7, 0.46),
    Offset(0.93, 0.5), Offset(0.12, 0.62), Offset(0.45, 0.65), Offset(0.8, 0.6),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_Palette.bg1, _Palette.bg0],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -60,
                left: c.maxWidth * 0.5 - 160,
                child: _glowBlob(320, const Color(0xFF6D3FD6).withOpacity(0.28)),
              ),
              Positioned(
                top: 40,
                right: -100,
                child: _glowBlob(220, const Color(0xFFFFC24B).withOpacity(0.10)),
              ),
              Positioned(
                bottom: -140,
                left: -60,
                child: _glowBlob(260, const Color(0xFF4E8FE0).withOpacity(0.14)),
              ),
              for (final s in _stars)
                Positioned(
                  left: c.maxWidth * s.dx,
                  top: c.maxHeight * s.dy,
                  child: Container(
                    width: 2.4,
                    height: 2.4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.5),
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.white.withOpacity(0.6), blurRadius: 3)],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _glowBlob(double size, Color color) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

// ── Header ───────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final String subtitle;
  final String periodLabel;
  final VoidCallback? onBack;
  final VoidCallback onPeriodTap;
  final VoidCallback onHelpTap;

  const _Header({
    required this.subtitle,
    required this.periodLabel,
    required this.onBack,
    required this.onPeriodTap,
    required this.onHelpTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack ?? () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: _Palette.ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Flexible(
                      child: Text(
                        'Leaderboard',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _Palette.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.workspace_premium_rounded, color: Color(0xFF9B6BFF), size: 18),
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _Palette.sub, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onPeriodTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              constraints: const BoxConstraints(maxWidth: 130),
              decoration: BoxDecoration(
                color: _Palette.glass,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _Palette.glassBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today_rounded, color: _Palette.sub, size: 14),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(periodLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _Palette.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: _Palette.sub, size: 16),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onHelpTap,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _Palette.glassBorder),
              ),
              child: const Icon(Icons.question_mark_rounded, color: _Palette.sub, size: 15),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Period picker sheet ─────────────────────────────────────────────────────

class _PeriodSheet extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  const _PeriodSheet({required this.labels, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF160B2C),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _Palette.glassBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
            ),
            ...List.generate(labels.length, (i) {
              final isSelected = i == selected;
              return ListTile(
                onTap: () => onSelect(i),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                title: Text(labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? _Palette.ink : _Palette.sub,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    )),
                trailing: isSelected
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF9B6BFF), size: 20)
                    : null,
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ── Type tabs ────────────────────────────────────────────────────────────

class _TypeTabs extends StatelessWidget {
  final List<String> labels;
  final List<IconData> icons;
  final int selected;
  final ValueChanged<int> onChanged;

  const _TypeTabs({
    required this.labels,
    required this.icons,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final isSelected = i == selected;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(horizontal: isSelected ? 16 : 10, vertical: 10),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF9B6BFF)])
                    : null,
                borderRadius: BorderRadius.circular(20),
                boxShadow: isSelected
                    ? [
                  BoxShadow(
                    color: const Color(0xFF7C3AED).withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icons[i], size: 15, color: isSelected ? Colors.white : _Palette.sub),
                  const SizedBox(width: 6),
                  Text(
                    labels[i],
                    style: TextStyle(
                      color: isSelected ? Colors.white : _Palette.sub,
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Countdown + rewards banner ───────────────────────────────────────────

class _CountdownBanner extends StatelessWidget {
  final Duration timeLeft;
  final VoidCallback? onRewardsTap;
  const _CountdownBanner({required this.timeLeft, required this.onRewardsTap});

  String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final h = timeLeft.inHours.clamp(0, 999);
    final m = timeLeft.inMinutes % 60;
    final s = timeLeft.inSeconds % 60;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: _Palette.glass,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Palette.glassBorder),
        ),
        child: Row(
          children: [
            const Text('🏆', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: const TextStyle(fontSize: 12.5, color: _Palette.sub),
                  children: [
                    const TextSpan(text: 'Ranking updates in '),
                    TextSpan(
                      text: '${_two(h)}h ${_two(m)}m ${_two(s)}s',
                      style: const TextStyle(color: Color(0xFFFFC24B), fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onRewardsTap ??
                      () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Rewards coming soon')),
                  ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFFEC4899)]),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 14),
                    SizedBox(width: 5),
                    Text('Rewards',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, color: Colors.white, size: 15),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Reusable glass panel + gradient button ──────────────────────────────────

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets margin;
  const _GlassPanel({required this.child, this.margin = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF160B2C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Palette.glassBorder),
      ),
      child: child,
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GradientButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFFEC4899)]),
        ),
        child: Text(label,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
      ),
    );
  }
}

// ── Podium (top 3) ──────────────────────────────────────────────────────────

class _Podium extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final bool isAgency;
  const _Podium({required this.items, required this.isAgency});

  @override
  Widget build(BuildContext context) {
    final first = items.isNotEmpty ? _Entry.from(items[0], isAgency) : null;
    final second = items.length > 1 ? _Entry.from(items[1], isAgency) : null;
    final third = items.length > 2 ? _Entry.from(items[2], isAgency) : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: second != null
              ? _PodiumCard(rank: 2, entry: second, avatarSize: 64, baseHeight: 56)
              : const SizedBox(),
        ),
        Expanded(
          flex: 11,
          child: first != null
              ? _PodiumCard(rank: 1, entry: first, avatarSize: 88, baseHeight: 74)
              : const SizedBox(),
        ),
        Expanded(
          child: third != null
              ? _PodiumCard(rank: 3, entry: third, avatarSize: 58, baseHeight: 46)
              : const SizedBox(),
        ),
      ],
    );
  }
}

class _PodiumCard extends StatefulWidget {
  final int rank;
  final _Entry entry;
  final double avatarSize;
  final double baseHeight;

  const _PodiumCard({
    required this.rank,
    required this.entry,
    required this.avatarSize,
    required this.baseHeight,
  });

  @override
  State<_PodiumCard> createState() => _PodiumCardState();
}

class _PodiumCardState extends State<_PodiumCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _laurelSprig({required bool mirrored}) {
    // Small stacked "leaf" icons that fan outward — mimics the laurel
    // branch flanking the #1 avatar ring in the reference screenshot.
    final leaves = List.generate(4, (i) {
      final angle = (mirrored ? -1 : 1) * (0.35 + i * 0.28);
      return Transform.rotate(
        angle: angle,
        child: Icon(
          Icons.eco_rounded,
          size: 15 - i * 1.2,
          color: const Color(0xFFE7C05C).withOpacity(0.95 - i * 0.12),
        ),
      );
    });
    return Transform.flip(
      flipX: mirrored,
      child: Column(mainAxisSize: MainAxisSize.min, children: leaves),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rank = widget.rank;
    final entry = widget.entry;
    final colors = _Palette.rankGradient(rank);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final scale = rank == 1 ? (1.0 + _pulse.value * 0.05) : 1.0;
            return Transform.scale(scale: scale, child: child);
          },
          child: Icon(
            rank == 1 ? Icons.emoji_events_rounded : Icons.emoji_events_outlined,
            color: colors[1],
            size: rank == 1 ? 26 : 20,
            shadows: [Shadow(color: colors[1].withOpacity(0.8), blurRadius: 12)],
          ),
        ),
        const SizedBox(height: 4),

        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (rank == 1) ...[
              Positioned(left: -26, child: _laurelSprig(mirrored: true)),
              Positioned(right: -26, child: _laurelSprig(mirrored: false)),
            ],
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final glow = rank == 1 ? (0.35 + _pulse.value * 0.3) : 0.2;
                return Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: colors[1].withOpacity(glow), blurRadius: 20, spreadRadius: 1)],
                  ),
                  child: child,
                );
              },
              child: Container(
                padding: const EdgeInsets.all(2.6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: _Palette.bg0),
                  child: FramedAvatar(avatarUrl: entry.avatarUrl, frameUrl: entry.frameUrl, size: widget.avatarSize),
                ),
              ),
            ),
            Positioned(
              right: rank == 1 ? 2 : -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Color(0xFF7C3AED),
                  shape: BoxShape.circle,
                  border: Border.fromBorderSide(BorderSide(color: _Palette.bg0, width: 2)),
                ),
                child: const Icon(Icons.star_rounded, color: Colors.white, size: 11),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _Palette.ink,
                    fontSize: rank == 1 ? 13.5 : 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              const Icon(Icons.star_rounded, color: Color(0xFF9B6BFF), size: 13),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.diamond_rounded, color: _Palette.diamond, size: 13),
                const SizedBox(width: 4),
                Text(
                  _fmt(entry.score),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: rank == 1 ? 14.5 : 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),

        Container(
          height: widget.baseHeight,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
          ),
          alignment: Alignment.center,
          child: Text(
            '$rank',
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

// ── Rank row (4+) ────────────────────────────────────────────────────────────

class _RankTile extends StatelessWidget {
  final int rank;
  final _Entry entry;
  final VoidCallback? onTap;

  const _RankTile({required this.rank, required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _Palette.glass,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Palette.glassBorder),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: Text(
                '$rank',
                style: const TextStyle(color: _Palette.sub, fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(1.6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [Color(0xFF3A2E63), Color(0xFF1A1330)]),
              ),
              child: FramedAvatar(avatarUrl: entry.avatarUrl, frameUrl: entry.frameUrl, size: 40),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    flex: 3,
                    child: Text(entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _Palette.ink, fontWeight: FontWeight.w700, fontSize: 13.5)),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.star_rounded, color: Color(0xFF9B6BFF), size: 13),
                  const SizedBox(width: 6),
                  Flexible(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: _Palette.purpleChip,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(entry.sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _Palette.purpleChipText, fontSize: 10.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.diamond_rounded, color: _Palette.diamond, size: 13),
                const SizedBox(width: 4),
                Text(_fmt(entry.score),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: _Palette.sub, size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Sticky "My Rank" bar ────────────────────────────────────────────────────

class _MyRankBar extends StatelessWidget {
  static const _topThreshold = 10;

  final int rank;
  final _Entry entry;
  final VoidCallback? onGoLive;

  const _MyRankBar({required this.rank, required this.entry, required this.onGoLive});

  @override
  Widget build(BuildContext context) {
    final inTop = rank <= _topThreshold;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF3B1E75), Color(0xFF6D2E8C)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.15)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showHint = constraints.maxWidth > 360;
            return Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text('$rank',
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                    const Text('My Rank',
                        style: TextStyle(color: Colors.white70, fontSize: 9.5, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(width: 10),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    FramedAvatar(avatarUrl: entry.avatarUrl, frameUrl: entry.frameUrl, size: 40),
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Color(0xFF7C3AED),
                          shape: BoxShape.circle,
                          border: Border.fromBorderSide(BorderSide(color: Color(0xFF3B1E75), width: 1.4)),
                        ),
                        child: const Icon(Icons.star_rounded, color: Colors.white, size: 9),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Flexible(
                            child: Text('You',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(entry.sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.diamond_rounded, color: _Palette.diamond, size: 12),
                          const SizedBox(width: 3),
                          Text(_fmt(entry.score),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                if (showHint)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 96),
                      child: Text(
                        inTop ? "You're in the\nTop $_topThreshold!" : 'Top $_topThreshold to get\nExclusive Rewards',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFFFFD66B), fontSize: 10, fontWeight: FontWeight.w700, height: 1.25),
                      ),
                    ),
                  ),
                GestureDetector(
                  onTap: onGoLive,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.podcasts_rounded, color: Color(0xFF6D2E8C), size: 15),
                        SizedBox(width: 5),
                        Text('Go Live',
                            style: TextStyle(color: Color(0xFF6D2E8C), fontWeight: FontWeight.w800, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String _fmt(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}
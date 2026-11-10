import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/leaderboard_api.dart';
import '../../core/di/injection.dart';
import 'widgets/lb_background.dart';
import 'widgets/lb_filters.dart';
import 'widgets/lb_header.dart';
import 'widgets/lb_list.dart';
import 'widgets/lb_podium.dart';
import 'widgets/lb_theme.dart';

/// Leaderboard — redesigned UI (header, period tabs, category chips,
/// countdown bar, top-3 podium, ranked list, View More, Top Creator banner).
///
/// Data source, API call, field mapping, type/period switching and the
/// local countdown are unchanged from the previous implementation; only the
/// widgets changed. Visual building blocks live in `widgets/lb_*.dart`.
class LeaderboardScreen extends StatefulWidget {
  /// Optional hooks — the route passes none today, so these default to the
  /// previous behavior (back = pop, rewards/row tap = nothing). Go Live
  /// falls back to the app's existing `/go-live` route.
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
  static const _periodLabels = ['Today', 'This Week', 'This Month'];
  static const _periodSubtitles = [
    'Top Creators Today',
    'Top Creators This Week',
    'Top Creators This Month',
  ];

  /// Client-side pagination. The API returns a fixed top 50 in one response
  /// and has no page/limit params, so: ranks 4…10 first, then each
  /// "View More" reveals the next 10 (appended below, no scroll jump).
  static const _firstRows = 7;  // ranks 4…10
  static const _pageRows  = 10;

  int _typeIndex = 0;
  int _periodIndex = 1;

  List<Map<String, dynamic>> _data = [];
  bool _loading = true;
  String? _error;
  /// How many rows after the podium are visible right now.
  int _visibleRows = _firstRows;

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
    setState(() {
      _typeIndex = i;
      _visibleRows = _firstRows; // back to the first batch
    });
    _load();
  }

  void _onPeriodChanged(int i) {
    if (i == _periodIndex) return;
    setState(() {
      _periodIndex = i;
      _visibleRows = _firstRows; // back to the first batch
    });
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

  void _showHelp() {
    showDialog(
      context: context,
      builder: (dCtx) => Dialog(
        backgroundColor: Colors.transparent,
        child: LbScale(
          scale: LbScale.forWidth(MediaQuery.sizeOf(dCtx).width),
          child: GlassBox(
            radius: 20,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.emoji_events_rounded, color: LbColors.goldLight, size: 20),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'How ranking works',
                        style: TextStyle(color: LbColors.ink, fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Rankings are based on activity for the selected category and time '
                      'period, and refresh automatically when the countdown ends.',
                  style: TextStyle(color: LbColors.sub, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(dCtx),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LbColors.activeGradient,
                      ),
                      child: const Text(
                        'Got it',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _goLive() {
    if (widget.onGoLive != null) {
      widget.onGoLive!();
    } else {
      context.push('/go-live'); // the app's existing go-live flow
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq      = MediaQuery.of(context);
    final s       = LbScale.forWidth(mq.size.width);
    final entries = _data.map((e) => LeaderboardEntry.from(e, _isAgency)).toList();
    final myIndex = entries.indexWhere((e) => e.isMe);
    final hasData = !_loading && _error == null && entries.isNotEmpty;

    return LbScale(
      scale: s,
      child: Scaffold(
        backgroundColor: LbColors.bgTop,
        body: LayoutBuilder(
          builder: (context, box) {
            final l = _FullHeightLayout.compute(
              s:            s,
              screenHeight: box.maxHeight,
              topInset:     mq.padding.top,
              bottomInset:  mq.padding.bottom,
              listRows:     hasData ? (entries.length - 3).clamp(0, _firstRows) : 0,
              canExpand:    hasData && entries.length - 3 > _visibleRows,
              hasMyBar:     myIndex != -1,
            );
            final hPad = EdgeInsets.symmetric(horizontal: 10 * s);
            final gap  = SizedBox(height: l.gap);

            return Stack(
              children: [
                // Background image: its stage floor lands under the podium.
                Positioned.fill(
                  child: LeaderboardBackground(stageY: l.podiumBottomY),
                ),
                Padding(
                  padding: EdgeInsets.only(
                      top: mq.padding.top, bottom: mq.padding.bottom),
                  child: Column(
                    children: [
                      LeaderboardHeader(
                        subtitle: _periodSubtitles[_periodIndex],
                        onBack: widget.onBack ?? () => Navigator.maybePop(context),
                        onHelp: _showHelp,
                      ),
                      gap,
                      Padding(
                        padding: hPad,
                        child: PeriodTabs(
                          labels: _periodLabels,
                          selected: _periodIndex,
                          onChanged: _onPeriodChanged,
                        ),
                      ),
                      gap,
                      Padding(
                        padding: hPad,
                        child: CategoryChips(
                          labels: _typeLabels,
                          selected: _typeIndex,
                          onChanged: _onTypeChanged,
                        ),
                      ),
                      gap,
                      Padding(
                        padding: hPad,
                        child: RankingTimerBar(
                          timeLeft: _timeLeft,
                          onRewards: widget.onRewardsTap,
                        ),
                      ),
                      gap,
                      if (hasData) ...[
                        Padding(
                          padding: hPad,
                          // Fade between categories / periods.
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: KeyedSubtree(
                              key: ValueKey('$_typeIndex-$_periodIndex'),
                              child: PodiumSection(
                                top3: entries.take(3).toList(),
                                // open() itself ignores entries without an id.
                                onTap: (e) {
                                  if (_canOpen(e)) _open(e);
                                },
                              ),
                            ),
                          ),
                        ),
                        gap,
                        // Only this area scrolls (View More / short screens).
                        Expanded(
                          child: Padding(
                            padding: hPad,
                            child: _rankList(entries, l),
                          ),
                        ),
                      ] else
                        Expanded(
                          child: Padding(
                            padding: hPad,
                            child: _stateView(s),
                          ),
                        ),
                      gap,
                      if (myIndex != -1) ...[
                        Padding(
                          padding: hPad,
                          child: MyRankBar(
                            rank: myIndex + 1,
                            entry: entries[myIndex],
                            onGoLive: _goLive,
                          ),
                        ),
                        gap,
                      ],
                      Padding(
                        padding: hPad,
                        child: TopCreatorBanner(onGoLive: _goLive),
                      ),
                      SizedBox(height: l.bottomGap),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // A custom onEntryTap (if a caller passes one) still wins. Otherwise
  // open the user's profile exactly like the rest of the app does
  // (followers sheet, reels, short profile: `/profile/${user.id}`).
  // No id (agency rows / missing field) → not tappable, no crash.
  bool _canOpen(LeaderboardEntry e) =>
      widget.onEntryTap != null || (e.userId?.isNotEmpty ?? false);

  void _open(LeaderboardEntry e) {
    if (widget.onEntryTap != null) {
      widget.onEntryTap!(e.raw);
      return;
    }
    final id = e.userId;
    if (id == null || id.isEmpty) return;
    context.push('/profile/$id');
  }

  /// Ranks 4+ (client-side pages of 10) + View More, in their own scroll.
  Widget _rankList(List<LeaderboardEntry> entries, _FullHeightLayout l) {
    final rest      = entries.skip(3).toList();
    final visible   = rest.take(_visibleRows).toList();
    final canExpand = rest.length > _visibleRows;
    final s         = LbScale.of(context);

    final fade = 16 * s;

    final list = RefreshIndicator(
      onRefresh: _load,
      color: const Color(0xFFB98BFF),
      backgroundColor: const Color(0xFF1A1030),
      child: ListView.builder(
        // Bottom padding = fade height, so the last row / View More can
        // scroll fully clear of the fade.
        padding: EdgeInsets.only(bottom: fade),
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        itemCount: visible.length + (canExpand ? 1 : 0),
        itemBuilder: (_, i) {
          if (i == visible.length) {
            return Padding(
              padding: EdgeInsets.only(top: 2 * s, bottom: 4 * s),
              child: ViewMoreButton(
                onTap: () => setState(() => _visibleRows += _pageRows),
              ),
            );
          }
          final e = visible[i];
          return RankListTile(
            rank:   i + 4,
            entry:  e,
            height: l.rowHeight,
            gap:    l.rowGap,
            onTap:  _canOpen(e) ? () => _open(e) : null,
          );
        },
      ),
    );

    return Stack(
      children: [
        Positioned.fill(child: list),
        // Soft fade at the bottom edge → shows the list continues.
        Positioned(
          left:   0,
          right:  0,
          bottom: 0,
          height: fade,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin:  Alignment.topCenter,
                  end:    Alignment.bottomCenter,
                  colors: [Color(0x000B0620), Color(0xE60B0620)],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Loading skeleton / error / empty, in the podium + list area.
  Widget _stateView(double s) {
    final Widget child;
    if (_loading) {
      child = const LeaderboardSkeleton();
    } else if (_error != null) {
      child = Padding(
        padding: EdgeInsets.fromLTRB(18 * s, 24 * s, 18 * s, 0),
        child: LeaderboardMessage(
          icon: Icons.satellite_alt_rounded,
          title: 'Could not load rankings',
          message: _error!,
          onRetry: _load,
        ),
      );
    } else {
      child = Padding(
        padding: EdgeInsets.fromLTRB(18 * s, 24 * s, 18 * s, 0),
        child: const LeaderboardMessage(
          icon: Icons.emoji_events_rounded,
          title: 'No rankings yet',
          message: 'Go live and climb the board',
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: const Color(0xFFB98BFF),
      backgroundColor: const Color(0xFF1A1030),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: child,
      ),
    );
  }
}

/// Splits the screen height so the page always fills it:
/// fixed parts (header, tabs, chips, timer, podium, banner, my-rank bar)
/// with equal 4 dp gaps, and the rank list (fixed 42 dp rows + 4 dp gaps)
/// taking all the rest — it scrolls in its own area. Only when the list is
/// short enough to leave empty space (few users / very tall screen) is that
/// space spread over the section gaps, so nothing is left empty at the
/// bottom.
class _FullHeightLayout {
  const _FullHeightLayout({
    required this.gap,
    required this.bottomGap,
    required this.rowHeight,
    required this.rowGap,
    required this.podiumBottomY,
  });

  final double gap;
  final double bottomGap;
  final double rowHeight;
  final double rowGap;
  /// Y (from screen top) where the pedestals stand.
  final double podiumBottomY;

  static _FullHeightLayout compute({
    required double s,
    required double screenHeight,
    required double topInset,
    required double bottomInset,
    required int    listRows,
    required bool   canExpand,
    required bool   hasMyBar,
  }) {
    // Fixed section heights — must match the widgets.
    final header = 70 * s;
    final tabs   = 36 * s;
    final chips  = 34 * s;
    final timer  = 38 * s;
    final podium = PodiumSection.heightFor(s);
    final banner = 60 * s;
    final myBar  = hasMyBar ? 52 * s : 0.0;

    final baseGap   = 4 * s;
    final rowHeight = kLbRowHeight * s;
    final rowGap    = kLbRowGap * s;
    final viewMore  = canExpand ? 38 * s : 0.0;
    // header|tabs|chips|timer|podium|list|(myBar)|banner + bottom.
    final gaps = 7 + (hasMyBar ? 1 : 0);

    final avail = screenHeight - topInset - bottomInset;
    final fixed = header + tabs + chips + timer + podium + banner + myBar;
    final listH = avail - fixed - gaps * baseGap;

    final used     = listRows * (rowHeight + rowGap) + viewMore;
    final leftover = (listH - used).clamp(0.0, double.infinity);
    // Only when every row already fits: spread the rest over the gaps
    // (capped — any rest stays below the last row).
    final extra = (leftover / gaps).clamp(0.0, 12 * s).toDouble();
    final gap   = baseGap + extra;

    final podiumBottomY =
        topInset + header + gap + tabs + gap + chips + gap + timer + gap + podium;

    return _FullHeightLayout(
      gap:           gap,
      bottomGap:     gap,
      rowHeight:     rowHeight,
      rowGap:        rowGap,
      podiumBottomY: podiumBottomY,
    );
  }
}

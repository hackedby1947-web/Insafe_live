import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dexo_live/core/api/room_api.dart';
import 'package:dexo_live/core/di/injection.dart';
import 'package:dexo_live/features/home/widgets/home_banner_slider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/models/live_room.dart';
import '../../../core/services/agora_service.dart';
import '../../../core/services/announcement_service.dart';
import '../../../core/widgets/popup_banner_overlay.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../chat/bloc/chat_bloc.dart';
import '../../live_room/widgets/games_sheet.dart';
import '../../notifications/bloc/notification_bloc.dart';
import '../bloc/home_bloc.dart';

// ── Design tokens (dark neon theme) ──────────────────────────────────────────

const _kBg       = Color(0xFF0B0A1E);
const _kBg2      = Color(0xFF120F2E);
const _kSurface  = Color(0xFF1A1636);
const _kStroke   = Color(0xFF2C2552);
const _kPurple   = Color(0xFF7B2FF7);
const _kPink     = Color(0xFFF107A3);
const _kGold     = Color(0xFFFFC300);
const _kOrange   = Color(0xFFFF9800);
const _kLiveRed  = Color(0xFFFF1F4B);
const _kGrey     = Color(0xFFA9A3C6);
const _kDarkText = Color(0xFF1C1200);

const _gPurplePink = LinearGradient(colors: [_kPurple, _kPink]);
const _gGoldV = LinearGradient(
  begin: Alignment.topCenter,
  end:   Alignment.bottomCenter,
  colors: [Color(0xFFFFE066), _kGold, _kOrange],
);
const _gGoldBtn = LinearGradient(colors: [Color(0xFFFFD200), Color(0xFFFFA000)]);

List<BoxShadow> _glow(Color c, {double blur = 18, double opacity = 0.55}) =>
    [BoxShadow(color: c.withOpacity(opacity), blurRadius: blur)];

// ═══════════════════════════════════════════════════════════════════════════
//  SIZE / CORNER SETTINGS — change these numbers to tune the home page
// ═══════════════════════════════════════════════════════════════════════════
const double kRoomCardRadius = 15;   // live room card corners  (0 = square, 30 = very round)
const double kBannerRadius   = 17;   // top hero banner corners
const double kRewardsRadius  = 18;   // Daily Rewards banner corners
const double kRewardsHeight  = 64;   // Daily Rewards banner height (was 90)
const double kCardBadgeTop   = 6;    // LIVE + viewer row: distance from card top (was 10)
const double kCardBadgeSide  = 8;    // LIVE (left) / viewer (right): distance from card side
const double kFollowScale    = 0.82; // Follow button size (1.0 = old size, 0.7 = smaller)
const int    kLiveBarsSpeedMs = 900;            // LIVE bars animation speed (smaller = faster)
const Color  kLiveBarsColor   = Colors.white;   // LIVE bars colour (e.g. Color(0xFF2EE66B) = green)

// Home tabs → filter string understood by RoomApi.getRooms
// (index 2 "Games" opens the games list instead of filtering rooms)
const _tabFilters = ['', 'following', '', 'pk'];
const _gamesTab   = 2;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime? _lastBackPress;
  final _scroll = ScrollController();

  int     _tab      = 0;    // selected pill tab
  String? _category;        // selected category filter (null = all)

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    context.read<HomeBloc>().add(LoadHomeEvent());
    WakelockPlus.enable();
    context.read<NotificationBloc>().add(RefreshUnreadCountEvent());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await PopupBannerOverlay.checkAndShow(context);
      if (mounted) AnnouncementService.checkAndShow(context);
    });
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
      context.read<HomeBloc>().add(LoadMoreRoomsEvent());
    }
  }

  void _selectTab(int i) {
    // "Games" → play games right from home (same games as inside a room)
    if (i == _gamesTab) {
      _openGames();
      return;
    }
    setState(() {
      _tab      = i;
      _category = null;
    });
    context.read<HomeBloc>().add(FilterRoomsEvent(type: _tabFilters[i]));
  }

  /// [filter]: 'video' / 'audio' (room type) or 'cat:<name>'; null = all.
  /// Tapping the selected tile again shows all rooms.
  void _selectCategory(String? filter) {
    final next = (filter == null || filter == _category) ? null : filter;
    setState(() {
      _category = next;
      _tab      = 0;
    });
    context.read<HomeBloc>().add(FilterRoomsEvent(type: next ?? ''));
  }

  void _openGames() {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) {
      context.go('/auth');
      return;
    }
    HapticFeedback.selectionClick();
    // No roomId → games are played outside a live room
    GamesSheet.show(context, userId: '${auth.user.id}');
  }

  void _openSearch() {
    showModalBottomSheet(
      context:            context,
      backgroundColor:    const Color(0xFF1A0A2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BlocProvider.value(
        value: context.read<HomeBloc>(),
        child: const _SearchSheet(),
      ),
    );
  }

  void _openRoom(LiveRoom room) {
    if (room.isPasswordProtected) {
      showRoomPasswordDialog(context, room);
      return;
    }
    _prewarmRoom(room);
    if (room.type == 'video') {
      final allRooms = context.read<HomeBloc>().state.rooms;
      context.push('/feed/${room.id}', extra: {'rooms': allRooms});
    } else {
      context.push('/live/${room.id}', extra: {'thumbnailUrl': room.thumbnailUrl});
    }
  }

  /// SPEED: start the room-info request (and, for video, the RTC engine) at
  /// tap time so they run during the page transition. RoomApi.getRoom()
  /// picks up the prefetched result (single use, 30 s TTL).
  void _prewarmRoom(LiveRoom room) => prewarmLiveRoom(room);

  /// Hero "Watch Now": open the most-watched live room (if any)
  void _watchNow() {
    final rooms = context.read<HomeBloc>().state.rooms;
    final open  = rooms.where((r) => !r.isPasswordProtected).toList();
    if (open.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No one is live right now')),
      );
      return;
    }
    _openRoom(open.first);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _onBack(bool didPop) async {
    if (didPop) return;
    final now = DateTime.now();
    if (_lastBackPress != null &&
        now.difference(_lastBackPress!) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBackPress = now;
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: const Text('Press back again to exit',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 14)),
        backgroundColor: Colors.black87,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        margin: const EdgeInsets.symmetric(horizontal: 60, vertical: 20),
        duration: const Duration(seconds: 2),
      ));
  }

  @override
  Widget build(BuildContext context) {
    // paddingOf: rebuild Home only when the safe-area padding changes, not on
    // every MediaQuery change (keyboard / insets while a live room is on top).
    final topPad    = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    // Phones with a large system font made every label a different size and
    // pushed things apart — the home layout is designed for 1.0x text.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.0,
      child: PopScope(
      canPop: false,
      onPopInvoked: _onBack,
      child: Scaffold(
        backgroundColor: _kBg,
        extendBody: true,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end:   Alignment.bottomCenter,
              colors: [_kBg2, _kBg, _kBg2],
            ),
          ),
          child: BlocBuilder<HomeBloc, HomeState>(
            builder: (context, state) {
              final rooms   = state.rooms;
              final first   = rooms.take(4).toList();
              final rest    = rooms.length > 4 ? rooms.sublist(4) : <LiveRoom>[];
              final loading = state.isLoading && rooms.isEmpty;

              return RefreshIndicator(
                color:           _kGold,
                backgroundColor: const Color(0xFF1A0A2E),
                edgeOffset:      topPad + 140,
                onRefresh: () async => context.read<HomeBloc>().add(RefreshHomeEvent()),
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // ── Header + pill tabs (tabs stay pinned) ───────────────
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _HeaderDelegate(
                        topPadding: topPad,
                        tab:        _tab,
                        onTab:      _selectTab,
                        onSearch:   _openSearch,
                      ),
                    ),

                    // ── Hero banner: admin banners, or the built-in neon hero
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: HomeBannerSlider(fallback: _HeroBanner(onWatch: _watchNow)),
                      ),
                    ),

                    // ── Categories ──────────────────────────────────────────
                    SliverToBoxAdapter(
                      child: _CategoryRow(
                        selected: _category,
                        onSelect: _selectCategory,
                        onGames:  _openGames,
                      ),
                    ),

                    if (loading)
                      SliverToBoxAdapter(child: _ShimmerGrid())
                    else if (rooms.isEmpty)
                      SliverToBoxAdapter(child: _EmptyRooms(following: _tab == 1))
                    else ...[
                      _roomGrid(first),
                      const SliverToBoxAdapter(child: _DailyRewardsBanner()),
                      if (rest.isNotEmpty || state.hasMore)
                        _roomGrid(rest, loadingMore: state.hasMore),
                    ],

                    SliverToBoxAdapter(child: SizedBox(height: 100 + bottomPad)),
                  ],
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: const _BottomNav(),
      ),
      ),
    );
  }

  Widget _roomGrid(List<LiveRoom> rooms, {bool loadingMore = false}) {
    final myId = switch (context.read<AuthBloc>().state) {
      AuthAuthenticated(:final user) => user.id,
      _ => null,
    };
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount:   2,
          childAspectRatio: 1.08,
          crossAxisSpacing: 8,
          mainAxisSpacing:  8,
        ),
        delegate: SliverChildBuilderDelegate(
          (_, i) {
            if (i >= rooms.length) return _ShimmerCard();
            final room = rooms[i];
            return _RoomCard(
              key:   ValueKey(room.id),
              room:  room,
              viewersTopRight: true, // same position on both columns
              isMine: myId != null && room.host?.id == myId,
              onTap: () => _openRoom(room),
            );
          },
          childCount: rooms.length + (loadingMore ? 2 : 0),
        ),
      ),
    );
  }
}

// ── Small shared widgets ─────────────────────────────────────────────────────

class _GradientText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Gradient gradient;
  const _GradientText(this.text, {required this.style, required this.gradient});

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (b) => gradient.createShader(Rect.fromLTWH(0, 0, b.width, b.height)),
        child: Text(text, style: style),
      );
}

class _LiveBadge extends StatelessWidget {
  final double fontSize;
  const _LiveBadge({this.fontSize = 12});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: fontSize * 0.8, vertical: fontSize * 0.28),
        decoration: BoxDecoration(
          color: _kLiveRed,
          borderRadius: BorderRadius.circular(30),
          boxShadow: _glow(_kLiveRed, blur: 10),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          // animated "signal" bars instead of the dot
          _LiveBars(height: fontSize * 0.95),
          SizedBox(width: fontSize * 0.4),
          Text('LIVE',
              style: TextStyle(
                color: Colors.white, fontSize: fontSize,
                fontWeight: FontWeight.w800, letterSpacing: 0.3,
              )),
        ]),
      );
}

/// 3 bars that go up and down (like a live audio level) — used in the LIVE badge.
class _LiveBars extends StatefulWidget {
  final double height;
  const _LiveBars({required this.height});

  @override
  State<_LiveBars> createState() => _LiveBarsState();
}

class _LiveBarsState extends State<_LiveBars> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: kLiveBarsSpeedMs),
  )..repeat();

  // each bar moves with its own phase so they don't rise together
  static const _phase = [0.0, 0.33, 0.66];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final barW = h * 0.22;
    return SizedBox(
      width: barW * 3 + h * 0.12 * 2,
      height: h,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(3, (i) {
            // 0.3 → 1.0 → 0.3 smooth wave
            final t = (_ctrl.value + _phase[i]) % 1.0;
            final f = 0.3 + 0.7 * (0.5 - 0.5 * math.cos(t * 2 * math.pi));
            return Container(
              width: barW,
              height: h * f,
              decoration: BoxDecoration(
                color: kLiveBarsColor,
                borderRadius: BorderRadius.circular(barW / 2),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final int count;
  const _CountBadge(this.count);

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _kLiveRed,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: _kBg, width: 2),
        ),
        child: Text(count > 99 ? '99+' : '$count',
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
      );
}

/// Gold crown (Material has no crown icon). [outline] draws only the stroke.
class _CrownPainter extends CustomPainter {
  final bool  outline;
  final Color color;
  _CrownPainter({this.outline = false, this.color = _kGold});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final path = Path()
      ..moveTo(w * 0.08, h * 0.30)
      ..lineTo(w * 0.30, h * 0.55)
      ..lineTo(w * 0.50, h * 0.12)
      ..lineTo(w * 0.70, h * 0.55)
      ..lineTo(w * 0.92, h * 0.30)
      ..lineTo(w * 0.82, h * 0.85)
      ..lineTo(w * 0.18, h * 0.85)
      ..close();
    final paint = Paint()
      ..style = outline ? PaintingStyle.stroke : PaintingStyle.fill
      ..strokeWidth = w * 0.06
      ..strokeJoin = StrokeJoin.round;
    if (outline) {
      paint.color = color;
    } else {
      paint.shader = _gGoldV.createShader(Offset.zero & s);
    }
    canvas.drawPath(path, paint);
    if (!outline) {
      final dot = Paint()..shader = _gGoldV.createShader(Offset.zero & s);
      for (final p in [Offset(w * 0.08, h * 0.26), Offset(w * 0.5, h * 0.08), Offset(w * 0.92, h * 0.26)]) {
        canvas.drawCircle(p, w * 0.07, dot);
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.18, h * 0.88, w * 0.64, h * 0.1), Radius.circular(h * 0.05)),
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CrownPainter old) => old.outline != outline || old.color != color;
}

// ── Header (logo + icons) + pill tab bar ─────────────────────────────────────

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  final double            topPadding;
  final int               tab;
  final ValueChanged<int> onTab;
  final VoidCallback      onSearch;

  _HeaderDelegate({
    required this.topPadding,
    required this.tab,
    required this.onTab,
    required this.onSearch,
  });

  static const double _logoRow = 64;
  static const double _tabsRow = 58;

  @override
  double get maxExtent => topPadding + _logoRow + _tabsRow;
  @override
  double get minExtent => topPadding + _tabsRow;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final collapse = (shrinkOffset / _logoRow).clamp(0.0, 1.0);
    final logoH    = (_logoRow - shrinkOffset).clamp(0.0, _logoRow);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: collapse * 18, sigmaY: collapse * 18),
        child: Container(
          color: _kBg2.withOpacity(collapse * 0.9),
          padding: EdgeInsets.only(top: topPadding),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                height: logoH,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    minHeight: _logoRow,
                    maxHeight: _logoRow,
                    child: Opacity(opacity: 1 - collapse, child: _LogoRow(onSearch: onSearch)),
                  ),
                ),
              ),
              SizedBox(
                height: _tabsRow,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                  child: _PillTabs(selected: tab, onTap: onTab),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _HeaderDelegate old) =>
      old.tab != tab || old.topPadding != topPadding;
}

class _LogoRow extends StatelessWidget {
  final VoidCallback onSearch;
  const _LogoRow({required this.onSearch});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
      child: Row(
        children: [
          // Logo tile with a gradient border
          Container(
            width: 50, height: 50,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: const SweepGradient(colors: [
                Color(0xFF00D2FF), _kPurple, _kPink, _kOrange, Color(0xFF00D2FF),
              ]),
              boxShadow: _glow(_kPurple, blur: 14, opacity: 0.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Container(
                color: const Color(0xFF0E0A22),
                padding: const EdgeInsets.all(4),
                child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Text('INSAFE ',
                        style: TextStyle(color: Colors.white, fontSize: 24,
                            fontWeight: FontWeight.w900, height: 1.1)),
                    _GradientText('LIVE',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.1),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF4FD8), _kPink, Color(0xFFB04BFF)],
                        )),
                  ]),
                  const Text('Connect • Live • Enjoy',
                      style: TextStyle(color: _kGrey, fontSize: 13, fontWeight: FontWeight.w400)),
                ],
              ),
            ),
          ),

          _HeaderIcon(
            onTap: onSearch,
            child: const Icon(Icons.search_rounded, color: Colors.white, size: 28),
          ),
          _HeaderIcon(
            onTap: () => context.push('/leaderboard'),
            child: Container(
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: _glow(_kGold, blur: 16, opacity: 0.45)),
              child: Image.asset('assets/images/crown_animated.png',
                  width: 32, height: 25, fit: BoxFit.contain),
            ),
          ),
          BlocBuilder<NotificationBloc, NotificationState>(
            builder: (ctx, st) => _HeaderIcon(
              onTap: () => ctx.push('/notifications'),
              child: Stack(clipBehavior: Clip.none, children: [
                const Icon(Icons.notifications_rounded, color: Colors.white, size: 28),
                if (st.unreadCount > 0)
                  Positioned(right: -7, top: -8, child: _CountBadge(st.unreadCount)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  const _HeaderIcon({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8), child: child),
      );
}

class _PillTabs extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onTap;
  const _PillTabs({required this.selected, required this.onTap});

  static const _items = [
    (Icons.local_fire_department_rounded, 'Popular'),
    (Icons.people_alt_rounded,            'Following'),
    (Icons.sports_esports_rounded,        'Games'),
    (Icons.emoji_events_rounded,          'PK'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _kSurface.withOpacity(0.9),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _kStroke),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch, // pill = full height
        children: List.generate(_items.length, (i) {
          final active = i == selected;
          final (icon, label) = _items[i];
          return Expanded(
            // widths follow label length so every label fits at the same size
            flex: const [11, 12, 10, 8][i],
            child: GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: active ? _gPurplePink : null,
                  boxShadow: active ? _glow(_kPink, blur: 16, opacity: 0.5) : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icon, size: 17, color: active ? Colors.white : Colors.white.withOpacity(0.85)),
                      const SizedBox(width: 4),
                      Text(label,
                          maxLines: 1,
                          style: TextStyle(
                            color: active ? Colors.white : Colors.white.withOpacity(0.85),
                            fontSize: 13,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          )),
                    ]),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── Built-in neon hero (shown when admin has no banners) ─────────────────────

class _HeroBanner extends StatelessWidget {
  final VoidCallback onWatch;
  const _HeroBanner({required this.onWatch});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth - 24;
      final h = (w * 0.56).clamp(180.0, 240.0);
      final s = h / 200;

      Widget heart(double l, double t, double size, double angle) => Positioned(
            left: l, top: t,
            child: Transform.rotate(
              angle: angle,
              child: Container(
                padding: EdgeInsets.all(size * 0.15),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF4FA3).withOpacity(0.85),
                  borderRadius: BorderRadius.circular(size * 0.3),
                  boxShadow: _glow(const Color(0xFFFF4FA3), blur: 10, opacity: 0.7),
                ),
                child: Icon(Icons.favorite_rounded, color: Colors.white, size: size * 0.7),
              ),
            ),
          );

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Container(
          height: h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kBannerRadius),
            border: Border.all(color: const Color(0xFFC77DFF).withOpacity(0.85), width: 1.6),
            boxShadow: [..._glow(_kPink, blur: 22, opacity: 0.45), ..._glow(_kPurple, blur: 10, opacity: 0.6)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(kBannerRadius - 1.5),
            child: Stack(fit: StackFit.expand, children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2A0B6B), Color(0xFF5B12B8), Color(0xFFB0127F), Color(0xFF3C0A7A)],
                    stops: [0.0, 0.4, 0.75, 1.0],
                  ),
                ),
              ),
              Positioned(
                right: -w * 0.05, top: -h * 0.1,
                child: Container(
                  width: w * 0.6, height: w * 0.6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      const Color(0xFFFF4FD8).withOpacity(0.55), Colors.transparent,
                    ]),
                  ),
                ),
              ),
              Positioned.fill(child: CustomPaint(painter: _NeonArcPainter())),
              Positioned(
                right: 0, top: 0, bottom: 0, width: w * 0.52,
                child: Image.asset(
                  'assets/images/hero_girl.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
              heart(w * 0.90, h * 0.38, 26, 0.2),
              heart(w * 0.95, h * 0.62, 30, -0.15),
              heart(w * 0.45, h * 0.62, 16, -0.3),
              Positioned(
                left: w * 0.50, top: h * 0.26,
                child: Transform.rotate(
                  angle: 0.25,
                  child: CustomPaint(
                    size: Size(30 * s, 24 * s),
                    painter: _CrownPainter(outline: true, color: const Color(0xFFFFD54F)),
                  ),
                ),
              ),
              Positioned(top: 12 * s, right: 12 * s, child: _LiveBadge(fontSize: 14 * s)),
              Positioned(
                left: 18 * s, top: 0, bottom: 0, width: w * 0.55,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(left: 30 * s),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          CustomPaint(size: Size(34 * s, 27 * s), painter: _CrownPainter()),
                          SizedBox(width: 4 * s),
                          for (var i = 0; i < 4; i++) Icon(Icons.star_rounded, color: _kGold, size: 13 * s),
                        ]),
                      ),
                      Text('INSAFE',
                          style: TextStyle(
                            color: Colors.white, fontSize: 40 * s, fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic, height: 1.0,
                            shadows: [Shadow(color: Colors.black.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))],
                          )),
                      Padding(
                        padding: EdgeInsets.only(left: 30 * s),
                        child: _GradientText('LIVE',
                            style: TextStyle(fontSize: 42 * s, fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic, height: 1.0),
                            gradient: _gGoldV),
                      ),
                      SizedBox(height: 4 * s),
                      Text('Go Live  •  Be Star',
                          style: TextStyle(
                            color: Colors.white, fontSize: 21 * s,
                            fontWeight: FontWeight.w600, fontStyle: FontStyle.italic,
                          )),
                      SizedBox(height: 10 * s),
                      GestureDetector(
                        onTap: onWatch,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 20 * s, vertical: 9 * s),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: _gGoldBtn,
                            boxShadow: _glow(_kGold, blur: 14),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.play_arrow_rounded, color: _kDarkText, size: 22 * s),
                            SizedBox(width: 4 * s),
                            Text('Watch Now',
                                style: TextStyle(color: _kDarkText, fontSize: 15 * s, fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
    });
  }
}

class _NeonArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: Offset(size.width * 0.70, size.height * 0.62),
      radius: size.height * 0.85,
    );
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = const Color(0xFFFF4FD8).withOpacity(0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFFFFA6F2).withOpacity(0.8);
    canvas.drawArc(rect, math.pi * 0.95, math.pi * 0.9, false, glow);
    canvas.drawArc(rect, math.pi * 0.95, math.pi * 0.9, false, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── NEW ribbon (reusable) ────────────────────────────────────────────────────

class _NewRibbon extends StatelessWidget {
  final Widget child;
  final double size;
  const _NewRibbon({required this.child, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Stack(clipBehavior: Clip.none, children: [
      child,
      Positioned(
        top: -4, right: -4,
        child: SizedBox(
          width: size, height: size,
          child: ClipRect(
            child: CustomPaint(
              painter: _RibbonPainter(),
              child: Align(
                alignment: const Alignment(0.35, -0.35),
                child: Transform.rotate(
                  angle: math.pi / 4,
                  child: Text('NEW',
                      style: TextStyle(
                        color: Colors.white, fontSize: size * 0.24, fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic, height: 1,
                      )),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _RibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final band = s.width * 0.34;
    final path = Path()
      ..moveTo(s.width * 0.18, 0)
      ..lineTo(s.width * 0.18 + band, 0)
      ..lineTo(s.width, s.height - s.height * 0.18 - band)
      ..lineTo(s.width, s.height - s.height * 0.18)
      ..close();
    canvas.drawShadow(path, Colors.black, 3, false);
    canvas.drawPath(path, Paint()..color = const Color(0xFFE5173F));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Category row ─────────────────────────────────────────────────────────────

class _Cat {
  /// RoomApi filter: null = all, 'video'/'audio' = type, 'cat:x' = category,
  /// '_more' = open the categories sheet, '_games' = open the games list
  final String?     filter;
  final String      label;
  final IconData    icon;
  final List<Color> colors;
  final Color?      neon;   // glowing border (highlighted tiles)
  final bool        isNew;
  const _Cat(this.filter, this.label, this.icon, this.colors, {this.neon, this.isNew = false});
}

const _cats = [
  _Cat(null,                 'Live',   Icons.sensors_rounded,        [Color(0xFFFF4F7B), Color(0xFFD1105A)]),
  _Cat('_games',             'Gaming', Icons.sports_esports_rounded, [Color(0xFF9D5CFF), Color(0xFF5B21B6)]),
  _Cat('audio',              'Audio',  Icons.mic_rounded,            [Color(0xFFFFB020), Color(0xFFF07800)],
      neon: Color(0xFFFF2D55), isNew: true),
  _Cat('video',              'Video',  Icons.play_arrow_rounded,     [Color(0xFF3FA9FF), Color(0xFF1652F0)],
      neon: Color(0xFF29E0FF), isNew: true),
  _Cat('_shopping',          'Shopping', Icons.star_rounded,         [Color(0xFFFF4FB0), Color(0xFFE0127A)]),
  _Cat('_more',              'More',   Icons.grid_view_rounded,      [Color(0xFF3B82F6), Color(0xFF1D4ED8)]),
];

const _allCategories = [
  ('entertainment', '🎭', 'Entertainment'), ('music', '🎵', 'Music'),
  ('gaming', '🎮', 'Gaming'),               ('talk', '💬', 'Talk'),
  ('dance', '💃', 'Dance'),                 ('sports', '⚽', 'Sports'),
  ('cooking', '🍳', 'Cooking'),             ('travel', '✈️', 'Travel'),
  ('fashion', '👗', 'Fashion'),             ('education', '📚', 'Education'),
];

class _CategoryRow extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelect;
  final VoidCallback onGames;
  const _CategoryRow({required this.selected, required this.onSelect, required this.onGames});

  void _showMore(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF140E24),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 14),
            const Text('Categories',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final (key, emoji, label) in _allCategories)
                GestureDetector(
                  onTap: () {
                    Navigator.pop(sheet);
                    onSelect('cat:$key');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: selected == 'cat:$key' ? _kPurple.withOpacity(0.35) : _kSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: selected == 'cat:$key' ? _kPurple : _kStroke),
                    ),
                    child: Text('$emoji  $label',
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final slot = (c.maxWidth - 24) / _cats.length;
      final tile = (slot - 12).clamp(42.0, 58.0);

      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: _cats.map((cat) {
            final isMore   = cat.filter == '_more';
            final isGames  = cat.filter == '_games';
            final isActive = isGames
                ? false
                : isMore
                    ? (selected != null && !_cats.any((x) => x.filter == selected))
                    : cat.filter == selected;

            Widget box = _CatTile(cat: cat, size: tile, active: isActive);
            if (cat.isNew) box = _NewRibbon(size: tile * 0.6, child: box);

            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (cat.filter == '_shopping') {
                    context.push('/shopping');
                    return;
                  }
                  isGames
                      ? onGames()                     // Gaming → play games
                      : isMore
                          ? _showMore(context)
                          : onSelect(cat.filter);
                },
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedScale(
                    scale: isActive ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: box,
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(cat.label,
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                        )),
                  ),
                ]),
              ),
            );
          }).toList(),
        ),
      );
    });
  }
}

class _CatTile extends StatelessWidget {
  final _Cat   cat;
  final double size;
  final bool   active;
  const _CatTile({required this.cat, required this.size, required this.active});

  @override
  Widget build(BuildContext context) {
    // Selected tile gets a white neon ring; Audio/Video always glow
    final neon = active ? Colors.white : cat.neon;
    return Container(
      width: size, height: size,
      padding: EdgeInsets.all(neon != null ? 3 : 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        border: neon != null ? Border.all(color: neon, width: 2) : null,
        boxShadow: neon != null
            ? [..._glow(cat.neon ?? cat.colors.first, blur: 16, opacity: 0.85),
               ..._glow(neon, blur: 4, opacity: 0.9)]
            : _glow(cat.colors.first, blur: 10, opacity: 0.35),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * (neon != null ? 0.24 : 0.3)),
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: cat.colors,
          ),
          border: Border.all(color: Colors.white.withOpacity(0.18)),
        ),
        child: Center(
          child: cat.filter == 'video'
              ? Container(
                  width: size * 0.5, height: size * 0.5,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(size * 0.14)),
                  child: Icon(Icons.play_arrow_rounded, color: cat.colors.last, size: size * 0.42),
                )
              : cat.filter == '_shopping'
                  // Shopping logo (falls back to the old star if the asset is missing)
                  ? Image.asset(
                      'assets/images/shopping/home_shopping_icon.png',
                      width: size * 0.84, height: size * 0.84,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          Icon(cat.icon, color: Colors.white, size: size * 0.5),
                    )
                  : Icon(cat.icon, color: Colors.white, size: size * 0.5),
        ),
      ),
    );
  }
}

// ── Room card ─────────────────────────────────────────────────────────────────

class _RoomCard extends StatefulWidget {
  final LiveRoom     room;
  final bool         isMine;
  final bool         viewersTopRight;
  final VoidCallback onTap;
  const _RoomCard({
    super.key,
    required this.room,
    required this.isMine,
    required this.onTap,
    this.viewersTopRight = false,
  });

  @override
  State<_RoomCard> createState() => _RoomCardState();
}

class _RoomCardState extends State<_RoomCard> {
  late bool _following = widget.room.isFollowingHost;
  bool _busy = false;

  @override
  void didUpdateWidget(covariant _RoomCard old) {
    super.didUpdateWidget(old);
    if (old.room.isFollowingHost != widget.room.isFollowingHost) {
      _following = widget.room.isFollowingHost;
    }
  }

  Future<void> _toggleFollow() async {
    final hostId = widget.room.host?.id;
    if (hostId == null || _busy) return;
    HapticFeedback.lightImpact();
    final next = !_following;
    setState(() { _following = next; _busy = true; });
    try {
      final api = getIt<RoomApi>();
      next ? await api.followUser('$hostId') : await api.unfollowUser('$hostId');
    } catch (_) {
      if (mounted) {
        setState(() => _following = !next);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update follow. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final room  = widget.room;
    final host  = room.host;
    final title = room.title.isNotEmpty ? room.title : (host?.displayName ?? host?.username ?? 'Live');
    final sub   = host?.displayName ?? host?.username ?? '';
    final isGame = room.category == 'gaming';

    return GestureDetector(
      onTap: widget.onTap,
      child: LayoutBuilder(builder: (context, c) {
        final s = (c.maxWidth / 170).clamp(0.85, 1.15);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kRoomCardRadius),
            border: Border.all(color: Colors.white.withOpacity(0.28), width: 1.2),
            boxShadow: _glow(_kPurple, blur: 12, opacity: 0.35),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(kRoomCardRadius - 1),
            child: Stack(fit: StackFit.expand, children: [
              room.thumbnailUrl != null && room.thumbnailUrl!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl:    room.thumbnailUrl!,
                      fit:         BoxFit.cover,
                      placeholder: (_, __) => Container(color: const Color(0xFF1A1035)),
                      errorWidget: (_, __, ___) => _PlaceholderThumb(),
                    )
                  : _PlaceholderThumb(),

              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end:   Alignment.bottomCenter,
                    colors: [Color(0x33000000), Colors.transparent, Color(0xE6000000)],
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),

              // top-left: LIVE (+ viewers / private)
              Positioned(
                top: kCardBadgeTop * s, left: kCardBadgeSide * s,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _LiveBadge(fontSize: 12.5 * s),
                  if (!widget.viewersTopRight) ...[
                    SizedBox(height: 6 * s),
                    _ViewerPill(room.viewerCount, s),
                  ],
                  if (room.isPasswordProtected) ...[
                    SizedBox(height: 6 * s),
                    _Pill(
                      s: s,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.lock_rounded, color: _kGold, size: 11 * s),
                        SizedBox(width: 3 * s),
                        Text('PRIVATE', style: TextStyle(color: _kGold, fontSize: 10 * s, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ],
                ]),
              ),
              if (widget.viewersTopRight)
                Positioned(top: kCardBadgeTop * s, right: kCardBadgeSide * s, child: _ViewerPill(room.viewerCount, s)),

              // bottom: avatar · title / host · Follow
              Positioned(
                left: 10 * s, right: 8 * s, bottom: 10 * s,
                child: Row(children: [
                  _HostAvatar(url: host?.avatarUrl, size: 38 * s, gaming: isGame),
                  SizedBox(width: 7 * s),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(
                            child: Text(title,
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white, fontSize: 13 * s, fontWeight: FontWeight.w700)),
                          ),
                          if (host?.isVerified == true) ...[
                            SizedBox(width: 3 * s),
                            Icon(Icons.verified_rounded, color: _kGold, size: 12 * s),
                          ],
                        ]),
                        if (sub.isNotEmpty)
                          Text(sub,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withOpacity(0.78), fontSize: 11.5 * s)),
                      ],
                    ),
                  ),
                  if (!widget.isMine && host != null) ...[
                    SizedBox(width: 4 * s),
                    _FollowButton(scale: s * kFollowScale, following: _following, onTap: _toggleFollow),
                  ],
                ]),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

class _Pill extends StatelessWidget {
  final Widget child;
  final double s;
  const _Pill({required this.child, this.s = 1});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 3 * s),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.45),
          borderRadius: BorderRadius.circular(20),
        ),
        child: child,
      );
}

class _ViewerPill extends StatelessWidget {
  final int count;
  final double s;
  const _ViewerPill(this.count, this.s);

  String _fmt(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  @override
  Widget build(BuildContext context) => _Pill(
        s: s,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.remove_red_eye_outlined, color: Colors.white, size: 14 * s),
          SizedBox(width: 4 * s),
          Text(_fmt(count),
              style: TextStyle(color: Colors.white, fontSize: 12.5 * s, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _HostAvatar extends StatelessWidget {
  final String? url;
  final double  size;
  final bool    gaming;
  const _HostAvatar({required this.url, required this.size, required this.gaming});

  @override
  Widget build(BuildContext context) {
    final hasImg = url != null && url!.isNotEmpty;
    final iconAvatar = !hasImg; // no photo → icon avatar (gamepad for gaming rooms)
    return Container(
      width: size, height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: iconAvatar ? Border.all(color: const Color(0xFFB57BFF), width: 1.5) : null,
        boxShadow: iconAvatar ? _glow(_kPurple, blur: 8, opacity: 0.8) : null,
      ),
      child: ClipOval(
        child: hasImg
            ? CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Container(color: const Color(0xFF2D1B4E)),
              )
            : Container(
                color: const Color(0xFF1A1036),
                child: Icon(gaming ? Icons.sports_esports_rounded : Icons.person_rounded,
                    color: Colors.white, size: size * 0.55),
              ),
      ),
    );
  }
}

class _FollowButton extends StatelessWidget {
  final double scale;
  final bool following;
  final VoidCallback onTap;
  const _FollowButton({required this.scale, required this.following, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 9 * s, vertical: 6 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: following ? null : const LinearGradient(colors: [Color(0xFF9D5CFF), Color(0xFF6A1BE0)]),
          color: following ? Colors.white.withOpacity(0.15) : null,
          border: Border.all(color: Colors.white.withOpacity(following ? 0.4 : 0.25)),
          boxShadow: following ? null : _glow(_kPurple, blur: 10),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(following ? Icons.check_rounded : Icons.person_add_alt_1_rounded,
              color: Colors.white, size: 14 * s),
          SizedBox(width: 3 * s),
          Text(following ? 'Following' : 'Follow',
              style: TextStyle(color: Colors.white, fontSize: 12 * s, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

class _EmptyRooms extends StatelessWidget {
  final bool following;
  const _EmptyRooms({required this.following});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
        child: Column(children: [
          Icon(following ? Icons.people_alt_rounded : Icons.live_tv_rounded, color: Colors.white24, size: 56),
          const SizedBox(height: 12),
          Text(following ? 'No one you follow is live right now' : 'No live rooms right now',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('Pull down to refresh', style: TextStyle(color: Colors.white38, fontSize: 12.5)),
        ]),
      );
}

// ── Daily rewards banner ─────────────────────────────────────────────────────

class _DailyRewardsBanner extends StatelessWidget {
  const _DailyRewardsBanner();

  Widget _confetti(Color c, double angle) => Transform.rotate(
        angle: angle,
        child: Container(
          width: 7, height: 14,
          decoration: BoxDecoration(color: c.withOpacity(0.9), borderRadius: BorderRadius.circular(2)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: GestureDetector(
        onTap: () => context.push('/daily-reward'),
        child: Container(
          height: kRewardsHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kRewardsRadius),
            gradient: const LinearGradient(
              colors: [Color(0xFF3B0A8C), Color(0xFF7A1BD8), Color(0xFF9B1BB8), Color(0xFF5A0E9E)],
              stops: [0.0, 0.45, 0.75, 1.0],
            ),
            border: Border.all(color: const Color(0xFFD08CFF).withOpacity(0.8), width: 1.4),
            boxShadow: _glow(_kPink, blur: 18, opacity: 0.4),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(kRewardsRadius - 1),
            child: Stack(children: [
              Positioned(left: 140, top: 6, child: _confetti(const Color(0xFFFF4FD8), 0.6)),
              Positioned(right: 130, top: 8, child: _confetti(const Color(0xFFB57BFF), -0.4)),
              Positioned(right: 150, bottom: 6, child: _confetti(const Color(0xFFFF4FD8), 0.9)),
              Row(children: [
                SizedBox(
                  width: kRewardsHeight, height: kRewardsHeight,
                  child: Image.asset(
                    'assets/images/gift_box.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        Center(child: Text('🎁', style: TextStyle(fontSize: kRewardsHeight * 0.55))),
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          const Text('Daily ',
                              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic, height: 1.1)),
                          _GradientText('Rewards',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic, height: 1.1),
                              gradient: _gGoldV),
                        ]),
                        const Text('Watch Live & Earn Coins',
                            style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(left: 8, right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: _gGoldBtn,
                    boxShadow: _glow(_kGold, blur: 12),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Get Now', style: TextStyle(color: _kDarkText, fontSize: 13, fontWeight: FontWeight.w800)),
                    SizedBox(width: 3),
                    Icon(Icons.arrow_forward_rounded, color: _kDarkText, size: 16),
                  ]),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

// ── Bottom navigation (floating bar + raised Go Live button) ─────────────────

class _BottomNav extends StatelessWidget {
  const _BottomNav();

  static const double _barH    = 68;
  static const double _centerS = 80;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).padding.bottom;

    // Docked to the bottom edge (no gap under the bar — page content no
    // longer shows through below/around it). Rounded top corners only.
    const radius = BorderRadius.vertical(top: Radius.circular(28));

    return SizedBox(
      height: _barH + 22 + inset,
      child: Stack(alignment: Alignment.bottomCenter, children: [
        Positioned(
          left: 0, right: 0, bottom: 0, height: _barH + inset,
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: EdgeInsets.only(left: 8, right: 8, bottom: inset),
                decoration: BoxDecoration(
                  color: const Color(0xFF15112E).withOpacity(0.97),
                  borderRadius: radius,
                  border: Border(
                    top: BorderSide(color: const Color(0xFF7B5CFF).withOpacity(0.45), width: 1.2),
                  ),
                ),
                child: Row(children: [
                  const _NavItem(icon: Icons.home_rounded, label: 'Home', active: true),
                  _NavItem(icon: Icons.explore_rounded, label: 'Discover',
                      onTap: () => context.push('/discover')),
                  const SizedBox(width: _centerS - 4),
                  BlocBuilder<ChatBloc, ChatState>(
                    builder: (ctx, chat) => _NavItem(
                      icon: Icons.chat_bubble_rounded,
                      label: 'Messages',
                      badge: chat.unreadCount,
                      onTap: () {
                        ctx.read<ChatBloc>().add(ClearUnreadEvent());
                        ctx.push('/messages');
                      },
                    ),
                  ),
                  _NavItem(icon: Icons.person_rounded, label: 'Profile',
                      onTap: () => context.push('/profile/me')),
                ]),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: inset + _barH / 2 - _centerS / 2 + 16,
          child: const _GoLiveButton(size: _centerS),
        ),
      ]),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData      icon;
  final String        label;
  final bool          active;
  final int           badge;
  final VoidCallback? onTap;
  const _NavItem({required this.icon, required this.label, this.active = false, this.badge = 0, this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.white : Colors.white.withOpacity(0.72);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: active ? 12 : 2, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: active
                  ? const LinearGradient(
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Color(0xFF8E4DFF), Color(0xFF5B1FD1)],
                    )
                  : null,
              boxShadow: active ? _glow(_kPurple, blur: 14, opacity: 0.6) : null,
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [
                Icon(icon, color: color, size: 25),
                if (badge > 0) Positioned(right: -12, top: -9, child: _CountBadge(badge)),
              ]),
              const SizedBox(height: 2),
              Text(label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: TextStyle(color: color, fontSize: 11.5,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _GoLiveButton extends StatefulWidget {
  final double size;
  const _GoLiveButton({required this.size});

  @override
  State<_GoLiveButton> createState() => _GoLiveButtonState();
}

class _GoLiveButtonState extends State<_GoLiveButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return GestureDetector(
      onTap: () => context.push('/go-live'),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, child) => Container(
          width: s, height: s,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _kBg,
            boxShadow: [
              BoxShadow(
                color: _kPink.withOpacity(0.35 + _pulse.value * 0.3),
                blurRadius: 18 + _pulse.value * 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: child,
        ),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(colors: [
              Color(0xFFFF4FD8), _kPurple, Color(0xFFFF4FD8), _kOrange, Color(0xFFFF4FD8),
            ]),
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(shape: BoxShape.circle, color: _kBg),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0xFFFF6FD8), _kPink, Color(0xFFFF6A3D)],
                  stops: [0.0, 0.6, 1.0],
                ),
              ),
              child: Icon(Icons.videocam_rounded, color: Colors.white, size: s * 0.38),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Password dialog — top-level so accessible from anywhere ─────────────────────

/// Starts loading a room before its screen opens (see _prewarmRoom).
/// Video rooms also warm the RTC engine; audio/board rooms don't, because
/// warmUp() prepares the camera too.
void prewarmLiveRoom(LiveRoom room) {
  getIt<RoomApi>().prefetchRoom(room.id).ignore();
  if (room.type == 'video') getIt<AgoraService>().warmUp();
}

Future<void> showRoomPasswordDialog(BuildContext ctx, LiveRoom room) async {
  final ctrl    = TextEditingController();
  final api     = getIt<RoomApi>();
  bool   loading = false;
  String? error;

  await showDialog(
    context:           ctx,
    barrierDismissible: false,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.lock, color: Color(0xFFFFD700), size: 20),
          SizedBox(width: 8),
          Text('Private Room', style: TextStyle(color: Colors.white, fontSize: 16)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Enter the room password to join:',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            style:      const TextStyle(color: Colors.white),
            autofocus:  true,
            decoration: InputDecoration(
              hintText:   'Password',
              prefixIcon: const Icon(Icons.key, color: Colors.white38, size: 18),
              errorText:  error,
            ),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: loading ? null : () async {
              setState(() { loading = true; error = null; });
              try {
                final result = await api.verifyRoomPassword(room.id, ctrl.text.trim());
                final verified = result['verified'] as bool? ?? false;
                if (!verified) {
                  setState(() { loading = false; error = 'Incorrect password'; });
                  return;
                }
                if (!dialogCtx.mounted) return;
                Navigator.pop(dialogCtx);
                if (!ctx.mounted) return;
                final pwd = ctrl.text.trim();
                prewarmLiveRoom(room);
                if (room.type == 'video') {
                  final allRooms = ctx.read<HomeBloc>().state.rooms;
                  ctx.push('/feed/${room.id}',
                      extra: {'rooms': allRooms, 'roomPassword': pwd});
                } else {
                  ctx.push('/live/${room.id}',
                      extra: {'thumbnailUrl': room.thumbnailUrl, 'roomPassword': pwd});
                }
              } on DioException catch (e) {
                final msg = (e.response?.data as Map?)?['message'] as String?
                    ?? 'Incorrect password';
                setState(() { loading = false; error = msg; });
              } catch (e) {
                setState(() { loading = false; error = 'Error: $e'; });
              }
            },
            child: loading
                ? const SizedBox(width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                : const Text('Join'),
          ),
        ],
      ),
    ),
  );
  ctrl.dispose();
}


class _PlaceholderThumb extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFF1A1035),
    child: const Icon(Icons.live_tv,
        color: Color(0xFF6C3483), size: 40),
  );
}


// ── Shimmer ───────────────────────────────────────────────────────────────────

class _ShimmerGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    physics:    const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount:   2,
      childAspectRatio: 1.08,
      crossAxisSpacing: 8,
      mainAxisSpacing:  8,
    ),
    itemCount: 4,
    itemBuilder: (_, __) => _ShimmerCard(),
  );
}

class _ShimmerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor:      const Color(0xFF1A1035),
    highlightColor: const Color(0xFF2D1B4E),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(color: const Color(0xFF1A1035)),
    ),
  );
}


// ── Search Sheet ──────────────────────────────────────────────────────────────

class _SearchSheet extends StatefulWidget {
  const _SearchSheet();

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  final _ctrl  = TextEditingController();
  final _debounce = Debouncer(milliseconds: 500);

  @override
  void dispose() {
    _ctrl.dispose();
    _debounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize:     0.5,
      maxChildSize:     0.95,
      expand:           false,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color:        Color(0xFF1A0A2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              width:  40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color:        Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: _ctrl,
                autofocus:  true,
                style:      const TextStyle(color: Colors.white),
                onChanged:  (q) => _debounce.run(() {
                  context.read<HomeBloc>().add(SearchRoomsEvent(q));
                }),
                decoration: InputDecoration(
                  hintText:  'Search live streams…',
                  prefixIcon: const Icon(Icons.search,
                      color: Color(0xFF6C3483)),
                  suffixIcon: BlocBuilder<HomeBloc, HomeState>(
                    builder: (_, state) => state.isSearching
                        ? IconButton(
                      icon: const Icon(Icons.close,
                          color: Colors.white38),
                      onPressed: () {
                        _ctrl.clear();
                        context.read<HomeBloc>()
                            .add(ClearSearchEvent());
                      },
                    )
                        : const SizedBox.shrink(),
                  ),
                  filled:    true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:   BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Results
            Expanded(
              child: BlocBuilder<HomeBloc, HomeState>(
                builder: (_, state) {
                  if (state.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFFFFD700)),
                    );
                  }

                  if (!state.isSearching) {
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search, color: Colors.white24, size: 64),
                          SizedBox(height: 12),
                          Text('Search for live streams',
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 14)),
                        ],
                      ),
                    );
                  }

                  if (state.rooms.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.live_tv,
                              color: Colors.white24, size: 64),
                          const SizedBox(height: 12),
                          Text(
                            'No streams found for "${state.searchQuery}"',
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 14),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller:  scrollCtrl,
                    padding:     const EdgeInsets.symmetric(horizontal: 16),
                    itemCount:   state.rooms.length,
                    itemBuilder: (_, i) {
                      final room = state.rooms[i];
                      return GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          context.push('/live/${room.id}',
                              extra: {'thumbnailUrl': room.thumbnailUrl});
                        },
                        child: Container(
                          margin:  const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:        const Color(0xFF120820),
                            borderRadius: BorderRadius.circular(12),
                            border:       Border.all(
                                color: const Color(0xFF2D1B4E)),
                          ),
                          child: Row(
                            children: [
                              // Thumbnail
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: room.thumbnailUrl != null
                                    ? CachedNetworkImage(
                                  imageUrl: room.thumbnailUrl!,
                                  width:  60,
                                  height: 60,
                                  fit:    BoxFit.cover,
                                  errorWidget: (_, __, ___) =>
                                      _placeholder(),
                                )
                                    : _placeholder(),
                              ),
                              const SizedBox(width: 12),

                              // Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(room.title,
                                        style: const TextStyle(
                                          color:      Colors.white,
                                          fontSize:   14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines:  1,
                                        overflow:  TextOverflow.ellipsis),
                                    const SizedBox(height: 3),
                                    Text(
                                      room.host?.displayName ?? room.host?.username ?? '',
                                      style: const TextStyle(
                                          color:   Colors.white54,
                                          fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),

                              // Live badge + viewer count
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color:        const Color(0xFFE74C3C),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text('LIVE',
                                        style: TextStyle(
                                          color:      Colors.white,
                                          fontSize:   9,
                                          fontWeight: FontWeight.bold,
                                        )),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.remove_red_eye,
                                          color: Colors.white38, size: 11),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${room.viewerCount}',
                                        style: const TextStyle(
                                            color:   Colors.white38,
                                            fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    width:  60,
    height: 60,
    color: const Color(0xFF1A1035),
    child: const Icon(Icons.live_tv,
        color: Color(0xFF6C3483), size: 28),
  );
}

// ── Debouncer ─────────────────────────────────────────────────────────────────

class Debouncer {
  final int milliseconds;
  Timer? _timer;

  Debouncer({required this.milliseconds});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  void dispose() => _timer?.cancel();
}


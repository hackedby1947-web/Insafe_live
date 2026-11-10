import 'dart:math' as math;

import 'package:dexo_live/core/widgets/banner_ad_widget.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/diamond_icon.dart';
import 'widgets/dr_widgets.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/di/injection.dart';

class DailyRewardScreen extends StatefulWidget {
  const DailyRewardScreen({super.key});
  @override
  State<DailyRewardScreen> createState() => _DailyRewardScreenState();
}

class _DailyRewardScreenState extends State<DailyRewardScreen> {
  final _client = getIt<ApiClient>();

  List<Map<String, dynamic>> _week = [];
  int    _diamondBalance = 0;
  bool   _loading        = true;
  // Track which days are currently being collected (loading state per day)
  final Set<String> _collecting = {};

  static const _dayNames = [
    'Monday', 'Tuesday', 'Wednesday',
    'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await _client.get('/daily-reward') as Map<String, dynamic>;
      if (mounted) setState(() {
        _week           = List<Map<String, dynamic>>.from(res['week'] as List? ?? []);
        _diamondBalance = (res['diamond_balance'] as num?)?.toInt() ?? 0;
        _loading        = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _collect(String date) async {
    if (_collecting.contains(date)) return;
    setState(() => _collecting.add(date));
    try {
      final res = await _client.post('/daily-reward/collect', data: {'date': date})
      as Map<String, dynamic>;
      if (mounted) {
        // Update balance and mark day as collected locally
        setState(() {
          _diamondBalance = (res['diamond_balance'] as num?)?.toInt() ?? _diamondBalance;
          _week = _week.map((day) {
            if ((day['date'] as String?) == date) {
              return {...day, 'collected': true, 'can_collect': false};
            }
            return day;
          }).toList();
          _collecting.remove(date);
        });
        _showCollectedDialog((res['diamonds_earned'] as num?)?.toInt() ?? 4000);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _collecting.remove(date));

      // api_client wraps the server message in DioException.error
      // (optionally as "message|code:xxx"). Show only the clean message.
      String msg = e.toString().replaceAll('Exception: ', '');
      if (e is DioException && e.error != null) {
        msg = e.error.toString().split('|code:').first;
      }

      // Already collected (double tap / stale list) -> re-sync with server
      // so the row turns green instead of showing a dead Collect button.
      final alreadyCollected = msg.toLowerCase().contains('already collected');
      if (alreadyCollected) {
        _load();
      }

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: alreadyCollected
            ? const Color(0xFF27AE60)
            : const Color(0xFFE74C3C),
      ));
    }
  }

  void _showCollectedDialog(int amount) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            const Text('Reward Collected!',
                style: TextStyle(color: Colors.white,
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('+${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}',
                  style: const TextStyle(
                      color: Color(0xFFFFD700),
                      fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(width: 6),
              const DiamondIcon(size: 28),
            ]),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD700),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Awesome!',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = DrScale.forWidth(MediaQuery.sizeOf(context).width);
    return DrScale(
      scale: s,
      child: Scaffold(
        backgroundColor: DrColors.bgBottom,
        body: Stack(
          children: [
            const Positioned.fill(child: DailyRewardBackground()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) => _body(context, box, s),
              ),

            ),
          ],
        ),
        bottomNavigationBar: const SafeArea(
          top: false,
          child: SizedBox(
            height: 60, // banner 50px + ektu gap
            child: Center(child: BannerAdWidget()),
          ),
        ),
      ),
    );
  }

  /// Header (fixed) · middle (This Week, Today, 6 rows, tip). The banner
  /// ad is the Scaffold's bottomNavigationBar, so this body already ends
  /// right above it — no space is reserved here. The 6 rows are the only
  /// flexible part: they
  /// share the remaining height (64 dp max × scale; above that the extra
  /// goes evenly into the section gaps, so tall screens fill without an
  /// empty gap). With the 60 dp banner on 360×800 they are ≈42–44 dp.
  /// Only when even 42 dp rows don't fit (short screens) does the middle
  /// scroll; the header and the ad slot always stay fixed.
  Widget _body(BuildContext context, BoxConstraints box, double s) {
    final hPad    = 12 * s;
    // Title: right of the gift box (never left of 38 % of the width) and
    // just below the crown of the background image (cover, top-center).
    final screen  = MediaQuery.sizeOf(context);
    final topIn   = MediaQuery.paddingOf(context).top;
    final img     = DailyRewardBackground.coverSize(screen);
    final imgLeft = (screen.width - img.width) / 2;
    final titleLeft = math.max(screen.width * 0.38,
        imgLeft + img.width * DailyRewardBackground.giftRight);
    final titleTop  = math.max(44 * s,
        img.height * DailyRewardBackground.crownBottom - topIn - 2 * s);
    final headerH = titleTop + DrHeader.titleBlock * s;

    // Small breathing space between the tip card and the banner ad.
    final bottomGap = 4 * s;
    final weekH   = 68 * s;
    final todayH  = 80 * s;
    final rise    = DrTodayCard.badgeRise(s);
    final rowGap  = 6 * s;
    final baseGap = 8 * s;
    final tipH    = DrTipCard.heightFor(context, box.maxWidth - 2 * hPad, s);

    final middleH = box.maxHeight - headerH - bottomGap;
    // Gaps: week|today, today|rows, rows|tip.
    final fixed   = weekH + rise + todayH + tipH + 3 * baseGap + 5 * rowGap;
    var rowH = (middleH - fixed) / 6;
    var gap  = baseGap;
    final maxRow = 64 * s;
    if (rowH > maxRow) {
      gap  = baseGap + ((rowH - maxRow) * 6 / 3).clamp(0.0, 12 * s);
      rowH = maxRow;
    }
    rowH = math.max(rowH, 42 * s);

    final showSkeleton = _loading && _week.isEmpty;

    return Column(
      children: [
        DrHeader(
          height:    headerH,
          balance:   _diamondBalance,
          onBack:    () => context.pop(),
          titleLeft: titleLeft,
          titleTop:  titleTop,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: const Color(0xFFFFD700),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: hPad),
              // Fade in when the data arrives (skeleton has the same heights).
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: showSkeleton
                    ? _skeleton(weekH, todayH, rise, rowH, gap, rowGap, tipH)
                    : _content(weekH, todayH, rowH, gap, rowGap, tipH),
              ),
            ),
          ),
        ),
        SizedBox(height: bottomGap),
      ],
    );
  }

  Widget _skeleton(double weekH, double todayH, double rise, double rowH,
      double gap, double rowGap, double tipH) {
    return Column(
      key: const ValueKey('skeleton'),
      children: [
        DrSkeletonCard(height: weekH, radius: 20),
        SizedBox(height: gap + rise),
        DrSkeletonCard(height: todayH, radius: 20),
        SizedBox(height: gap),
        for (var i = 0; i < 6; i++) ...[
          if (i > 0) SizedBox(height: rowGap),
          DrSkeletonCard(height: rowH),
        ],
        SizedBox(height: gap),
        DrSkeletonCard(height: tipH, radius: 20),
      ],
    );
  }

  static const _shortNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  Widget _content(double weekH, double todayH, double rowH, double gap,
      double rowGap, double tipH) {
    // Same day data and fallbacks as before.
    final days = List<Map<String, dynamic>>.from(_week);
    while (days.length < 7) {
      days.add({
        'collected': false, 'is_today': false,
        'is_future': true, 'can_collect': false,
        'qualified': false, 'live_minutes': 0, 'mins_needed': 40,
      });
    }

    bool flag(Map<String, dynamic> d, String k) => d[k] as bool? ?? false;
    int diamondsOf(Map<String, dynamic> d) => (d['diamonds'] as num?)?.toInt() ?? 4000;

    final todayIdx = days.indexWhere((d) => flag(d, 'is_today'));

    // This Week: today's session progress (same texts as before) and the
    // diamonds earned this week (collected + ready to collect).
    final today     = todayIdx == -1 ? null : days[todayIdx];
    final liveMin   = (today?['live_minutes'] as num?)?.toInt() ?? 0;
    final qualified = today != null && flag(today, 'qualified');
    final weekTotal = days
        .where((d) => flag(d, 'collected') || flag(d, 'can_collect'))
        .fold<int>(0, (sum, d) => sum + diamondsOf(d));

    final children = <Widget>[
      DrWeekCard(
        height:      weekH,
        qualified:   qualified,
        total:       weekTotal,
        sessionText: qualified
            ? '✓ $liveMin mins continuous — Qualified!'
            : 'Longest session: $liveMin / 40 mins',
      ),
      SizedBox(height: gap),
    ];

    if (today != null) {
      final date = today['date'] as String? ?? '';
      final canCollect = flag(today, 'can_collect');
      children
        ..add(DrTodayCard(
          height:   todayH,
          dayName:  _dayNames[todayIdx],
          diamonds: diamondsOf(today),
          busy:     _collecting.contains(date),
          state: flag(today, 'collected')
              ? DrTodayState.claimed
              : canCollect
                  ? DrTodayState.claimable
                  : DrTodayState.notReady,
          onClaim: canCollect ? () => _collect(date) : null,
        ))
        ..add(SizedBox(height: gap));
    }

    // The other days, in weekday order.
    var first = true;
    for (var i = 0; i < 7; i++) {
      if (i == todayIdx) continue;
      final day        = days[i];
      final date       = day['date'] as String? ?? '';
      final canCollect = flag(day, 'can_collect');
      final DrDayState state;
      if (flag(day, 'collected')) {
        state = DrDayState.claimed;
      } else if (canCollect) {
        state = DrDayState.claimable;
      } else if (flag(day, 'is_future')) {
        state = DrDayState.locked;
      } else {
        state = DrDayState.missed; // past, not qualified
      }
      if (!first) children.add(SizedBox(height: rowGap));
      first = false;
      children.add(DrDayRow(
        height:    rowH,
        dayName:   _dayNames[i],
        shortName: _shortNames[i],
        diamonds:  diamondsOf(day),
        state:     state,
        busy:      _collecting.contains(date),
        onClaim:   canCollect ? () => _collect(date) : null,
      ));
    }

    children
      ..add(SizedBox(height: gap))
      ..add(DrTipCard(height: tipH));

    return Column(key: const ValueKey('content'), children: children);
  }
}

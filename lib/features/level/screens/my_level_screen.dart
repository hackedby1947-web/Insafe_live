import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/di/injection.dart';
import '../data/level_data_source.dart';
import '../models/level_models.dart';
import '../widgets/benefit_card.dart';
import '../widgets/level_header.dart';
import '../widgets/level_hero_card.dart';
import '../widgets/level_styles.dart';
import '../widgets/level_tier_card.dart';
import '../widgets/progress_quest_card.dart';

/// "My Level" — header, hero card (backend frame of my level), quote,
/// benefits, tier list (each tier's backend frame), progress quest.
/// Data: `GET /level/info` via [LevelDataSource].
///
/// Layout: every section has a design height measured from the reference
/// at 360 × 800. One scale `s = min(availableHeight / designTotal,
/// width / 360)` (0.85 … 1.15) sizes everything, so the whole screen fits
/// on one phone screen and grows evenly on taller phones. Only on very
/// short screens (s would be < 0.85) does the middle scroll; the header
/// stays fixed.
class MyLevelScreen extends StatefulWidget {
  const MyLevelScreen({super.key, this.dataSource});

  /// Defaults to [ApiLevelDataSource]; pass [MockLevelDataSource] for UI work.
  final LevelDataSource? dataSource;

  @override
  State<MyLevelScreen> createState() => _MyLevelScreenState();
}

class _MyLevelScreenState extends State<MyLevelScreen> {
  late final LevelDataSource _source =
      widget.dataSource ?? ApiLevelDataSource(getIt<ApiClient>());

  final _tiersKey = GlobalKey();

  LevelInfo? _info;
  bool _loading = true;

  // Design heights / gaps measured from the reference at 360 × 800
  // (dp, before scaling).
  static const _hHeader     = 50.0;
  static const _hQuote      = 38.0;
  static const _hBenefitsHd = 24.0;
  static const _hTiles      = 73.0;
  static const _gHeroQuote  = 8.0;
  static const _gQuoteBen   = 14.0;
  static const _gBenTiles   = 6.0;
  static const _gTilesList  = 10.0;
  static const _gTier       = 8.0;
  static const _gQuestTop   = 8.0;  // scroll area → pinned banner
  static const _gBottom     = 6.0;
  static const _fade        = 16.0; // fade at the bottom of the scroll area

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final info = await _source.fetch();
      if (!mounted) return;
      setState(() {
        _info    = info;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      Navigator.maybePop(context);
    }
  }

  void _scrollToTiers() {
    final ctx = _tiersKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    }
  }

  /// Height of the reference's FIRST screen: header, hero, quote,
  /// benefits, Current card + 3 more cards, pinned quest banner. Fixed —
  /// it does not depend on how many tiers the backend returns (more tiers
  /// simply scroll), so the cards never shrink because of the data.
  static final double _firstScreen = _hHeader +
      LevelHeroCard.blockHeight + _gHeroQuote + _hQuote +
      _gQuoteBen + _hBenefitsHd + _gBenTiles + _hTiles + _gTilesList +
      LevelTierCard.blockHeight(true) +
      3 * (_gTier + LevelTierCard.blockHeight(false)) +
      _gQuestTop + ProgressQuestCard.height + _gBottom;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // This screen only: system font size limited to 0.9 … 1.0.
    final textScale = mq.textScaler.scale(1.0).clamp(0.9, 1.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          backgroundColor: const Color(0xFF0A0418),
          extendBodyBehindAppBar: true,
          body: Stack(
            children: [
              // Full-screen image (behind the status / navigation bars;
              // content stays inside SafeArea). Const → not rebuilt when
              // the level data changes.
              const Positioned.fill(child: _LevelBackground()),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final s = math
                        .min(c.maxHeight / _firstScreen, c.maxWidth / 360)
                        .clamp(0.85, 1.15)
                        .toDouble();
                    return LvScale(
                      scale: s,
                      child: Column(
                        children: [
                          LevelHeader(
                            height:  _hHeader * s,
                            onBack:  _back,
                            onGuide: _showGuide,
                          ),
                          Expanded(child: _content(s)),
                          SizedBox(height: _gQuestTop * s),
                          // Pinned: always visible above the system bar.
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12 * s),
                            child: ProgressQuestCard(
                              // TODO(level): no tasks route exists yet.
                              onViewTasks: () {},
                            ),
                          ),
                          SizedBox(height: _gBottom * s),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(double s) {
    final info = _info;
    if (info == null) {
      if (_loading) {
        return const Center(child: CircularProgressIndicator(color: LvColors.gold));
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Could not load your level',
                style: TextStyle(color: Colors.white70, fontSize: 14 * s)),
            SizedBox(height: 12 * s),
            TextButton(
              onPressed: _load,
              child: const Text('Retry', style: TextStyle(color: LvColors.gold)),
            ),
          ],
        ),
      );
    }

    final hPad  = 12 * s;
    final tiers = info.tiers;

    final list = RefreshIndicator(
      onRefresh: _load,
      color: LvColors.gold,
      backgroundColor: LvColors.card,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, 0, hPad, _fade * s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LevelHeroCard(info: info),
            SizedBox(height: _gHeroQuote * s),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32 * s),
              child: SizedBox(height: _hQuote * s, child: _QuotePill(text: info.quote)),
            ),
            SizedBox(height: _gQuoteBen * s),
            SizedBox(
              height: _hBenefitsHd * s,
              child: _BenefitsTitle(onViewAll: _scrollToTiers),
            ),
            SizedBox(height: _gBenTiles * s),
            SizedBox(
              height: _hTiles * s,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < kLevelBenefits.length; i++) ...[
                    if (i > 0) SizedBox(width: 8 * s),
                    Expanded(child: BenefitCard(benefit: kLevelBenefits[i])),
                  ],
                ],
              ),
            ),
            SizedBox(height: _gTilesList * s),
            Column(
              key: _tiersKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tiers.length; i++) ...[
                  if (i > 0) SizedBox(height: _gTier * s),
                  _tierCard(info, i),
                ],
              ],
            ),
          ],
        ),
      ),
    );

    // Small fade at the bottom of the scroll area, above the pinned banner.
    return Stack(
      children: [
        Positioned.fill(child: list),
        Positioned(
          left: 0, right: 0, bottom: 0,
          height: _fade * s,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin:  Alignment.topCenter,
                  end:    Alignment.bottomCenter,
                  colors: [Color(0x000A0418), Color(0xB30A0418)],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tierCard(LevelInfo info, int index) {
    final tier    = info.tiers[index];
    final status  = info.statusOf(tier);
    final current = status == TierStatus.current;
    return LevelTierCard(
      tier:   tier,
      status: status,
      title:  current ? 'Level ${info.level}' : 'Level ${index + 1}',
      badge:  current ? 'Lv.${info.level}' : 'Lv.${tier.minLevel}',
      // TODO(level): open a tier detail page when one exists.
      onTap: () {},
    );
  }

  void _showGuide() {
    final tiers = _info?.tiers ?? kDefaultLevelTiers;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: LvColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => LvScale(
        scale: LvScale.forWidth(MediaQuery.sizeOf(sheetCtx).width),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Level Guide',
                    style: TextStyle(
                        color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Earn EXP to level up and unlock the tiers below.',
                    style: TextStyle(color: LvColors.muted, fontSize: 12.5)),
                const SizedBox(height: 14),
                for (final t in tiers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        LvTierIcon(tier: t, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(t.name,
                              style: TextStyle(
                                  color: t.color, fontSize: 14, fontWeight: FontWeight.w700)),
                        ),
                        Text(t.rangeLabel,
                            style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Static background: assets/images/level_bg.png (cover, top-center), not
/// blurred or tinted, plus two readability overlays:
///  * top:    55 % black → 20 % at 16 % of the height → 0 % at 30 %
///    (title, back button, Level Guide stay readable over the crown);
///  * bottom: 0 % at 75 % → 45 % black at the bottom (quest banner and
///    bottom cards over the glowing stage).
/// The middle stays clear. Missing image → #0A0418 → #1A0B3D gradient.
class _LevelBackground extends StatelessWidget {
  const _LevelBackground();

  static const _asset = 'assets/images/level_bg.png';

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dpr  = MediaQuery.devicePixelRatioOf(context);
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            _asset,
            fit:             BoxFit.cover,
            alignment:       Alignment.topCenter,
            gaplessPlayback: true,
            filterQuality:   FilterQuality.medium,
            cacheWidth:      math.min((size.width * dpr).round(), 1080),
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin:  Alignment.topCenter,
                  end:    Alignment.bottomCenter,
                  colors: [Color(0xFF0A0418), Color(0xFF1A0B3D)],
                ),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin:  Alignment.topCenter,
                end:    Alignment.bottomCenter,
                colors: [
                  Color(0x8C000000), // 55 %
                  Color(0x33000000), // 20 %
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0x73000000), // 45 %
                ],
                stops: [0.0, 0.16, 0.30, 0.75, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuotePill extends StatelessWidget {
  const _QuotePill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final s = LvScale.of(context);
    return LvGlass(
      radius:       20,
      glow:         LvColors.gold,
      glowAlpha:    0.18,
      glowBlur:     12,
      borderColors: const [Color(0xFF8B6CF0), Color(0xFF4C2A9A), Color(0xFFB98BFF)],
      fill:         const [Color(0xD92A1360), Color(0xD91C0C45)],
      padding:      EdgeInsets.symmetric(horizontal: 12 * s),
      child: Row(
        children: [
          Icon(Icons.emoji_events_rounded, color: LvColors.gold, size: 22 * s,
              shadows: [Shadow(color: LvColors.gold.withValues(alpha: 0.6), blurRadius: 8)]),
          SizedBox(width: 8 * s),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 210 * s,
                child: Text(
                  '“$text”',
                  textAlign: TextAlign.center,
                  maxLines:  2,
                  style: TextStyle(
                    color:      Colors.white,
                    fontSize:   12 * s,
                    fontStyle:  FontStyle.italic,
                    fontWeight: FontWeight.w500,
                    height:     1.25,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitsTitle extends StatelessWidget {
  const _BenefitsTitle({required this.onViewAll});

  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final s = LvScale.of(context);
    return Row(
      children: [
        Icon(Icons.star_rounded, color: LvColors.gold, size: 22 * s,
            shadows: [Shadow(color: LvColors.gold.withValues(alpha: 0.6), blurRadius: 8)]),
        SizedBox(width: 8 * s),
        Expanded(
          child: Text(
            'Level Benefits',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white, fontSize: 16.5 * s, fontWeight: FontWeight.w800, height: 1.2,
            ),
          ),
        ),
        GestureDetector(
          onTap: onViewAll,
          child: Container(
            height: 24 * s,
            padding: EdgeInsets.symmetric(horizontal: 10 * s),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14 * s),
              color: const Color(0x552A1260),
              border: Border.all(color: LvColors.purple, width: 1.2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('View All',
                    style: TextStyle(
                        color: Colors.white, fontSize: 11.5 * s, fontWeight: FontWeight.w700)),
                SizedBox(width: 3 * s),
                Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 13 * s),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

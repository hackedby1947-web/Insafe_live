import 'package:flutter/material.dart';

import '../../../../core/widgets/diamond_icon.dart';

import 'profile_theme.dart';

/// Green "Withdraw" card and orange/gold "My Level" card, side by side
/// (only stacked on very narrow layouts). Diamond → taka math is unchanged.
class WithdrawLevelRow extends StatelessWidget {
  const WithdrawLevelRow({
    super.key,
    required this.diamonds,
    required this.level,
    required this.onWithdraw,
    required this.onMyLevel,
  });

  final int          diamonds;
  final int          level;
  final VoidCallback onWithdraw;
  final VoidCallback onMyLevel;

  @override
  Widget build(BuildContext context) {
    // Only this outer LayoutBuilder measures — the cards must not contain a
    // LayoutBuilder, because they sit inside IntrinsicHeight.
    return LayoutBuilder(
      builder: (context, c) {
        const gap     = 8.0;
        final stacked = c.maxWidth < 300;
        final withdraw = _WithdrawCard(diamonds: diamonds, onTap: onWithdraw);
        final myLevel  = _MyLevelCard(level: level, onTap: onMyLevel);
        if (stacked) {
          return Column(
            children: [withdraw, const SizedBox(height: gap), myLevel],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 54, child: withdraw),
              const SizedBox(width: gap),
              Expanded(flex: 46, child: myLevel),
            ],
          ),
        );
      },
    );
  }
}

class _WithdrawCard extends StatelessWidget {
  const _WithdrawCard({required this.diamonds, required this.onTap});

  /// 1 diamond = 0.008 BDT  →  1,00,000 diamond = 800 BDT (unchanged)
  static const double kRate = 0.008;
  static const int    kMin  = 300000;

  final int          diamonds;
  final VoidCallback onTap;

  String _fmt(int n) {
    if (n >= 3000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  String _taka(int d) {
    final v = d * kRate;
    return v >= 1000 ? '৳${v.toStringAsFixed(0)}' : '৳${v.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final s     = ProfileScale.of(context);
    final ready = diamonds >= kMin;
    final icon  = 34 * s;

    return GlowCard(
      onTap:        onTap,
      borderColors: const [Color(0xFF86EFAC), Color(0xFF16A34A)],
      fillColors:   const [Color(0xFF15803D), Color(0xFF064E2B), Color(0xFF052E1C)],
      glow:         ProfileColors.green,
      padding:      EdgeInsets.fromLTRB(7, 7 * s, 5, 7 * s),
      child: Row(
        children: [
          ProfileAsset(
            name:     ProfileAssets.wallet,
            size:     icon,
            fallback: Container(
              width: icon, height: icon,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin:  Alignment.topLeft,
                  end:    Alignment.bottomRight,
                  colors: [Color(0xFFA7F3D0), Color(0xFF10B981)],
                ),
                boxShadow: [
                  BoxShadow(
                    color:      ProfileColors.green.withValues(alpha: 0.5),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Icon(Icons.account_balance_wallet_rounded,
                  color: const Color(0xFF065F46), size: icon * 0.52),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize:       MainAxisSize.min,
              children: [
                FittedBox(
                  fit:       BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Withdraw',
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   15 * s,
                          fontWeight: FontWeight.w800,
                          height:     1.1,
                        ),
                      ),
                      if (ready) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFF34D399)
                                .withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'READY',
                            style: TextStyle(
                              color:         const Color(0xFFA7F3D0),
                              fontSize:      8 * s,
                              fontWeight:    FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 1 * s),
                // Wraps instead of being cut with "…".
                Text(
                  'Turn your coins into real money',
                  style: TextStyle(
                    color:    Colors.white.withValues(alpha: 0.9),
                    fontSize: 10 * s,
                    height:   1.15,
                  ),
                ),
                SizedBox(height: 3 * s),
                FittedBox(
                  fit:       BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Same 15 dp box height as before.
                      SizedBox(
                        height: 15 * s,
                        child:  Center(child: DiamondIcon(size: 13 * s)),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _fmt(diamonds),
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   13 * s,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Container(
                        width: 1, height: 12 * s,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        color: Colors.white38,
                      ),
                      ProfileAsset(
                        name:     ProfileAssets.coins,
                        size:     15 * s,
                        fallback: Icon(Icons.monetization_on_rounded,
                            color: ProfileColors.gold, size: 13 * s),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        _taka(diamonds),
                        style: TextStyle(
                          color:      ProfileColors.gold,
                          fontSize:   13 * s,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          RoundArrow(color: const Color(0xFF16A34A), size: 22 * s),
        ],
      ),
    );
  }
}

class _MyLevelCard extends StatelessWidget {
  const _MyLevelCard({required this.level, required this.onTap});

  final int          level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s     = ProfileScale.of(context);
    final crown = 36 * s;
    return GlowCard(
      onTap:        onTap,
      borderColors: const [Color(0xFFFFE58A), ProfileColors.orange],
      fillColors:   const [Color(0xFFF59E0B), Color(0xFFC2410C), Color(0xFF7C2D12)],
      glow:         ProfileColors.orange,
      padding:      EdgeInsets.fromLTRB(5, 7 * s, 5, 7 * s),
      child: Row(
        children: [
          SizedBox(
            width:  crown,
            height: crown + 6 * s,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                // Same crown×crown box as the old CrownIcon (nothing moves).
                Image.asset(
                  'assets/images/crown_animated.png',
                  width:           crown,
                  height:          crown,
                  fit:             BoxFit.contain,
                  filterQuality:   FilterQuality.medium,
                  gaplessPlayback: true,
                  cacheWidth:      128,
                  errorBuilder:    (_, __, ___) => CrownIcon(size: crown),
                ),
                Positioned(
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: const LinearGradient(
                        begin:  Alignment.topCenter,
                        end:    Alignment.bottomCenter,
                        colors: [Color(0xFFFFE58A), Color(0xFFE38B00)],
                      ),
                      border: Border.all(color: const Color(0xFF8A4B00)),
                    ),
                    child: Text(
                      'Lv.$level',
                      style: TextStyle(
                        color:      const Color(0xFF4A1A00),
                        fontSize:   10 * s,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize:       MainAxisSize.min,
              children: [
                FittedBox(
                  fit:       BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'My Level',
                    style: TextStyle(
                      color:      Colors.white,
                      fontSize:   15 * s,
                      fontWeight: FontWeight.w800,
                      height:     1.1,
                    ),
                  ),
                ),
                SizedBox(height: 1 * s),
                // Wraps instead of being cut with "…".
                Text(
                  'Check your progress',
                  style: TextStyle(
                    color:    const Color(0xFFFFEDD5),
                    fontSize: 10 * s,
                    height:   1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 3),
          RoundArrow(color: const Color(0xFFF59E0B), size: 22 * s),
        ],
      ),
    );
  }
}

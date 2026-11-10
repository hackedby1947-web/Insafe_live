import 'package:flutter/material.dart';

import 'profile_theme.dart';

/// Wide "Daily Rewards" banner: treasure chest image, italic two-tone title,
/// subtitle and a gold "Claim Now" pill on the right. Compact.
class DailyRewardsBanner extends StatelessWidget {
  const DailyRewardsBanner({super.key, required this.onClaim});

  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final s   = ProfileScale.of(context);
    final art = 48 * s;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize:       MainAxisSize.min,
      children: [
        FittedBox(
          fit:       BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize:   16 * s,
                fontWeight: FontWeight.w900,
                fontStyle:  FontStyle.italic,
                height:     1.1,
              ),
              children: const [
                TextSpan(text: 'Daily ', style: TextStyle(color: Colors.white)),
                TextSpan(
                    text: 'Rewards',
                    style: TextStyle(color: ProfileColors.gold)),
              ],
            ),
          ),
        ),
        SizedBox(height: 1 * s),
        // Wraps instead of being cut with "…".
        Text(
          'Login Daily & Get Amazing Rewards',
          style: TextStyle(
            color:    Colors.white,
            fontSize: 11 * s,
            height:   1.15,
          ),
        ),
      ],
    );

    return GlowCard(
      onTap:        onClaim,
      borderColors: const [ProfileColors.purple, ProfileColors.pink, ProfileColors.purple],
      fillColors:   const [Color(0xFF3B0F7A), Color(0xFF5B21B6), Color(0xFF2E1065)],
      glow:         ProfileColors.purple,
      padding:      EdgeInsets.fromLTRB(6, 6 * s, 8, 6 * s),
      child: Row(
        children: [
          // Chest: fixed 60 × 48 layout box (same height as the old icon,
          // so the banner doesn't grow); the image is drawn 56 dp tall,
          // centered, spilling 4 dp into the banner's own padding.
          SizedBox(
            width:  60 * s,
            height: art,
            child: OverflowBox(
              // min must be set too: otherwise it takes the parent's 60 dp
              // min width (> 56 max) → invalid constraints, nothing drawn.
              minWidth:  0,
              minHeight: 0,
              maxWidth:  56 * s,
              maxHeight: 56 * s,
              child: Image.asset(
                'assets/images/reward_chest.png',
                width:           56 * s,
                height:          56 * s,
                fit:             BoxFit.contain,
                filterQuality:   FilterQuality.medium,
                gaplessPlayback: true,
                cacheWidth:      192,
                errorBuilder:    (_, __, ___) => _TreasureFallback(size: art),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(child: text),
          const SizedBox(width: 6),
          const _ClaimButton(),
        ],
      ),
    );
  }
}

class _ClaimButton extends StatelessWidget {
  const _ClaimButton();

  @override
  Widget build(BuildContext context) {
    final s = ProfileScale.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(11 * s, 6 * s, 5 * s, 6 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [Color(0xFFFFEA8A), Color(0xFFFFB800)],
        ),
        border: Border.all(color: const Color(0xFFFFF4C2)),
        boxShadow: [
          BoxShadow(
            color:      ProfileColors.goldDeep.withValues(alpha: 0.45),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Claim Now',
            style: TextStyle(
              color:      const Color(0xFF3B1A00),
              fontSize:   12.5 * s,
              fontWeight: FontWeight.w800,
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              color: const Color(0xFF3B1A00), size: 16 * s),
        ],
      ),
    );
  }
}

class _TreasureFallback extends StatelessWidget {
  const _TreasureFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width:  size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x80FFB300), Color(0x00FFB300)],
              ),
            ),
          ),
          ShaderMask(
            shaderCallback: (r) => const LinearGradient(
              begin:  Alignment.topCenter,
              end:    Alignment.bottomCenter,
              colors: [Color(0xFFFFE58A), Color(0xFFE38B00)],
            ).createShader(r),
            child: Icon(Icons.redeem_rounded,
                color: Colors.white, size: size * 0.75),
          ),
          Positioned(
            right: 0,
            bottom: 1,
            child: Icon(Icons.monetization_on_rounded,
                color: ProfileColors.gold, size: size * 0.30),
          ),
          Positioned(
            left: 1,
            bottom: 2,
            child: Icon(Icons.monetization_on_rounded,
                color: const Color(0xFFFFD866), size: size * 0.22),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/widgets/diamond_icon.dart';

import 'profile_theme.dart';

/// Followers / Following / Coins / Diamonds in one glass card with thin
/// dividers. Coins and Diamonds are null on other users' profiles (hidden,
/// as before). Values are already formatted by ProfileScreen.
class ProfileStatsCard extends StatelessWidget {
  const ProfileStatsCard({
    super.key,
    required this.followers,
    required this.following,
    required this.coins,
    required this.diamonds,
    required this.onFollowers,
    required this.onFollowing,
    required this.onWallet,
  });

  final String       followers;
  final String       following;
  final String?      coins;
  final String?      diamonds;
  final VoidCallback onFollowers;
  final VoidCallback onFollowing;
  final VoidCallback onWallet;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      StatItem(
        asset:    ProfileAssets.followers,
        fallback: Icons.people_alt_rounded,
        tint:     const Color(0xFFC4A1FF),
        value:    followers,
        label:    'Followers',
        onTap:    onFollowers,
      ),
      StatItem(
        asset:    ProfileAssets.following,
        fallback: Icons.person_add_alt_1_rounded,
        tint:     const Color(0xFFC4A1FF),
        value:    following,
        label:    'Following',
        onTap:    onFollowing,
      ),
      if (coins != null)
        StatItem(
          asset:      ProfileAssets.coins,
          fallback:   Icons.monetization_on_rounded,
          // Coin stack image (1.24 : 1) at the row's 22 dp icon height.
          icon: Image.asset(
            'assets/images/coins_flutter.png',
            height:          22 * ProfileScale.of(context),
            width:           22 * 1.24 * ProfileScale.of(context),
            fit:             BoxFit.contain,
            filterQuality:   FilterQuality.medium,
            gaplessPlayback: true,
            cacheWidth:      128,
            errorBuilder: (_, __, ___) => GlowIcon(
              Icons.monetization_on_rounded,
              color: ProfileColors.gold,
              size:  19 * ProfileScale.of(context),
            ),
          ),
          tint:       ProfileColors.gold,
          value:      coins!,
          valueColor: ProfileColors.gold,
          label:      'Coins',
          onTap:      onWallet,
        ),
      if (diamonds != null)
        StatItem(
          asset:      ProfileAssets.diamond,
          fallback:   Icons.diamond_rounded,
          icon:       DiamondIcon(size: 19 * ProfileScale.of(context)),
          tint:       ProfileColors.cyan,
          value:      diamonds!,
          valueColor: ProfileColors.cyan,
          label:      'Diamonds',
          onTap:      onWallet,
        ),
    ];

    final row = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) row.add(const _Divider());
      row.add(Expanded(child: items[i]));
    }

    final s = ProfileScale.of(context);
    return GlowCard(
      padding: EdgeInsets.symmetric(vertical: 7 * s, horizontal: 2),
      child:   IntrinsicHeight(child: Row(children: row)),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Container(
        width:  1,
        margin: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin:  Alignment.topCenter,
            end:    Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.0),
              Colors.white.withValues(alpha: 0.22),
              Colors.white.withValues(alpha: 0.0),
            ],
          ),
        ),
      );
}

/// One stat column: 3D icon, big value, label.
class StatItem extends StatelessWidget {
  const StatItem({
    super.key,
    required this.asset,
    required this.fallback,
    required this.tint,
    required this.value,
    required this.label,
    required this.onTap,
    this.valueColor = Colors.white,
    this.icon,
  });

  /// Optional ready-made icon (e.g. the app diamond); replaces [asset].
  final Widget?      icon;
  final String       asset;
  final IconData     fallback;
  final Color        tint;
  final String       value;
  final Color        valueColor;
  final String       label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = ProfileScale.of(context);
    return InkWell(
      onTap:        onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              // Same 22 dp box as the asset icon, so the column height
              // is unchanged.
              SizedBox(height: 22 * s, child: Center(child: icon))
            else
              ProfileAsset(
                name:     asset,
                size:     22 * s,
                fallback: GlowIcon(fallback, color: tint, size: 19 * s),
              ),
            SizedBox(height: 2 * s),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  color:      valueColor,
                  fontSize:   18.5 * s,
                  fontWeight: FontWeight.w800,
                  height:     1.1,
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  color:      ProfileColors.textDim,
                  fontSize:   11.5 * s,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

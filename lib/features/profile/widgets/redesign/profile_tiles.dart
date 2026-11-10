import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'profile_theme.dart';

/// One colored action tile (Creator Hub / Quick Actions / More sheet).
/// [onTap] is the existing action from ProfileScreen; null = not wired yet.
class ProfileTileItem {
  const ProfileTileItem({
    required this.asset,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.onTap,
  });

  /// 3D image in assets/images/ (see ProfileAssets).
  final String        asset;
  /// Drawn fallback when the image file is missing.
  final IconData      icon;
  final String        title;
  final String        subtitle;
  /// [bright, deep] — tile gradient; bright is also the border / glow.
  final List<Color>   colors;
  final VoidCallback? onTap;
}

enum TileStyle { hub, quick }

/// All tiles in ONE row with equal width (3 tiles fill the row when Agency
/// is hidden — no empty slot). Only below 260 dp does it wrap to 2 per row.
///
/// Font consistency: every title in the row uses the SAME size, and every
/// subtitle the same size. If the longest one would not fit, all of them are
/// shrunk by the same factor (instead of one tile looking smaller).
class ProfileTileRow extends StatelessWidget {
  const ProfileTileRow({
    super.key,
    required this.items,
    this.style = TileStyle.hub,
  });

  final List<ProfileTileItem> items;
  final TileStyle             style;

  /// Horizontal space inside a tile that text may use (padding + border).
  static const _textInset = 10.0;

  static double _fitSize({
    required BuildContext context,
    required Iterable<String> texts,
    required double base,
    required FontWeight weight,
    required double maxWidth,
  }) {
    final scaler = MediaQuery.textScalerOf(context);
    var widest = 0.0;
    for (final t in texts) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(fontSize: base, fontWeight: weight),
        ),
        maxLines:      1,
        textDirection: TextDirection.ltr,
        textScaler:    scaler,
      )..layout();
      widest = math.max(widest, tp.width);
    }
    if (widest <= maxWidth || widest == 0) return base;
    return base * (maxWidth / widest) * 0.98;
  }

  @override
  Widget build(BuildContext context) {
    final s   = ProfileScale.of(context);
    final gap = 7 * s;
    return LayoutBuilder(
      builder: (context, c) {
        final perRow = c.maxWidth < 260 ? 2 : items.length.clamp(1, 4);
        final tileW  = (c.maxWidth - gap * (perRow - 1)) / perRow;
        final textW  = math.max(10.0, tileW - _textInset);

        final titleSize = _fitSize(
          context:  context,
          texts:    items.map((e) => e.title),
          base:     12.5 * s,
          weight:   FontWeight.w800,
          maxWidth: textW,
        );
        final subtitleSize = _fitSize(
          context:  context,
          texts:    items.map((e) => e.subtitle),
          base:     10 * s,
          weight:   FontWeight.w400,
          maxWidth: textW,
        );

        final rows = <Widget>[];
        for (var i = 0; i < items.length; i += perRow) {
          final end   = (i + perRow) > items.length ? items.length : i + perRow;
          final slice = items.sublist(i, end);
          final cells = <Widget>[];
          for (var j = 0; j < perRow; j++) {
            if (j > 0) cells.add(SizedBox(width: gap));
            cells.add(Expanded(
              child: j < slice.length
                  ? _Tile(
                      item:         slice[j],
                      iconSize:     (style == TileStyle.hub ? 28 : 26) * s,
                      topAlpha:     style == TileStyle.hub ? 0.70 : 0.95,
                      bottomAlpha:  style == TileStyle.hub ? 0.92 : 0.75,
                      titleSize:    titleSize,
                      subtitleSize: subtitleSize,
                    )
                  : const SizedBox.shrink(),
            ));
          }
          if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
          rows.add(IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: cells,
            ),
          ));
        }
        return Column(children: rows);
      },
    );
  }
}

/// Creator Hub tile (deep glossy gradient). Kept for reuse.
class HubTile extends StatelessWidget {
  const HubTile({super.key, required this.item});

  final ProfileTileItem item;

  @override
  Widget build(BuildContext context) =>
      ProfileTileRow(items: [item], style: TileStyle.hub);
}

/// Quick Actions tile (brighter gradient). Kept for reuse.
class QuickTile extends StatelessWidget {
  const QuickTile({super.key, required this.item});

  final ProfileTileItem item;

  @override
  Widget build(BuildContext context) =>
      ProfileTileRow(items: [item], style: TileStyle.quick);
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.item,
    required this.iconSize,
    required this.topAlpha,
    required this.bottomAlpha,
    required this.titleSize,
    required this.subtitleSize,
  });

  final ProfileTileItem item;
  final double          iconSize;
  final double          topAlpha;
  final double          bottomAlpha;
  final double          titleSize;
  final double          subtitleSize;

  @override
  Widget build(BuildContext context) {
    final s      = ProfileScale.of(context);
    final bright = item.colors.first;
    final deep   = item.colors.last;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:    item.onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(4, 7 * s, 4, 7 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin:  Alignment.topCenter,
            end:    Alignment.bottomCenter,
            colors: [
              bright.withValues(alpha: topAlpha),
              deep.withValues(alpha: bottomAlpha),
            ],
          ),
          border: Border.all(color: bright, width: 1.1),
          boxShadow: [
            BoxShadow(
              color:      bright.withValues(alpha: 0.35),
              blurRadius: 8,
            ),
          ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin:  Alignment.topCenter,
            end:    Alignment.center,
            colors: [
              Colors.white.withValues(alpha: 0.16),
              Colors.white.withValues(alpha: 0.0),
            ],
          ),
        ),
        child: Column(
          mainAxisSize:      MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ProfileAsset(
              name:     item.asset,
              size:     iconSize,
              fallback: GlowIcon(item.icon,
                  color: Colors.white, size: iconSize * 0.85),
            ),
            SizedBox(height: 4 * s),
            Text(
              item.title,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                color:      Colors.white,
                fontSize:   titleSize,
                fontWeight: FontWeight.w800,
                height:     1.15,
              ),
            ),
            Text(
              item.subtitle,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                color:    Colors.white.withValues(alpha: 0.88),
                fontSize: subtitleSize,
                height:   1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

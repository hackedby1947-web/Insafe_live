import 'package:flutter/material.dart';

import 'profile_theme.dart';
import 'profile_tiles.dart';

/// "Creator Hub" glass card: crown, title, subtitle, "View All" pill, and
/// four tiles in one row. Compact, sized by [ProfileScale].
class CreatorHubSection extends StatelessWidget {
  const CreatorHubSection({
    super.key,
    required this.items,
    required this.onViewAll,
  });

  final List<ProfileTileItem> items;
  final VoidCallback          onViewAll;

  @override
  Widget build(BuildContext context) {
    final s = ProfileScale.of(context);
    return GlowCard(
      fillColors: const [Color(0xFF241046), Color(0xFF0F0824)],
      padding:    EdgeInsets.all(8 * s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CrownIcon(size: 30 * s),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize:       MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit:       BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          colors: [Color(0xFFFFE58A), ProfileColors.goldDeep],
                        ).createShader(r),
                        child: Text(
                          'Creator Hub',
                          maxLines: 1,
                          style: TextStyle(
                            color:      Colors.white,
                            fontSize:   17 * s,
                            fontWeight: FontWeight.w800,
                            height:     1.1,
                          ),
                        ),
                      ),
                    ),
                    FittedBox(
                      fit:       BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Grow your audience & earn more',
                        maxLines: 1,
                        style: TextStyle(
                          color:    ProfileColors.textDim,
                          fontSize: 11 * s,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onViewAll,
                child: Container(
                  padding: EdgeInsets.fromLTRB(10 * s, 4 * s, 4 * s, 4 * s),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: const Color(0xFF1A0B36),
                    border: Border.all(color: ProfileColors.purple),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View All',
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   12 * s,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: Colors.white, size: 16 * s),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8 * s),
          ProfileTileRow(items: items),
        ],
      ),
    );
  }
}

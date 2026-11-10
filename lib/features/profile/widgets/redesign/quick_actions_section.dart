import 'package:flutter/material.dart';

import 'profile_theme.dart';
import 'profile_tiles.dart';

/// "⚡ Quick Actions … More >" header and the tiles in one row.
class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({
    super.key,
    required this.items,
    required this.onMore,
  });

  final List<ProfileTileItem> items;
  final VoidCallback          onMore;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: SectionHeader(
            title:       'Quick Actions',
            actionLabel: 'More',
            onAction:    onMore,
          ),
        ),
        SizedBox(height: 6 * ProfileScale.of(context)),
        ProfileTileRow(items: items, style: TileStyle.quick),
      ],
    );
  }
}

/// Bottom sheet for "More": the remaining existing actions. The sheet closes
/// first, then the action runs exactly as it did from the old grid.
Future<void> showProfileMoreSheet(
    BuildContext context, List<ProfileTileItem> items) {
  return showModalBottomSheet<void>(
    context:          context,
    useRootNavigator: true,
    backgroundColor:  Colors.transparent,
    builder: (sheetCtx) {
      final wrapped = [
        for (final it in items)
          ProfileTileItem(
            asset:    it.asset,
            icon:     it.icon,
            title:    it.title,
            subtitle: it.subtitle,
            colors:   it.colors,
            onTap: it.onTap == null
                ? null
                : () {
                    Navigator.pop(sheetCtx);
                    it.onTap!();
                  },
          ),
      ];
      return SafeArea(
        top: false,
        child: Container(
          margin:  const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
          decoration: BoxDecoration(
            color:        const Color(0xFF17102B),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
                color: ProfileColors.purple.withValues(alpha: 0.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color:        Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              ProfileTileRow(items: wrapped, style: TileStyle.quick),
            ],
          ),
        ),
      );
    },
  );
}

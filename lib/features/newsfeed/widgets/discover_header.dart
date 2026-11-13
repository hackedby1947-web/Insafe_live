import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../notifications/bloc/notification_bloc.dart';
import 'discover_widgets.dart';

/// The single Discover header: optional back button, title + subtitle and the
/// Notifications button (existing /notifications screen + unread count).
class DiscoverHeader extends StatelessWidget {
  const DiscoverHeader({super.key, required this.showBack});
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showBack) ...[
          GlassCircleButton(
            icon:     Icons.arrow_back_ios_new_rounded,
            iconSize: 18,
            tooltip:  'Back',
            onTap:    () => context.pop(),
          ),
          const SizedBox(width: 12),
        ],
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize:       MainAxisSize.min,
            children: [
              Text(
                'Discover',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:         Colors.white,
                  fontSize:      24,
                  fontWeight:    FontWeight.w800,
                  height:        1.15,
                  letterSpacing: 0.2,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Stay connected with your community 💜',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:    DvColors.soft,
                  fontSize: 12.5,
                  height:   1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        BlocBuilder<NotificationBloc, NotificationState>(
          buildWhen: (p, c) => p.unreadCount != c.unreadCount,
          builder: (ctx, st) => GlassCircleButton(
            icon:    Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            badge:   st.unreadCount,
            onTap:   () => ctx.push('/notifications'),
          ),
        ),
      ],
    );
  }
}

/// Segmented pill bound to the surrounding [DefaultTabController]; follows
/// swipes through the controller's animation.
class DiscoverSegmentTabs extends StatelessWidget {
  const DiscoverSegmentTabs({super.key});

  static const _items = [
    (Icons.explore_rounded,          'Newsfeed'),
    (Icons.video_collection_rounded, 'Reels'),
  ];

  @override
  Widget build(BuildContext context) {
    final ctrl = DefaultTabController.of(context);
    final anim = ctrl.animation!;

    return Container(
      height:  44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color:        const Color(0xFF1A0B3D).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
            color: DvColors.purple.withValues(alpha: 0.45), width: 1),
      ),
      child: LayoutBuilder(builder: (_, box) {
        final segW = box.maxWidth / _items.length;
        return AnimatedBuilder(
          animation: anim,
          builder: (_, __) {
            final v = anim.value.clamp(0.0, (_items.length - 1).toDouble());
            return Stack(children: [
              Positioned(
                left: v * segW, top: 0, bottom: 0, width: segW,
                child: Container(
                  decoration: BoxDecoration(
                    gradient:     DvColors.pill,
                    borderRadius: BorderRadius.circular(19),
                    boxShadow: [
                      BoxShadow(
                        color:      DvColors.violet.withValues(alpha: 0.55),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                ),
              ),
              Row(children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap:    () => ctrl.animateTo(i),
                      child: _Segment(
                        icon:     _items[i].$1,
                        label:    _items[i].$2,
                        selected: (v - i).abs() < 0.5,
                      ),
                    ),
                  ),
              ]),
            ]);
          },
        );
      }),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.icon,
    required this.label,
    required this.selected,
  });

  final IconData icon;
  final String   label;
  final bool     selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : Colors.white70;
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  color:      color,
                  fontSize:   15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
        ]),
      ),
    );
  }
}

/// "What's on your mind?" card. The whole card and the send button open the
/// existing create-post flow through [onTap].
class FeedComposerCard extends StatelessWidget {
  const FeedComposerCard({
    super.key,
    required this.avatarUrl,
    required this.name,
    required this.onTap,
  });

  final String?      avatarUrl;
  final String       name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap:    onTap,
      behavior: HitTestBehavior.opaque,
      child: GradientBorderBox(
        radius: 20,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(children: [
              SizedBox(
                width: 44, height: 44,
                child: Stack(clipBehavior: Clip.none, children: [
                  RingAvatar(url: avatarUrl, name: name, size: 44),
                  Positioned(
                    right: 0, bottom: 0,
                    child: Container(
                      width: 12, height: 12,
                      decoration: BoxDecoration(
                        color: DvColors.online,
                        shape: BoxShape.circle,
                        border: Border.all(color: DvColors.card, width: 2),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  "What's on your mind?",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: DvColors.hint, fontSize: 15),
                ),
              ),
              Container(
                width: 1, height: 32,
                color: Colors.white.withValues(alpha: 0.14),
              ),
              const SizedBox(width: 12),
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  shape:    BoxShape.circle,
                  gradient: DvColors.pill,
                  boxShadow: [
                    BoxShadow(
                      color:      DvColors.violet.withValues(alpha: 0.55),
                      blurRadius: 14,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.near_me_rounded,
                    color: Colors.white, size: 22),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

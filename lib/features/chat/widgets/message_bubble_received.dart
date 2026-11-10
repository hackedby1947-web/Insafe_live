import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'chat_colors.dart';

/// Left-aligned bubble for the other user's messages: small round avatar,
/// translucent dark purple glass (no BackdropFilter), thin purple border,
/// radius 22. [child] is the content; the time sits below it, inside.
class MessageBubbleReceived extends StatelessWidget {
  const MessageBubbleReceived({
    super.key,
    required this.child,
    required this.time,
    required this.avatarUrl,
    required this.initial,
    this.showAvatar = true,
    this.contentPadding,
  });

  final Widget      child;
  final String      time;
  final String?     avatarUrl;
  final String      initial;
  final bool        showAvatar;
  final EdgeInsets? contentPadding;

  @override
  Widget build(BuildContext context) {
    final s      = chatScale(context);
    final width  = MediaQuery.sizeOf(context).width;
    final avatar = 40 * s;
    final dpr    = MediaQuery.devicePixelRatioOf(context);
    const r      = 22.0;

    final fallback = Center(
      child: Text(initial,
          style: TextStyle(color: Colors.white, fontSize: 15 * s, fontWeight: FontWeight.bold)),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: avatar,
          child: !showAvatar
              ? null
              : Container(
                  width:  avatar,
                  height: avatar,
                  padding: const EdgeInsets.all(1.5),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFE9D9FF),
                  ),
                  child: ClipOval(
                    child: ColoredBox(
                      color: const Color(0xFF2D1B4E),
                      child: avatarUrl != null && avatarUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl:      avatarUrl!,
                              fit:           BoxFit.cover,
                              memCacheWidth: (avatar * dpr).round(),
                              placeholder:   (_, __) => fallback,
                              errorWidget:   (_, __, ___) => fallback,
                            )
                          : fallback,
                    ),
                  ),
                ),
        ),
        SizedBox(width: 8 * s),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * 0.72),
            child: Container(
              padding: contentPadding ??
                  EdgeInsets.fromLTRB(16 * s, 10 * s, 18 * s, 8 * s),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(r),
                // Darker glass (#1E1035 @ 75 %) — readable over bright
                // parts of the background.
                color: const Color(0xBF1E1035),
                border: Border.all(
                    color: ChatColors.purple.withValues(alpha: 0.35), width: 1.1),
                boxShadow: [
                  BoxShadow(color: ChatColors.purple.withValues(alpha: 0.2), blurRadius: 10),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  child,
                  SizedBox(height: 4 * s),
                  Padding(
                    padding: EdgeInsets.only(left: contentPadding == null ? 0 : 6 * s),
                    child: Text(
                      time,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: TextStyle(color: ChatColors.lavender, fontSize: 12 * s),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

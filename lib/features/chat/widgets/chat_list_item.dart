import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../models/dm_models.dart';
import 'chat_colors.dart';

/// One conversation card: avatar with purple ring (+ online dot when the
/// data says so), name, last-message preview, time, unread badge, chevron.
/// Same explicit style for every name. (Names typed with Unicode
/// "mathematical bold" letters, e.g. 𝐯𝐨𝐢𝐜𝐞, are serif by design — those
/// characters themselves are serif, not a different font setting.)
TextStyle _nameStyle(double s, bool bold) => TextStyle(
      color:      Colors.white,
      fontSize:   17 * s,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
      height:     1.2,
      fontFamilyFallback: const ['Roboto', 'Noto Sans', 'Noto Color Emoji'],
    );

class ChatListItem extends StatelessWidget {
  const ChatListItem({
    super.key,
    required this.conv,
    required this.onTap,
    this.onLongPress,
    this.isOnline = false,
  });

  final DmConversation conv;
  final VoidCallback   onTap;
  final VoidCallback?  onLongPress;
  /// The API has no online status yet; stays false (no dot) until it does.
  final bool           isOnline;

  /// Card height at 360 dp (× scale) — used to decide whether the
  /// illustration fits below the list.
  static const double height = 82;

  /// Preview line from the existing last-message type / body. Never empty,
  /// so every card keeps the same two-line layout.
  static String preview(DmLastMessage? last) {
    if (last == null) return 'No messages yet';
    switch (last.type) {
      case 'voice': return '🎤 Voice message';
      case 'image': return '📷 Photo';
      case 'gift':  return '🎁 Gift';
    }
    final body = last.body.trim();
    return body.isEmpty ? 'Message' : body;
  }

  @override
  Widget build(BuildContext context) {
    final s      = chatScale(context);
    final user   = conv.otherUser;
    final last   = conv.lastMessage;
    final unread = conv.unreadCount;
    final avatar = 60 * s;
    final dpr    = MediaQuery.devicePixelRatioOf(context);
    final url    = user.avatarUrl;

    final initial = Center(
      child: Text(
        user.username.isNotEmpty ? user.username.characters.first.toUpperCase() : '?',
        style: TextStyle(color: Colors.white, fontSize: 22 * s, fontWeight: FontWeight.bold),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        height: height * s,
        padding: EdgeInsets.fromLTRB(10 * s, 0, 10 * s, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end:   Alignment.bottomRight,
            colors: [Color(0x732A1260), Color(0x591A0B3D)],
          ),
          border: Border.all(color: ChatColors.borderSoft, width: 1.1),
        ),
        child: Row(
          children: [
            // Avatar + ring + online dot.
            SizedBox(
              width:  avatar + 4 * s,
              height: avatar + 4 * s,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width:  avatar + 4 * s,
                    height: avatar + 4 * s,
                    padding: EdgeInsets.all(2 * s),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [ChatColors.violetHi, ChatColors.violet],
                      ),
                    ),
                    child: ClipOval(
                      child: ColoredBox(
                        color: const Color(0xFF2D1B4E),
                        child: url != null && url.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl:      url,
                                fit:           BoxFit.cover,
                                memCacheWidth: (avatar * dpr).round(),
                                placeholder:   (_, __) => initial,
                                errorWidget:   (_, __, ___) => initial,
                              )
                            : initial,
                      ),
                    ),
                  ),
                  if (isOnline)
                    Positioned(
                      right: 1 * s,
                      bottom: 1 * s,
                      child: Container(
                        width:  15 * s,
                        height: 15 * s,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ChatColors.online,
                          border: Border.all(color: const Color(0xFF120830), width: 2.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: 14 * s),
            // Name + preview.
            Expanded(
              child: Column(
                mainAxisAlignment:  MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          user.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _nameStyle(s, unread > 0),
                        ),
                      ),
                      if (user.isVerified) ...[
                        SizedBox(width: 4 * s),
                        Icon(Icons.verified, color: const Color(0xFF3498DB), size: 15 * s),
                      ],
                    ],
                  ),
                  SizedBox(height: 5 * s),
                  Text(
                      preview(last),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color:      unread > 0 ? ChatColors.lavender : ChatColors.lavenderLo,
                        fontSize:   14.5 * s,
                        fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: 8 * s),
            // Time + unread badge.
            Column(
              mainAxisAlignment:  MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  height: 18 * s,
                  child: last == null
                      ? null
                      : Text(
                          timeago.format(last.createdAt, locale: 'en_short'),
                          style: TextStyle(color: ChatColors.lavender, fontSize: 13 * s),
                        ),
                ),
                if (unread > 0) ...[
                  SizedBox(height: 6 * s),
                  Container(
                    constraints: BoxConstraints(minWidth: 22 * s),
                    height: 22 * s,
                    padding: EdgeInsets.symmetric(horizontal: 6 * s),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12 * s),
                      gradient: const LinearGradient(
                        colors: [ChatColors.violetHi, ChatColors.violet],
                      ),
                      boxShadow: [
                        BoxShadow(color: ChatColors.violetHi.withValues(alpha: 0.6), blurRadius: 8),
                      ],
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: TextStyle(
                        color: Colors.white, fontSize: 12 * s, fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(width: 6 * s),
            Icon(Icons.chevron_right_rounded, color: ChatColors.violetHi, size: 26 * s),
          ],
        ),
      ),
    );
  }
}

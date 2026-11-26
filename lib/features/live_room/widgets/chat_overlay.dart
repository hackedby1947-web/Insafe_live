import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/models/chat_message.dart';
import '../../../core/widgets/framed_avatar.dart';
import '../../profile/widgets/short_profile_sheet.dart';

// ── Level color system (Updated with Avatar Border & Name Gradient) ──────────

class LevelStyle {
  final Color badgeBg;
  final Color badgeText;
  final Color bubbleBorder;   // বাবল এরিয়ার বর্ডার কালার (১ম কালার)
  final Color avatarBorder;   // প্রোফাইল পিকচার বর্ডার কালার (২য় কালার)
  final List<Color> nameGradient; // ইউজারনেম গ্রাডিয়েন্ট কালার
  final String? emoji;

  const LevelStyle({
    required this.badgeBg,
    required this.badgeText,
    required this.bubbleBorder,
    required this.avatarBorder,
    required this.nameGradient,
    this.emoji,
  });
}

LevelStyle getLevelStyle(int level) {
  if (level >= 160) return const LevelStyle(
    badgeBg:      Color(0xFFFF0055),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFFFF0055),
    avatarBorder: Color(0xFFFF5252),
    nameGradient: [Color(0xFFFF0055), Color(0xFFFF758C)],
    emoji:        '💎',
  );
  if (level >= 140) return const LevelStyle(
    badgeBg:      Color(0xFFE040FB),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFFE040FB),
    avatarBorder: Color(0xFF9C27B0),
    nameGradient: [Color(0xFFE040FB), Color(0xFFF39C12)],
    emoji:        '💎',
  );
  if (level >= 120) return const LevelStyle(
    badgeBg:      Color(0xFFFF5722),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFFFF5722),
    avatarBorder: Color(0xFFFF9800),
    nameGradient: [Color(0xFFFF5722), Color(0xFFFFC107)],
    emoji:        '💎',
  );
  if (level >= 100) return const LevelStyle(
    badgeBg:      Color(0xFFFFB300),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFFFFB300),
    avatarBorder: Color(0xFFE65100),
    nameGradient: [Color(0xFFFFB300), Color(0xFFF7971E)],
    emoji:        '💎',
  );
  if (level >= 80) return const LevelStyle(
    badgeBg:      Color(0xFF4CAF50),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFF4CAF50),
    avatarBorder: Color(0xFF009688),
    nameGradient: [Color(0xFF00B4DB), Color(0xFF0083B0)],
    emoji:        '💎',
  );
  if (level >= 60) return const LevelStyle(
    badgeBg:      Color(0xFF26C6DA),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFF26C6DA),
    avatarBorder: Color(0xFF0288D1),
    nameGradient: [Color(0xFF11998E), Color(0xFF38EF7D)],
    emoji:        '💎',
  );
  if (level >= 40) return const LevelStyle(
    badgeBg:      Color(0xFF7E57C2),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFF7E57C2),
    avatarBorder: Color(0xFF3F51B5),
    nameGradient: [Color(0xFFB388FF), Color(0xFF8E2DE2)],
    emoji:        '💎',
  );
  // Level 20-39 (২টা ভিন্ন কালার বর্ডার এবং গ্রাডিয়েন্ট টেক্সট)
  if (level >= 20) return const LevelStyle(
    badgeBg:      Color(0xFF6366F1),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFF3498DB), // বাবল বর্ডার (১ম কালার)
    avatarBorder: Color(0xFFA855F7), // অবতার বর্ডার (২য় কালার)
    nameGradient: [Color(0xFF00F2FE), Color(0xFF4FACFE)], // ইউজারনেম গ্রাডিয়েন্ট
    emoji:        '💎',
  );
  // Level 1-19
  return const LevelStyle(
    badgeBg:      Color(0xFF6366F1),
    badgeText:    Colors.white,
    bubbleBorder: Color(0xFF3498DB), // বাবল বর্ডার (১ম কালার)
    avatarBorder: Color(0xFFCAA8EF), // অবতার বর্ডার (২য় কালার)
    nameGradient: [Color(0xFF00F2FE), Color(0xFF4FACFE)], // ইউজারনেম গ্রাডিয়েন্ট
    emoji:        '💎',
  );
}

const _kGold = Color(0xFFFFD700);

// ── Main Chat Overlay Widget ──────────────────────────────────────────────────

class ChatOverlay extends StatefulWidget {
  final List<ChatMessage> messages;
  const ChatOverlay({super.key, required this.messages});

  @override
  State<ChatOverlay> createState() => _ChatOverlayState();
}

class _ChatOverlayState extends State<ChatOverlay> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(ChatOverlay old) {
    super.didUpdateWidget(old);
    if (widget.messages.length != old.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black, Colors.black],
        stops: [0.0, 0.08, 1.0],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        itemCount: widget.messages.length,
        itemBuilder: (_, i) {
          final msg = widget.messages[i];
          if (msg.isSystem) {
            if (msg.systemType == 'gift') return _GiftBubble(msg: msg);
            return _SystemBubble(msg: msg);
          }
          return _Bubble(msg: msg);
        },
      ),
    );
  }
}

// ── Chat row (avatar + level badge, coloured name, white message) ──────────

/// Badge colours like the design: green crown (Lv 10+), blue diamond (20+),
/// purple diamond (30+). Below 10 no badge.
({Color bg, IconData? icon, String? emoji, Color name}) _tier(int level) {
  if (level >= 30) return (bg: const Color(0xFF9B3DFF), icon: null, emoji: '💎', name: const Color(0xFFFFC83D));
  if (level >= 20) return (bg: const Color(0xFF2F8BFF), icon: null, emoji: '💎', name: const Color(0xFF8FD3FF));
  if (level >= 10) return (bg: const Color(0xFF5BB318), icon: Icons.workspace_premium_rounded, emoji: null, name: const Color(0xFFFFD54F));
  return (bg: Colors.transparent, icon: null, emoji: null, name: const Color(0xFFC9D2FF));
}

class _Bubble extends StatelessWidget {
  final ChatMessage msg;
  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final t = _tier(msg.userLevel);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        // Tap anywhere on the row → short profile (same as before)
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: msg.userId.isNotEmpty
              ? () => ShortProfileSheet.show(context, msg.userId)
              : null,
          child: Container(
            padding: const EdgeInsets.fromLTRB(3, 3, 14, 3),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.32),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Avatar + level badge
                SizedBox(
                  width: 44, height: 44,
                  child: Stack(clipBehavior: Clip.none, children: [
                    FramedAvatar(
                      key:       ValueKey('chat_av_${msg.id}_${msg.frameUrl}'),
                      avatarUrl: msg.avatarUrl,
                      frameUrl:  (msg.frameUrl?.isNotEmpty ?? false) ? msg.frameUrl : null,
                      size:      44,
                    ),
                    if (msg.userLevel >= 10)
                      Positioned(
                        left: -2, top: -1,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: t.bg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white.withOpacity(0.7), width: 0.8),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            if (t.emoji != null)
                              Text(t.emoji!, style: const TextStyle(fontSize: 8.5))
                            else if (t.icon != null)
                              Icon(t.icon, color: const Color(0xFFFFE066), size: 10),
                            const SizedBox(width: 2),
                            Text('${msg.userLevel}',
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(width: 8),
                // Name + message
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(msg.username,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.name, fontSize: 14, fontWeight: FontWeight.w600, height: 1.2)),
                      Text(msg.text,
                          style: const TextStyle(
                            color: Colors.white, fontSize: 14.5, height: 1.25,
                            shadows: [Shadow(color: Colors.black45, blurRadius: 3)],
                          )),
                      // reconnect_chat_fix: small send status of my own message
                      if (msg.sendStatus != null)
                        Text(msg.sendStatus == 'failed' ? 'Not sent' : 'Sending…',
                            style: TextStyle(
                              color: msg.sendStatus == 'failed'
                                  ? const Color(0xFFFF8A80) : Colors.white60,
                              fontSize: 11, height: 1.2,
                            )),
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

// ── System row ("Hasan joined the live", left, …) ───────────────────────────

class _SystemBubble extends StatelessWidget {
  final ChatMessage msg;
  const _SystemBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final isJoined = msg.systemType == 'joined';

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: GestureDetector(
          onTap: () => msg.userId.isNotEmpty
              ? ShortProfileSheet.show(context, msg.userId)
              : null,
          child: Container(
            padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: isJoined
                  ? LinearGradient(colors: [
                      const Color(0xFF5B2BD8).withOpacity(0.85),
                      const Color(0xFF3A1C8C).withOpacity(0.55),
                    ])
                  : null,
              color: isJoined ? null : Colors.black.withOpacity(0.35),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 30, height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isJoined ? const Color(0xFF7B4DFF) : Colors.white.withOpacity(0.12),
                ),
                child: Icon(isJoined ? Icons.groups_rounded : Icons.logout_rounded,
                    color: Colors.white, size: 17),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${msg.username} ${msg.text}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isJoined ? Colors.white : Colors.white70,
                    fontSize: 14, fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _GiftBubble extends StatelessWidget {
  final ChatMessage msg;
  const _GiftBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final meta = msg.meta ?? {};
    final giftThumb = meta['gift_thumbnail'] as String? ?? '';
    final giftName = meta['gift_name'] as String? ?? '';
    final quantity = meta['quantity'] as int? ?? 1;
    final targetName = meta['target_name'] as String? ?? '';
    final style = getLevelStyle(msg.userLevel);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        // Tap the gift notice → sender's short profile
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: msg.userId.isNotEmpty
              ? () => ShortProfileSheet.show(context, msg.userId)
              : null,
          child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [
                Colors.black.withOpacity(0.65),
                _kGold.withOpacity(0.25),
              ],
            ),
            border: Border.all(
              color: _kGold.withOpacity(0.5),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FramedAvatar(
                avatarUrl: msg.avatarUrl,
                frameUrl:  msg.frameUrl,
                size:      30,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: RichText(
                  text: TextSpan(children: [
                    TextSpan(
                      text: msg.username,
                      style: TextStyle(
                        color: style.avatarBorder,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const TextSpan(
                      text: ' → ',
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                    TextSpan(
                      text: targetName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const TextSpan(
                      text: ' sent ',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    TextSpan(
                      text: giftName,
                      style: const TextStyle(
                        color: _kGold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 6),
              if (giftThumb.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: giftThumb,
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                  errorWidget: (_, __, ___) => const Text('🎁', style: TextStyle(fontSize: 16)),
                )
              else
                const Text('🎁', style: TextStyle(fontSize: 16)),
              if (quantity > 1) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: _kGold,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '×$quantity',
                    style: const TextStyle(
                      color: Color(0xFF1A0A2E),
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        ),
      ),
    );
  }
}


//
// import 'dart:ui';
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:flutter/material.dart';
//
// import '../../../core/models/chat_message.dart';
// import '../../profile/widgets/short_profile_sheet.dart';
//
// // ── Level color system (Updated with Avatar Border & Name Gradient) ──────────
//
// class LevelStyle {
//   final Color badgeBg;
//   final Color badgeText;
//   final Color bubbleBorder;   // বাবল এরিয়ার বর্ডার কালার (১ম কালার)
//   final Color avatarBorder;   // প্রোফাইল পিকচার বর্ডার কালার (২য় কালার)
//   final List<Color> nameGradient; // ইউজারনেম গ্রাডিয়েন্ট কালার
//   final String? emoji;
//
//   const LevelStyle({
//     required this.badgeBg,
//     required this.badgeText,
//     required this.bubbleBorder,
//     required this.avatarBorder,
//     required this.nameGradient,
//     this.emoji,
//   });
// }
//
// LevelStyle getLevelStyle(int level) {
//   if (level >= 160) return const LevelStyle(
//     badgeBg:      Color(0xFFFF0055),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFFFF0055),
//     avatarBorder: Color(0xFFFF5252),
//     nameGradient: [Color(0xFFFF0055), Color(0xFFFF758C)],
//     emoji:        '💎',
//   );
//   if (level >= 140) return const LevelStyle(
//     badgeBg:      Color(0xFFE040FB),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFFE040FB),
//     avatarBorder: Color(0xFF9C27B0),
//     nameGradient: [Color(0xFFE040FB), Color(0xFFF39C12)],
//     emoji:        '💎',
//   );
//   if (level >= 120) return const LevelStyle(
//     badgeBg:      Color(0xFFFF5722),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFFFF5722),
//     avatarBorder: Color(0xFFFF9800),
//     nameGradient: [Color(0xFFFF5722), Color(0xFFFFC107)],
//     emoji:        '💎',
//   );
//   if (level >= 100) return const LevelStyle(
//     badgeBg:      Color(0xFFFFB300),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFFFFB300),
//     avatarBorder: Color(0xFFE65100),
//     nameGradient: [Color(0xFFFFB300), Color(0xFFF7971E)],
//     emoji:        '💎',
//   );
//   if (level >= 80) return const LevelStyle(
//     badgeBg:      Color(0xFF4CAF50),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFF4CAF50),
//     avatarBorder: Color(0xFF009688),
//     nameGradient: [Color(0xFF00B4DB), Color(0xFF0083B0)],
//     emoji:        '💎',
//   );
//   if (level >= 60) return const LevelStyle(
//     badgeBg:      Color(0xFF26C6DA),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFF26C6DA),
//     avatarBorder: Color(0xFF0288D1),
//     nameGradient: [Color(0xFF11998E), Color(0xFF38EF7D)],
//     emoji:        '💎',
//   );
//   if (level >= 40) return const LevelStyle(
//     badgeBg:      Color(0xFF7E57C2),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFF7E57C2),
//     avatarBorder: Color(0xFF3F51B5),
//     nameGradient: [Color(0xFFB388FF), Color(0xFF8E2DE2)],
//     emoji:        '💎',
//   );
//   // Level 20-39 (২টা ভিন্ন কালার বর্ডার এবং গ্রাডিয়েন্ট টেক্সট)
//   if (level >= 20) return const LevelStyle(
//     badgeBg:      Color(0xFF6366F1),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFF3498DB), // বাবল বর্ডার (১ম কালার)
//     avatarBorder: Color(0xFFA855F7), // অবতার বর্ডার (২য় কালার)
//     nameGradient: [Color(0xFF00F2FE), Color(0xFF4FACFE)], // ইউজারনেম গ্রাডিয়েন্ট
//     emoji:        '💎',
//   );
//   // Level 1-19
//   return const LevelStyle(
//     badgeBg:      Color(0xFF6366F1),
//     badgeText:    Colors.white,
//     bubbleBorder: Color(0xFF3498DB), // বাবল বর্ডার (১ম কালার)
//     avatarBorder: Color(0xFFCAA8EF), // অবতার বর্ডার (২য় কালার)
//     nameGradient: [Color(0xFF00F2FE), Color(0xFF4FACFE)], // ইউজারনেম গ্রাডিয়েন্ট
//     emoji:        '💎',
//   );
// }
//
// const _kGold = Color(0xFFFFD700);
//
// // ── Main Chat Overlay Widget ──────────────────────────────────────────────────
//
// class ChatOverlay extends StatefulWidget {
//   final List<ChatMessage> messages;
//   const ChatOverlay({super.key, required this.messages});
//
//   @override
//   State<ChatOverlay> createState() => _ChatOverlayState();
// }
//
// class _ChatOverlayState extends State<ChatOverlay> {
//   final _scroll = ScrollController();
//
//   @override
//   void didUpdateWidget(ChatOverlay old) {
//     super.didUpdateWidget(old);
//     if (widget.messages.length != old.messages.length) {
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         if (_scroll.hasClients) {
//           _scroll.animateTo(
//             _scroll.position.maxScrollExtent,
//             duration: const Duration(milliseconds: 250),
//             curve: Curves.easeOut,
//           );
//         }
//       });
//     }
//   }
//
//   @override
//   void dispose() {
//     _scroll.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return ShaderMask(
//       shaderCallback: (rect) => const LinearGradient(
//         begin: Alignment.topCenter,
//         end: Alignment.bottomCenter,
//         colors: [Colors.transparent, Colors.black, Colors.black],
//         stops: [0.0, 0.08, 1.0],
//       ).createShader(rect),
//       blendMode: BlendMode.dstIn,
//       child: ListView.builder(
//         controller: _scroll,
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//         itemCount: widget.messages.length,
//         itemBuilder: (_, i) {
//           final msg = widget.messages[i];
//           if (msg.isSystem) {
//             if (msg.systemType == 'gift') return _GiftBubble(msg: msg);
//             return _SystemBubble(msg: msg);
//           }
//           return _Bubble(msg: msg);
//         },
//       ),
//     );
//   }
// }
//
// // ── Redesigned Chat Bubble Matching Image ──────────────────────────────────────
//
// class _Bubble extends StatelessWidget {
//   final ChatMessage msg;
//   const _Bubble({required this.msg});
//
//   @override
//   Widget build(BuildContext context) {
//     final style = getLevelStyle(msg.userLevel);
//
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8),
//       child: Align(
//         alignment: Alignment.centerLeft,
//         child: Container(
//           constraints: BoxConstraints(
//             maxWidth: MediaQuery.of(context).size.width * 0.82,
//           ),
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(24),
//             color: const Color(0xFF140D1B).withOpacity(0.65),
//             border: Border.all(
//               color: style.bubbleBorder.withOpacity(0.35), // ১ম বর্ডার কালার
//               width: 1.0,
//             ),
//           ),
//           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Circular Glowing Avatar with Custom Border
//               GestureDetector(
//                 onTap: () => ShortProfileSheet.show(context, msg.userId),
//                 child: Container(
//                   padding: const EdgeInsets.all(1.5),
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     border: Border.all(
//                       color: style.avatarBorder, // ২য় বর্ডার কালার
//                       width: 1.8,
//                     ),
//                   ),
//                   child: CircleAvatar(
//                     radius: 17,
//                     backgroundColor: Colors.black26,
//                     backgroundImage: (msg.avatarUrl != null && msg.avatarUrl!.isNotEmpty)
//                         ? CachedNetworkImageProvider(msg.avatarUrl!)
//                         : null,
//                     child: (msg.avatarUrl == null || msg.avatarUrl!.isEmpty)
//                         ? Text(
//                       msg.username.isNotEmpty ? msg.username[0].toUpperCase() : '?',
//                       style: const TextStyle(
//                         fontSize: 13,
//                         color: Colors.white,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     )
//                         : null,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 8),
//
//               // Content Area
//               Flexible(
//                 child: Padding(
//                   padding: const EdgeInsets.only(right: 6, top: 1),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       // Badge with Diamond & Gradient Username
//                       Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
//                             decoration: BoxDecoration(
//                               color: style.badgeBg,
//                               borderRadius: BorderRadius.circular(10),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: style.badgeBg.withOpacity(0.4),
//                                   blurRadius: 4,
//                                 ),
//                               ],
//                             ),
//                             child: Row(
//                               mainAxisSize: MainAxisSize.min,
//                               children: [
//                                 Text(
//                                   style.emoji ?? '🔹',
//                                   style: const TextStyle(fontSize: 9),
//                                 ),
//                                 const SizedBox(width: 3),
//                                 Text(
//                                   'Lv.${msg.userLevel}',
//                                   style: TextStyle(
//                                     color: style.badgeText,
//                                     fontSize: 10,
//                                     fontWeight: FontWeight.w900,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                           const SizedBox(width: 6),
//                           // Gradient Username Text
//                           Flexible(
//                             child: ShaderMask(
//                               shaderCallback: (bounds) => LinearGradient(
//                                 colors: style.nameGradient,
//                               ).createShader(bounds),
//                               child: Text(
//                                 '@${msg.username}',
//                                 maxLines: 1,
//                                 overflow: TextOverflow.ellipsis,
//                                 style: const TextStyle(
//                                   color: Colors.white, // Masking এর জন্য White আবশ্যক
//                                   fontSize: 12.5,
//                                   fontWeight: FontWeight.bold,
//
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 3),
//
//                       // Chat Message Text
//                       Text(
//                         msg.text,
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 13,
//                           height: 1.2,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── System Join Bubble ────────────────────────────────────────────────────────
// // ── System Join / Exit Bubble ──────────────────────────────────────────────────
//
// class _SystemBubble extends StatelessWidget {
//   final ChatMessage msg;
//   const _SystemBubble({required this.msg});
//
//   @override
//   Widget build(BuildContext context) {
//     final isJoined = msg.systemType == 'joined';
//
//     // Join এর জন্য প্রিমিয়াম প্রফেশনাল গ্রাডিয়েন্ট (Emerald to Cyan)
//     const joinGradient = LinearGradient(
//       colors: [Color(0xFF00F2FE), Color(0xFF4FACFE)],
//       begin: Alignment.centerLeft,
//       end: Alignment.centerRight,
//     );
//
//     // Exit এর জন্য একটি সাধারণ শান্ত কালার
//     const exitColor = Color(0xFF9CA3AF);
//
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 6),
//       child: Align(
//         alignment: Alignment.centerLeft,
//         child: GestureDetector(
//           onTap: () => msg.userId.isNotEmpty
//               ? ShortProfileSheet.show(context, msg.userId)
//               : null,
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(20),
//               // Join হলে ডার্কের সাথে গ্রাডিয়েন্ট মিক্স, Exit হলে সাধারণ ডার্ক কালার
//               gradient: isJoined
//                   ? LinearGradient(
//                 colors: [
//                   const Color(0xFF00F2FE).withOpacity(0.18),
//                   const Color(0xFF4FACFE).withOpacity(0.08),
//                   Colors.black.withOpacity(0.55),
//                 ],
//                 begin: Alignment.centerLeft,
//                 end: Alignment.centerRight,
//               )
//                   : null,
//               color: isJoined ? null : Colors.black.withOpacity(0.4),
//               border: Border.all(
//                 color: isJoined
//                     ? const Color(0xFF00F2FE).withOpacity(0.45)
//                     : exitColor.withOpacity(0.2),
//                 width: 1,
//               ),
//               boxShadow: isJoined
//                   ? [
//                 BoxShadow(
//                   color: const Color(0xFF00F2FE).withOpacity(0.15),
//                   blurRadius: 8,
//                   spreadRadius: 1,
//                 )
//               ]
//                   : null,
//             ),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 // Icon (Join হলে গ্রাডিয়েন্ট ফিল, Exit হলে প্লেন)
//                 isJoined
//                     ? ShaderMask(
//                   shaderCallback: (bounds) =>
//                       joinGradient.createShader(bounds),
//                   child: const Icon(
//                     Icons.login_rounded,
//                     size: 13,
//                     color: Colors.white,
//                   ),
//                 )
//                     : const Icon(
//                   Icons.logout_rounded,
//                   size: 13,
//                   color: exitColor,
//                 ),
//                 const SizedBox(width: 6),
//
//                 // Text Content
//                 Flexible(
//                   child: isJoined
//                       ? ShaderMask(
//                     shaderCallback: (bounds) =>
//                         joinGradient.createShader(bounds),
//                     child: Text(
//                       '${msg.username} ${msg.text}',
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 11.5,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                   )
//                       : Text(
//                     '${msg.username} ${msg.text}',
//                     overflow: TextOverflow.ellipsis,
//                     style: const TextStyle(
//                       color: exitColor,
//                       fontSize: 11,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
// // class _SystemBubble extends StatelessWidget {
// //   final ChatMessage msg;
// //   const _SystemBubble({required this.msg});
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final isJoined = msg.systemType == 'joined';
// //     final tint = isJoined ? const Color(0xFF27AE60) : Colors.white54;
// //
// //     return Padding(
// //       padding: const EdgeInsets.only(bottom: 6),
// //       child: Align(
// //         alignment: Alignment.centerLeft,
// //         child: GestureDetector(
// //           onTap: () => msg.userId.isNotEmpty
// //               ? ShortProfileSheet.show(context, msg.userId)
// //               : null,
// //           child: Container(
// //             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
// //             decoration: BoxDecoration(
// //               color: Colors.black.withOpacity(0.45),
// //               borderRadius: BorderRadius.circular(18),
// //               border: Border.all(
// //                 color: tint.withOpacity(0.3),
// //                 width: 1,
// //               ),
// //             ),
// //             child: Row(
// //               mainAxisSize: MainAxisSize.min,
// //               children: [
// //                 Icon(
// //                   isJoined ? Icons.login_rounded : Icons.logout_rounded,
// //                   size: 12,
// //                   color: tint,
// //                 ),
// //                 const SizedBox(width: 6),
// //                 Flexible(
// //                   child: Text(
// //                     '${msg.username} ${msg.text}',
// //                     overflow: TextOverflow.ellipsis,
// //                     style: TextStyle(
// //                       color: tint,
// //                       fontSize: 11,
// //                       fontWeight: FontWeight.w500,
// //                     ),
// //                   ),
// //                 ),
// //               ],
// //             ),
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }
//
// // ── Gift Bubble Design ────────────────────────────────────────────────────────
//
// class _GiftBubble extends StatelessWidget {
//   final ChatMessage msg;
//   const _GiftBubble({required this.msg});
//
//   @override
//   Widget build(BuildContext context) {
//     final meta = msg.meta ?? {};
//     final giftThumb = meta['gift_thumbnail'] as String? ?? '';
//     final giftName = meta['gift_name'] as String? ?? '';
//     final quantity = meta['quantity'] as int? ?? 1;
//     final targetName = meta['target_name'] as String? ?? '';
//     final style = getLevelStyle(msg.userLevel);
//
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8),
//       child: Align(
//         alignment: Alignment.centerLeft,
//         child: Container(
//           padding: const EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(20),
//             gradient: LinearGradient(
//               colors: [
//                 Colors.black.withOpacity(0.65),
//                 _kGold.withOpacity(0.25),
//               ],
//             ),
//             border: Border.all(
//               color: _kGold.withOpacity(0.5),
//               width: 1.2,
//             ),
//           ),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               CircleAvatar(
//                 radius: 14,
//                 backgroundColor: Colors.black38,
//                 backgroundImage: (msg.avatarUrl != null && msg.avatarUrl!.isNotEmpty)
//                     ? CachedNetworkImageProvider(msg.avatarUrl!)
//                     : null,
//                 child: (msg.avatarUrl == null || msg.avatarUrl!.isEmpty)
//                     ? Text(
//                   msg.username.isNotEmpty ? msg.username[0].toUpperCase() : '?',
//                   style: const TextStyle(fontSize: 11, color: Colors.white),
//                 )
//                     : null,
//               ),
//               const SizedBox(width: 7),
//               Flexible(
//                 child: RichText(
//                   text: TextSpan(children: [
//                     TextSpan(
//                       text: msg.username,
//                       style: TextStyle(
//                         color: style.avatarBorder,
//                         fontSize: 11.5,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     const TextSpan(
//                       text: ' → ',
//                       style: TextStyle(color: Colors.white38, fontSize: 11),
//                     ),
//                     TextSpan(
//                       text: targetName,
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 11.5,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     const TextSpan(
//                       text: ' sent ',
//                       style: TextStyle(color: Colors.white54, fontSize: 11),
//                     ),
//                     TextSpan(
//                       text: giftName,
//                       style: const TextStyle(
//                         color: _kGold,
//                         fontSize: 11.5,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ]),
//                 ),
//               ),
//               const SizedBox(width: 6),
//               if (giftThumb.isNotEmpty)
//                 CachedNetworkImage(
//                   imageUrl: giftThumb,
//                   width: 24,
//                   height: 24,
//                   fit: BoxFit.contain,
//                   errorWidget: (_, __, ___) => const Text('🎁', style: TextStyle(fontSize: 16)),
//                 )
//               else
//                 const Text('🎁', style: TextStyle(fontSize: 16)),
//               if (quantity > 1) ...[
//                 const SizedBox(width: 4),
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
//                   decoration: BoxDecoration(
//                     color: _kGold,
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Text(
//                     '×$quantity',
//                     style: const TextStyle(
//                       color: Color(0xFF1A0A2E),
//                       fontSize: 8.5,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                 ),
//               ],
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
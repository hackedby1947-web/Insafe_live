import 'package:flutter/material.dart';

import '../../level/widgets/profile_frame_avatar.dart';
import '../models/dm_models.dart';
import 'chat_colors.dart';
import 'glass_icon_button.dart';

/// Conversation header: translucent dark purple panel with a curved bottom
/// edge and a thin glowing gold line along it. Back · framed avatar ·
/// name (+ status line) · audio / video call · menu.
class ConversationHeader extends StatelessWidget {
  const ConversationHeader({
    super.key,
    required this.user,
    required this.onBack,
    this.statusText,
    this.isOnline = false,
    this.onAudioCall,
    this.onVideoCall,
    this.onMenu,
  });

  final DmUser        user;
  final VoidCallback  onBack;
  /// e.g. "Online", "typing…", "last seen …". Null → no status line
  /// (the API has no presence data yet).
  final String?       statusText;
  final bool          isOnline;
  final VoidCallback? onAudioCall;
  final VoidCallback? onVideoCall;
  final VoidCallback? onMenu;

  /// Total height (status bar included) — the message list uses it as its
  /// top padding, so nothing is hidden behind the header.
  static double heightOf(BuildContext context) {
    final s = chatScale(context);
    return MediaQuery.paddingOf(context).top + 68 * s + 14 * s + 6 * s;
  }

  @override
  Widget build(BuildContext context) {
    final s     = chatScale(context);
    final top   = MediaQuery.paddingOf(context).top;
    final curve = 14 * s;
    final rowH  = 68 * s;

    return SizedBox(
      height: heightOf(context),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _HeaderPainter(curve: curve)),
          ),
          Positioned(
            left: 0, right: 0, top: top,
            height: rowH,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12 * s),
              child: Row(
                children: [
                  GlassIconButton(
                    icon:  Icons.arrow_back_rounded,
                    size:  38 * s,
                    onTap: onBack,
                  ),
                  SizedBox(width: 6 * s),
                  _Avatar(user: user, size: 54 * s, isOnline: isOnline),
                  SizedBox(width: 8 * s),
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
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17.5 * s,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (user.isVerified) ...[
                              SizedBox(width: 4 * s),
                              Icon(Icons.verified,
                                  color: const Color(0xFF3498DB), size: 15 * s),
                            ],
                          ],
                        ),
                        if (statusText != null) ...[
                          SizedBox(height: 3 * s),
                          Row(
                            children: [
                              if (isOnline) ...[
                                Container(
                                  width: 8 * s, height: 8 * s,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle, color: ChatColors.online,
                                  ),
                                ),
                                SizedBox(width: 5 * s),
                              ],
                              Flexible(
                                child: Text(
                                  statusText!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isOnline ? ChatColors.online : ChatColors.lavender,
                                    fontSize: 13 * s,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: 6 * s),
                  GlassIconButton(icon: Icons.call_rounded, size: 38 * s, onTap: onAudioCall),
                  SizedBox(width: 8 * s),
                  GlassIconButton(icon: Icons.videocam_rounded, size: 38 * s, onTap: onVideoCall),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onMenu,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2 * s, vertical: 6 * s),
                      child: Icon(Icons.more_vert_rounded, color: Colors.white, size: 24 * s),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// User photo with their backend frame (shared ProfileFrameAvatar →
/// FramedAvatar). No frame → a gold ornamental ring.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.user, required this.size, required this.isOnline});

  final DmUser user;
  final double size;
  final bool   isOnline;

  @override
  Widget build(BuildContext context) {
    final hasFrame = user.frameUrl?.trim().isNotEmpty ?? false;
    final Widget avatar = hasFrame
        ? ProfileFrameAvatar(
            frameUrl: user.frameUrl,
            imageUrl: user.avatarUrl ?? '',
            size:     size,
          )
        : Container(
            width:  size,
            height: size,
            padding: EdgeInsets.all(size * 0.06),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const SweepGradient(colors: [
                Color(0xFFFFE27A), Color(0xFFB7791F), Color(0xFFFFD54A),
                Color(0xFF8A5A12), Color(0xFFFFE27A),
              ]),
              boxShadow: [
                BoxShadow(color: ChatColors.gold.withValues(alpha: 0.4), blurRadius: 10),
              ],
            ),
            child: ProfileFrameAvatar(
              frameUrl: null,
              imageUrl: user.avatarUrl ?? '',
              size:     size * 0.88 * 1.5,
            ),
          );
    return SizedBox(
      width:  size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: FittedBox(child: avatar)),
          if (isOnline)
            Positioned(
              right: size * 0.04,
              bottom: size * 0.04,
              child: Container(
                width:  size * 0.22,
                height: size * 0.22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ChatColors.online,
                  border: Border.all(color: const Color(0xFF120830), width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Translucent panel with a curved bottom edge (sides lower than the
/// middle) and a thin glowing orange/gold line along it.
class _HeaderPainter extends CustomPainter {
  _HeaderPainter({required this.curve});

  final double curve;

  Path _edge(Size size) {
    final w = size.width, h = size.height;
    return Path()
      ..moveTo(0, h)
      ..quadraticBezierTo(w * 0.5, h - curve * 2, w, h);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final panel = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..quadraticBezierTo(w * 0.5, h - curve * 2, 0, h)
      ..close();
    canvas.drawPath(
      panel,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end:   Alignment.bottomCenter,
          colors: [Color(0xD914082A), Color(0xD914082A), Color(0xB314082A)],
          stops:  [0.0, 0.85, 1.0],
        ).createShader(Offset.zero & size),
    );
    final edge = _edge(size);
    canvas.drawPath(
      edge,
      Paint()
        ..color = const Color(0xAAFF9F1C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      edge,
      Paint()
        ..shader = const LinearGradient(colors: [
          Color(0xFFB45CF6), Color(0xFFFFC93C), Color(0xFFFF9F1C), Color(0xFFFFC93C), Color(0xFFB45CF6),
        ]).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_HeaderPainter old) => old.curve != curve;
}

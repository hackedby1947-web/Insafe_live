

import 'dart:ui';
import 'package:flutter/material.dart';

class LiveControls extends StatefulWidget {
  final bool          isHost;
  final bool          isMuted;
  final bool          isCameraOff;
  final bool          isVideoRoom;
  final bool          beautyEnabled;
  final VoidCallback  onChat;
  final VoidCallback? onGift;
  final VoidCallback? onMusic;
  final VoidCallback? onBackground;
  final VoidCallback  onShare;
  final VoidCallback  onToggleMute;
  final VoidCallback  onToggleCamera;
  final VoidCallback  onSwitchCamera;
  final VoidCallback? onBeauty;
  final VoidCallback? onVoiceChanger;
  final VoidCallback? onEnd;
  final VoidCallback? onPk;
  final VoidCallback? onFollow;
  final bool          isFollowingHost;
  final VoidCallback? onJoinCall;
  final VoidCallback? onLeaveCall;
  final bool          joinCallPending;
  /// reconnect_chat_fix: request on its way, server confirmation not yet here
  final bool          joinCallSending;
  final VoidCallback? onGames;
  final VoidCallback? onToggleChat;
  final bool          chatVisible;
  final VoidCallback? onScreenShare;
  final bool          isScreenSharing;
  final VoidCallback? onRandomPkToggle;
  final bool          isRandomPkEnabled;
  final VoidCallback? onEmoji;
  final bool          iAmOnSeat;
  final bool          canTalk;       // host, on a seat, or in a video call

  // ── Feature callbacks ───────────────────────────────────────────────────
  final VoidCallback? onMuteAllAudio;       // 1. Mute all audio locally (anyone)
  final VoidCallback? onMuteCoHost;         // 2. Mute specific co-host (host only, audio board)
  final bool          isLocallyMuted;       // 1. Track local mute state
  final VoidCallback? onAutoJoinToggle;     // 3. Auto seat join toggle (host, audio board)
  final bool          autoJoinEnabled;      // 3. Auto join state
  final VoidCallback? onIncreaseSeatCount;  // 4. Increase seat count (host, audio board)
  final int           seatCount;            // 4. Current seat count
  final bool          isAudioBoard;         // used for audio board specific features
  final VoidCallback? onBannedList;         // audio_board_v3: host / admins
  final VoidCallback? onCancelJoinCall;     // seat_call_fix_v1: tap "Pending…" = cancel

  const LiveControls({
    super.key,
    required this.isHost,
    required this.isMuted,
    required this.isCameraOff,
    required this.isVideoRoom,
    required this.beautyEnabled,
    required this.onChat,
    this.onGift,
    this.onMusic,
    this.onBackground,
    required this.onShare,
    required this.onToggleMute,
    required this.onToggleCamera,
    required this.onSwitchCamera,
    this.onBeauty,
    this.onVoiceChanger,
    this.onEnd,
    this.onPk,
    this.onFollow,
    this.isFollowingHost = false,
    this.onJoinCall,
    this.onLeaveCall,
    this.joinCallPending = false,
    this.joinCallSending = false,
    this.onGames,
    this.onToggleChat,
    this.chatVisible = true,
    this.onScreenShare,
    this.isScreenSharing = false,
    this.onRandomPkToggle,
    this.isRandomPkEnabled = false,
    this.onEmoji,
    this.iAmOnSeat          = false,
    this.canTalk            = true,
    this.onMuteAllAudio,
    this.onMuteCoHost,
    this.isLocallyMuted     = false,
    this.onAutoJoinToggle,
    this.autoJoinEnabled    = false,
    this.onIncreaseSeatCount,
    this.seatCount          = 8,
    this.isAudioBoard       = false,
    this.onBannedList,
    this.onCancelJoinCall,
  });

  @override
  State<LiveControls> createState() => _LiveControlsState();
}

class _LiveControlsState extends State<LiveControls>
    with SingleTickerProviderStateMixin {

  bool _isSharing = false;
  bool _expanded = false;
  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 250),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    if (_expanded) {
      _animCtrl.forward();
    } else {
      _animCtrl.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        10, 12, 10,
        MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withOpacity(0.85),
            Colors.black.withOpacity(0.3),
            Colors.transparent,
          ],
          stops: const [0.0, 0.6, 1.0],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Expanded tray above main row
          if (_expanded)
            SlideTransition(
              position: _slideAnim,
              child: FadeTransition(
                opacity: _fadeAnim,
                child: _ExpandedTray(
                  ctrl:    widget,
                  onClose: _toggle,
                ),
              ),
            ),

          const SizedBox(height: 10),

          // Main bottom row — Gift · Games · (Join Call) · More | Share above "Say something…"
          LayoutBuilder(builder: (context, c) {
            final buttons = <Widget>[
              // Mute — only for the host / people on a seat / in a call.
              if (widget.canTalk)
                _RoundBtn(
                  label: widget.isMuted ? 'Unmute' : 'Mute',
                  onTap: widget.onToggleMute,
                  gradient: widget.isMuted ? _kGradRed : _kGradGlass,
                  child: Icon(widget.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                      color: Colors.white, size: 21),
                ),
              // Emoji (seat participants + host, audio board)
              if (widget.onEmoji != null && widget.iAmOnSeat)
                _RoundBtn(
                  label: 'Emoji',
                  onTap: widget.onEmoji!,
                  gradient: _kGradSunset,
                  glow: const Color(0xFFFF8A3D),
                  child: const Text('🥳', style: TextStyle(fontSize: 19)),
                ),
              // Gift
              if (widget.onGift != null)
                _RoundBtn(
                  label: 'Gift',
                  onTap: widget.onGift!,
                  gradient: _kGradGift,
                  glow: const Color(0xFFFF6A2B),
                  child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 23),
                ),
              // Games
              _RoundBtn(
                label: 'Games',
                onTap: widget.onGames ?? () {},
                gradient: _kGradPurple,
                glow: const Color(0xFF8E5CFF),
                child: const Icon(Icons.sports_esports_rounded, color: Colors.white, size: 23),
              ),
              // Join Call (viewer)
              if (!widget.isHost && (widget.onJoinCall != null || widget.joinCallPending))
                _RoundBtn(
                  label: widget.joinCallPending
                      ? (widget.joinCallSending ? 'Sending…' : 'Pending…')
                      : 'Join Call',
                  onTap: widget.joinCallPending
                      ? (widget.onCancelJoinCall ?? () {})
                      : (widget.onJoinCall ?? () {}),
                  gradient: widget.joinCallPending ? _kGradAmber : _kGradTeal,
                  glow: widget.joinCallPending ? const Color(0xFFFFB300) : const Color(0xFF14C79A),
                  child: Icon(
                    widget.joinCallPending ? Icons.hourglass_top_rounded : Icons.videocam_rounded,
                    color: Colors.white, size: 22,
                  ),
                ),
              // Leave call (viewer in call)
              if (!widget.isHost && widget.onLeaveCall != null)
                _RoundBtn(
                  label: 'Leave',
                  onTap: widget.onLeaveCall!,
                  gradient: _kGradRed,
                  child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 21),
                ),
              // More / Less — opens the same tray as before
              _RoundBtn(
                label: _expanded ? 'Less' : 'More',
                bold:  true,
                onTap: _toggle,
                gradient: _kGradGlass,
                child: Icon(_expanded ? Icons.keyboard_arrow_down_rounded : Icons.more_horiz_rounded,
                    color: Colors.white, size: 25),
              ),
            ];

            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Buttons scroll sideways if a phone is too narrow (no overflow)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: c.maxWidth * 0.66),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < buttons.length; i++) ...[
                          if (i > 0) const SizedBox(width: 4),
                          buttons[i],
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // Share (above) + "Say something…" (opens the chat input)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Share — same double-tap guard as before
                      GestureDetector(
                        onTap: () {
                          if (_isSharing) return;
                          _isSharing = true;
                          if (_expanded) _toggle();
                          widget.onShare();
                          Future.delayed(const Duration(seconds: 2), () {
                            if (mounted) _isSharing = false;
                          });
                        },
                        child: Container(
                          width: 40, height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: _kGradBlue,
                            border: Border.all(color: Colors.white.withOpacity(0.35)),
                            boxShadow: [BoxShadow(color: const Color(0xFF3A8BFF).withOpacity(0.5), blurRadius: 10)],
                          ),
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.diagonal3Values(-1, 1, 1),
                            child: const Icon(Icons.reply_rounded, color: Colors.white, size: 22),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: widget.onChat,
                        child: Container(
                          height: 44,
                          margin: const EdgeInsets.only(bottom: 15), // align with icon circles
                          padding: const EdgeInsets.only(left: 14, right: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.45),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white.withOpacity(0.22)),
                          ),
                          child: Row(children: [
                            Expanded(
                              child: Text('Say something…',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 13)),
                            ),
                            const Icon(Icons.sentiment_satisfied_alt_rounded, color: Color(0xFFFFC83D), size: 26),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

// Premium gradients for the bottom bar
const _kGradGift   = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFFFFC14D), Color(0xFFFF6A2B), Color(0xFFFF2D6F)]);
const _kGradPurple = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFFB57BFF), Color(0xFF7B3FF2), Color(0xFF4B1FB8)]);
const _kGradTeal   = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFF5BF0C8), Color(0xFF14C79A), Color(0xFF0B8F72)]);
const _kGradBlue   = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFF6FC3FF), Color(0xFF3A8BFF), Color(0xFF6A3DFF)]);
const _kGradSunset = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFFFFD36B), Color(0xFFFF8A3D)]);
const _kGradAmber  = LinearGradient(colors: [Color(0xFFFFD54F), Color(0xFFFFA000)]);
const _kGradRed    = LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFE5173F)]);
const _kGradGlass  = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0x66FFFFFF), Color(0x22FFFFFF)]);

/// Round icon button with a small label underneath (bottom bar).
class _RoundBtn extends StatelessWidget {
  final String       label;
  final VoidCallback onTap;
  final Widget       child;
  final Color?       bg;
  final Gradient?    gradient;
  final Color?       glow;
  final bool         bold;

  const _RoundBtn({
    required this.label,
    required this.onTap,
    required this.child,
    this.bg,
    this.gradient,
    this.glow,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 48,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 44, height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: gradient == null ? (bg ?? Colors.black.withOpacity(0.55)) : null,
              gradient: gradient,
              border: Border.all(color: Colors.white.withOpacity(0.35), width: 1),
              boxShadow: glow != null
                  ? [BoxShadow(color: glow!.withOpacity(0.55), blurRadius: 12)]
                  : null,
            ),
            child: child,
          ),
          const SizedBox(height: 3),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              )),
        ]),
      ),
    );
  }
}

// ── Expanded tray ─────────────────────────────────────────────────────────────

class _ExpandedTray extends StatelessWidget {
  final LiveControls ctrl;
  final VoidCallback onClose;

  const _ExpandedTray({required this.ctrl, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];

    void add(Widget w) {
      items.add(w);
      items.add(const SizedBox(width: 12));
    }

    // YouTube video (audio board host only)
    if (ctrl.onScreenShare != null) {
      add(_Btn(
        icon:   ctrl.isScreenSharing ? Icons.stop_screen_share_rounded : Icons.screen_share_rounded,
        label:  ctrl.isScreenSharing ? 'Stop Video' : 'Play Video',
        onTap:  () { onClose(); ctrl.onScreenShare!(); },
        color:  ctrl.isScreenSharing ? const Color(0xFFFF4757) : const Color(0xFF546DE5),
        filled: ctrl.isScreenSharing,
      ));
    }

    // Hide / Show chat
    add(_Btn(
      icon:  ctrl.chatVisible ? Icons.chat_rounded : Icons.mark_chat_read_rounded,
      label: ctrl.chatVisible ? 'Hide Chat' : 'Show Chat',
      onTap: () { onClose(); ctrl.onToggleChat?.call(); },
      color: ctrl.chatVisible ? Colors.white : Colors.white38,
    ));

    // // Emoji-based Chat Button - moved to expanded tray
    // add(_EmojiBtn(
    //   emoji: '💬',
    //   label: 'Chat',
    //   onTap: () { onClose(); ctrl.onChat(); },
    //   gradientColors: const [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
    // ));

    // Random PK toggle (host only)
    if (ctrl.onRandomPkToggle != null) {
      add(_Btn(
        icon:   ctrl.isRandomPkEnabled
            ? Icons.sports_kabaddi_rounded
            : Icons.sports_kabaddi_outlined,
        label:  ctrl.isRandomPkEnabled ? 'Stop Search' : 'Random PK',
        onTap:  () { onClose(); ctrl.onRandomPkToggle!(); },
        color:  ctrl.isRandomPkEnabled
            ? const Color(0xFFFF4757)
            : const Color(0xFF8E44AD),
        filled: ctrl.isRandomPkEnabled,
      ));
    }

    // ── Feature 1: Mute all audio locally (anyone) ─────────────────────────
    add(_Btn(
      icon:   ctrl.isLocallyMuted
          ? Icons.volume_off_rounded
          : Icons.volume_up_rounded,
      label:  ctrl.isLocallyMuted ? 'Unmute All' : 'Mute All',
      onTap:  () { onClose(); ctrl.onMuteAllAudio?.call(); },
      color:  ctrl.isLocallyMuted ? const Color(0xFFFF4757) : null,
      filled: ctrl.isLocallyMuted,
    ));

    // ── Feature 2: Mute specific co-host (host only, audio board) ──────────
    if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onMuteCoHost != null) {
      add(_Btn(
        icon:  Icons.speaker_notes_off_rounded,
        label: 'Mute Co-Host',
        onTap: () { onClose(); ctrl.onMuteCoHost!(); },
        color: const Color(0xFFFF4757),
      ));
    }

    // ── Feature 3: Auto seat join toggle (host, audio board only) ──────────
    if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onAutoJoinToggle != null) {
      add(_Btn(
        icon:   ctrl.autoJoinEnabled
            ? Icons.sensor_door_rounded
            : Icons.door_sliding_outlined,
        label:  ctrl.autoJoinEnabled ? 'Auto ON' : 'Auto Join',
        onTap:  () { onClose(); ctrl.onAutoJoinToggle!(); },
        color:  ctrl.autoJoinEnabled ? const Color(0xFF1DD1A1) : null,
        filled: ctrl.autoJoinEnabled,
      ));
    }

    // ── audio_board_v3: banned list (host / admins) and music (seated admin) ─
    if (ctrl.onBannedList != null) {
      add(_Btn(
        icon:  Icons.block_rounded,
        label: 'Banned',
        onTap: () { onClose(); ctrl.onBannedList!(); },
        color: const Color(0xFFE74C3C),
      ));
    }
    if (!ctrl.isHost && ctrl.onMusic != null) {
      add(_Btn(
        icon:  Icons.music_note_rounded,
        label: 'Music',
        onTap: () { onClose(); ctrl.onMusic!(); },
        color: const Color(0xFF546DE5),
      ));
    }

    // ── Feature 4: Increase seat count (host, audio board only) ────────────
    if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onIncreaseSeatCount != null) {
      add(_Btn(
        icon:  Icons.group_add_rounded,
        label: 'Seats: ${ctrl.seatCount}',
        onTap: () { onClose(); ctrl.onIncreaseSeatCount!(); },
        color: const Color(0xFF5F27CD),
      ));
    }

    // Share
    // add(_Btn(
    //   icon:  Icons.share_rounded,
    //   label: 'Share',
    //   onTap: () { onClose(); ctrl.onShare(); },
    //   color: const Color(0xFF48DBFB),
    // ));

    // Follow (viewer)
    if (!ctrl.isHost && ctrl.onFollow != null) {
      add(_Btn(
        icon:  ctrl.isFollowingHost ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        label: ctrl.isFollowingHost ? 'Following' : 'Follow',
        onTap: () { onClose(); ctrl.onFollow!(); },
        color: ctrl.isFollowingHost ? const Color(0xFFFF4757) : const Color(0xFFFF6B6B),
      ));
    }

    // Join Call — moved to main row (beside Games/Chat), no longer in "More" tray

    // Voice FX — visible to anyone who can speak
    // if (ctrl.onVoiceChanger != null) {
    //   add(_Btn(
    //     icon:  Icons.graphic_eq_rounded,
    //     label: 'Voice FX',
    //     onTap: () { onClose(); ctrl.onVoiceChanger!(); },
    //     color: const Color(0xFF9AEC35),
    //   ));
    // }

    if (ctrl.isHost) {
      // PK
      if (ctrl.onPk != null) {
        add(_Btn(
          icon:  Icons.flash_on_rounded,
          label: 'PK',
          onTap: () { onClose(); ctrl.onPk!(); },
          color: const Color(0xFFFF9F43),
        ));
      }

      // Music
      if (ctrl.onMusic != null) {
        add(_Btn(
          icon:  Icons.music_note_rounded,
          label: 'Music',
          onTap: () { onClose(); ctrl.onMusic!(); },
          color: const Color(0xFF546DE5),
        ));
      }

      // Background
      if (ctrl.onBackground != null) {
        add(_Btn(
          icon:  Icons.image_rounded,
          label: 'BG',
          onTap: () { onClose(); ctrl.onBackground!(); },
          color: const Color(0xFF00D2D3),
        ));
      }

      if (ctrl.isVideoRoom && ctrl.onBeauty != null) {
        add(_Btn(
          icon:   Icons.auto_awesome_rounded,
          label:  'Beauty',
          onTap:  () { onClose(); ctrl.onBeauty!(); },
          color:  ctrl.beautyEnabled ? const Color(0xFFFF6EC7) : Colors.white,
          filled: ctrl.beautyEnabled,
          glowColor: ctrl.beautyEnabled ? const Color(0xFFFF6EC7).withOpacity(0.5) : null,
        ));
      }

      if (ctrl.isVideoRoom) {
        add(_Btn(
          icon:  Icons.cameraswitch_rounded,
          label: 'Flip',
          onTap: () { onClose(); ctrl.onSwitchCamera(); },
        ));
      }
    }

    if (items.isNotEmpty && items.last is SizedBox) items.removeLast();

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          margin:  const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color:        Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(24),
            border:       Border.all(color: Colors.white.withOpacity(0.15)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: items,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Button (Standard Glass Action Button) ────────────────────────────────────

class _Btn extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final VoidCallback onTap;
  final Color?       color;
  final Color?       glowColor;
  final bool         filled;

  const _Btn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.glowColor,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.white;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width:  46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled
                  ? c.withOpacity(0.25)
                  : Colors.black.withOpacity(0.35),
              border: Border.all(
                color: filled ? c.withOpacity(0.8) : Colors.white.withOpacity(0.18),
                width: 1.2,
              ),
              boxShadow: [
                if (glowColor != null)
                  BoxShadow(
                    color: glowColor!,
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: c, size: 21),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: c.withOpacity(0.9),
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Custom Emoji Action Button ───────────────────────────────────────────────

class _EmojiBtn extends StatelessWidget {
  final String            emoji;
  final String            label;
  final VoidCallback      onTap;
  final List<Color>?      gradientColors;

  const _EmojiBtn({
    required this.emoji,
    required this.label,
    required this.onTap,
    this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    final colors = gradientColors ?? [
      const Color(0xFF00C6FF),
      const Color(0xFF0072FF),
    ];

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width:  46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.first.withOpacity(0.4),
                  blurRadius: 10,
                  spreadRadius: 1,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 21),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

// // import 'package:flutter/material.dart';
// //
// // class LiveControls extends StatefulWidget {
// //   final bool          isHost;
// //   final bool          isMuted;
// //   final bool          isCameraOff;
// //   final bool          isVideoRoom;
// //   final bool          beautyEnabled;
// //   final VoidCallback  onChat;
// //   final VoidCallback? onGift;
// //   final VoidCallback? onMusic;
// //   final VoidCallback? onBackground;
// //   final VoidCallback  onShare;
// //   final VoidCallback  onToggleMute;
// //   final VoidCallback  onToggleCamera;
// //   final VoidCallback  onSwitchCamera;
// //   final VoidCallback? onBeauty;
// //   final VoidCallback? onVoiceChanger;
// //   final VoidCallback? onEnd;
// //   final VoidCallback? onPk;
// //   final VoidCallback? onFollow;
// //   final bool          isFollowingHost;
// //   final VoidCallback? onJoinCall;
// //   final VoidCallback? onLeaveCall;
// //   final bool          joinCallPending;
// //   final VoidCallback? onGames;
// //   final VoidCallback? onToggleChat;
// //   final bool          chatVisible;
// //   final VoidCallback? onScreenShare;
// //   final bool          isScreenSharing;
// //   final VoidCallback? onRandomPkToggle;
// //   final bool          isRandomPkEnabled;
// //   final VoidCallback? onEmoji;
// //   final bool          iAmOnSeat;
// //
// //   // ── New feature callbacks ───────────────────────────────────────────────────
// //   final VoidCallback? onMuteAllAudio;       // 1. Mute all audio locally (anyone)
// //   final VoidCallback? onMuteCoHost;         // 2. Mute specific co-host (host only, audio board)
// //   final bool          isLocallyMuted;       // 1. Track local mute state
// //   final VoidCallback? onAutoJoinToggle;     // 3. Auto seat join toggle (host, audio board)
// //   final bool          autoJoinEnabled;      // 3. Auto join state
// //   final VoidCallback? onIncreaseSeatCount;  // 4. Increase seat count (host, audio board)
// //   final int           seatCount;            // 4. Current seat count
// //   final bool          isAudioBoard;         // used for audio board specific features
// //
// //   const LiveControls({
// //     super.key,
// //     required this.isHost,
// //     required this.isMuted,
// //     required this.isCameraOff,
// //     required this.isVideoRoom,
// //     required this.beautyEnabled,
// //     required this.onChat,
// //     this.onGift,
// //     this.onMusic,
// //     this.onBackground,
// //     required this.onShare,
// //     required this.onToggleMute,
// //     required this.onToggleCamera,
// //     required this.onSwitchCamera,
// //     this.onBeauty,
// //     this.onVoiceChanger,
// //     this.onEnd,
// //     this.onPk,
// //     this.onFollow,
// //     this.isFollowingHost = false,
// //     this.onJoinCall,
// //     this.onLeaveCall,
// //     this.joinCallPending = false,
// //     this.onGames,
// //     this.onToggleChat,
// //     this.chatVisible = true,
// //     this.onScreenShare,
// //     this.isScreenSharing = false,
// //     this.onRandomPkToggle,
// //     this.isRandomPkEnabled = false,
// //     this.onEmoji,
// //     this.iAmOnSeat          = false,
// //     this.onMuteAllAudio,
// //     this.onMuteCoHost,
// //     this.isLocallyMuted     = false,
// //     this.onAutoJoinToggle,
// //     this.autoJoinEnabled    = false,
// //     this.onIncreaseSeatCount,
// //     this.seatCount          = 8,
// //     this.isAudioBoard       = false,
// //   });
// //
// //   @override
// //   State<LiveControls> createState() => _LiveControlsState();
// // }
// //
// // class _LiveControlsState extends State<LiveControls>
// //     with SingleTickerProviderStateMixin {
// //   bool _expanded = false;
// //   late AnimationController _animCtrl;
// //   late Animation<double>   _fadeAnim;
// //
// //   @override
// //   void initState() {
// //     super.initState();
// //     _animCtrl = AnimationController(
// //       vsync:    this,
// //       duration: const Duration(milliseconds: 200),
// //     );
// //     _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
// //   }
// //
// //   @override
// //   void dispose() {
// //     _animCtrl.dispose();
// //     super.dispose();
// //   }
// //
// //   void _toggle() {
// //     setState(() => _expanded = !_expanded);
// //     if (_expanded) {
// //       _animCtrl.forward();
// //     } else {
// //       _animCtrl.reverse();
// //     }
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return Container(
// //       padding: EdgeInsets.fromLTRB(
// //         14, 10, 14,
// //         MediaQuery.of(context).padding.bottom + 12,
// //       ),
// //       decoration: BoxDecoration(
// //         gradient: LinearGradient(
// //           begin:  Alignment.bottomCenter,
// //           end:    Alignment.topCenter,
// //           colors: [Colors.black.withOpacity(0.75), Colors.transparent],
// //         ),
// //       ),
// //       child: Column(
// //         mainAxisSize: MainAxisSize.min,
// //         children: [
// //           // Expanded tray above main row
// //           if (_expanded)
// //             FadeTransition(
// //               opacity: _fadeAnim,
// //               child: _ExpandedTray(
// //                 ctrl:    widget,
// //                 onClose: _toggle,
// //               ),
// //             ),
// //
// //           const SizedBox(height: 8),
// //
// //           // Main bottom row — always visible
// //           Row(
// //             crossAxisAlignment: CrossAxisAlignment.end,
// //             children: [
// //               // Mute — always visible
// //               _Btn(
// //                 icon:   widget.isMuted ? Icons.mic_off : Icons.mic_none,
// //                 label:  widget.isMuted ? 'Unmute' : 'Mute',
// //                 onTap:  widget.onToggleMute,
// //                 color:  widget.isMuted ? const Color(0xFFE74C3C) : null,
// //                 filled: widget.isMuted,
// //               ),
// //               const SizedBox(width: 10),
// //
// //               // Chat button — restored original style
// //               _Btn(
// //                 icon:  Icons.chat_bubble_outline,
// //                 label: 'Chat',
// //                 onTap: widget.onChat,
// //               ),
// //
// //               const SizedBox(width: 10),
// //
// //               // Gift — always visible for viewers
// //               if (widget.onGift != null) ...[
// //                 _Btn(
// //                   icon:  Icons.card_giftcard,
// //                   label: 'Gift',
// //                   onTap: widget.onGift!,
// //                   color: const Color(0xFFFFD700),
// //                 ),
// //                 const SizedBox(width: 10),
// //               ],
// //
// //               // Games — always visible
// //               _Btn(
// //                 icon:  Icons.games_outlined,
// //                 label: 'Games',
// //                 onTap: widget.onGames ?? () {},
// //                 color: const Color(0xFF9B59B6),
// //               ),
// //
// //               const Spacer(),
// //
// //               // End (host) — always visible
// //               if (widget.isHost && widget.onEnd != null) ...[
// //                 _Btn(
// //                   icon:   Icons.stop_circle_outlined,
// //                   label:  'End',
// //                   onTap:  widget.onEnd!,
// //                   color:  const Color(0xFFE74C3C),
// //                   filled: true,
// //                 ),
// //                 const SizedBox(width: 10),
// //               ],
// //
// //               // Leave call (viewer in call) — always visible
// //               if (!widget.isHost && widget.onLeaveCall != null) ...[
// //                 _Btn(
// //                   icon:   Icons.call_end,
// //                   label:  'Leave',
// //                   onTap:  widget.onLeaveCall!,
// //                   color:  const Color(0xFFE74C3C),
// //                   filled: true,
// //                 ),
// //                 const SizedBox(width: 10),
// //               ],
// //
// //               // More / Less toggle
// //               _Btn(
// //                 icon:   _expanded ? Icons.close : Icons.add,
// //                 label:  _expanded ? 'Less' : 'More',
// //                 onTap:  _toggle,
// //                 color:  _expanded ? Colors.white54 : const Color(0xFF6C3483),
// //                 filled: _expanded,
// //               ),
// //             ],
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }
// //
// // // ── Expanded tray ─────────────────────────────────────────────────────────────
// //
// // class _ExpandedTray extends StatelessWidget {
// //   final LiveControls ctrl;
// //   final VoidCallback onClose;
// //
// //   const _ExpandedTray({required this.ctrl, required this.onClose});
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final items = <Widget>[];
// //
// //     void add(Widget w) {
// //       items.add(w);
// //       items.add(const SizedBox(width: 10));
// //     }
// //
// //     // YouTube video (audio board host only)
// //     if (ctrl.onScreenShare != null) {
// //       add(_Btn(
// //         icon:   ctrl.isScreenSharing ? Icons.stop_circle_outlined : Icons.play_circle_outline,
// //         label:  ctrl.isScreenSharing ? 'Stop Video' : 'Play Video',
// //         onTap:  () { onClose(); ctrl.onScreenShare!(); },
// //         color:  ctrl.isScreenSharing ? const Color(0xFFE74C3C) : const Color(0xFF9B59B6),
// //         filled: ctrl.isScreenSharing,
// //       ));
// //     }
// //
// //     // Hide / Show chat
// //     add(_Btn(
// //       icon:  ctrl.chatVisible ? Icons.chat_bubble : Icons.chat_bubble_outline,
// //       label: ctrl.chatVisible ? 'Hide Chat' : 'Show Chat',
// //       onTap: () { onClose(); ctrl.onToggleChat?.call(); },
// //       color: ctrl.chatVisible ? Colors.white : Colors.white38,
// //     ));
// //
// //     // Emoji (seat participants + host in audio board)
// //     if (ctrl.onEmoji != null && ctrl.iAmOnSeat) {
// //       add(_Btn(
// //         icon:  Icons.emoji_emotions_outlined,
// //         label: 'Emoji',
// //         onTap: () { onClose(); ctrl.onEmoji!(); },
// //         color: const Color(0xFFFFD700),
// //       ));
// //     }
// //
// //     // Random PK toggle (host only)
// //     if (ctrl.onRandomPkToggle != null) {
// //       add(_Btn(
// //         icon:   ctrl.isRandomPkEnabled
// //             ? Icons.sports_kabaddi
// //             : Icons.sports_kabaddi_outlined,
// //         label:  ctrl.isRandomPkEnabled ? 'Stop Search' : 'Random PK',
// //         onTap:  () { onClose(); ctrl.onRandomPkToggle!(); },
// //         color:  ctrl.isRandomPkEnabled
// //             ? const Color(0xFFE74C3C)
// //             : const Color(0xFF9B59B6),
// //         filled: ctrl.isRandomPkEnabled,
// //       ));
// //     }
// //
// //     // ── Feature 1: Mute all audio locally (anyone) ─────────────────────────
// //     add(_Btn(
// //       icon:   ctrl.isLocallyMuted
// //           ? Icons.volume_off_rounded
// //           : Icons.volume_up_rounded,
// //       label:  ctrl.isLocallyMuted ? 'Unmute All' : 'Mute All',
// //       onTap:  () { onClose(); ctrl.onMuteAllAudio?.call(); },
// //       color:  ctrl.isLocallyMuted ? const Color(0xFFE74C3C) : null,
// //       filled: ctrl.isLocallyMuted,
// //     ));
// //
// //     // ── Feature 2: Mute specific co-host (host only, audio board) ──────────
// //     if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onMuteCoHost != null) {
// //       add(_Btn(
// //         icon:  Icons.mic_off_outlined,
// //         label: 'Mute Co-Host',
// //         onTap: () { onClose(); ctrl.onMuteCoHost!(); },
// //         color: const Color(0xFFE74C3C),
// //       ));
// //     }
// //
// //     // ── Feature 3: Auto seat join toggle (host, audio board only) ──────────
// //     if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onAutoJoinToggle != null) {
// //       add(_Btn(
// //         icon:   ctrl.autoJoinEnabled
// //             ? Icons.door_front_door
// //             : Icons.door_front_door_outlined,
// //         label:  ctrl.autoJoinEnabled ? 'Auto ON' : 'Auto Join',
// //         onTap:  () { onClose(); ctrl.onAutoJoinToggle!(); },
// //         color:  ctrl.autoJoinEnabled ? const Color(0xFF27AE60) : null,
// //         filled: ctrl.autoJoinEnabled,
// //       ));
// //     }
// //
// //     // ── Feature 4: Increase seat count (host, audio board only) ────────────
// //     if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onIncreaseSeatCount != null) {
// //       add(_Btn(
// //         icon:  Icons.person_add_outlined,
// //         label: 'Seats: ${ctrl.seatCount}',
// //         onTap: () { onClose(); ctrl.onIncreaseSeatCount!(); },
// //         color: const Color(0xFF9B59B6),
// //       ));
// //     }
// //
// //     // Share
// //     add(_Btn(
// //       icon:  Icons.share_outlined,
// //       label: 'Share',
// //       onTap: () { onClose(); ctrl.onShare(); },
// //     ));
// //
// //     // Follow (viewer)
// //     if (!ctrl.isHost && ctrl.onFollow != null) {
// //       add(_Btn(
// //         icon:  ctrl.isFollowingHost ? Icons.favorite : Icons.favorite_border,
// //         label: ctrl.isFollowingHost ? 'Following' : 'Follow',
// //         onTap: () { onClose(); ctrl.onFollow!(); },
// //         color: ctrl.isFollowingHost ? const Color(0xFFE74C3C) : null,
// //       ));
// //     }
// //
// //     // Join Call (viewer)
// //     if (!ctrl.isHost && (ctrl.onJoinCall != null || ctrl.joinCallPending)) {
// //       add(_Btn(
// //         icon:   ctrl.joinCallPending ? Icons.hourglass_top : Icons.video_call,
// //         label:  ctrl.joinCallPending ? 'Pending…' : 'Join Call',
// //         onTap:  ctrl.joinCallPending
// //             ? () {}
// //             : () { onClose(); ctrl.onJoinCall?.call(); },
// //         color:  ctrl.joinCallPending
// //             ? const Color(0xFFFFD700)
// //             : const Color(0xFF27AE60),
// //         filled: ctrl.joinCallPending,
// //       ));
// //     }
// //
// //     // Voice FX — visible to anyone who can speak (host, seated, call participant)
// //     // if (ctrl.onVoiceChanger != null) {
// //     //   add(_Btn(
// //     //     icon:  Icons.mic_external_on_rounded,
// //     //     label: 'Voice FX',
// //     //     onTap: () { onClose(); ctrl.onVoiceChanger!(); },
// //     //     color: const Color(0xFF9B59B6),
// //     //   ));
// //     // }
// //
// //     if (ctrl.isHost) {
// //       // PK
// //       if (ctrl.onPk != null) {
// //         add(_Btn(
// //           icon:  Icons.sports_kabaddi,
// //           label: 'PK',
// //           onTap: () { onClose(); ctrl.onPk!(); },
// //           color: const Color(0xFFE74C3C),
// //         ));
// //       }
// //
// //       // Music
// //       if (ctrl.onMusic != null) {
// //         add(_Btn(
// //           icon:  Icons.music_note,
// //           label: 'Music',
// //           onTap: () { onClose(); ctrl.onMusic!(); },
// //           color: const Color(0xFF9B59B6),
// //         ));
// //       }
// //
// //       // Background
// //       if (ctrl.onBackground != null) {
// //         add(_Btn(
// //           icon:  Icons.wallpaper,
// //           label: 'BG',
// //           onTap: () { onClose(); ctrl.onBackground!(); },
// //           color: const Color(0xFF3498DB),
// //         ));
// //       }
// //
// //       if (ctrl.isVideoRoom && ctrl.onBeauty != null) {
// //         add(_Btn(
// //           icon:   Icons.auto_fix_high,
// //           label:  'Beauty',
// //           onTap:  () { onClose(); ctrl.onBeauty!(); },
// //           color:  ctrl.beautyEnabled ? const Color(0xFFFF6EC7) : null,
// //           filled: ctrl.beautyEnabled,
// //         ));
// //       }
// //
// //       // Camera off removed — host always broadcasts video
// //       // Only flip camera remains available
// //       if (ctrl.isVideoRoom) {
// //         add(_Btn(
// //           icon:  Icons.flip_camera_android_outlined,
// //           label: 'Flip',
// //           onTap: () { onClose(); ctrl.onSwitchCamera(); },
// //         ));
// //       }
// //     }
// //
// //     // Remove trailing spacer
// //     if (items.isNotEmpty && items.last is SizedBox) items.removeLast();
// //
// //     return Container(
// //       margin:  const EdgeInsets.only(bottom: 4),
// //       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
// //       decoration: BoxDecoration(
// //         color:        Colors.black.withOpacity(0.6),
// //         borderRadius: BorderRadius.circular(16),
// //       ),
// //       child: SingleChildScrollView(
// //         scrollDirection: Axis.horizontal,
// //         child: Row(
// //           mainAxisSize:     MainAxisSize.min,
// //           crossAxisAlignment: CrossAxisAlignment.end,
// //           children: items,
// //         ),
// //       ),
// //     );
// //   }
// // }
// //
// // // ── Button ────────────────────────────────────────────────────────────────────
// //
// // class _Btn extends StatelessWidget {
// //   final IconData     icon;
// //   final String       label;
// //   final VoidCallback onTap;
// //   final Color?       color;
// //   final bool         filled;
// //
// //   const _Btn({
// //     required this.icon,
// //     required this.label,
// //     required this.onTap,
// //     this.color,
// //     this.filled = false,
// //   });
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     final c = color ?? Colors.white;
// //     return GestureDetector(
// //       onTap: onTap,
// //       child: Column(
// //         mainAxisSize: MainAxisSize.min,
// //         children: [
// //           Container(
// //             width:  44,
// //             height: 44,
// //             decoration: BoxDecoration(
// //               color:  filled
// //                   ? c.withOpacity(0.2)
// //                   : Colors.black.withOpacity(0.4),
// //               shape:  BoxShape.circle,
// //               border: Border.all(
// //                 color: filled ? c.withOpacity(0.6) : Colors.white24,
// //               ),
// //             ),
// //             child: Icon(icon, color: c, size: 20),
// //           ),
// //           const SizedBox(height: 3),
// //           Text(label,
// //               style: TextStyle(
// //                 color:    c.withOpacity(0.8),
// //                 fontSize: 9,
// //               )),
// //         ],
// //       ),
// //     );
// //   }
// // }
// //
//
// import 'dart:ui';
// import 'package:flutter/material.dart';
//
// class LiveControls extends StatefulWidget {
//   final bool          isHost;
//   final bool          isMuted;
//   final bool          isCameraOff;
//   final bool          isVideoRoom;
//   final bool          beautyEnabled;
//   final VoidCallback  onChat;
//   final VoidCallback? onGift;
//   final VoidCallback? onMusic;
//   final VoidCallback? onBackground;
//   final VoidCallback  onShare;
//   final VoidCallback  onToggleMute;
//   final VoidCallback  onToggleCamera;
//   final VoidCallback  onSwitchCamera;
//   final VoidCallback? onBeauty;
//   final VoidCallback? onVoiceChanger;
//   final VoidCallback? onEnd;
//   final VoidCallback? onPk;
//   final VoidCallback? onFollow;
//   final bool          isFollowingHost;
//   final VoidCallback? onJoinCall;
//   final VoidCallback? onLeaveCall;
//   final bool          joinCallPending;
//   final VoidCallback? onGames;
//   final VoidCallback? onToggleChat;
//   final bool          chatVisible;
//   final VoidCallback? onScreenShare;
//   final bool          isScreenSharing;
//   final VoidCallback? onRandomPkToggle;
//   final bool          isRandomPkEnabled;
//   final VoidCallback? onEmoji;
//   final bool          iAmOnSeat;
//
//   // ── Feature callbacks ───────────────────────────────────────────────────
//   final VoidCallback? onMuteAllAudio;       // 1. Mute all audio locally (anyone)
//   final VoidCallback? onMuteCoHost;         // 2. Mute specific co-host (host only, audio board)
//   final bool          isLocallyMuted;       // 1. Track local mute state
//   final VoidCallback? onAutoJoinToggle;     // 3. Auto seat join toggle (host, audio board)
//   final bool          autoJoinEnabled;      // 3. Auto join state
//   final VoidCallback? onIncreaseSeatCount;  // 4. Increase seat count (host, audio board)
//   final int           seatCount;            // 4. Current seat count
//   final bool          isAudioBoard;         // used for audio board specific features
//
//   const LiveControls({
//     super.key,
//     required this.isHost,
//     required this.isMuted,
//     required this.isCameraOff,
//     required this.isVideoRoom,
//     required this.beautyEnabled,
//     required this.onChat,
//     this.onGift,
//     this.onMusic,
//     this.onBackground,
//     required this.onShare,
//     required this.onToggleMute,
//     required this.onToggleCamera,
//     required this.onSwitchCamera,
//     this.onBeauty,
//     this.onVoiceChanger,
//     this.onEnd,
//     this.onPk,
//     this.onFollow,
//     this.isFollowingHost = false,
//     this.onJoinCall,
//     this.onLeaveCall,
//     this.joinCallPending = false,
//     this.onGames,
//     this.onToggleChat,
//     this.chatVisible = true,
//     this.onScreenShare,
//     this.isScreenSharing = false,
//     this.onRandomPkToggle,
//     this.isRandomPkEnabled = false,
//     this.onEmoji,
//     this.iAmOnSeat          = false,
//     this.onMuteAllAudio,
//     this.onMuteCoHost,
//     this.isLocallyMuted     = false,
//     this.onAutoJoinToggle,
//     this.autoJoinEnabled    = false,
//     this.onIncreaseSeatCount,
//     this.seatCount          = 8,
//     this.isAudioBoard       = false,
//   });
//
//   @override
//   State<LiveControls> createState() => _LiveControlsState();
// }
//
// class _LiveControlsState extends State<LiveControls>
//     with SingleTickerProviderStateMixin {
//   bool _expanded = false;
//   late AnimationController _animCtrl;
//   late Animation<double>   _fadeAnim;
//   late Animation<Offset>   _slideAnim;
//
//   @override
//   void initState() {
//     super.initState();
//     _animCtrl = AnimationController(
//       vsync:    this,
//       duration: const Duration(milliseconds: 250),
//     );
//     _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
//     _slideAnim = Tween<Offset>(
//       begin: const Offset(0, 0.15),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
//   }
//
//   @override
//   void dispose() {
//     _animCtrl.dispose();
//     super.dispose();
//   }
//
//   void _toggle() {
//     setState(() => _expanded = !_expanded);
//     if (_expanded) {
//       _animCtrl.forward();
//     } else {
//       _animCtrl.reverse();
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: EdgeInsets.fromLTRB(
//         16, 12, 16,
//         MediaQuery.of(context).padding.bottom + 12,
//       ),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.bottomCenter,
//           end: Alignment.topCenter,
//           colors: [
//             Colors.black.withOpacity(0.85),
//             Colors.black.withOpacity(0.3),
//             Colors.transparent,
//           ],
//           stops: const [0.0, 0.6, 1.0],
//         ),
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           // Expanded tray above main row
//           if (_expanded)
//             SlideTransition(
//               position: _slideAnim,
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: _ExpandedTray(
//                   ctrl:    widget,
//                   onClose: _toggle,
//                 ),
//               ),
//             ),
//
//           const SizedBox(height: 10),
//
//           // Main bottom row — always visible
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.end,
//             children: [
//               // Mute — always visible
//               _Btn(
//                 icon:   widget.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
//                 label:  widget.isMuted ? 'Unmute' : 'Mute',
//                 onTap:  widget.onToggleMute,
//                 color:  widget.isMuted ? const Color(0xFFFF4757) : Colors.white,
//                 filled: widget.isMuted,
//               ),
//               const SizedBox(width: 10),
//
//               // Emoji Button (Seat participants + host) - moved to main bar
//               if (widget.onEmoji != null && widget.iAmOnSeat) ...[
//                 _EmojiBtn(
//                   emoji: '🥳',
//                   label: 'Emoji',
//                   onTap: widget.onEmoji!,
//                   gradientColors: const [Color(0xFFFF9F43), Color(0xFFFF5252)],
//                 ),
//                 const SizedBox(width: 10),
//               ],
//
//               // // Gift — always visible for viewers
//
//               if (widget.onGift != null) ...[
//                 _EmojiBtn(
//                   emoji: '🎁', // অথবা Icons.card_giftcard_rounded পছন্দ হলে custom _GradientBtn বানিয়ে ব্যবহার করা যাবে
//                   label: 'Gift',
//                   onTap: widget.onGift!,
//                   gradientColors: const [Color(0xFFFFD700), Color(0xFFFF8800)],
//                 ),
//                 const SizedBox(width: 10),
//               ],
//
//               // Games — always visible
//
//               _EmojiBtn(
//                 emoji: '🎮',
//                 label: 'Games',
//                 onTap: widget.onGames ?? () {},
//                 gradientColors: const [Color(0xFFB534FF), Color(0xFF6B11FF)],
//               ),
//
//
//
//               const Spacer(),
//
//               // // End (host) — always visible
//               // if (widget.isHost && widget.onEnd != null) ...[
//               //   _Btn(
//               //     icon:   Icons.power_settings_new_rounded,
//               //     label:  'End',
//               //     onTap:  widget.onEnd!,
//               //     color:  const Color(0xFFFF4757),
//               //     filled: true,
//               //     glowColor: const Color(0xFFFF4757).withOpacity(0.5),
//               //   ),
//               //   const SizedBox(width: 10),
//               // ],
//
//               // Leave call (viewer in call) — always visible
//               if (!widget.isHost && widget.onLeaveCall != null) ...[
//                 _Btn(
//                   icon:   Icons.call_end_rounded,
//                   label:  'Leave',
//                   onTap:  widget.onLeaveCall!,
//                   color:  const Color(0xFFFF4757),
//                   filled: true,
//                 ),
//                 const SizedBox(width: 10),
//               ],
//
//
//
//               // More / Less toggle
//               _Btn(
//                 icon:   _expanded ? Icons.keyboard_arrow_down_rounded : Icons.grid_view_rounded,
//                 label:  _expanded ? 'Less' : 'More',
//                 onTap:  _toggle,
//                 color:  _expanded ? Colors.white : const Color(0xFF00D2D3),
//                 filled: _expanded,
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ── Expanded tray ─────────────────────────────────────────────────────────────
//
// class _ExpandedTray extends StatelessWidget {
//   final LiveControls ctrl;
//   final VoidCallback onClose;
//
//   const _ExpandedTray({required this.ctrl, required this.onClose});
//
//   @override
//   Widget build(BuildContext context) {
//     final items = <Widget>[];
//
//     void add(Widget w) {
//       items.add(w);
//       items.add(const SizedBox(width: 12));
//     }
//
//     // YouTube video (audio board host only)
//     if (ctrl.onScreenShare != null) {
//       add(_Btn(
//         icon:   ctrl.isScreenSharing ? Icons.stop_screen_share_rounded : Icons.screen_share_rounded,
//         label:  ctrl.isScreenSharing ? 'Stop Video' : 'Play Video',
//         onTap:  () { onClose(); ctrl.onScreenShare!(); },
//         color:  ctrl.isScreenSharing ? const Color(0xFFFF4757) : const Color(0xFF546DE5),
//         filled: ctrl.isScreenSharing,
//       ));
//     }
//
//     // Hide / Show chat
//     add(_Btn(
//       icon:  ctrl.chatVisible ? Icons.chat_rounded : Icons.mark_chat_read_rounded,
//       label: ctrl.chatVisible ? 'Hide Chat' : 'Show Chat',
//       onTap: () { onClose(); ctrl.onToggleChat?.call(); },
//       color: ctrl.chatVisible ? Colors.white : Colors.white38,
//     ));
//
//     // // Emoji-based Chat Button - moved to expanded tray
//     // add(_EmojiBtn(
//     //   emoji: '💬',
//     //   label: 'Chat',
//     //   onTap: () { onClose(); ctrl.onChat(); },
//     //   gradientColors: const [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
//     // ));
//
//     // Random PK toggle (host only)
//     if (ctrl.onRandomPkToggle != null) {
//       add(_Btn(
//         icon:   ctrl.isRandomPkEnabled
//             ? Icons.sports_kabaddi_rounded
//             : Icons.sports_kabaddi_outlined,
//         label:  ctrl.isRandomPkEnabled ? 'Stop Search' : 'Random PK',
//         onTap:  () { onClose(); ctrl.onRandomPkToggle!(); },
//         color:  ctrl.isRandomPkEnabled
//             ? const Color(0xFFFF4757)
//             : const Color(0xFF8E44AD),
//         filled: ctrl.isRandomPkEnabled,
//       ));
//     }
//
//     // ── Feature 1: Mute all audio locally (anyone) ─────────────────────────
//     add(_Btn(
//       icon:   ctrl.isLocallyMuted
//           ? Icons.volume_off_rounded
//           : Icons.volume_up_rounded,
//       label:  ctrl.isLocallyMuted ? 'Unmute All' : 'Mute All',
//       onTap:  () { onClose(); ctrl.onMuteAllAudio?.call(); },
//       color:  ctrl.isLocallyMuted ? const Color(0xFFFF4757) : null,
//       filled: ctrl.isLocallyMuted,
//     ));
//
//     // ── Feature 2: Mute specific co-host (host only, audio board) ──────────
//     if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onMuteCoHost != null) {
//       add(_Btn(
//         icon:  Icons.speaker_notes_off_rounded,
//         label: 'Mute Co-Host',
//         onTap: () { onClose(); ctrl.onMuteCoHost!(); },
//         color: const Color(0xFFFF4757),
//       ));
//     }
//
//     // ── Feature 3: Auto seat join toggle (host, audio board only) ──────────
//     if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onAutoJoinToggle != null) {
//       add(_Btn(
//         icon:   ctrl.autoJoinEnabled
//             ? Icons.sensor_door_rounded
//             : Icons.door_sliding_outlined,
//         label:  ctrl.autoJoinEnabled ? 'Auto ON' : 'Auto Join',
//         onTap:  () { onClose(); ctrl.onAutoJoinToggle!(); },
//         color:  ctrl.autoJoinEnabled ? const Color(0xFF1DD1A1) : null,
//         filled: ctrl.autoJoinEnabled,
//       ));
//     }
//
//     // ── Feature 4: Increase seat count (host, audio board only) ────────────
//     if (ctrl.isHost && ctrl.isAudioBoard && ctrl.onIncreaseSeatCount != null) {
//       add(_Btn(
//         icon:  Icons.group_add_rounded,
//         label: 'Seats: ${ctrl.seatCount}',
//         onTap: () { onClose(); ctrl.onIncreaseSeatCount!(); },
//         color: const Color(0xFF5F27CD),
//       ));
//     }
//
//     // Share
//     add(_Btn(
//       icon:  Icons.share_rounded,
//       label: 'Share',
//       onTap: () { onClose(); ctrl.onShare(); },
//       color: const Color(0xFF48DBFB),
//     ));
//
//     // Follow (viewer)
//     if (!ctrl.isHost && ctrl.onFollow != null) {
//       add(_Btn(
//         icon:  ctrl.isFollowingHost ? Icons.favorite_rounded : Icons.favorite_border_rounded,
//         label: ctrl.isFollowingHost ? 'Following' : 'Follow',
//         onTap: () { onClose(); ctrl.onFollow!(); },
//         color: ctrl.isFollowingHost ? const Color(0xFFFF4757) : const Color(0xFFFF6B6B),
//       ));
//     }
//
//     // Join Call (viewer)
//     if (!ctrl.isHost && (ctrl.onJoinCall != null || ctrl.joinCallPending)) {
//       add(_Btn(
//         icon:   ctrl.joinCallPending ? Icons.hourglass_top_rounded : Icons.video_call_rounded,
//         label:  ctrl.joinCallPending ? 'Pending…' : 'Join Call',
//         onTap:  ctrl.joinCallPending
//             ? () {}
//             : () { onClose(); ctrl.onJoinCall?.call(); },
//         color:  ctrl.joinCallPending
//             ? const Color(0xFFFECA57)
//             : const Color(0xFF1DD1A1),
//         filled: ctrl.joinCallPending,
//       ));
//     }
//
//     // Voice FX — visible to anyone who can speak
//     // if (ctrl.onVoiceChanger != null) {
//     //   add(_Btn(
//     //     icon:  Icons.graphic_eq_rounded,
//     //     label: 'Voice FX',
//     //     onTap: () { onClose(); ctrl.onVoiceChanger!(); },
//     //     color: const Color(0xFF9AEC35),
//     //   ));
//     // }
//
//     if (ctrl.isHost) {
//       // PK
//       if (ctrl.onPk != null) {
//         add(_Btn(
//           icon:  Icons.flash_on_rounded,
//           label: 'PK',
//           onTap: () { onClose(); ctrl.onPk!(); },
//           color: const Color(0xFFFF9F43),
//         ));
//       }
//
//       // Music
//       if (ctrl.onMusic != null) {
//         add(_Btn(
//           icon:  Icons.music_note_rounded,
//           label: 'Music',
//           onTap: () { onClose(); ctrl.onMusic!(); },
//           color: const Color(0xFF546DE5),
//         ));
//       }
//
//       // Background
//       if (ctrl.onBackground != null) {
//         add(_Btn(
//           icon:  Icons.image_rounded,
//           label: 'BG',
//           onTap: () { onClose(); ctrl.onBackground!(); },
//           color: const Color(0xFF00D2D3),
//         ));
//       }
//
//       if (ctrl.isVideoRoom && ctrl.onBeauty != null) {
//         add(_Btn(
//           icon:   Icons.auto_awesome_rounded,
//           label:  'Beauty',
//           onTap:  () { onClose(); ctrl.onBeauty!(); },
//           color:  ctrl.beautyEnabled ? const Color(0xFFFF6EC7) : Colors.white,
//           filled: ctrl.beautyEnabled,
//           glowColor: ctrl.beautyEnabled ? const Color(0xFFFF6EC7).withOpacity(0.5) : null,
//         ));
//       }
//
//       if (ctrl.isVideoRoom) {
//         add(_Btn(
//           icon:  Icons.cameraswitch_rounded,
//           label: 'Flip',
//           onTap: () { onClose(); ctrl.onSwitchCamera(); },
//         ));
//       }
//     }
//
//     if (items.isNotEmpty && items.last is SizedBox) items.removeLast();
//
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(24),
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
//         child: Container(
//           margin:  const EdgeInsets.only(bottom: 6),
//           padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
//           decoration: BoxDecoration(
//             color:        Colors.white.withOpacity(0.08),
//             borderRadius: BorderRadius.circular(24),
//             border:       Border.all(color: Colors.white.withOpacity(0.15)),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.25),
//                 blurRadius: 16,
//                 spreadRadius: 2,
//               ),
//             ],
//           ),
//           child: SingleChildScrollView(
//             scrollDirection: Axis.horizontal,
//             physics: const BouncingScrollPhysics(),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               crossAxisAlignment: CrossAxisAlignment.end,
//               children: items,
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Button (Standard Glass Action Button) ────────────────────────────────────
//
// class _Btn extends StatelessWidget {
//   final IconData     icon;
//   final String       label;
//   final VoidCallback onTap;
//   final Color?       color;
//   final Color?       glowColor;
//   final bool         filled;
//
//   const _Btn({
//     required this.icon,
//     required this.label,
//     required this.onTap,
//     this.color,
//     this.glowColor,
//     this.filled = false,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final c = color ?? Colors.white;
//     return GestureDetector(
//       onTap: onTap,
//       behavior: HitTestBehavior.opaque,
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             width:  48,
//             height: 48,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: filled
//                   ? c.withOpacity(0.25)
//                   : Colors.black.withOpacity(0.35),
//               border: Border.all(
//                 color: filled ? c.withOpacity(0.8) : Colors.white.withOpacity(0.18),
//                 width: 1.2,
//               ),
//               boxShadow: [
//                 if (glowColor != null)
//                   BoxShadow(
//                     color: glowColor!,
//                     blurRadius: 10,
//                     spreadRadius: 1,
//                   ),
//                 BoxShadow(
//                   color: Colors.black.withOpacity(0.2),
//                   blurRadius: 6,
//                   offset: const Offset(0, 3),
//                 ),
//               ],
//             ),
//             child: Icon(icon, color: c, size: 22),
//           ),
//           const SizedBox(height: 5),
//           Text(
//             label,
//             style: TextStyle(
//               color: c.withOpacity(0.9),
//               fontSize: 10,
//               fontWeight: FontWeight.w500,
//               letterSpacing: 0.2,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ── Custom Emoji Action Button ───────────────────────────────────────────────
//
// class _EmojiBtn extends StatelessWidget {
//   final String            emoji;
//   final String            label;
//   final VoidCallback      onTap;
//   final List<Color>?      gradientColors;
//
//   const _EmojiBtn({
//     required this.emoji,
//     required this.label,
//     required this.onTap,
//     this.gradientColors,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final colors = gradientColors ?? [
//       const Color(0xFF00C6FF),
//       const Color(0xFF0072FF),
//     ];
//
//     return GestureDetector(
//       onTap: onTap,
//       behavior: HitTestBehavior.opaque,
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             width:  48,
//             height: 48,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: colors,
//               ),
//               border: Border.all(
//                 color: Colors.white.withOpacity(0.3),
//                 width: 1.2,
//               ),
//               boxShadow: [
//                 BoxShadow(
//                   color: colors.first.withOpacity(0.4),
//                   blurRadius: 10,
//                   spreadRadius: 1,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             alignment: Alignment.center,
//             child: Text(
//               emoji,
//               style: const TextStyle(fontSize: 22),
//             ),
//           ),
//           const SizedBox(height: 5),
//           Text(
//             label,
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 10,
//               fontWeight: FontWeight.w600,
//               letterSpacing: 0.2,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
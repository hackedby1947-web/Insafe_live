import 'package:flutter/material.dart';
import '../../../core/widgets/diamond_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:marquee/marquee.dart';

import '../../../core/models/room_seat.dart';
import '../../../core/widgets/framed_avatar.dart';
import '../../profile/widgets/short_profile_sheet.dart';
import 'animated_emoji.dart';
import '../bloc/live_room_bloc.dart';

// ── Emoji panel options ───────────────────────────────────────────────────────

// Emoji list — index is sent over WS, emoji rendered locally from this array
// Both sender and receiver must have same list (enforced via force update)
// Built from the animated emoji set (animated_emoji.dart) — same first 16.
final List<String> kSeatEmojis = kSeatEmojiSet.map((e) => e.char).toList();

/// Audio party seat board — host on top, up to 16 seats in rows of 4.
///
/// 16 seats = 4 rows. On small phones that would cover the chat, so the
/// whole board is kept within ~52% of the screen height and shrinks
/// proportionally ONLY when it doesn't fit (2/4/8/12 seats look unchanged).
class AudioSeatBoard extends StatelessWidget {
  final List<RoomSeat>        seats;
  final String                currentUserId;
  final bool                  isHost;
  final Map<String, dynamic>? host;
  final ValueChanged<int>     onSeatTap;
  final bool                  isHostSpeaking;
  final Map<int, String>      seatEmojis;
  final Map<String, int>      seatGiftTotals; // per-user gift totals this session
  final String?               roomAdminId;   // assigned room admin user_id
  // audio_board_v3
  final Set<String>           adminIds;      // all admins of this live
  final Map<String, String>   serverMuted;   // user id → 'host' | 'admin'
  final bool                  canModerate;   // I am host or admin
  final void Function(String userId, String? name)? onUserTap;

  static const int    _cols        = 4;
  static const int    _maxSeats    = 16;
  static const double _tileWidth   = 64; // seat column width (avatar 56 + badges)
  static const double _maxHeightPc = 0.52;

  const AudioSeatBoard({
    super.key,
    required this.seats,
    required this.currentUserId,
    required this.isHost,
    required this.onSeatTap,
    required this.isHostSpeaking,
    required this.seatEmojis,
    this.host,
    this.seatGiftTotals = const {},
    this.roomAdminId,
    this.adminIds    = const {},
    this.serverMuted = const {},
    this.canModerate = false,
    this.onUserTap,
  });

  @override
  Widget build(BuildContext context) {
    // Never draw more than 16 seats, even if the server sends more
    final visible = seats.length > _maxSeats ? seats.sublist(0, _maxSeats) : seats;
    final rows    = (visible.length / _cols).ceil();

    final hostAvatar = host?['avatar_url']   as String?;
    final hostFrame  = host?['frame_url']    as String?;
    final hostName   = host?['display_name'] as String?
        ?? host?['username']     as String? ?? 'Host';

    final screen = MediaQuery.of(context).size;
    AnimatedEmoji.precacheAll(); // once per app run (static guard)

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screen.height * _maxHeightPc),
        child: FittedBox(
          fit:       BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: screen.width - 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Host position ───────────────────────────────────────
                _HostTile(
                  hostId:      host?['id']?.toString(),
                  avatarUrl:   hostAvatar,
                  frameUrl:    hostFrame,
                  displayName: hostName,
                  isSpeaking:  isHostSpeaking,
                  emoji:       seatEmojis[-1], // -1 = host slot
                ),
                const SizedBox(height: 16),

                // ── Seat grid ───────────────────────────────────────────
                for (int r = 0; r < rows; r++)
                  Padding(
                    padding: EdgeInsets.only(bottom: rows > 3 ? 8 : 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (int c = 0; c < _cols; c++)
                          if (r * _cols + c < visible.length)
                            _buildSeat(context, visible[r * _cols + c])
                          else
                            const SizedBox(width: _tileWidth),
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

  Widget _buildSeat(BuildContext context, RoomSeat seat) {
    // FIX: use the seat's own index (not its position in the list) for taps,
    // emojis and host actions — they stay correct even if the list order changes.
    return SizedBox(
      width: _tileWidth,
      child: _SeatTile(
        key:           ValueKey('seat_${seat.index}'),
        seat:          seat,
        currentUserId: currentUserId,
        isHost:        isHost,
        emoji:         seatEmojis[seat.index],
        giftTotal:     seatGiftTotals[seat.userId ?? ''] ?? 0,
        isAdminSeat:   seat.userId != null &&
            ((roomAdminId != null && seat.userId == roomAdminId) || adminIds.contains(seat.userId)),
        onTap:         () => onSeatTap(seat.index),
        onHostAction:  isHost ? (action) => _onHostAction(context, action, seat) : null,
        // audio_board_v3
        mutedBy:       seat.userId == null ? null : serverMuted[seat.userId],
        onUserTap:     (canModerate && onUserTap != null)
            ? () => onUserTap!(seat.userId!, seat.username)
            : null,
      ),
    );
  }

  void _onHostAction(BuildContext context, _HostAction action, RoomSeat seat) {
    final bloc = context.read<LiveRoomBloc>();
    switch (action) {
      case _HostAction.lock:    bloc.add(LockSeatEvent(seat.index, true));
      case _HostAction.unlock:  bloc.add(LockSeatEvent(seat.index, false));
      case _HostAction.deboard: bloc.add(DeboardSeatEvent(seat.index));
      case _HostAction.assignAdmin:
        if (seat.userId != null) {
          bloc.add(AssignRoomAdminEvent(userId: seat.userId!, grant: true));
        }
      case _HostAction.revokeAdmin:
        if (seat.userId != null) {
          bloc.add(AssignRoomAdminEvent(userId: seat.userId!, grant: false));
        }
      case _HostAction.kick:
        if (seat.userId != null) bloc.add(KickFromRoomEvent(seat.userId!));
      case _HostAction.ban:
        if (seat.userId != null) bloc.add(BanFromRoomEvent(seat.userId!));
    }
  }
}

enum _HostAction { lock, unlock, deboard, kick, ban, assignAdmin, revokeAdmin }

// ── Host tile ─────────────────────────────────────────────────────────────────

class _HostTile extends StatelessWidget {
  final String? hostId;
  final String? avatarUrl;
  final String? frameUrl;
  final String  displayName;
  final bool    isSpeaking;
  final String? emoji;

  const _HostTile({
    this.hostId,
    required this.avatarUrl,
    this.frameUrl,
    required this.displayName,
    required this.isSpeaking,
    this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    // Tap the host → host's short profile
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: (hostId != null && hostId!.isNotEmpty)
          ? () => ShortProfileSheet.show(context, hostId!)
          : null,
      child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          // FIX: was clipped → host equalizer bars and floating emoji (drawn
          // above the avatar) were cut off / invisible.
          clipBehavior: Clip.none,
          children: [
            // Glow ring
            Container(
              width: 80, height: 80,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  Color(0x44FFD700),
                  Colors.transparent,
                ]),
              ),
            ),
            // Speaking pulse ring
            if (isSpeaking)
              const Positioned.fill(child: _SpeakingRing(color: Color(0xFFFFD700))),

            FramedAvatar(
              key: ValueKey('host_avatar_${avatarUrl}_$frameUrl'),
              avatarUrl: avatarUrl,
              frameUrl:  frameUrl,
              size:      72,
            ),

            // Crown badge
            const Positioned(
              top: 0, right: 0,
              child: Text('👑', style: TextStyle(fontSize: 16)),
            ),

            // Speaking equalizer bars above avatar
            if (isSpeaking)
              const Positioned(
                top: -18, left: 0, right: 0,
                child: Center(child: _EqualizerBars()),
              ),

            // Floating emoji
            if (emoji != null)
              Positioned.fill(
                child: OverflowBox(
                  maxHeight: 200,
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 80),
                    child: _FloatingEmoji(key: ValueKey('host_emoji_$emoji'), emoji: emoji!),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        _MarqueeName(
          text:       displayName,
          color:      isSpeaking
              ? const Color(0xFF27AE60)
              : const Color(0xFFFFD700),
          fontSize:   12,
          fontWeight: FontWeight.bold,
          width:      64,
        ),
        const Text('Host', style: TextStyle(color: Colors.white38, fontSize: 9)),
      ],
      ),
    );
  }
}

// ── Seat tile ─────────────────────────────────────────────────────────────────

class _SeatTile extends StatelessWidget {
  final RoomSeat                   seat;
  final String                     currentUserId;
  final bool                       isHost;
  final VoidCallback               onTap;
  final String?                    emoji;
  final ValueChanged<_HostAction>? onHostAction;
  final int                        giftTotal;   // coins received in this room session
  final bool                       isAdminSeat; // true if this seat user is room admin
  final String?                    mutedBy;     // audio_board_v3: 'host' | 'admin'
  final VoidCallback?              onUserTap;   // audio_board_v3: host/admin user sheet

  const _SeatTile({
    super.key,
    required this.seat,
    required this.currentUserId,
    required this.isHost,
    required this.onTap,
    this.emoji,
    this.onHostAction,
    this.giftTotal   = 0,
    this.isAdminSeat = false,
    this.mutedBy,
    this.onUserTap,
  });

  @override
  Widget build(BuildContext context) {
    final isMe       = seat.userId == currentUserId;
    final isOccupied = seat.userId != null;
    final isTalking  = isOccupied && seat.isSpeaking && !seat.isMuted && mutedBy == null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque, // whole tile (avatar + name) is tappable
      onTap: () {
        // audio_board_v3: host / admin tapping someone on a seat → actions
        if (isOccupied && !isMe && onUserTap != null) {
          onUserTap!();
        } else if (isHost && onHostAction != null) {
          _showHostMenu(context);
        } else if (isOccupied && !isMe) {
          // FIX: tapping someone on a seat did nothing for viewers
          ShortProfileSheet.show(context, seat.userId!);
        } else {
          onTap(); // empty seat → request it, my seat → leave it
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment:    Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Speaking pulse ring
              if (isTalking)
                const Positioned.fill(child: _PulseRing()),

              // Avatar with frame / empty / locked seat
              if (isOccupied)
                FramedAvatar(
                  key: ValueKey('seat_avatar_${seat.index}_${seat.userId}_${seat.frameUrl}'),
                  avatarUrl: seat.avatarUrl,
                  frameUrl:  seat.frameUrl,
                  size:      56,
                )
              else if (seat.isLocked)
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF2D1B4E).withOpacity(0.6),
                    border: Border.all(color: Colors.white24, width: 1),
                  ),
                  child: const Icon(Icons.lock, color: Colors.white24, size: 22),
                )
              else
                ClipOval(
                  child: Image.asset(
                    'assets/images/seat_throne.png',
                    width: 56, height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF2D1B4E).withOpacity(0.6),
                        border: Border.all(
                          color: const Color(0xFF6C3483).withOpacity(0.5),
                          width: 1,
                        ),
                      ),
                      child: const Icon(Icons.add, color: Color(0xFF9B59B6), size: 22),
                    ),
                  ),
                ),

              // audio_board_v3: muted by host/admin (orange, bottom-left —
              // different from the user's own red mic-off icon)
              if (isOccupied && mutedBy != null)
                Positioned(
                  bottom: 0, left: 0,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                        color: Color(0xFFFF9F43), shape: BoxShape.circle),
                    child: const Icon(Icons.gavel_rounded, size: 10, color: Colors.white),
                  ),
                ),

              // Mic muted
              if (isOccupied && seat.isMuted)
                Positioned(
                  bottom: 0, right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                        color: Color(0xFFE74C3C), shape: BoxShape.circle),
                    child: const Icon(Icons.mic_off, size: 10, color: Colors.white),
                  ),
                ),

              // Room admin badge
              // FIX: moved to top-RIGHT — the gift badge sits top-left and
              // completely covered the admin shield before.
              if (isAdminSeat)
                Positioned(
                  top: 0, right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                        color: Color(0xFF9B59B6), shape: BoxShape.circle),
                    child: const Icon(Icons.shield, size: 10, color: Colors.white),
                  ),
                ),

              // Equalizer above avatar
              if (isTalking)
                const Positioned(
                  top: -18, left: 0, right: 0,
                  child: Center(child: _EqualizerBars()),
                ),

              // Floating emoji — rendered outside clipping bounds
              if (emoji != null)
                Positioned.fill(
                  child: OverflowBox(
                    maxHeight: 200,
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 80),
                      // key → a DIFFERENT emoji restarts the animation
                      child: _FloatingEmoji(
                        key:   ValueKey('seat_emoji_${seat.index}_$emoji'),
                        emoji: emoji!,
                      ),
                    ),
                  ),
                ),

              // Gift badge — top-left corner of the avatar/frame
              if (isOccupied && seat.giftCoins > 0)
                Positioned(
                  top:  -6,
                  left: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color:        Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.6)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const DiamondIcon(size: 12),
                      const SizedBox(width: 4),
                      Text(_fmtCoins(seat.giftCoins),
                          style: const TextStyle(fontSize: 9, color: Color(0xFFB9F2FF))),
                    ]),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 4),
          SizedBox(
            width: 60,
            child: Text(
              seat.username ?? (seat.isLocked ? 'Locked' : 'Seat ${seat.index + 1}'),
              textAlign: TextAlign.center,
              maxLines:  1,
              overflow:  TextOverflow.ellipsis,
              style: TextStyle(
                color: isMe ? const Color(0xFFFFD700) : Colors.white70,
                fontSize:   10,
                fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          // audio_board_v3: "Admin" badge text and "Muted by host/admin"
          if (isOccupied && (mutedBy != null || isAdminSeat))
            SizedBox(
              width: 60,
              child: Text(
                mutedBy != null
                    ? (mutedBy == 'admin' ? 'Muted by admin' : 'Muted by host')
                    : 'Admin',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: mutedBy != null ? const Color(0xFFFF9F43) : const Color(0xFFB37FEB),
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showHostMenu(BuildContext context) {
    final isOccupied = seat.userId != null;
    showModalBottomSheet(
      context:         context,
      backgroundColor: const Color(0xFF1A0A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (sheetCtx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              isOccupied ? 'Seat ${seat.index + 1} — ${seat.username ?? ''}' : 'Seat ${seat.index + 1}',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ),
          if (!isOccupied && !seat.isLocked)
            _MenuItem(icon: Icons.lock_outline, color: Colors.orange,
                label: 'Lock seat', onTap: () => _act(sheetCtx, _HostAction.lock)),
          if (!isOccupied && seat.isLocked)
            _MenuItem(icon: Icons.lock_open, color: Colors.green,
                label: 'Unlock seat', onTap: () => _act(sheetCtx, _HostAction.unlock)),
          if (isOccupied) ...[
            _MenuItem(icon: Icons.person_outline, color: Colors.white,
                label: 'View profile', onTap: () {
                  final parent = Navigator.of(sheetCtx).context;
                  Navigator.of(sheetCtx).pop();
                  ShortProfileSheet.show(parent, seat.userId!);
                }),
            _MenuItem(icon: Icons.logout, color: Colors.orange,
                label: 'Remove from seat', onTap: () => _act(sheetCtx, _HostAction.deboard)),
            _MenuItem(icon: Icons.close, color: const Color(0xFFE74C3C),
                label: 'Kick from room', onTap: () => _act(sheetCtx, _HostAction.kick)),
            _MenuItem(icon: Icons.block, color: Colors.red.shade900,
                label: 'Ban from room', onTap: () => _act(sheetCtx, _HostAction.ban)),
            // Room admin controls (only for main host)
            if (!isAdminSeat)
              _MenuItem(icon: Icons.admin_panel_settings,
                  color: const Color(0xFF9B59B6),
                  label: 'Make Room Admin',
                  onTap: () => _act(sheetCtx, _HostAction.assignAdmin)),
            if (isAdminSeat)
              _MenuItem(icon: Icons.remove_moderator,
                  color: Colors.white54,
                  label: 'Revoke Admin',
                  onTap: () => _act(sheetCtx, _HostAction.revokeAdmin)),
          ],
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  // FIX: close the SHEET's own context (not the tile's), then run the action
  void _act(BuildContext sheetCtx, _HostAction action) {
    Navigator.of(sheetCtx).pop();
    onHostAction?.call(action);
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon; final Color color; final String label; final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.color, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: color, size: 22),
    title:   Text(label, style: TextStyle(color: color, fontSize: 14)),
    onTap:   onTap,
  );
}

// ── Floating emoji animation ─────────────────────────────────────────────────

class _FloatingEmoji extends StatefulWidget {
  final String emoji;
  const _FloatingEmoji({super.key, required this.emoji});
  @override
  State<_FloatingEmoji> createState() => _FloatingEmojiState();
}

class _FloatingEmojiState extends State<_FloatingEmoji>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 2000),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant _FloatingEmoji old) {
    super.didUpdateWidget(old);
    // Same widget reused with a new emoji → play again
    if (old.emoji != widget.emoji) _ctrl.forward(from: 0);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t       = _ctrl.value;
        final opacity = (t < 0.7 ? 1.0 : 1.0 - (t - 0.7) / 0.3).clamp(0.0, 1.0);
        final scale   = (t < 0.15
            ? (t / 0.15) * 1.2
            : t < 0.25
            ? 1.2 - (t - 0.15) / 0.1 * 0.2
            : 1.0).clamp(0.0, 2.0);
        return Transform.translate(
          offset: Offset(0, -50.0 * t),
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              // Animated (Noto) emoji, plays once while floating up
              child: AnimatedEmoji(widget.emoji, size: 40, repeat: false),
            ),
          ),
        );
      },
    );
  }
}

// ── Speaking ring (host) ──────────────────────────────────────────────────────

class _SpeakingRing extends StatefulWidget {
  final Color color;
  const _SpeakingRing({required this.color});
  @override
  State<_SpeakingRing> createState() => _SpeakingRingState();
}

class _SpeakingRingState extends State<_SpeakingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.15)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _scale,
    builder: (_, __) => Transform.scale(
      scale: _scale.value,
      child: Container(
        decoration: BoxDecoration(
          shape:  BoxShape.circle,
          border: Border.all(color: widget.color.withOpacity(0.7), width: 2.5),
        ),
      ),
    ),
  );
}

// ── Pulse ring (seat) ─────────────────────────────────────────────────────────

class _PulseRing extends StatefulWidget {
  const _PulseRing();
  @override State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.12)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _scale,
    builder: (_, __) => Transform.scale(
      scale: _scale.value,
      child: Container(
        decoration: BoxDecoration(
          shape:  BoxShape.circle,
          border: Border.all(color: const Color(0xFF27AE60).withOpacity(0.7), width: 2.5),
        ),
      ),
    ),
  );
}

// ── Equalizer bars ────────────────────────────────────────────────────────────

class _EqualizerBars extends StatefulWidget {
  const _EqualizerBars();
  @override State<_EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<_EqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  static const _speeds  = [0.6, 1.0, 0.75, 0.9, 0.65];
  static const _offsets = [0.0, 0.3, 0.6, 0.15, 0.45];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => SizedBox(
      width: 28, height: 14,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(5, (i) {
          final phase  = (_ctrl.value * _speeds[i] + _offsets[i]) % 1.0;
          final x      = phase * 2 - 1;
          final height = 4.0 + 10.0 * (0.5 + 0.5 * (x * (1.0 - x * x / 3.0)));
          return Container(
            width: 3, height: height,
            decoration: BoxDecoration(
              color:        const Color(0xFF27AE60),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    ),
  );
}

// ── Marquee name widget ───────────────────────────────────────────────────────
// Shows scrolling text if name is too long, static if it fits

class _MarqueeName extends StatelessWidget {
  final String     text;
  final Color      color;
  final double     fontSize;
  final FontWeight fontWeight;
  final double     width;

  const _MarqueeName({
    required this.text,
    required this.color,
    required this.fontSize,
    required this.fontWeight,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color:      color,
      fontSize:   fontSize,
      fontWeight: fontWeight,
    );

    // Measure if text overflows the given width
    final tp = TextPainter(
      text:          TextSpan(text: text, style: style),
      maxLines:      1,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: double.infinity);

    final overflows = tp.width > width;

    return SizedBox(
      width:  width,
      height: fontSize + 4,
      child: overflows
          ? Marquee(
        text:                 text,
        style:                style,
        scrollAxis:           Axis.horizontal,
        crossAxisAlignment:   CrossAxisAlignment.center,
        blankSpace:           20,
        velocity:             25,
        pauseAfterRound:      const Duration(seconds: 1),
        startPadding:         0,
        accelerationDuration: const Duration(milliseconds: 500),
        decelerationDuration: const Duration(milliseconds: 300),
      )
          : Text(
        text,
        style:     style,
        textAlign: TextAlign.center,
        maxLines:  1,
      ),
    );
  }
}

String _fmtCoins(int n) {
  if (n >= 1000000) {
    final value = n / 1000000;
    return value % 1 == 0 ? '${value.toInt()}M' : '${value.toStringAsFixed(1)}M';
  }
  if (n >= 1000) {
    final value = n / 1000;
    return value % 1 == 0 ? '${value.toInt()}K' : '${value.toStringAsFixed(1)}K';
  }
  return '$n';
}
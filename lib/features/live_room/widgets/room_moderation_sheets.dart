import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../profile/widgets/short_profile_sheet.dart';
import '../bloc/live_room_bloc.dart';

/// audio_board_v3: bottom sheets for roles and seats (dark purple style).
/// Every action is checked again by the SERVER; the sheets only hide what
/// the current role can never do (and never show actions against the host).

const _bg     = Color(0xFF1A0A2E);
const _purple = Color(0xFF9B59B6);
const _red    = Color(0xFFE74C3C);

Widget _handle() => Container(
      width: 40, height: 4,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
    );

ShapeBorder get _sheetShape => const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(16)));

class _Item extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _Item(this.icon, this.color, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: color, size: 22),
        title: Text(label,
            maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 14)),
        onTap: onTap,
      );
}

Future<bool> _confirm(BuildContext context, String title, String body, String yes) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: _bg,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16), side: const BorderSide(color: _purple)),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      content: Text(body, style: const TextStyle(color: Colors.white60)),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(d).pop(false),
          child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: _red),
          onPressed: () => Navigator.of(d).pop(true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r == true;
}

/// Tap on a user (seat or audience list) → the actions this role may use.
class RoomUserSheet {
  static void show(BuildContext context, LiveRoomBloc bloc, {
    required String userId,
    String? username,
  }) {
    final s        = bloc.state;
    final hostId   = s.host?['id']?.toString() ?? '';
    final targetIsHost  = hostId == userId;
    final isMe          = userId == s.currentUserId;
    final targetIsAdmin = s.isAdminUser(userId);
    final seatIdx       = s.seats.indexWhere((x) => x.userId == userId);
    final onSeat        = seatIdx >= 0;
    final mutedBy       = s.serverMuted[userId];
    final isBoard       = s.roomType == RoomType.audioBoard;
    final canAct = s.canModerate && !targetIsHost && !isMe &&
        (s.isHost || !targetIsAdmin || bloc.adminsCanActOnAdmins);
    final freeSeats = [
      for (final x in s.seats) if (x.userId == null && !x.isLocked) x.index,
    ];

    void close(BuildContext sheetCtx) => Navigator.of(sheetCtx).pop();
    void mod(BuildContext sheetCtx, String action, {int? toSeat}) {
      close(sheetCtx);
      bloc.add(RoomModerationEvent(action, userId: userId, toSeat: toSeat));
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: _bg,
      isScrollControlled: true,
      shape: _sheetShape,
      builder: (sheetCtx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(sheetCtx).size.height * 0.8),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _handle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(
                    child: Text(username?.isNotEmpty == true ? username! : 'User',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ),
                  if (targetIsHost) const _Badge('Host', Color(0xFFFFD700)),
                  if (targetIsAdmin && !targetIsHost) const _Badge('Admin', _purple),
                ]),
              ),
              _Item(Icons.person_outline, Colors.white, 'View profile', () {
                final parent = Navigator.of(sheetCtx).context;
                close(sheetCtx);
                ShortProfileSheet.show(parent, userId);
              }),
              if (canAct && isBoard && !onSeat)
                _Item(Icons.event_seat_rounded, const Color(0xFF1DD1A1), 'Invite to seat',
                    () => mod(sheetCtx, 'invite')),
              if (canAct && onSeat && freeSeats.isNotEmpty)
                _Item(Icons.swap_horiz_rounded, Colors.white70, 'Move to another seat', () async {
                  close(sheetCtx);
                  final to = await _pickSeat(context, freeSeats);
                  if (to != null) bloc.add(RoomModerationEvent('move', userId: userId, toSeat: to));
                }),
              if (canAct && onSeat && mutedBy == null)
                _Item(Icons.mic_off_rounded, Colors.orange, 'Mute', () => mod(sheetCtx, 'mute')),
              if (canAct && mutedBy != null)
                _Item(Icons.mic_rounded, const Color(0xFF1DD1A1), 'Unmute', () => mod(sheetCtx, 'unmute')),
              // Remove / kick / ban / admin use the OLD message types: the
              // old server understands them too, the new one allows admins.
              if (canAct && onSeat)
                _Item(Icons.logout, Colors.orange, 'Remove from seat', () {
                  close(sheetCtx);
                  bloc.add(DeboardSeatEvent(s.seats[seatIdx].index));
                }),
              if (canAct)
                _Item(Icons.close, _red, 'Kick from room', () async {
                  close(sheetCtx);
                  if (await _confirm(context, 'Kick from room?',
                      '${username ?? 'This user'} will be removed from this room.', 'Kick')) {
                    bloc.add(KickFromRoomEvent(userId));
                  }
                }),
              if (canAct)
                _Item(Icons.block, Colors.red.shade300, 'Ban from this live', () async {
                  close(sheetCtx);
                  if (await _confirm(context, 'Ban from this live?',
                      '${username ?? 'This user'} cannot join this live again until it ends.', 'Ban')) {
                    bloc.add(BanFromRoomEvent(userId));
                  }
                }),
              if (s.isHost && !isMe && !targetIsHost && !targetIsAdmin)
                _Item(Icons.admin_panel_settings, _purple, 'Make admin', () {
                  close(sheetCtx);
                  bloc.add(AssignRoomAdminEvent(userId: userId, grant: true));
                }),
              if (s.isHost && !isMe && targetIsAdmin)
                _Item(Icons.remove_moderator, Colors.white54, 'Remove admin', () {
                  close(sheetCtx);
                  bloc.add(AssignRoomAdminEvent(userId: userId, grant: false));
                }),
              const SizedBox(height: 8),
            ]),
          ),
        ),
      ),
    );
  }

  static Future<int?> _pickSeat(BuildContext context, List<int> seats) {
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: _bg,
      shape: _sheetShape,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _handle(),
          const Text('Move to seat', style: TextStyle(color: Colors.white70, fontSize: 13)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                for (final i in seats)
                  ActionChip(
                    backgroundColor: const Color(0xFF2D1B4E),
                    label: Text('${i + 1}', style: const TextStyle(color: Colors.white)),
                    onPressed: () => Navigator.of(c).pop(i),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.7)),
        ),
        child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
      );
}

/// Host / admins: pending seat requests (first decision wins on the server).
class SeatRequestsSheet extends StatelessWidget {
  const SeatRequestsSheet({super.key});

  static void show(BuildContext context, LiveRoomBloc bloc) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _bg,
      isScrollControlled: true,
      shape: _sheetShape,
      builder: (_) => BlocProvider.value(value: bloc, child: const SeatRequestsSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LiveRoomBloc, LiveRoomState>(
      buildWhen: (p, c) => p.seatRequests != c.seatRequests,
      builder: (context, s) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _handle(),
            Text('Seat requests (${s.seatRequests.length})',
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            if (s.seatRequests.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No pending requests', style: TextStyle(color: Colors.white38)),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final r in s.seatRequests)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF2D1B4E),
                          backgroundImage: (r.avatarUrl?.isNotEmpty ?? false)
                              ? CachedNetworkImageProvider(r.avatarUrl!)
                              : null,
                          child: (r.avatarUrl?.isNotEmpty ?? false)
                              ? null
                              : const Icon(Icons.person, color: Colors.white38),
                        ),
                        title: Text(r.username.isEmpty ? 'User' : r.username,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 13)),
                        subtitle: Text('Seat ${r.seatIndex + 1}',
                            style: const TextStyle(color: Colors.white38, fontSize: 11)),
                        trailing: Wrap(spacing: 4, children: [
                          IconButton(
                            tooltip: 'Reject',
                            icon: const Icon(Icons.close_rounded, color: _red),
                            onPressed: () => context.read<LiveRoomBloc>().add(SeatRequestApproveEvent(
                                userId: r.userId, seatIndex: r.seatIndex, accepted: false)),
                          ),
                          IconButton(
                            tooltip: 'Accept',
                            icon: const Icon(Icons.check_rounded, color: Color(0xFF1DD1A1)),
                            onPressed: () => context.read<LiveRoomBloc>().add(SeatRequestApproveEvent(
                                userId: r.userId, seatIndex: r.seatIndex, accepted: true)),
                          ),
                        ]),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }
}

/// Host / admins: users banned from THIS live; Unban.
class BannedListSheet extends StatelessWidget {
  const BannedListSheet({super.key});

  static void show(BuildContext context, LiveRoomBloc bloc) {
    bloc.add(RoomModerationEvent('banned_list'));
    showModalBottomSheet(
      context: context,
      backgroundColor: _bg,
      isScrollControlled: true,
      shape: _sheetShape,
      builder: (_) => BlocProvider.value(value: bloc, child: const BannedListSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LiveRoomBloc, LiveRoomState>(
      buildWhen: (p, c) => p.bannedUsers != c.bannedUsers,
      builder: (context, s) {
        final list = s.bannedUsers;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _handle(),
              const Text('Banned from this live',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: Text('Bans end when this live ends.',
                    style: TextStyle(color: Colors.white38, fontSize: 11)),
              ),
              if (list == null)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _purple)),
                )
              else if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Nobody is banned', style: TextStyle(color: Colors.white38)),
                )
              else
                Flexible(
                  child: ListView(shrinkWrap: true, children: [
                    for (final u in list)
                      ListTile(
                        leading: const Icon(Icons.block, color: _red),
                        title: Text(
                            (u['username'] as String?)?.isNotEmpty == true
                                ? u['username'] as String
                                : 'ID ${(int.tryParse('${u['user_id']}') ?? 0) + 100000}',
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 13)),
                        trailing: TextButton(
                          onPressed: () {
                            final b = context.read<LiveRoomBloc>();
                            b.add(RoomModerationEvent('unban', userId: '${u['user_id']}'));
                            b.add(RoomModerationEvent('banned_list'));
                          },
                          child: const Text('Unban', style: TextStyle(color: Color(0xFF1DD1A1))),
                        ),
                      ),
                  ]),
                ),
              const SizedBox(height: 8),
            ]),
          ),
        );
      },
    );
  }
}

/// Host only: Auto Join switch (More menu).
class AutoJoinSheet extends StatelessWidget {
  const AutoJoinSheet({super.key});

  static void show(BuildContext context, LiveRoomBloc bloc) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _bg,
      shape: _sheetShape,
      builder: (_) => BlocProvider.value(value: bloc, child: const AutoJoinSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LiveRoomBloc, LiveRoomState>(
      buildWhen: (p, c) => p.autoJoinEnabled != c.autoJoinEnabled,
      builder: (context, s) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _handle(),
          SwitchListTile(
            activeThumbColor: const Color(0xFF1DD1A1),
            title: const Text('Auto Join', style: TextStyle(color: Colors.white, fontSize: 15)),
            subtitle: Text(
              s.autoJoinEnabled
                  ? 'Anyone can take a seat without approval'
                  : 'Seat requests need approval',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            value: s.autoJoinEnabled,
            onChanged: (v) => context.read<LiveRoomBloc>().add(SetAutoJoinEvent(v)),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}

/// "Join the seat?" — the invited user decides (never without consent).
class SeatInviteDialog extends StatelessWidget {
  final Map<String, dynamic> invite;
  const SeatInviteDialog({super.key, required this.invite});

  @override
  Widget build(BuildContext context) {
    final from = (invite['from_name'] as String?)?.isNotEmpty == true
        ? invite['from_name'] as String
        : 'The host';
    final seat = (invite['seat_index'] as int? ?? 0) + 1;
    return AlertDialog(
      backgroundColor: _bg,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16), side: const BorderSide(color: _purple)),
      title: const Text('Join the seat?', style: TextStyle(color: Colors.white)),
      content: Text('$from invites you to seat $seat. Your microphone turns on when you join.',
          style: const TextStyle(color: Colors.white60)),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () {
            Navigator.of(context).pop();
            context.read<LiveRoomBloc>().add(SeatInviteResponseEvent(false));
          },
          child: const Text('Not now', style: TextStyle(color: Colors.white70)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: _purple),
          onPressed: () {
            Navigator.of(context).pop();
            context.read<LiveRoomBloc>().add(SeatInviteResponseEvent(true));
          },
          child: const Text('Join'),
        ),
      ],
    );
  }
}

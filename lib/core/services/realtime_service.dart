import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../constants/api_constants.dart';
import '../constants/live_constants.dart';
import '../models/realtime_event.dart';

/// [LIVE-HEALTH] debug log (debug builds only; never tokens or personal data).
void liveHealthLog(String msg) {
  if (kDebugMode) debugPrint('[LIVE-HEALTH] $msg');
}

class RealtimeService {
  // The 3 s ping is kept on purpose: the server delivers queued broadcasts and
  // direct messages on each ping tick, so a slower ping would delay chat/DMs.
  static const _pingInterval   = LiveConstants.wsPingInterval; // aggressive ping to keep WS alive
  static const _maxRetries     = 10;
  static const _connectTimeout = Duration(seconds: 10);
  // live_stability: no message (pong or anything) for this long = the socket is
  // dead even if it still looks open (half-open TCP after a network switch,
  // screen off, OEM background network block). Then reconnect.
  static const _deadAfter      = LiveConstants.wsDeadAfter;

  // live_stability_v2: one room.join per room per socket (see joinRoom), and
  // the "I am a call guest" flag sent with every re-join.
  int       _socketGen   = 0;
  int       _joinGen     = -1;
  String?   _joinRoomId;
  DateTime? _joinAt;
  /// Set by the live room while this user is a call guest: a re-join then
  /// carries in_call=true so the server can restore the guest's call place.
  bool rejoinInCall = false;

  // reconnect_chat_fix: ONE active socket. Every connect attempt gets a new
  // generation; callbacks of an older socket / attempt are ignored, so a late
  // close of the old socket can never mark the new one as disconnected.
  int       _connGen        = 0;
  DateTime? _connectStartedAt;
  // room.join must be answered (room.join_ack / room.state / a refusal) in
  // LiveConstants.wsJoinWatchdog, else the socket is rebuilt with backoff.
  Timer?    _joinWatchdog;
  int       _joinFails      = 0;
  bool      _joinConfirmed  = false;
  Timer?    _healthTimer;

  /// true once the server answered the room.join of the current socket.
  bool get joinConfirmed => _joinConfirmed;

  final FlutterSecureStorage _storage;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  StreamSubscription<List<ConnectivityResult>>? _netSub;
  DateTime _lastServerMessageAt = DateTime.now();
  final _rand = math.Random();

  final _controller = StreamController<RealtimeEvent>.broadcast();

  bool    _cleaning            = false; // true during _cleanUp to suppress _onDone
  bool    _intentionalDisconnect = false;
  bool    _isConnected         = false;
  int     _retryCount          = 0;
  String? _currentRoomId;

  RealtimeService({required FlutterSecureStorage storage})
      : _storage = storage {
    // live_stability: reconnect right away when the network comes back or
    // changes (Wi-Fi ↔ mobile data) instead of waiting for a timeout.
    try {
      _netSub = Connectivity().onConnectivityChanged.listen((results) {
        final online = results.any((r) => r != ConnectivityResult.none);
        liveHealthLog('network changed → ${results.map((r) => r.name).join(",")}');
        if (online && !_intentionalDisconnect) forceReconnect();
      });
    } catch (_) {}
    // reconnect_chat_fix: health watchdog — in a room, a socket that is down
    // with no reconnect planned, or a connect attempt that hangs, is restarted.
    _healthTimer = Timer.periodic(LiveConstants.wsWatchdog, (_) => _healthCheck());
  }

  void _healthCheck() {
    if (_intentionalDisconnect || _currentRoomId == null) return;
    final started = _connectStartedAt;
    if (_connecting != null && started != null &&
        DateTime.now().difference(started) > LiveConstants.wsConnectStuckAfter) {
      liveHealthLog('watchdog: connect attempt hangs → new attempt');
      _connGen++;          // the hanging attempt is ignored from now on
      _connecting = null;
      connect();
      return;
    }
    if (!_isConnected && _connecting == null && _reconnectTimer == null) {
      liveHealthLog('watchdog: socket down and no reconnect planned → reconnect');
      connect();
    }
  }

  Stream<RealtimeEvent> get events      => _controller.stream;
  bool                  get isConnected => _isConnected;
  String?               get currentRoomId => _currentRoomId;

  // ── Connect ────────────────────────────────────────────────────────────────

  // FIX: connect() is called from several places (reconnect timer, ping timer,
  // app resume, login). Two calls at once opened two sockets → duplicated
  // messages, and the 2nd cleanup killed the 1st. All callers now share one attempt.
  Future<void>? _connecting;

  Future<void> connect() => _connecting ??= _doConnect().whenComplete(() => _connecting = null);

  Future<void> _doConnect() async {
    // reconnect_chat_fix: this attempt's generation (see _connGen).
    final gen = ++_connGen;
    _connectStartedAt = DateTime.now();
    await _cleanUp();
    if (gen != _connGen) return;

    final token = await _storage.read(key: 'auth_token');
    if (gen != _connGen) return;
    if (token == null) {
      debugPrint('[WS] No token — skip connect');
      return;
    }

    _intentionalDisconnect = false;
    _cleaning              = false;

    WebSocketChannel? ch;
    try {
      final uri = Uri.parse('${ApiConstants.wsUrl}?token=$token');
      debugPrint('[WS] Connecting → ${ApiConstants.wsUrl}'); // token not logged

      ch = WebSocketChannel.connect(uri);
      _channel = ch;

      // Wait for actual handshake
      await ch.ready.timeout(
        _connectTimeout,
        onTimeout: () => throw TimeoutException('WS handshake timed out'),
      );
      if (gen != _connGen) {
        // A newer attempt took over while this one waited → drop this socket.
        _closeQuietly(ch);
        return;
      }

      _isConnected = true;
      _retryCount  = 0;
      _socketGen++; // live_stability_v2: new socket → a re-join is allowed again
      _joinConfirmed = false;
      _lastServerMessageAt = DateTime.now();
      liveHealthLog('socket connected gen=$gen (room=${_currentRoomId ?? "-"})');

      // reconnect_chat_fix: callbacks only count for THIS socket.
      _sub = ch.stream.listen(
        (m) { if (gen == _connGen) _onMessage(m); },
        onError: (Object e) { if (gen == _connGen) _onError(e); },
        onDone:  () { if (gen == _connGen) _onDone(); },
        cancelOnError: false,
      );

      _startPing();
      _emit(RealtimeEvent.connected());
      debugPrint('[WS] Connected ✓');
      _retryCount = 0; // reset on successful connect

      // Auto-rejoin room after network reconnect
      // Without this, users reconnect to WS but stay invisible in the room
      if (_currentRoomId != null) {
        await Future.delayed(const Duration(milliseconds: 300));
        if (_isConnected && gen == _connGen && _currentRoomId != null) {
          debugPrint('[WS] Auto-rejoining room $_currentRoomId after reconnect');
          liveHealthLog('room re-join after reconnect → $_currentRoomId');
          _sendJoin(_currentRoomId!);
        }
      }

    } on TimeoutException catch (e) {
      debugPrint('[WS] Timeout: $e');
      if (gen != _connGen) return;
      _isConnected = false;
      if (ch != null) _closeQuietly(ch);
      if (identical(_channel, ch)) _channel = null;
      _scheduleReconnect();
    } catch (e) {
      debugPrint('[WS] Connect error: $e');
      if (gen != _connGen) return;
      _isConnected = false;
      if (ch != null) _closeQuietly(ch);
      if (identical(_channel, ch)) _channel = null;
      _scheduleReconnect();
    }
  }

  /// reconnect_chat_fix: close a socket WITHOUT waiting for it. On a dead
  /// (half-open) network the close handshake can hang for minutes — awaiting
  /// it blocked every reconnect ("Reconnecting..." forever).
  void _closeQuietly(WebSocketChannel ch) {
    try {
      ch.sink.close().timeout(const Duration(seconds: 2), onTimeout: () {}).catchError((_) {});
    } catch (_) {}
  }

  /// Called after login/register — always fresh connection, no room rejoin
  /// Called when app resumes from background — force fresh reconnect
  Future<void> forceReconnect() async {
    debugPrint('[WS] forceReconnect — app resumed');
    _retryCount = 0;
    _intentionalDisconnect = false;

    // Cancel any pending reconnect timer
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    // If already connected, verify with a ping — if no pong, reconnect.
    // live_stability: the old check only looked at _isConnected, which stays
    // true on a half-open socket. Now a real answer from the server is needed.
    if (_isConnected && _channel != null) {
      try {
        final sentAt = DateTime.now();
        _sendRaw({'type': 'ping'});
        // Give it 3 seconds to respond, if not then reconnect
        await Future.delayed(LiveConstants.wsPongCheck);
        if (_isConnected && _lastServerMessageAt.isAfter(sentAt)) {
          debugPrint('[WS] forceReconnect — still connected, skipping');
          return;
        }
        liveHealthLog('resume/network check: no pong in 3 s → reconnect');
      } catch (_) {}
    }

    // FIX: closing the channel here WITHOUT cancelling its listener fired
    // onDone → an extra scheduled reconnect racing with this one.
    // connect() → _cleanUp() cancels the listener and closes the socket properly.

    // connect() already re-sends `room.join` for _currentRoomId internally
    // (see the "Auto-rejoin room after network reconnect" block above) —
    // sending it again here caused the server to broadcast `user.joined`
    // twice, which showed "X joined the room" twice in chat.
    await connect();
  }

  Future<void> reconnectWithNewToken() async {
    _retryCount    = 0;
    _currentRoomId = null; // clear stale room from previous session
    await connect();
  }

  void disconnect() {
    _intentionalDisconnect = true;
    _currentRoomId         = null;
    _connGen++; // reconnect_chat_fix: an attempt in flight is dropped
    _cleanUp();
  }

  // ── Room ───────────────────────────────────────────────────────────────────

  void joinRoom(String roomId) {
    _currentRoomId = roomId;
    // live_stability_v2: after a reconnect the auto re-join and the room's own
    // re-join used to both go out (2 joins, 2 room.state). Same room + same
    // socket within LiveConstants.joinDedupe → only the first is sent.
    if (_joinRoomId == roomId && _joinGen == _socketGen && _joinAt != null &&
        DateTime.now().difference(_joinAt!) < LiveConstants.joinDedupe) {
      liveHealthLog('duplicate room.join dropped ($roomId)');
      return;
    }
    if (!_isConnected || _channel == null) {
      debugPrint('[WS] DROP (disconnected): room.join');
      return;
    }
    _sendJoin(roomId);
  }

  /// live_stability_v2: the one place a room.join is sent (adds in_call for a
  /// call guest — an added field old servers ignore).
  void _sendJoin(String roomId) {
    _joinRoomId = roomId;
    _joinGen    = _socketGen;
    _joinAt     = DateTime.now();
    _sendRaw({
      'type': 'room.join',
      'room_id': roomId,
      if (rejoinInCall) 'in_call': true,
    });
    // reconnect_chat_fix: the join must be answered, else rebuild the socket.
    _joinWatchdog?.cancel();
    final gen = _connGen;
    _joinWatchdog = Timer(LiveConstants.wsJoinWatchdog, () {
      _joinWatchdog = null;
      if (gen != _connGen || _joinConfirmed || _intentionalDisconnect) return;
      if (_currentRoomId != roomId) return;
      _joinFails++;
      const steps = LiveConstants.wsBackoffSeconds;
      final base  = steps[math.min(_joinFails - 1, steps.length - 1)];
      final delay = Duration(milliseconds: base * 1000 + _rand.nextInt(500));
      liveHealthLog('room.join not answered in ${LiveConstants.wsJoinWatchdog.inSeconds} s '
          '→ rebuild socket #$_joinFails in ${delay.inMilliseconds} ms');
      _connGen++; // this socket is finished
      _isConnected = false;
      _emit(RealtimeEvent.disconnected());
      _cleanUp().whenComplete(() {
        if (_intentionalDisconnect) return;
        _reconnectTimer?.cancel();
        _reconnectTimer = Timer(delay, connect);
      });
    });
  }

  /// reconnect_chat_fix: the server answered our room.join on this socket.
  void _markJoinAnswered(String how) {
    _joinWatchdog?.cancel();
    _joinWatchdog = null;
    if (!_joinConfirmed) liveHealthLog('room.join confirmed by $how (room=${_currentRoomId ?? "-"})');
    _joinConfirmed = true;
    _joinFails     = 0;
  }

  /// live_stability_v2: room.sync request; [sinceMsgId] asks for the chat
  /// messages missed while the socket was down (added field).
  void sendRoomSync(String roomId, {int? sinceMsgId}) {
    _send({
      'type': 'room.sync',
      'room_id': roomId,
      if (sinceMsgId != null) 'since_msg_id': sinceMsgId,
    });
  }

  /// Clears the current room — call when leaving a room screen
  void clearRoom() {
    _currentRoomId = null;
  }

  void sendStreamEnd(String roomId) =>
      _send({'type': 'stream.end', 'room_id': roomId});

  void leaveRoom(String roomId) {
    _send({'type': 'room.leave', 'room_id': roomId});
    if (_currentRoomId == roomId) _currentRoomId = null;
    if (_joinRoomId == roomId) _joinRoomId = null; // live_stability_v2: next join is real
    if (_currentRoomId == null) { // reconnect_chat_fix: no watchdog for a left room
      _joinWatchdog?.cancel();
      _joinWatchdog = null;
    }
  }

  // ── Chat ───────────────────────────────────────────────────────────────────

  /// reconnect_chat_fix: [clientMsgId] (added field) lets the server dedupe a
  /// resend and answer with chat.ack. Returns false when the socket is down
  /// (nothing was sent).
  bool sendChat(String roomId, String message, {String? clientMsgId}) {
    final up = _isConnected && _channel != null;
    _send({
      'type': 'chat.message', 'room_id': roomId, 'message': message,
      if (clientMsgId != null) 'client_msg_id': clientMsgId,
    });
    return up;
  }

  // ── Seats ──────────────────────────────────────────────────────────────────

  void requestSeat(String roomId, int seatIndex) {
    _send({'type': 'seat.request', 'room_id': roomId, 'seat_index': seatIndex});
  }

  void respondSeat(String roomId, String userId, bool accepted, int seatIndex) {
    _send({
      'type':       'seat.response',
      'room_id':    roomId,
      'user_id':    userId,
      'accepted':   accepted,
      'seat_index': seatIndex,
    });
  }

  void leaveSeat(String roomId, int seatIndex) {
    _send({'type': 'seat.leave', 'room_id': roomId, 'seat_index': seatIndex});
  }

  // ── Gifts ──────────────────────────────────────────────────────────────────

  void sendGift(String roomId, int giftId, int targetUserId, int quantity) {
    _send({
      'type':           'gift.send',
      'room_id':        roomId,
      'gift_id':        giftId,
      'target_user_id': targetUserId,
      'quantity':       quantity,
    });
  }

  // ── Video call ─────────────────────────────────────────────────────────────

  /// reconnect_chat_fix: returns false when the socket is down (not sent).
  bool sendCallRequest(String roomId, String userId) {
    final up = _isConnected && _channel != null;
    _send({'type': 'call.request', 'room_id': roomId, 'user_id': userId});
    return up;
  }

  void respondCallRequest(String roomId, String userId, bool accepted) {
    _send({
      'type':     'call.response',
      'room_id':  roomId,
      'user_id':  userId,
      'accepted': accepted,
    });
  }

  // ── audio_board_v3 (added message types; old servers ignore them) ──────────

  /// Host / admin action; the server checks every permission.
  void sendModeration(String roomId, String action,
      {String? userId, int? seatIndex, int? toSeat}) {
    _send({
      'type':    'room.mod',
      'room_id': roomId,
      'action':  action,
      if (userId != null && userId.isNotEmpty) 'user_id': int.tryParse(userId) ?? userId,
      if (seatIndex != null) 'seat_index': seatIndex,
      if (toSeat != null) 'to_seat': toSeat,
    });
  }

  void respondSeatInvite(String roomId, bool accepted) =>
      _send({'type': 'seat.invite_response', 'room_id': roomId, 'accepted': accepted});

  void cancelSeatRequest(String roomId) =>
      _send({'type': 'seat.request_cancel', 'room_id': roomId});

  // ── seat_call_fix_v1 ───────────────────────────────────────────────────────

  /// Audio board, Auto Join ON: take the seat directly. Existing message type
  /// (old and new servers handle it; with Auto Join OFF the server turns it
  /// into a normal seat request).
  void sendSeatAutoTake(String roomId, int seatIndex) =>
      _send({'type': 'seat.auto_take', 'room_id': roomId, 'seat_index': seatIndex});

  /// Video board: the requester cancels his own call request (added type).
  void cancelCallRequest(String roomId) =>
      _send({'type': 'call.request_cancel', 'room_id': roomId});

  /// "Music playing" for everybody in the room (title only).
  void sendMusicState(String roomId, {required bool playing, String? title}) =>
      _send({'type': 'music.state', 'room_id': roomId, 'playing': playing, 'title': title ?? ''});

  void leaveCall(String roomId) {
    _send({'type': 'call.leave', 'room_id': roomId});
  }

  void kickFromCall(String roomId, String userId) {
    _send({'type': 'call.kick', 'room_id': roomId, 'user_id': userId});
  }

  void kickFromRoom(String roomId, String userId) {
    _send({'type': 'mod.kick', 'room_id': roomId, 'user_id': userId});
  }

  void banFromRoom(String roomId, String userId) {
    _send({'type': 'mod.room_ban', 'room_id': roomId, 'user_id': userId});
  }

  void lockSeat(String roomId, int seatIndex, bool lock) {
    _send({'type': 'seat.lock', 'room_id': roomId, 'seat_index': seatIndex, 'lock': lock});
  }

  void deboardSeat(String roomId, int seatIndex) {
    _send({'type': 'seat.deboard', 'room_id': roomId, 'seat_index': seatIndex});
  }

  // ── PK ─────────────────────────────────────────────────────────────────────

  void sendPkInvite(String targetRoomId) {
    _send({'type': 'pk.invite', 'target_room_id': targetRoomId});
  }

  void sendPkInviteToUser(String roomId, int targetUserId) {
    _send({
      'type':           'pk.invite_user',
      'room_id':        roomId,
      'target_user_id': targetUserId,
    });
  }

  void sendRandomPkToggle(String roomId, bool enabled, String type) =>
      _send({'type': 'pk.random_toggle', 'room_id': roomId, 'enabled': enabled, 'room_type': type});

  void sendVideoPlay(String roomId, String videoUrl, double position) =>
      _send({'type': 'video.play', 'room_id': roomId, 'video_url': videoUrl, 'position': position});

  void sendVideoPause(String roomId, double position) =>
      _send({'type': 'video.pause', 'room_id': roomId, 'position': position});

  void sendVideoSeek(String roomId, double position) =>
      _send({'type': 'video.seek', 'room_id': roomId, 'position': position});

  void sendVideoStop(String roomId) =>
      _send({'type': 'video.stop', 'room_id': roomId});

  void sendScreenShare(String roomId, bool sharing, String? youtubeUrl) {
    _send({
      'type':        'screen.share',
      'room_id':     roomId,
      'sharing':     sharing,
      'youtube_url': youtubeUrl,
    });
  }

  void sendSeatEmoji(String roomId, int emojiIndex) {
    _send({'type': 'seat.emoji', 'room_id': roomId, 'emoji_index': emojiIndex});
  }

  void sendBgChange(String roomId, String bgUrl) {
    _send({'type': 'room.bg_change', 'room_id': roomId, 'bg_url': bgUrl});
  }

  void sendPkInviteToFollowers(String roomId) {
    _send({'type': 'pk.invite_followers', 'room_id': roomId});
  }

  void respondPk(String pkSessionId, bool accepted) {
    _send({
      'type':          'pk.response',
      'pk_session_id': pkSessionId,
      'accepted':      accepted,
    });
  }

  // ── Game ───────────────────────────────────────────────────────────────────

  void sendGameEvent(String roomId, Map<String, dynamic> eventData) {
    _send({'type': 'game.event', 'room_id': roomId, 'event_data': eventData});
  }

  // ── Moderation ─────────────────────────────────────────────────────────────

  void kickUser(String roomId, String userId) {
    _send({'type': 'mod.kick', 'room_id': roomId, 'user_id': userId});
  }

  void silenceUser(String roomId, String userId, int seconds) {
    _send({
      'type':     'mod.silence',
      'room_id':  roomId,
      'user_id':  userId,
      'duration': seconds,
    });
  }

  // ── Private ────────────────────────────────────────────────────────────────

  void _onMessage(dynamic raw) {
    _lastServerMessageAt = DateTime.now(); // any message proves the socket is alive
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      final type = data['type'] as String? ?? 'unknown';
      debugPrint('[WS] ← $type');
      if (type == 'error') debugPrint('[WS] ← error payload: $raw');

      // Don't re-emit 'connected' from server — we emit it ourselves after handshake
      if (type == 'connected') return;

      // reconnect_chat_fix: any answer to our room.join stops the watchdog
      // (join_ack = new server; room.state = old and new; refusals too).
      final evRoom = data['room_id']?.toString();
      if ((type == 'room.join_ack' || type == 'room.state') &&
          (evRoom == null || evRoom == _currentRoomId)) {
        _markJoinAnswered(type);
      } else if (_joinWatchdog != null &&
          (type == 'room.banned' || type == 'banned' ||
           (type == 'error' && (data['message']?.toString() ?? '').startsWith('Room ')))) {
        _markJoinAnswered(type);
      }

      // Server refreshed our expired JWT on reconnect — save new token silently
      // This happens when network switches (mobile data → WiFi) cause reconnect
      // with an expired token; server refreshes it and sends back the new one
      if (type == 'token.refreshed') {
        final newToken = data['token'] as String?;
        if (newToken != null) {
          _storage.write(key: 'auth_token', value: newToken);
          debugPrint('[WS] Token refreshed by server — saved to storage');
        }
        return; // don't emit to blocs
      }

      _emit(RealtimeEvent.fromJson(data));
    } catch (e) {
      debugPrint('[WS] Parse error: $e  raw=$raw');
    }
  }

  void _onError(dynamic error) {
    if (_cleaning) return;
    debugPrint('[WS] Error: $error');
    _isConnected = false;
    _emit(RealtimeEvent.error(error.toString()));
    if (!_intentionalDisconnect) _scheduleReconnect();
  }

  void _onDone() {
    if (_cleaning) return; // ignore close triggered by our own _cleanUp
    debugPrint('[WS] Connection closed by server');
    liveHealthLog('socket closed (room=${_currentRoomId ?? "-"})');
    _isConnected = false;
    _emit(RealtimeEvent.disconnected());
    if (!_intentionalDisconnect) _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_intentionalDisconnect) return;

    // Never give up while in a live room — user's stream must stay connected
    // For home screen users, stop after maxRetries to save battery
    final inRoom = _currentRoomId != null;
    if (!inRoom && _retryCount >= _maxRetries) {
      debugPrint('[WS] Max retries reached (not in room) — pausing reconnect');
      return;
    }

    _retryCount++;

    // live_stability: exponential backoff with jitter — 1 s, 2 s, 4 s, 8 s,
    // then 15 s max (+0–0.5 s jitter so many phones don't reconnect in the same
    // millisecond after a server restart). Reset to 1 s after a successful
    // connect. In a room it never gives up; outside a room it stops after
    // _maxRetries (as before).
    const steps = LiveConstants.wsBackoffSeconds;
    final base  = steps[math.min(_retryCount - 1, steps.length - 1)];
    final delay = Duration(milliseconds: base * 1000 + _rand.nextInt(500));

    debugPrint('[WS] Retry $_retryCount in ${delay.inMilliseconds}ms (inRoom=$inRoom)');
    liveHealthLog('reconnect #$_retryCount in ${delay.inMilliseconds} ms (inRoom=$inRoom)');
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, connect);
  }

  void _startPing() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(_pingInterval, (_) {
      if (_isConnected &&
          DateTime.now().difference(_lastServerMessageAt) > _deadAfter) {
        // live_stability: pings go out but nothing comes back → dead socket.
        liveHealthLog('ping timeout (${_deadAfter.inSeconds}s without pong) → reconnect');
        _isConnected = false;
        _emit(RealtimeEvent.disconnected());
        connect(); // closes the dead socket first (_cleanUp), then reconnects
        return;
      }
      if (_isConnected) {
        _sendRaw({'type': 'ping'});
      } else {
        // WS dropped — attempt silent reconnect
        // This handles the case where Agora stays connected but WS drops
        debugPrint('[WS] Ping detected disconnection — auto-reconnecting');
        connect();
      }
    });
  }

  /// Public send — for ad-hoc messages from bloc
  void send(Map<String, dynamic> data) => _send(data);

  void _send(Map<String, dynamic> data) {
    if (!_isConnected || _channel == null) {
      debugPrint('[WS] DROP (disconnected): ${data['type']}');
      return;
    }
    _sendRaw(data);
  }

  void _sendRaw(Map<String, dynamic> data) {
    try {
      _channel?.sink.add(jsonEncode(data));
      debugPrint('[WS] → ${data['type']}');
    } catch (e) {
      debugPrint('[WS] Send error: $e');
    }
  }

  void _emit(RealtimeEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }

  Future<void> _cleanUp() async {
    _cleaning = true;
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();
    _pingTimer      = null;
    _reconnectTimer = null;
    _isConnected    = false;

    _joinWatchdog?.cancel(); // reconnect_chat_fix
    _joinWatchdog   = null;
    _joinConfirmed  = false;

    final sub = _sub;
    final ch  = _channel;
    _sub     = null;
    _channel = null;

    // reconnect_chat_fix: never wait long for the OLD socket (see _closeQuietly).
    try {
      await sub?.cancel().timeout(const Duration(seconds: 2), onTimeout: () {});
    } catch (_) {}
    if (ch != null) _closeQuietly(ch);

    _cleaning = false;
  }

  void dispose() {
    _healthTimer?.cancel(); // reconnect_chat_fix
    _netSub?.cancel();
    disconnect();
    _controller.close();
  }
}
// import 'dart:async';
// import 'dart:convert';
//
// import 'package:flutter/foundation.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'package:web_socket_channel/web_socket_channel.dart';
//
// import '../constants/api_constants.dart';
// import '../models/realtime_event.dart';
//
// class RealtimeService {
//   static const _pingInterval   = Duration(seconds: 3); // aggressive ping to keep WS alive
//   static const _reconnectDelay = Duration(seconds: 3);
//   static const _maxRetries     = 10;
//   static const _connectTimeout = Duration(seconds: 10);
//
//   final FlutterSecureStorage _storage;
//
//   WebSocketChannel? _channel;
//   StreamSubscription<dynamic>? _sub;
//   Timer? _pingTimer;
//   Timer? _reconnectTimer;
//
//   final _controller = StreamController<RealtimeEvent>.broadcast();
//
//   bool    _cleaning            = false; // true during _cleanUp to suppress _onDone
//   bool    _intentionalDisconnect = false;
//   bool    _isConnected         = false;
//   int     _retryCount          = 0;
//   String? _currentRoomId;
//
//   RealtimeService({required FlutterSecureStorage storage})
//       : _storage = storage;
//
//   Stream<RealtimeEvent> get events      => _controller.stream;
//   bool                  get isConnected => _isConnected;
//
//   // ── Connect ────────────────────────────────────────────────────────────────
//
//   Future<void> connect() async {
//     await _cleanUp();
//
//     final token = await _storage.read(key: 'auth_token');
//     if (token == null) {
//       debugPrint('[WS] No token — skip connect');
//       return;
//     }
//
//     _intentionalDisconnect = false;
//     _cleaning              = false;
//
//     try {
//       final uri = Uri.parse('${ApiConstants.wsUrl}?token=$token');
//       debugPrint('[WS] Connecting → $uri');
//
//       _channel = WebSocketChannel.connect(uri);
//
//       // Wait for actual handshake
//       await _channel!.ready.timeout(
//         _connectTimeout,
//         onTimeout: () => throw TimeoutException('WS handshake timed out'),
//       );
//
//       _isConnected = true;
//       _retryCount  = 0;
//
//       _sub = _channel!.stream.listen(
//         _onMessage,
//         onError: _onError,
//         onDone:  _onDone,
//         cancelOnError: false,
//       );
//
//       _startPing();
//       _emit(RealtimeEvent.connected());
//       debugPrint('[WS] Connected ✓');
//       _retryCount = 0; // reset on successful connect
//
//       // Auto-rejoin room after network reconnect
//       // Without this, users reconnect to WS but stay invisible in the room
//       if (_currentRoomId != null) {
//         await Future.delayed(const Duration(milliseconds: 300));
//         if (_isConnected) {
//           debugPrint('[WS] Auto-rejoining room $_currentRoomId after reconnect');
//           _sendRaw({'type': 'room.join', 'room_id': _currentRoomId});
//         }
//       }
//
//     } on TimeoutException catch (e) {
//       debugPrint('[WS] Timeout: $e');
//       _isConnected = false;
//       _scheduleReconnect();
//     } catch (e) {
//       debugPrint('[WS] Connect error: $e');
//       _isConnected = false;
//       _scheduleReconnect();
//     }
//   }
//
//   /// Called after login/register — always fresh connection, no room rejoin
//   /// Called when app resumes from background — force fresh reconnect
//   Future<void> forceReconnect() async {
//     debugPrint('[WS] forceReconnect — app resumed');
//     _retryCount = 0;
//     _intentionalDisconnect = false;
//
//     // Cancel any pending reconnect timer
//     _reconnectTimer?.cancel();
//     _reconnectTimer = null;
//
//     // If already connected, verify with a ping — if no pong, reconnect
//     if (_isConnected && _channel != null) {
//       try {
//         _sendRaw({'type': 'ping'});
//         // Give it 3 seconds to respond, if not then reconnect
//         await Future.delayed(const Duration(seconds: 3));
//         if (_isConnected) {
//           debugPrint('[WS] forceReconnect — still connected, skipping');
//           return;
//         }
//       } catch (_) {}
//     }
//
//     // Disconnect cleanly then reconnect
//     _isConnected = false;
//     try {
//       await _channel?.sink.close();
//     } catch (_) {}
//     _channel = null;
//
//     await connect();
//
//     // Rejoin room if we were in one
//     if (_currentRoomId != null) {
//       await Future.delayed(const Duration(milliseconds: 300));
//       if (_isConnected && _currentRoomId != null) {
//         debugPrint('[WS] forceReconnect — rejoining $_currentRoomId');
//         _sendRaw({'type': 'room.join', 'room_id': _currentRoomId});
//       }
//     }
//   }
//
//   Future<void> reconnectWithNewToken() async {
//     _retryCount    = 0;
//     _currentRoomId = null; // clear stale room from previous session
//     await connect();
//   }
//
//   void disconnect() {
//     _intentionalDisconnect = true;
//     _currentRoomId         = null;
//     _cleanUp();
//   }
//
//   // ── Room ───────────────────────────────────────────────────────────────────
//
//   void joinRoom(String roomId) {
//     _currentRoomId = roomId;
//     _send({'type': 'room.join', 'room_id': roomId});
//   }
//
//   /// Clears the current room — call when leaving a room screen
//   void clearRoom() {
//     _currentRoomId = null;
//   }
//
//   void sendStreamEnd(String roomId) =>
//       _send({'type': 'stream.end', 'room_id': roomId});
//
//   void leaveRoom(String roomId) {
//     _send({'type': 'room.leave', 'room_id': roomId});
//     if (_currentRoomId == roomId) _currentRoomId = null;
//   }
//
//   // ── Chat ───────────────────────────────────────────────────────────────────
//
//   void sendChat(String roomId, String message) {
//     _send({'type': 'chat.message', 'room_id': roomId, 'message': message});
//   }
//
//   // ── Seats ──────────────────────────────────────────────────────────────────
//
//   void requestSeat(String roomId, int seatIndex) {
//     _send({'type': 'seat.request', 'room_id': roomId, 'seat_index': seatIndex});
//   }
//
//   void respondSeat(String roomId, String userId, bool accepted, int seatIndex) {
//     _send({
//       'type':       'seat.response',
//       'room_id':    roomId,
//       'user_id':    userId,
//       'accepted':   accepted,
//       'seat_index': seatIndex,
//     });
//   }
//
//   void leaveSeat(String roomId, int seatIndex) {
//     _send({'type': 'seat.leave', 'room_id': roomId, 'seat_index': seatIndex});
//   }
//
//   // ── Gifts ──────────────────────────────────────────────────────────────────
//
//   void sendGift(String roomId, int giftId, int targetUserId, int quantity) {
//     _send({
//       'type':           'gift.send',
//       'room_id':        roomId,
//       'gift_id':        giftId,
//       'target_user_id': targetUserId,
//       'quantity':       quantity,
//     });
//   }
//
//   // ── Video call ─────────────────────────────────────────────────────────────
//
//   void sendCallRequest(String roomId, String userId) {
//     _send({'type': 'call.request', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void respondCallRequest(String roomId, String userId, bool accepted) {
//     _send({
//       'type':     'call.response',
//       'room_id':  roomId,
//       'user_id':  userId,
//       'accepted': accepted,
//     });
//   }
//
//   void leaveCall(String roomId) {
//     _send({'type': 'call.leave', 'room_id': roomId});
//   }
//
//   void kickFromCall(String roomId, String userId) {
//     _send({'type': 'call.kick', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void kickFromRoom(String roomId, String userId) {
//     _send({'type': 'mod.kick', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void banFromRoom(String roomId, String userId) {
//     _send({'type': 'mod.room_ban', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void lockSeat(String roomId, int seatIndex, bool lock) {
//     _send({'type': 'seat.lock', 'room_id': roomId, 'seat_index': seatIndex, 'lock': lock});
//   }
//
//   void deboardSeat(String roomId, int seatIndex) {
//     _send({'type': 'seat.deboard', 'room_id': roomId, 'seat_index': seatIndex});
//   }
//
//   // ── PK ─────────────────────────────────────────────────────────────────────
//
//   void sendPkInvite(String targetRoomId) {
//     _send({'type': 'pk.invite', 'target_room_id': targetRoomId});
//   }
//
//   void sendPkInviteToUser(String roomId, int targetUserId) {
//     _send({
//       'type':           'pk.invite_user',
//       'room_id':        roomId,
//       'target_user_id': targetUserId,
//     });
//   }
//
//   void sendRandomPkToggle(String roomId, bool enabled, String type) =>
//       _send({'type': 'pk.random_toggle', 'room_id': roomId, 'enabled': enabled, 'room_type': type});
//
//   void sendVideoPlay(String roomId, String videoUrl, double position) =>
//       _send({'type': 'video.play', 'room_id': roomId, 'video_url': videoUrl, 'position': position});
//
//   void sendVideoPause(String roomId, double position) =>
//       _send({'type': 'video.pause', 'room_id': roomId, 'position': position});
//
//   void sendVideoSeek(String roomId, double position) =>
//       _send({'type': 'video.seek', 'room_id': roomId, 'position': position});
//
//   void sendVideoStop(String roomId) =>
//       _send({'type': 'video.stop', 'room_id': roomId});
//
//   void sendScreenShare(String roomId, bool sharing, String? youtubeUrl) {
//     _send({
//       'type':        'screen.share',
//       'room_id':     roomId,
//       'sharing':     sharing,
//       'youtube_url': youtubeUrl,
//     });
//   }
//
//   void sendSeatEmoji(String roomId, int emojiIndex) {
//     _send({'type': 'seat.emoji', 'room_id': roomId, 'emoji_index': emojiIndex});
//   }
//
//   void sendBgChange(String roomId, String bgUrl) {
//     _send({'type': 'room.bg_change', 'room_id': roomId, 'bg_url': bgUrl});
//   }
//
//   void sendPkInviteToFollowers(String roomId) {
//     _send({'type': 'pk.invite_followers', 'room_id': roomId});
//   }
//
//   void respondPk(String pkSessionId, bool accepted) {
//     _send({
//       'type':          'pk.response',
//       'pk_session_id': pkSessionId,
//       'accepted':      accepted,
//     });
//   }
//
//   // ── Game ───────────────────────────────────────────────────────────────────
//
//   void sendGameEvent(String roomId, Map<String, dynamic> eventData) {
//     _send({'type': 'game.event', 'room_id': roomId, 'event_data': eventData});
//   }
//
//   // ── Moderation ─────────────────────────────────────────────────────────────
//
//   void kickUser(String roomId, String userId) {
//     _send({'type': 'mod.kick', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void silenceUser(String roomId, String userId, int seconds) {
//     _send({
//       'type':     'mod.silence',
//       'room_id':  roomId,
//       'user_id':  userId,
//       'duration': seconds,
//     });
//   }
//
//   // ── Private ────────────────────────────────────────────────────────────────
//
//   void _onMessage(dynamic raw) {
//     try {
//       final data = jsonDecode(raw as String) as Map<String, dynamic>;
//       final type = data['type'] as String? ?? 'unknown';
//       debugPrint('[WS] ← $type');
//
//       // Don't re-emit 'connected' from server — we emit it ourselves after handshake
//       if (type == 'connected') return;
//
//       // Server refreshed our expired JWT on reconnect — save new token silently
//       // This happens when network switches (mobile data → WiFi) cause reconnect
//       // with an expired token; server refreshes it and sends back the new one
//       if (type == 'token.refreshed') {
//         final newToken = data['token'] as String?;
//         if (newToken != null) {
//           _storage.write(key: 'auth_token', value: newToken);
//           debugPrint('[WS] Token refreshed by server — saved to storage');
//         }
//         return; // don't emit to blocs
//       }
//
//       _emit(RealtimeEvent.fromJson(data));
//     } catch (e) {
//       debugPrint('[WS] Parse error: $e  raw=$raw');
//     }
//   }
//
//   void _onError(dynamic error) {
//     if (_cleaning) return;
//     debugPrint('[WS] Error: $error');
//     _isConnected = false;
//     _emit(RealtimeEvent.error(error.toString()));
//     if (!_intentionalDisconnect) _scheduleReconnect();
//   }
//
//   void _onDone() {
//     if (_cleaning) return; // ignore close triggered by our own _cleanUp
//     debugPrint('[WS] Connection closed by server');
//     _isConnected = false;
//     _emit(RealtimeEvent.disconnected());
//     if (!_intentionalDisconnect) _scheduleReconnect();
//   }
//
//   void _scheduleReconnect() {
//     if (_intentionalDisconnect) return;
//
//     // Never give up while in a live room — user's stream must stay connected
//     // For home screen users, stop after maxRetries to save battery
//     final inRoom = _currentRoomId != null;
//     if (!inRoom && _retryCount >= _maxRetries) {
//       debugPrint('[WS] Max retries reached (not in room) — pausing reconnect');
//       return;
//     }
//
//     _retryCount++;
//
//     // In a room: fast first retry (500ms) to reconnect before grace period,
//     // then cap at 5s to keep retrying indefinitely
//     // Not in room: normal exponential backoff up to maxRetries
//     final Duration delay;
//     if (inRoom) {
//       delay = _retryCount == 1
//           ? const Duration(milliseconds: 500)
//           : Duration(seconds: (_retryCount * 2).clamp(2, 5));
//     } else {
//       delay = _reconnectDelay * _retryCount;
//     }
//
//     debugPrint('[WS] Retry $_retryCount in ${delay.inMilliseconds}ms (inRoom=$inRoom)');
//     _reconnectTimer = Timer(delay, connect);
//   }
//
//   void _startPing() {
//     _pingTimer?.cancel();
//     _pingTimer = Timer.periodic(_pingInterval, (_) {
//       if (_isConnected) {
//         _sendRaw({'type': 'ping'});
//       } else {
//         // WS dropped — attempt silent reconnect
//         // This handles the case where Agora stays connected but WS drops
//         debugPrint('[WS] Ping detected disconnection — auto-reconnecting');
//         connect();
//       }
//     });
//   }
//
//   /// Public send — for ad-hoc messages from bloc
//   void send(Map<String, dynamic> data) => _send(data);
//
//   void _send(Map<String, dynamic> data) {
//     if (!_isConnected || _channel == null) {
//       debugPrint('[WS] DROP (disconnected): ${data['type']}');
//       return;
//     }
//     _sendRaw(data);
//   }
//
//   void _sendRaw(Map<String, dynamic> data) {
//     try {
//       _channel?.sink.add(jsonEncode(data));
//       debugPrint('[WS] → ${data['type']}');
//     } catch (e) {
//       debugPrint('[WS] Send error: $e');
//     }
//   }
//
//   void _emit(RealtimeEvent event) {
//     if (!_controller.isClosed) _controller.add(event);
//   }
//
//   Future<void> _cleanUp() async {
//     _cleaning = true;
//     _pingTimer?.cancel();
//     _reconnectTimer?.cancel();
//     _pingTimer      = null;
//     _reconnectTimer = null;
//     _isConnected    = false;
//
//     final sub = _sub;
//     final ch  = _channel;
//     _sub     = null;
//     _channel = null;
//
//     try { await sub?.cancel(); } catch (_) {}
//     try { await ch?.sink.close(); } catch (_) {}
//
//     _cleaning = false;
//   }
//
//   void dispose() {
//     disconnect();
//     _controller.close();
//   }
// }
// import 'dart:async';
// import 'dart:convert';
//
// import 'package:flutter/foundation.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'package:web_socket_channel/web_socket_channel.dart';
//
// import '../constants/api_constants.dart';
// import '../models/realtime_event.dart';
//
// class RealtimeService {
//   static const _pingInterval   = Duration(seconds: 3); // aggressive ping to keep WS alive
//   static const _reconnectDelay = Duration(seconds: 3);
//   static const _maxRetries     = 10;
//   static const _connectTimeout = Duration(seconds: 10);
//
//   final FlutterSecureStorage _storage;
//
//   WebSocketChannel? _channel;
//   StreamSubscription<dynamic>? _sub;
//   Timer? _pingTimer;
//   Timer? _reconnectTimer;
//
//   final _controller = StreamController<RealtimeEvent>.broadcast();
//
//   bool    _cleaning            = false; // true during _cleanUp to suppress _onDone
//   bool    _intentionalDisconnect = false;
//   bool    _isConnected         = false;
//   int     _retryCount          = 0;
//   String? _currentRoomId;
//
//   RealtimeService({required FlutterSecureStorage storage})
//       : _storage = storage;
//
//   Stream<RealtimeEvent> get events      => _controller.stream;
//   bool                  get isConnected => _isConnected;
//
//   // ── Connect ────────────────────────────────────────────────────────────────
//
//   Future<void> connect() async {
//     await _cleanUp();
//
//     final token = await _storage.read(key: 'auth_token');
//     if (token == null) {
//       debugPrint('[WS] No token — skip connect');
//       return;
//     }
//
//     _intentionalDisconnect = false;
//     _cleaning              = false;
//
//     try {
//       final uri = Uri.parse('${ApiConstants.wsUrl}?token=$token');
//       debugPrint('[WS] Connecting → $uri');
//
//       _channel = WebSocketChannel.connect(uri);
//
//       // Wait for actual handshake
//       await _channel!.ready.timeout(
//         _connectTimeout,
//         onTimeout: () => throw TimeoutException('WS handshake timed out'),
//       );
//
//       _isConnected = true;
//       _retryCount  = 0;
//
//       _sub = _channel!.stream.listen(
//         _onMessage,
//         onError: _onError,
//         onDone:  _onDone,
//         cancelOnError: false,
//       );
//
//       _startPing();
//       _emit(RealtimeEvent.connected());
//       debugPrint('[WS] Connected ✓');
//       _retryCount = 0; // reset on successful connect
//
//       // Auto-rejoin room after network reconnect
//       // Without this, users reconnect to WS but stay invisible in the room
//       if (_currentRoomId != null) {
//         await Future.delayed(const Duration(milliseconds: 300));
//         if (_isConnected) {
//           debugPrint('[WS] Auto-rejoining room $_currentRoomId after reconnect');
//           _sendRaw({'type': 'room.join', 'room_id': _currentRoomId});
//         }
//       }
//
//     } on TimeoutException catch (e) {
//       debugPrint('[WS] Timeout: $e');
//       _isConnected = false;
//       _scheduleReconnect();
//     } catch (e) {
//       debugPrint('[WS] Connect error: $e');
//       _isConnected = false;
//       _scheduleReconnect();
//     }
//   }
//
//   /// Called after login/register — always fresh connection, no room rejoin
//   /// Called when app resumes from background — force fresh reconnect
//   Future<void> forceReconnect() async {
//     debugPrint('[WS] forceReconnect — app resumed');
//     _retryCount = 0;
//     _intentionalDisconnect = false;
//
//     // Cancel any pending reconnect timer
//     _reconnectTimer?.cancel();
//     _reconnectTimer = null;
//
//     // If already connected, verify with a ping — if no pong, reconnect
//     if (_isConnected && _channel != null) {
//       try {
//         _sendRaw({'type': 'ping'});
//         // Give it 3 seconds to respond, if not then reconnect
//         await Future.delayed(const Duration(seconds: 3));
//         if (_isConnected) {
//           debugPrint('[WS] forceReconnect — still connected, skipping');
//           return;
//         }
//       } catch (_) {}
//     }
//
//     // Disconnect cleanly then reconnect
//     _isConnected = false;
//     try {
//       await _channel?.sink.close();
//     } catch (_) {}
//     _channel = null;
//
//     // connect() already re-sends `room.join` for _currentRoomId internally
//     // (see the "Auto-rejoin room after network reconnect" block above) —
//     // sending it again here caused the server to broadcast `user.joined`
//     // twice, which showed "X joined the room" twice in chat.
//     await connect();
//   }
//
//   Future<void> reconnectWithNewToken() async {
//     _retryCount    = 0;
//     _currentRoomId = null; // clear stale room from previous session
//     await connect();
//   }
//
//   void disconnect() {
//     _intentionalDisconnect = true;
//     _currentRoomId         = null;
//     _cleanUp();
//   }
//
//   // ── Room ───────────────────────────────────────────────────────────────────
//
//   void joinRoom(String roomId) {
//     _currentRoomId = roomId;
//     _send({'type': 'room.join', 'room_id': roomId});
//   }
//
//   /// Clears the current room — call when leaving a room screen
//   void clearRoom() {
//     _currentRoomId = null;
//   }
//
//   void sendStreamEnd(String roomId) =>
//       _send({'type': 'stream.end', 'room_id': roomId});
//
//   void leaveRoom(String roomId) {
//     _send({'type': 'room.leave', 'room_id': roomId});
//     if (_currentRoomId == roomId) _currentRoomId = null;
//   }
//
//   // ── Chat ───────────────────────────────────────────────────────────────────
//
//   void sendChat(String roomId, String message) {
//     _send({'type': 'chat.message', 'room_id': roomId, 'message': message});
//   }
//
//   // ── Seats ──────────────────────────────────────────────────────────────────
//
//   void requestSeat(String roomId, int seatIndex) {
//     _send({'type': 'seat.request', 'room_id': roomId, 'seat_index': seatIndex});
//   }
//
//   void respondSeat(String roomId, String userId, bool accepted, int seatIndex) {
//     _send({
//       'type':       'seat.response',
//       'room_id':    roomId,
//       'user_id':    userId,
//       'accepted':   accepted,
//       'seat_index': seatIndex,
//     });
//   }
//
//   void leaveSeat(String roomId, int seatIndex) {
//     _send({'type': 'seat.leave', 'room_id': roomId, 'seat_index': seatIndex});
//   }
//
//   // ── Gifts ──────────────────────────────────────────────────────────────────
//
//   void sendGift(String roomId, int giftId, int targetUserId, int quantity) {
//     _send({
//       'type':           'gift.send',
//       'room_id':        roomId,
//       'gift_id':        giftId,
//       'target_user_id': targetUserId,
//       'quantity':       quantity,
//     });
//   }
//
//   // ── Video call ─────────────────────────────────────────────────────────────
//
//   void sendCallRequest(String roomId, String userId) {
//     _send({'type': 'call.request', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void respondCallRequest(String roomId, String userId, bool accepted) {
//     _send({
//       'type':     'call.response',
//       'room_id':  roomId,
//       'user_id':  userId,
//       'accepted': accepted,
//     });
//   }
//
//   void leaveCall(String roomId) {
//     _send({'type': 'call.leave', 'room_id': roomId});
//   }
//
//   void kickFromCall(String roomId, String userId) {
//     _send({'type': 'call.kick', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void kickFromRoom(String roomId, String userId) {
//     _send({'type': 'mod.kick', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void banFromRoom(String roomId, String userId) {
//     _send({'type': 'mod.room_ban', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void lockSeat(String roomId, int seatIndex, bool lock) {
//     _send({'type': 'seat.lock', 'room_id': roomId, 'seat_index': seatIndex, 'lock': lock});
//   }
//
//   void deboardSeat(String roomId, int seatIndex) {
//     _send({'type': 'seat.deboard', 'room_id': roomId, 'seat_index': seatIndex});
//   }
//
//   // ── PK ─────────────────────────────────────────────────────────────────────
//
//   void sendPkInvite(String targetRoomId) {
//     _send({'type': 'pk.invite', 'target_room_id': targetRoomId});
//   }
//
//   void sendPkInviteToUser(String roomId, int targetUserId) {
//     _send({
//       'type':           'pk.invite_user',
//       'room_id':        roomId,
//       'target_user_id': targetUserId,
//     });
//   }
//
//   void sendRandomPkToggle(String roomId, bool enabled, String type) =>
//       _send({'type': 'pk.random_toggle', 'room_id': roomId, 'enabled': enabled, 'room_type': type});
//
//   void sendVideoPlay(String roomId, String videoUrl, double position) =>
//       _send({'type': 'video.play', 'room_id': roomId, 'video_url': videoUrl, 'position': position});
//
//   void sendVideoPause(String roomId, double position) =>
//       _send({'type': 'video.pause', 'room_id': roomId, 'position': position});
//
//   void sendVideoSeek(String roomId, double position) =>
//       _send({'type': 'video.seek', 'room_id': roomId, 'position': position});
//
//   void sendVideoStop(String roomId) =>
//       _send({'type': 'video.stop', 'room_id': roomId});
//
//   void sendScreenShare(String roomId, bool sharing, String? youtubeUrl) {
//     _send({
//       'type':        'screen.share',
//       'room_id':     roomId,
//       'sharing':     sharing,
//       'youtube_url': youtubeUrl,
//     });
//   }
//
//   void sendSeatEmoji(String roomId, int emojiIndex) {
//     _send({'type': 'seat.emoji', 'room_id': roomId, 'emoji_index': emojiIndex});
//   }
//
//   void sendBgChange(String roomId, String bgUrl) {
//     _send({'type': 'room.bg_change', 'room_id': roomId, 'bg_url': bgUrl});
//   }
//
//   void sendPkInviteToFollowers(String roomId) {
//     _send({'type': 'pk.invite_followers', 'room_id': roomId});
//   }
//
//   void respondPk(String pkSessionId, bool accepted) {
//     _send({
//       'type':          'pk.response',
//       'pk_session_id': pkSessionId,
//       'accepted':      accepted,
//     });
//   }
//
//   // ── Game ───────────────────────────────────────────────────────────────────
//
//   void sendGameEvent(String roomId, Map<String, dynamic> eventData) {
//     _send({'type': 'game.event', 'room_id': roomId, 'event_data': eventData});
//   }
//
//   // ── Moderation ─────────────────────────────────────────────────────────────
//
//   void kickUser(String roomId, String userId) {
//     _send({'type': 'mod.kick', 'room_id': roomId, 'user_id': userId});
//   }
//
//   void silenceUser(String roomId, String userId, int seconds) {
//     _send({
//       'type':     'mod.silence',
//       'room_id':  roomId,
//       'user_id':  userId,
//       'duration': seconds,
//     });
//   }
//
//   // ── Private ────────────────────────────────────────────────────────────────
//
//   void _onMessage(dynamic raw) {
//     try {
//       final data = jsonDecode(raw as String) as Map<String, dynamic>;
//       final type = data['type'] as String? ?? 'unknown';
//       debugPrint('[WS] ← $type');
//
//       // Don't re-emit 'connected' from server — we emit it ourselves after handshake
//       if (type == 'connected') return;
//
//       // Server refreshed our expired JWT on reconnect — save new token silently
//       // This happens when network switches (mobile data → WiFi) cause reconnect
//       // with an expired token; server refreshes it and sends back the new one
//       if (type == 'token.refreshed') {
//         final newToken = data['token'] as String?;
//         if (newToken != null) {
//           _storage.write(key: 'auth_token', value: newToken);
//           debugPrint('[WS] Token refreshed by server — saved to storage');
//         }
//         return; // don't emit to blocs
//       }
//
//       _emit(RealtimeEvent.fromJson(data));
//     } catch (e) {
//       debugPrint('[WS] Parse error: $e  raw=$raw');
//     }
//   }
//
//   void _onError(dynamic error) {
//     if (_cleaning) return;
//     debugPrint('[WS] Error: $error');
//     _isConnected = false;
//     _emit(RealtimeEvent.error(error.toString()));
//     if (!_intentionalDisconnect) _scheduleReconnect();
//   }
//
//   void _onDone() {
//     if (_cleaning) return; // ignore close triggered by our own _cleanUp
//     debugPrint('[WS] Connection closed by server');
//     _isConnected = false;
//     _emit(RealtimeEvent.disconnected());
//     if (!_intentionalDisconnect) _scheduleReconnect();
//   }
//
//   void _scheduleReconnect() {
//     if (_intentionalDisconnect) return;
//
//     // Never give up while in a live room — user's stream must stay connected
//     // For home screen users, stop after maxRetries to save battery
//     final inRoom = _currentRoomId != null;
//     if (!inRoom && _retryCount >= _maxRetries) {
//       debugPrint('[WS] Max retries reached (not in room) — pausing reconnect');
//       return;
//     }
//
//     _retryCount++;
//
//     // In a room: fast first retry (500ms) to reconnect before grace period,
//     // then cap at 5s to keep retrying indefinitely
//     // Not in room: normal exponential backoff up to maxRetries
//     final Duration delay;
//     if (inRoom) {
//       delay = _retryCount == 1
//           ? const Duration(milliseconds: 500)
//           : Duration(seconds: (_retryCount * 2).clamp(2, 5));
//     } else {
//       delay = _reconnectDelay * _retryCount;
//     }
//
//     debugPrint('[WS] Retry $_retryCount in ${delay.inMilliseconds}ms (inRoom=$inRoom)');
//     _reconnectTimer = Timer(delay, connect);
//   }
//
//   void _startPing() {
//     _pingTimer?.cancel();
//     _pingTimer = Timer.periodic(_pingInterval, (_) {
//       if (_isConnected) {
//         _sendRaw({'type': 'ping'});
//       } else {
//         // WS dropped — attempt silent reconnect
//         // This handles the case where Agora stays connected but WS drops
//         debugPrint('[WS] Ping detected disconnection — auto-reconnecting');
//         connect();
//       }
//     });
//   }
//
//   /// Public send — for ad-hoc messages from bloc
//   void send(Map<String, dynamic> data) => _send(data);
//
//   void _send(Map<String, dynamic> data) {
//     if (!_isConnected || _channel == null) {
//       debugPrint('[WS] DROP (disconnected): ${data['type']}');
//       return;
//     }
//     _sendRaw(data);
//   }
//
//   void _sendRaw(Map<String, dynamic> data) {
//     try {
//       _channel?.sink.add(jsonEncode(data));
//       debugPrint('[WS] → ${data['type']}');
//     } catch (e) {
//       debugPrint('[WS] Send error: $e');
//     }
//   }
//
//   void _emit(RealtimeEvent event) {
//     if (!_controller.isClosed) _controller.add(event);
//   }
//
//   Future<void> _cleanUp() async {
//     _cleaning = true;
//     _pingTimer?.cancel();
//     _reconnectTimer?.cancel();
//     _pingTimer      = null;
//     _reconnectTimer = null;
//     _isConnected    = false;
//
//     final sub = _sub;
//     final ch  = _channel;
//     _sub     = null;
//     _channel = null;
//
//     try { await sub?.cancel(); } catch (_) {}
//     try { await ch?.sink.close(); } catch (_) {}
//
//     _cleaning = false;
//   }
//
//   void dispose() {
//     disconnect();
//     _controller.close();
//   }
// }
// // import 'dart:async';
// // import 'dart:convert';
// //
// // import 'package:flutter/foundation.dart';
// // import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// // import 'package:web_socket_channel/web_socket_channel.dart';
// //
// // import '../constants/api_constants.dart';
// // import '../models/realtime_event.dart';
// //
// // class RealtimeService {
// //   static const _pingInterval   = Duration(seconds: 3); // aggressive ping to keep WS alive
// //   static const _reconnectDelay = Duration(seconds: 3);
// //   static const _maxRetries     = 10;
// //   static const _connectTimeout = Duration(seconds: 10);
// //
// //   final FlutterSecureStorage _storage;
// //
// //   WebSocketChannel? _channel;
// //   StreamSubscription<dynamic>? _sub;
// //   Timer? _pingTimer;
// //   Timer? _reconnectTimer;
// //
// //   final _controller = StreamController<RealtimeEvent>.broadcast();
// //
// //   bool    _cleaning            = false; // true during _cleanUp to suppress _onDone
// //   bool    _intentionalDisconnect = false;
// //   bool    _isConnected         = false;
// //   int     _retryCount          = 0;
// //   String? _currentRoomId;
// //
// //   RealtimeService({required FlutterSecureStorage storage})
// //       : _storage = storage;
// //
// //   Stream<RealtimeEvent> get events      => _controller.stream;
// //   bool                  get isConnected => _isConnected;
// //
// //   // ── Connect ────────────────────────────────────────────────────────────────
// //
// //   Future<void> connect() async {
// //     await _cleanUp();
// //
// //     final token = await _storage.read(key: 'auth_token');
// //     if (token == null) {
// //       debugPrint('[WS] No token — skip connect');
// //       return;
// //     }
// //
// //     _intentionalDisconnect = false;
// //     _cleaning              = false;
// //
// //     try {
// //       final uri = Uri.parse('${ApiConstants.wsUrl}?token=$token');
// //       debugPrint('[WS] Connecting → $uri');
// //
// //       _channel = WebSocketChannel.connect(uri);
// //
// //       // Wait for actual handshake
// //       await _channel!.ready.timeout(
// //         _connectTimeout,
// //         onTimeout: () => throw TimeoutException('WS handshake timed out'),
// //       );
// //
// //       _isConnected = true;
// //       _retryCount  = 0;
// //
// //       _sub = _channel!.stream.listen(
// //         _onMessage,
// //         onError: _onError,
// //         onDone:  _onDone,
// //         cancelOnError: false,
// //       );
// //
// //       _startPing();
// //       _emit(RealtimeEvent.connected());
// //       debugPrint('[WS] Connected ✓');
// //       _retryCount = 0; // reset on successful connect
// //
// //       // Auto-rejoin room after network reconnect
// //       // Without this, users reconnect to WS but stay invisible in the room
// //       if (_currentRoomId != null) {
// //         await Future.delayed(const Duration(milliseconds: 300));
// //         if (_isConnected) {
// //           debugPrint('[WS] Auto-rejoining room $_currentRoomId after reconnect');
// //           _sendRaw({'type': 'room.join', 'room_id': _currentRoomId});
// //         }
// //       }
// //
// //     } on TimeoutException catch (e) {
// //       debugPrint('[WS] Timeout: $e');
// //       _isConnected = false;
// //       _scheduleReconnect();
// //     } catch (e) {
// //       debugPrint('[WS] Connect error: $e');
// //       _isConnected = false;
// //       _scheduleReconnect();
// //     }
// //   }
// //
// //   /// Called after login/register — always fresh connection, no room rejoin
// //   /// Called when app resumes from background — force fresh reconnect
// //   Future<void> forceReconnect() async {
// //     debugPrint('[WS] forceReconnect — app resumed');
// //     _retryCount = 0;
// //     _intentionalDisconnect = false;
// //
// //     // Cancel any pending reconnect timer
// //     _reconnectTimer?.cancel();
// //     _reconnectTimer = null;
// //
// //     // If already connected, verify with a ping — if no pong, reconnect
// //     if (_isConnected && _channel != null) {
// //       try {
// //         _sendRaw({'type': 'ping'});
// //         // Give it 3 seconds to respond, if not then reconnect
// //         await Future.delayed(const Duration(seconds: 3));
// //         if (_isConnected) {
// //           debugPrint('[WS] forceReconnect — still connected, skipping');
// //           return;
// //         }
// //       } catch (_) {}
// //     }
// //
// //     // Disconnect cleanly then reconnect
// //     _isConnected = false;
// //     try {
// //       await _channel?.sink.close();
// //     } catch (_) {}
// //     _channel = null;
// //
// //     await connect();
// //
// //     // Rejoin room if we were in one
// //     if (_currentRoomId != null) {
// //       await Future.delayed(const Duration(milliseconds: 300));
// //       if (_isConnected && _currentRoomId != null) {
// //         debugPrint('[WS] forceReconnect — rejoining $_currentRoomId');
// //         _sendRaw({'type': 'room.join', 'room_id': _currentRoomId});
// //       }
// //     }
// //   }
// //
// //   Future<void> reconnectWithNewToken() async {
// //     _retryCount    = 0;
// //     _currentRoomId = null; // clear stale room from previous session
// //     await connect();
// //   }
// //
// //   void disconnect() {
// //     _intentionalDisconnect = true;
// //     _currentRoomId         = null;
// //     _cleanUp();
// //   }
// //
// //   // ── Room ───────────────────────────────────────────────────────────────────
// //
// //   void joinRoom(String roomId) {
// //     _currentRoomId = roomId;
// //     _send({'type': 'room.join', 'room_id': roomId});
// //   }
// //
// //   /// Clears the current room — call when leaving a room screen
// //   void clearRoom() {
// //     _currentRoomId = null;
// //   }
// //
// //   void sendStreamEnd(String roomId) =>
// //       _send({'type': 'stream.end', 'room_id': roomId});
// //
// //   void leaveRoom(String roomId) {
// //     _send({'type': 'room.leave', 'room_id': roomId});
// //     if (_currentRoomId == roomId) _currentRoomId = null;
// //   }
// //
// //   // ── Chat ───────────────────────────────────────────────────────────────────
// //
// //   void sendChat(String roomId, String message) {
// //     _send({'type': 'chat.message', 'room_id': roomId, 'message': message});
// //   }
// //
// //   // ── Seats ──────────────────────────────────────────────────────────────────
// //
// //   void requestSeat(String roomId, int seatIndex) {
// //     _send({'type': 'seat.request', 'room_id': roomId, 'seat_index': seatIndex});
// //   }
// //
// //   void respondSeat(String roomId, String userId, bool accepted, int seatIndex) {
// //     _send({
// //       'type':       'seat.response',
// //       'room_id':    roomId,
// //       'user_id':    userId,
// //       'accepted':   accepted,
// //       'seat_index': seatIndex,
// //     });
// //   }
// //
// //   void leaveSeat(String roomId, int seatIndex) {
// //     _send({'type': 'seat.leave', 'room_id': roomId, 'seat_index': seatIndex});
// //   }
// //
// //   // ── Gifts ──────────────────────────────────────────────────────────────────
// //
// //   void sendGift(String roomId, int giftId, int targetUserId, int quantity) {
// //     _send({
// //       'type':           'gift.send',
// //       'room_id':        roomId,
// //       'gift_id':        giftId,
// //       'target_user_id': targetUserId,
// //       'quantity':       quantity,
// //     });
// //   }
// //
// //   // ── Video call ─────────────────────────────────────────────────────────────
// //
// //   void sendCallRequest(String roomId, String userId) {
// //     _send({'type': 'call.request', 'room_id': roomId, 'user_id': userId});
// //   }
// //
// //   void respondCallRequest(String roomId, String userId, bool accepted) {
// //     _send({
// //       'type':     'call.response',
// //       'room_id':  roomId,
// //       'user_id':  userId,
// //       'accepted': accepted,
// //     });
// //   }
// //
// //   void leaveCall(String roomId) {
// //     _send({'type': 'call.leave', 'room_id': roomId});
// //   }
// //
// //   void kickFromCall(String roomId, String userId) {
// //     _send({'type': 'call.kick', 'room_id': roomId, 'user_id': userId});
// //   }
// //
// //   void kickFromRoom(String roomId, String userId) {
// //     _send({'type': 'mod.kick', 'room_id': roomId, 'user_id': userId});
// //   }
// //
// //   void banFromRoom(String roomId, String userId) {
// //     _send({'type': 'mod.room_ban', 'room_id': roomId, 'user_id': userId});
// //   }
// //
// //   void lockSeat(String roomId, int seatIndex, bool lock) {
// //     _send({'type': 'seat.lock', 'room_id': roomId, 'seat_index': seatIndex, 'lock': lock});
// //   }
// //
// //   void deboardSeat(String roomId, int seatIndex) {
// //     _send({'type': 'seat.deboard', 'room_id': roomId, 'seat_index': seatIndex});
// //   }
// //
// //   // ── PK ─────────────────────────────────────────────────────────────────────
// //
// //   void sendPkInvite(String targetRoomId) {
// //     _send({'type': 'pk.invite', 'target_room_id': targetRoomId});
// //   }
// //
// //   void sendPkInviteToUser(String roomId, int targetUserId) {
// //     _send({
// //       'type':           'pk.invite_user',
// //       'room_id':        roomId,
// //       'target_user_id': targetUserId,
// //     });
// //   }
// //
// //   void sendRandomPkToggle(String roomId, bool enabled, String type) =>
// //       _send({'type': 'pk.random_toggle', 'room_id': roomId, 'enabled': enabled, 'room_type': type});
// //
// //   void sendVideoPlay(String roomId, String videoUrl, double position) =>
// //       _send({'type': 'video.play', 'room_id': roomId, 'video_url': videoUrl, 'position': position});
// //
// //   void sendVideoPause(String roomId, double position) =>
// //       _send({'type': 'video.pause', 'room_id': roomId, 'position': position});
// //
// //   void sendVideoSeek(String roomId, double position) =>
// //       _send({'type': 'video.seek', 'room_id': roomId, 'position': position});
// //
// //   void sendVideoStop(String roomId) =>
// //       _send({'type': 'video.stop', 'room_id': roomId});
// //
// //   void sendScreenShare(String roomId, bool sharing, String? youtubeUrl) {
// //     _send({
// //       'type':        'screen.share',
// //       'room_id':     roomId,
// //       'sharing':     sharing,
// //       'youtube_url': youtubeUrl,
// //     });
// //   }
// //
// //   void sendSeatEmoji(String roomId, int emojiIndex) {
// //     _send({'type': 'seat.emoji', 'room_id': roomId, 'emoji_index': emojiIndex});
// //   }
// //
// //   void sendBgChange(String roomId, String bgUrl) {
// //     _send({'type': 'room.bg_change', 'room_id': roomId, 'bg_url': bgUrl});
// //   }
// //
// //   void sendPkInviteToFollowers(String roomId) {
// //     _send({'type': 'pk.invite_followers', 'room_id': roomId});
// //   }
// //
// //   void respondPk(String pkSessionId, bool accepted) {
// //     _send({
// //       'type':          'pk.response',
// //       'pk_session_id': pkSessionId,
// //       'accepted':      accepted,
// //     });
// //   }
// //
// //   // ── Game ───────────────────────────────────────────────────────────────────
// //
// //   void sendGameEvent(String roomId, Map<String, dynamic> eventData) {
// //     _send({'type': 'game.event', 'room_id': roomId, 'event_data': eventData});
// //   }
// //
// //   // ── Moderation ─────────────────────────────────────────────────────────────
// //
// //   void kickUser(String roomId, String userId) {
// //     _send({'type': 'mod.kick', 'room_id': roomId, 'user_id': userId});
// //   }
// //
// //   void silenceUser(String roomId, String userId, int seconds) {
// //     _send({
// //       'type':     'mod.silence',
// //       'room_id':  roomId,
// //       'user_id':  userId,
// //       'duration': seconds,
// //     });
// //   }
// //
// //   // ── Private ────────────────────────────────────────────────────────────────
// //
// //   void _onMessage(dynamic raw) {
// //     try {
// //       final data = jsonDecode(raw as String) as Map<String, dynamic>;
// //       final type = data['type'] as String? ?? 'unknown';
// //       debugPrint('[WS] ← $type');
// //
// //       // Don't re-emit 'connected' from server — we emit it ourselves after handshake
// //       if (type == 'connected') return;
// //
// //       // Server refreshed our expired JWT on reconnect — save new token silently
// //       // This happens when network switches (mobile data → WiFi) cause reconnect
// //       // with an expired token; server refreshes it and sends back the new one
// //       if (type == 'token.refreshed') {
// //         final newToken = data['token'] as String?;
// //         if (newToken != null) {
// //           _storage.write(key: 'auth_token', value: newToken);
// //           debugPrint('[WS] Token refreshed by server — saved to storage');
// //         }
// //         return; // don't emit to blocs
// //       }
// //
// //       _emit(RealtimeEvent.fromJson(data));
// //     } catch (e) {
// //       debugPrint('[WS] Parse error: $e  raw=$raw');
// //     }
// //   }
// //
// //   void _onError(dynamic error) {
// //     if (_cleaning) return;
// //     debugPrint('[WS] Error: $error');
// //     _isConnected = false;
// //     _emit(RealtimeEvent.error(error.toString()));
// //     if (!_intentionalDisconnect) _scheduleReconnect();
// //   }
// //
// //   void _onDone() {
// //     if (_cleaning) return; // ignore close triggered by our own _cleanUp
// //     debugPrint('[WS] Connection closed by server');
// //     _isConnected = false;
// //     _emit(RealtimeEvent.disconnected());
// //     if (!_intentionalDisconnect) _scheduleReconnect();
// //   }
// //
// //   void _scheduleReconnect() {
// //     if (_intentionalDisconnect) return;
// //
// //     // Never give up while in a live room — user's stream must stay connected
// //     // For home screen users, stop after maxRetries to save battery
// //     final inRoom = _currentRoomId != null;
// //     if (!inRoom && _retryCount >= _maxRetries) {
// //       debugPrint('[WS] Max retries reached (not in room) — pausing reconnect');
// //       return;
// //     }
// //
// //     _retryCount++;
// //
// //     // In a room: fast first retry (500ms) to reconnect before grace period,
// //     // then cap at 5s to keep retrying indefinitely
// //     // Not in room: normal exponential backoff up to maxRetries
// //     final Duration delay;
// //     if (inRoom) {
// //       delay = _retryCount == 1
// //           ? const Duration(milliseconds: 500)
// //           : Duration(seconds: (_retryCount * 2).clamp(2, 5));
// //     } else {
// //       delay = _reconnectDelay * _retryCount;
// //     }
// //
// //     debugPrint('[WS] Retry $_retryCount in ${delay.inMilliseconds}ms (inRoom=$inRoom)');
// //     _reconnectTimer = Timer(delay, connect);
// //   }
// //
// //   void _startPing() {
// //     _pingTimer?.cancel();
// //     _pingTimer = Timer.periodic(_pingInterval, (_) {
// //       if (_isConnected) {
// //         _sendRaw({'type': 'ping'});
// //       } else {
// //         // WS dropped — attempt silent reconnect
// //         // This handles the case where Agora stays connected but WS drops
// //         debugPrint('[WS] Ping detected disconnection — auto-reconnecting');
// //         connect();
// //       }
// //     });
// //   }
// //
// //   /// Public send — for ad-hoc messages from bloc
// //   void send(Map<String, dynamic> data) => _send(data);
// //
// //   void _send(Map<String, dynamic> data) {
// //     if (!_isConnected || _channel == null) {
// //       debugPrint('[WS] DROP (disconnected): ${data['type']}');
// //       return;
// //     }
// //     _sendRaw(data);
// //   }
// //
// //   void _sendRaw(Map<String, dynamic> data) {
// //     try {
// //       _channel?.sink.add(jsonEncode(data));
// //       debugPrint('[WS] → ${data['type']}');
// //     } catch (e) {
// //       debugPrint('[WS] Send error: $e');
// //     }
// //   }
// //
// //   void _emit(RealtimeEvent event) {
// //     if (!_controller.isClosed) _controller.add(event);
// //   }
// //
// //   Future<void> _cleanUp() async {
// //     _cleaning = true;
// //     _pingTimer?.cancel();
// //     _reconnectTimer?.cancel();
// //     _pingTimer      = null;
// //     _reconnectTimer = null;
// //     _isConnected    = false;
// //
// //     final sub = _sub;
// //     final ch  = _channel;
// //     _sub     = null;
// //     _channel = null;
// //
// //     try { await sub?.cancel(); } catch (_) {}
// //     try { await ch?.sink.close(); } catch (_) {}
// //
// //     _cleaning = false;
// //   }
// //
// //   void dispose() {
// //     disconnect();
// //     _controller.close();
// //   }
// // }
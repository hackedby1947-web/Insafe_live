/// live_stability_v2: every live-stability timing value of the app in ONE
/// place. (Server values are in the backend's config/live.php.)
class LiveConstants {
  LiveConstants._();

  // ── WebSocket ────────────────────────────────────────────────────────────
  /// Ping interval. Kept at 3 s on purpose: the server delivers queued
  /// broadcasts and direct messages on each ping tick.
  static const wsPingInterval = Duration(seconds: 3);

  /// No message (pong or anything) for this long = the socket is dead even if
  /// it still looks open → reconnect.
  static const wsDeadAfter = Duration(seconds: 45);

  /// On resume / network change: wait this long for a pong before reconnecting.
  static const wsPongCheck = Duration(seconds: 3);

  /// Reconnect backoff steps in seconds (+0–0.5 s jitter), last one repeats.
  static const wsBackoffSeconds = [1, 2, 4, 8, 15];

  /// A second room.join for the same room on the same socket within this time
  /// is dropped (auto re-join + bloc re-join after a reconnect).
  static const joinDedupe = Duration(seconds: 1);

  // ── Room sync ────────────────────────────────────────────────────────────
  /// Periodic room.sync (participants, viewer count, room status).
  static const syncInterval = Duration(seconds: 25);

  /// After a (re)connect, ask for room.sync once after this delay — the
  /// re-join is sent first, so the server already knows the socket.
  static const syncAfterConnect = Duration(milliseconds: 1500);

  // ── Host ─────────────────────────────────────────────────────────────────
  /// HTTP heartbeat (main isolate and foreground-service isolate).
  static const heartbeatInterval = Duration(seconds: 30);

  /// Foreground isolate heartbeat = every Nth repeat event (repeat = 5 s).
  static const isolateHeartbeatEveryTicks = 6;

  /// Host: server says the room is closed → heartbeat tries before giving up.
  static const recoverAttempts = 3;
  static const recoverDelay = Duration(seconds: 3);

  /// Keep the camera running while the app is in the background (Android:
  /// the foreground service has the camera type). false = old behaviour
  /// (camera off on pause, back on resume).
  static const keepCameraInBackground = false;

  // ── Viewer ───────────────────────────────────────────────────────────────
  /// Viewer: the server closed the room by a job (not the host's End live) →
  /// wait this long for room.reopened before leaving.
  static const waitForHost = Duration(seconds: 120);

  // ── Call guests / tiles ──────────────────────────────────────────────────
  /// Guest: not in the server's call list this long while the app thinks it
  /// is in the call → re-announce once (room.join with in_call).
  static const guestMissingReannounce = Duration(seconds: 15);

  /// …and if still missing this long after the re-announce → leave the call
  /// role cleanly (no ghost audio).
  static const guestMissingLeave = Duration(seconds: 10);

  // ── RTC (Agora) ──────────────────────────────────────────────────────────
  /// Host/guest: RTC not connected or not publishing this long → re-join the
  /// channel and re-publish.
  static const rtcBadRejoin = Duration(seconds: 20);

  /// Local mic/camera failed or stopped → recovery steps (delays before each
  /// step): 1) enable + unmute, 2) re-publish, 3) re-join the channel.
  static const mediaRecoverySteps = [
    Duration(seconds: 1),
    Duration(seconds: 3),
    Duration(seconds: 8),
  ];

  // ── audio_board_v3 ───────────────────────────────────────────────────────
  /// A seat request / seat invitation expires after this (server: 60 s too).
  static const seatRequestTtl = Duration(seconds: 60);
  static const seatInviteTtl  = Duration(seconds: 60);

  /// Music sheet progress bar refresh while the sheet is open.
  static const musicProgressPoll = Duration(seconds: 1);

  /// Default volumes (0–100) until the user moves the sliders.
  static const musicDefaultVolume = 60;
  static const micDefaultVolume   = 100;

  // ── live_auto_end_v1 ─────────────────────────────────────────────────────
  /// App removed from recent apps → the native End Live request times out
  /// after this (connect and read each).
  static const autoEndTimeout = Duration(seconds: 3);

  // ── seat_call_fix_v1 ─────────────────────────────────────────────────────
  /// A video call request expires after this (server: call_request_ttl 60 s).
  static const callRequestTtl = Duration(seconds: 60);

  // ── board_join_fix ───────────────────────────────────────────────────────
  /// Seat tap: no answer from the server in this time → clear error.
  static const seatTapAnswerTimeout = Duration(seconds: 8);

  // ── reconnect_chat_fix ───────────────────────────────────────────────────
  /// room.join not answered (room.join_ack / room.state) in this time →
  /// rebuild the socket (backoff = wsBackoffSeconds).
  static const wsJoinWatchdog = Duration(seconds: 12);

  /// Health check while in a room: socket down with no reconnect planned, or a
  /// connect attempt older than wsConnectStuckAfter → start a new attempt.
  static const wsWatchdog          = Duration(seconds: 12);
  static const wsConnectStuckAfter = Duration(seconds: 25);

  /// Chat: no chat.ack in this time → the message shows "Not sent".
  static const chatAckTimeout = Duration(seconds: 6);

  /// Unacked messages younger than this are re-sent ONCE after a reconnect.
  static const chatResendWindow = Duration(seconds: 60);

  /// Call request: no call.request_ack in this time → retry once, then
  /// "Host is reconnecting, please try again".
  static const callRequestAckTimeout = Duration(seconds: 5);
}

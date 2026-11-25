import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:permission_handler/permission_handler.dart';

import '../constants/api_constants.dart';
import '../constants/live_constants.dart';

// ── Entry point for the foreground task isolate ───────────────────────────────

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(_LiveTaskHandler());
}

// live_stability: keys shared with the task isolate (no secrets — the token is
// never copied to plain storage).
const _kHbRoom = 'hb_room_id';
const _kHbUrl  = 'hb_base_url';

// live_stability_v2: messages between the main isolate and the task isolate.
const _kMsgToken     = 'auth_token'; // main → task: {'auth_token': '<jwt>'} (memory only)
const _kMsgNeedToken = 'need_token'; // task → main: please send a fresh token

// ── Task handler ──────────────────────────────────────────────────────────────

class _LiveTaskHandler extends TaskHandler {
  int _ticks = 0; // repeat event every 5 s → heartbeat every 6th tick (30 s)

  /// live_stability_v2: token handed over by the main isolate through the
  /// task's own data channel (kept in memory only). Fallback: secure storage.
  String? _token;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    FlutterForegroundTask.sendDataToMain(_kMsgNeedToken);
  }

  @override
  Future<void> onRepeatEvent(DateTime timestamp) async {
    FlutterForegroundTask.sendDataToMain('ping');
    if (++_ticks % LiveConstants.isolateHeartbeatEveryTicks == 0) await _hostHeartbeat();
  }

  /// live_stability: second host heartbeat from this isolate, which keeps
  /// running while the main isolate's timers are throttled (screen off,
  /// background). Plain HTTP + one retry. A failure is retried at the next
  /// tick. 401 → asks the main isolate for a fresh token.
  Future<void> _hostHeartbeat() async {
    try {
      final roomId = await FlutterForegroundTask.getData<String>(key: _kHbRoom);
      final base   = await FlutterForegroundTask.getData<String>(key: _kHbUrl);
      if (roomId == null || roomId.isEmpty || base == null || base.isEmpty) return;
      var token = _token;
      if (token == null || token.isEmpty) {
        try {
          token = await const FlutterSecureStorage().read(key: 'auth_token');
        } catch (_) {
          token = null; // plugin not usable in this isolate → wait for the main isolate
        }
      }
      if (token == null || token.isEmpty) {
        if (kDebugMode) debugPrint('[LIVE-HEALTH] isolate heartbeat: no token yet → asking main isolate');
        FlutterForegroundTask.sendDataToMain(_kMsgNeedToken);
        return;
      }

      for (var attempt = 0; attempt < 2; attempt++) {
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
        try {
          final req = await client.postUrl(Uri.parse('$base/rooms/$roomId/heartbeat'));
          req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
          req.headers.set(HttpHeaders.acceptHeader, 'application/json');
          final res = await req.close().timeout(const Duration(seconds: 10));
          final body = await res.transform(utf8.decoder).join();
          if (kDebugMode) {
            String? status;
            try { status = (jsonDecode(body) as Map)['room_status'] as String?; } catch (_) {}
            debugPrint('[LIVE-HEALTH] isolate heartbeat ${res.statusCode} room_status=${status ?? "?"}');
          }
          if (res.statusCode == 401) {
            // live_stability_v2: expired token → drop it, ask the main isolate
            // (its API client refreshes tokens); the next tick retries.
            _token = null;
            FlutterForegroundTask.sendDataToMain(_kMsgNeedToken);
            return;
          }
          if (res.statusCode < 500) return; // 2xx ok; other 4xx → main isolate handles
        } catch (_) {
          if (kDebugMode) debugPrint('[LIVE-HEALTH] isolate heartbeat failed (attempt ${attempt + 1})');
        } finally {
          client.close(force: true);
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    } catch (_) {}
  }

  // @override
  // Future<void> onDestroy(DateTime timestamp) async {}
  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    // আগের বডি এখানেই থাকবে
  }

  @override
  void onReceiveData(Object data) {
    // live_stability_v2: fresh token from the main isolate (memory only).
    if (data is Map && data[_kMsgToken] is String) {
      _token = data[_kMsgToken] as String;
    }
  }

  @override
  void onNotificationButtonPressed(String id) {
    if (id == 'stop') FlutterForegroundTask.stopService();
  }

  @override
  void onNotificationPressed() {}

  @override
  void onNotificationDismissed() {}
}

// ── Public API ────────────────────────────────────────────────────────────────

class LiveForegroundService {
  static bool _initialized        = false;
  static bool _batteryPromptShown = false; // in-memory guard for this session

  static const _batteryPromptKey = 'battery_opt_requested';

  static void _init() {
    if (_initialized) return;
    _initialized = true;

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId:          'king_live_channel',
        channelName:        'King Live Pro',
        channelDescription: 'Keeps your live stream active in background',
        channelImportance:  NotificationChannelImportance.LOW,
        priority:           NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound:        false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction:   ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  /// Request battery optimization exemption ONCE EVER.
  /// Stores a flag in SharedPreferences so we never ask again.
  static Future<void> _requestBatteryOptOnce() async {
    // In-memory check — skip if already requested this session
    if (_batteryPromptShown) return;

    // Check if system already granted
    final alreadyIgnoring =
        await FlutterForegroundTask.isIgnoringBatteryOptimizations;
    if (alreadyIgnoring) {
      _batteryPromptShown = true;
      return;
    }

    // Check persistent flag — only show dialog once ever
    final prefs     = await SharedPreferences.getInstance();
    final requested = prefs.getBool(_batteryPromptKey) ?? false;
    if (requested) {
      _batteryPromptShown = true;
      return;
    }

    // Show dialog for the first and only time
    _batteryPromptShown = true;
    await prefs.setBool(_batteryPromptKey, true);
    await FlutterForegroundTask.requestIgnoreBatteryOptimization();
  }

  /// Call when entering a live room (host or viewer)
  static Future<void> start({
    required String title,
    required String body,
  }) async {
    _init();

    // Request battery exemption only once ever — never shows dialog again
    await _requestBatteryOptOnce();

    _lastTitle = title;
    _lastBody  = body;
    final types = await _grantedMediaTypes();

    final isRunning = await FlutterForegroundTask.isRunningService;
    if (isRunning) {
      await FlutterForegroundTask.updateService(
        notificationTitle: title,
        notificationText:  body,
      );
    } else if (types.isEmpty && Platform.isAndroid) {
      // live_stability_v2: Android 14+ refuses a camera/microphone foreground
      // service before the permission is granted (first live ever). Start it
      // after the room has the permissions (ensureMediaTypes).
      if (kDebugMode) debugPrint('[LIVE-HEALTH] foreground service waits for mic/camera permission');
    } else {
      await FlutterForegroundTask.startService(
        serviceId:         1001,
        notificationTitle: title,
        notificationText:  body,
        callback:          startCallback,
        serviceTypes:      Platform.isAndroid ? types : null,
      );
      _startedTypes = types.length;
    }
  }

  /// Call when leaving a live room
  static Future<void> stop() async {
    _startedTypes = 0;
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }

  // ── live_stability_v2 ──────────────────────────────────────────────────────

  static String _lastTitle = '';
  static String _lastBody  = '';
  static int    _startedTypes = 0;
  static bool   _portReady = false;

  /// Microphone / camera foreground-service types the user has granted.
  static Future<List<ForegroundServiceTypes>> _grantedMediaTypes() async {
    final out = <ForegroundServiceTypes>[];
    try {
      if (await Permission.microphone.isGranted) out.add(ForegroundServiceTypes.microphone);
      if (await Permission.camera.isGranted) out.add(ForegroundServiceTypes.camera);
    } catch (_) {}
    return out;
  }

  /// Call after the room joined (permissions are granted by then): starts the
  /// service if it waited for permissions, or restarts it once if it runs with
  /// fewer media types than now granted (Android 14+ keeps the mic/camera only
  /// for the declared types while the app is in the background).
  static Future<void> ensureMediaTypes() async {
    if (!Platform.isAndroid || _lastTitle.isEmpty) return;
    try {
      final types = await _grantedMediaTypes();
      if (types.isEmpty) return;
      final running = await FlutterForegroundTask.isRunningService;
      if (running && types.length <= _startedTypes) return;
      if (running) await FlutterForegroundTask.stopService();
      _init();
      await FlutterForegroundTask.startService(
        serviceId:         1001,
        notificationTitle: _lastTitle,
        notificationText:  _lastBody,
        callback:          startCallback,
        serviceTypes:      types,
      );
      _startedTypes = types.length;
      if (kDebugMode) debugPrint('[LIVE-HEALTH] foreground service types=${types.length}');
    } catch (e) {
      if (kDebugMode) debugPrint('[LIVE-HEALTH] foreground service start failed: $e');
    }
  }

  /// Receive "need_token" from the task isolate and answer with the current
  /// token (memory-only channel, never written to plain storage).
  static void _ensurePort() {
    if (_portReady) return;
    _portReady = true;
    try {
      FlutterForegroundTask.initCommunicationPort();
      FlutterForegroundTask.addTaskDataCallback((data) {
        if (data == _kMsgNeedToken) pushToken();
      });
    } catch (_) {}
  }

  /// Hand the current auth token to the task isolate. Called when the host
  /// heartbeat starts, after every main heartbeat (so a refreshed token
  /// reaches the isolate within 30 s) and when the isolate asks.
  static Future<void> pushToken() async {
    try {
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      if (token != null && token.isNotEmpty) {
        FlutterForegroundTask.sendDataToTask({_kMsgToken: token});
      }
    } catch (_) {}
  }

  /// live_stability: tell the foreground isolate which room to heartbeat for
  /// (host only). Room id and API base URL only — the token goes through the
  /// memory channel (pushToken).
  static Future<void> setHostHeartbeat(String roomId) async {
    try {
      _ensurePort();
      await FlutterForegroundTask.saveData(key: _kHbRoom, value: roomId);
      await FlutterForegroundTask.saveData(key: _kHbUrl, value: ApiConstants.baseUrl);
      await pushToken();
    } catch (_) {}
  }

  static Future<void> clearHostHeartbeat() async {
    try {
      await FlutterForegroundTask.removeData(key: _kHbRoom);
    } catch (_) {}
  }
}
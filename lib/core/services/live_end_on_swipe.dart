import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';

import '../constants/api_constants.dart';
import '../constants/live_constants.dart';

/// live_auto_end_v1: while the HOST is live, a native Android service watches
/// for the app being removed from the recent apps and then ends the live with
/// the existing End Live request (see LiveEndOnSwipeService.kt). Minimizing
/// does nothing. Android only (iOS is not shipped).
class LiveEndOnSwipe {
  LiveEndOnSwipe._();

  static const _channel = MethodChannel('kinglive/live_end_on_swipe');
  static String? _roomId;

  static Future<void> start({required String roomId, required bool isVideo}) async {
    if (!Platform.isAndroid || roomId.isEmpty || _roomId == roomId) return; // no duplicate start
    try {
      // The service needs the mic permission for its foreground type.
      if (!await Permission.microphone.isGranted) return;
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      if (token == null || token.isEmpty) return;
      final ok = await _channel.invokeMethod<bool>('start', {
        'room_id':    roomId,
        'end_url':    '${ApiConstants.baseUrl}/rooms/$roomId/end',
        'token':      token,
        'is_video':   isVideo,
        'timeout_ms': LiveConstants.autoEndTimeout.inMilliseconds,
        'title':      '🔴 You are live!',
        'body':       'Tap to return to the stream',
      });
      if (ok == true) _roomId = roomId;
      if (kDebugMode) debugPrint('[LIVE-HEALTH] end-on-swipe watcher started=$ok');
    } catch (e) {
      if (kDebugMode) debugPrint('[LIVE-HEALTH] end-on-swipe start failed: ${e.runtimeType}');
    }
  }

  /// Keep the saved token fresh (called after each host heartbeat).
  static Future<void> refreshToken() async {
    if (!Platform.isAndroid || _roomId == null) return;
    try {
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      if (token != null && token.isNotEmpty) {
        await _channel.invokeMethod('updateToken', {'token': token});
      }
    } catch (_) {}
  }

  /// Live ended normally / logout: forget the live, stop the service.
  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    _roomId = null;
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {}
  }
}

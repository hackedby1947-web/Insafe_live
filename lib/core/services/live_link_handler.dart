import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/bloc/auth_bloc.dart';
import '../api/room_api.dart';
import '../di/injection.dart';
import '../router/app_router.dart';

/// Opens shared live links: `https://insafapi.insafelive.com/live/{uuid}`
///
///  * Cold start / not logged in: the room id is kept until the user is
///    logged in and the splash/login screens are gone, then it is opened.
///  * Already in a live room: the current room is closed through its normal
///    dispose → LeaveRoomEvent, then the new room is opened. Same room → no-op.
///    Hosting a live → the link is ignored with a message (the live is never
///    ended by a link).
///  * Ended / missing / banned / private room → short message, no navigation.
///
/// Everything else (other hosts, paths, schemes, non-UUID ids) is ignored.
class LiveLinkHandler {
  LiveLinkHandler._();
  static final LiveLinkHandler instance = LiveLinkHandler._();

  static const _host = 'insafapi.insafelive.com';
  static final _uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
  static const _debounce = Duration(seconds: 3);
  static const _authPaths = {'/', '/auth', '/register', '/forgot-password'};

  String?   _pending;
  String?   _lastId;
  DateTime? _lastAt;
  bool      _busy         = false;
  bool      _routerHooked = false;
  BuildContext? _dialogCtx;

  /// Room UUID from a valid live link, otherwise null.
  static String? roomIdFrom(Uri uri) {
    if (uri.scheme != 'https' || uri.host.toLowerCase() != _host) return null;
    final seg = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (seg.length != 2 || seg[0] != 'live' || !_uuid.hasMatch(seg[1])) {
      return null;
    }
    return seg[1].toLowerCase();
  }

  /// Entry point for app_links (initial link and link stream).
  void handle(Uri uri) {
    final id = roomIdFrom(uri);
    if (id == null) return;

    final now = DateTime.now();
    if (id == _lastId && _lastAt != null && now.difference(_lastAt!) < _debounce) {
      return; // same link delivered twice (initial + stream, double tap)
    }
    _lastId  = id;
    _lastAt  = now;
    _pending = id;

    if (!_routerHooked) {
      _routerHooked = true;
      // Re-check whenever the location changes (splash → home, login → home).
      AppRouter.router.routerDelegate.addListener(tryOpenPending);
    }
    tryOpenPending();
  }

  /// Opens the pending room once the user is logged in and past splash/login.
  /// Also called from the AuthBloc listener in main.dart.
  void tryOpenPending() {
    final id = _pending;
    if (id == null || _busy) return;

    final ctx = AppRouter.navigatorKey.currentContext;
    if (ctx == null) return;

    final auth = ctx.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) return; // keep it until login finishes

    if (_authPaths.contains(_currentUri.path)) return; // splash / login still up

    _pending = null;
    _busy    = true;
    // Never navigate from inside a router notification / build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _open(id));
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Uri get _currentUri =>
      AppRouter.router.routerDelegate.currentConfiguration.uri;

  Future<void> _open(String id) async {
    try {
      final ctx = AppRouter.navigatorKey.currentContext;
      if (ctx == null || !ctx.mounted) return;

      final loc    = _currentUri;
      final seg    = loc.pathSegments;
      final inRoom = seg.length >= 2 && (seg[0] == 'live' || seg[0] == 'feed');

      if (inRoom && seg[1].toLowerCase() == id) return; // already watching it
      if (inRoom && loc.queryParameters['host'] == 'true') {
        _message('You are live now. End your live to join another one.');
        return;
      }

      final auth = ctx.read<AuthBloc>().state;
      final myId = auth is AuthAuthenticated ? '${auth.user.id}' : '';

      _showLoading(ctx);
      await WidgetsBinding.instance.endOfFrame; // dialog built → can be closed
      Map<String, dynamic>? room;
      String? error;
      try {
        // Same request LiveRoomScreen makes; RoomApi keeps the result for the
        // join (single use, 30 s), so the room is not fetched twice.
        final res = await getIt<RoomApi>()
            .prefetchRoom(id)
            .timeout(const Duration(seconds: 15));
        room = res['room'] is Map
            ? Map<String, dynamic>.from(res['room'] as Map)
            : null;
        if (room == null) error = 'This live has ended';
      } on DioException catch (e) {
        final code = e.response?.statusCode;
        error = code == 404
            ? 'This live has ended'
            : code == 403
                ? "You can't join this live."
                : "Couldn't open this live. Check your internet and try again.";
      } on TimeoutException {
        error = "Couldn't open this live. Check your internet and try again.";
      } catch (_) {
        error = "Couldn't open this live.";
      } finally {
        _hideLoading();
      }

      if (error == null && room != null) {
        if (room['status'] != 'live') {
          error = 'This live has ended';
        } else if (room['is_password_protected'] == true &&
            '${room['host_user_id']}' != myId) {
          error = 'This live is private. Open it from the home screen to enter the password.';
        }
      }
      if (error != null) {
        _message(error);
        return;
      }

      if (inRoom) {
        // Pops the current LiveRoomScreen → its dispose sends LeaveRoomEvent
        // (Agora leave + WS leave). Give it a moment, like the existing
        // "stream ended" flow does, before joining the next room.
        AppRouter.router.go('/home');
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }

      AppRouter.router.push('/live/$id',
          extra: {'thumbnailUrl': room!['thumbnail_url'] as String?});
    } catch (e) {
      debugPrint('[LiveLink] open failed: $e');
    } finally {
      _busy = false;
      if (_pending != null) tryOpenPending(); // a newer link arrived meanwhile
    }
  }

  void _showLoading(BuildContext ctx) {
    showDialog<void>(
      context:            ctx,
      useRootNavigator:   true,
      barrierDismissible: false,
      barrierColor:       Colors.black54,
      builder: (d) {
        _dialogCtx = d;
        return PopScope(
          canPop: false,
          child: Center(
            child: Material(
              color:        const Color(0xFF1A0B3D),
              borderRadius: BorderRadius.circular(18),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 26, vertical: 20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                    width: 30, height: 30,
                    child: CircularProgressIndicator(
                        color: Color(0xFFB24BFF), strokeWidth: 3),
                  ),
                  SizedBox(height: 14),
                  Text('Opening live…',
                      style: TextStyle(color: Colors.white, fontSize: 14)),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  void _hideLoading() {
    final d = _dialogCtx;
    _dialogCtx = null;
    if (d != null && d.mounted) Navigator.of(d).pop();
  }

  void _message(String text) {
    final ctx = AppRouter.navigatorKey.currentContext;
    if (ctx == null) return;
    ScaffoldMessenger.maybeOf(ctx)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}

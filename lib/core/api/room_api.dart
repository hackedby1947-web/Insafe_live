import 'package:dio/dio.dart';
import '../models/live_room.dart';
import 'api_client.dart';

class PaginatedRooms {
  final List<LiveRoom> data;
  final bool hasMore;

  const PaginatedRooms({required this.data, required this.hasMore});
}

class _PrefetchedRoom {
  final DateTime at;
  final Future<Map<String, dynamic>> future;
  _PrefetchedRoom(this.at, this.future);
}

class RoomApi {
  final ApiClient _client;

  RoomApi({required ApiClient client}) : _client = client;

  Future<PaginatedRooms> getRooms({int page = 1, String? type, String? query}) async {
    final res = await _client.get(
      '/rooms',
      params: {
        'page': page,
        // Home filters are passed as one string:
        //   ''            → all (Popular)
        //   'following'   → rooms of hosts I follow
        //   'cat:<name>'  → category (gaming, music, dance …)
        //   anything else → room type (video, audio, pk …)
        if (type == 'following') 'following': 1
        else if (type != null && type.startsWith('cat:')) 'category': type.substring(4)
        else if (type != null && type.isNotEmpty && type != 'recommended') 'type': type,
        if (query != null && query.isNotEmpty) 'search': query,
      },
    ) as Map<String, dynamic>;

    final list = (res['data'] as List)
        .map((e) => LiveRoom.fromJson(e as Map<String, dynamic>))
        .toList();

    return PaginatedRooms(
      data:    list,
      hasMore: (res['current_page'] as int? ?? 1) <
          (res['last_page'] as int? ?? 1),
    );
  }

  // ── Room prefetch (for fast swipe-join in the live feed) ────────────────
  static const _prefetchTtl = Duration(seconds: 30);
  final Map<String, _PrefetchedRoom> _prefetched = {};

  /// Call for the next/previous room while the user is still watching the
  /// current one. The result is consumed once by getRoom().
  Future<Map<String, dynamic>> prefetchRoom(String roomId) {
    final now = DateTime.now();
    _prefetched.removeWhere((_, p) => now.difference(p.at) > _prefetchTtl);

    final existing = _prefetched[roomId];
    if (existing != null) return existing.future;

    final f = _client
        .get('/rooms/$roomId')
        .then((r) => r as Map<String, dynamic>);
    f.ignore(); // no "unhandled error" if nobody awaits it
    _prefetched[roomId] = _PrefetchedRoom(now, f);
    return f;
  }

  Future<Map<String, dynamic>> getRoom(String roomId, {CancelToken? cancelToken}) async {
    final p = _prefetched.remove(roomId); // single use, so data is never stale
    if (p != null && DateTime.now().difference(p.at) <= _prefetchTtl) {
      try {
        return await p.future;
      } catch (_) {
        // prefetch failed -> fall through to a normal request
      }
    }
    return await _client.get('/rooms/$roomId', cancelToken: cancelToken)
    as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createRoom({
    required String title,
    required String type,
    String? category,
    String? thumbnailUrl,
    int     seatCount           = 8,
    bool    isPasswordProtected = false,
    String? password,
  }) async {
    return await _client.post('/rooms', data: {
      'title':      title,
      'type':       type,
      if (category != null)     'category':      category,
      if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      'seat_count': seatCount,
      'is_password_protected': isPasswordProtected,
      if (isPasswordProtected && password != null) 'password': password,
    }) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> verifyRoomPassword(String roomId, String password) async {
    return await _client.post('/rooms/$roomId/verify-password',
        data: {'password': password}) as Map<String, dynamic>;
  }

  /// [noExtend] (live_stability_v2, added field no_extend=1): the live was
  /// already over (server close the app could not recover) — the server must
  /// not extend ended_at to "now". Old servers ignore it.
  Future<Map<String, dynamic>> endRoom(String roomId, {bool noExtend = false}) async {
    return await _client.post('/rooms/$roomId/end',
        data: noExtend ? {'no_extend': 1} : null) as Map<String, dynamic>;
  }

  Future<void> followUser(String userId) async {
    await _client.post('/users/$userId/follow');
  }

  Future<void> unfollowUser(String userId) async {
    await _client.delete('/users/$userId/follow');
  }

  Future<List<Map<String, dynamic>>> getRoomViewers(String roomId) async {
    try {
      final res = await _client.get('/rooms/$roomId/viewers');
      final list = res is List ? res : (res as Map)['viewers'] as List? ?? [];
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getBackgrounds() async {
    final res = await _client.get('/backgrounds');
    final list = res is List ? res : (res as Map)['data'] as List? ?? [];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<int> getViewerCount(String roomId) async {
    final res = await _client.get('/rooms/$roomId/viewer-count');
    return (res as Map<String, dynamic>)['viewer_count'] as int? ?? 0;
  }

  /// Returns the server answer, e.g. {ok: true, room_status: 'live'|'ended',
  /// end_reason: …}. (Callers that ignore it keep working.)
  /// live_stability_v2: optional RTC health (added fields rtc / publishing);
  /// the server only stores and logs it. Old servers ignore it.
  Future<Map<String, dynamic>> heartbeat(String roomId,
      {String? rtc, bool? publishing}) async {
    final res = await _client.post('/rooms/$roomId/heartbeat',
        data: rtc == null ? null : {'rtc': rtc, 'publishing': publishing ?? false});
    return res is Map ? Map<String, dynamic>.from(res) : const <String, dynamic>{};
  }

  /// Existing GET /users/{id} — used to give a call tile a name/avatar when
  /// Agora reports a guest before the server event arrives.
  Future<Map<String, dynamic>> getUserBrief(String userId) async {
    final res = await _client.get('/users/$userId');
    final m = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    return m['user'] is Map ? Map<String, dynamic>.from(m['user'] as Map) : m;
  }

  Future<Map<String, dynamic>> refreshToken(String roomId) async {
    return await _client.post('/rooms/$roomId/token') as Map<String, dynamic>;
  }
}
// import 'package:dio/dio.dart';
// import '../models/live_room.dart';
// import 'api_client.dart';
//
// class PaginatedRooms {
//   final List<LiveRoom> data;
//   final bool hasMore;
//
//   const PaginatedRooms({required this.data, required this.hasMore});
// }
//
// class RoomApi {
//   final ApiClient _client;
//
//   RoomApi({required ApiClient client}) : _client = client;
//
//   Future<PaginatedRooms> getRooms({int page = 1, String? type, String? query}) async {
//     final res = await _client.get(
//       '/rooms',
//       params: {
//         'page': page,
//         if (type != null && type != 'recommended') 'type': type,
//         if (query != null && query.isNotEmpty) 'search': query,
//       },
//     ) as Map<String, dynamic>;
//
//     final list = (res['data'] as List)
//         .map((e) => LiveRoom.fromJson(e as Map<String, dynamic>))
//         .toList();
//
//     return PaginatedRooms(
//       data:    list,
//       hasMore: (res['current_page'] as int? ?? 1) <
//                (res['last_page'] as int? ?? 1),
//     );
//   }
//
//   Future<Map<String, dynamic>> getRoom(String roomId, {CancelToken? cancelToken}) async {
//     return await _client.get('/rooms/$roomId', cancelToken: cancelToken) as Map<String, dynamic>;
//   }
//
//   Future<Map<String, dynamic>> createRoom({
//     required String title,
//     required String type,
//     String? category,
//     String? thumbnailUrl,
//     int     seatCount           = 8,
//     bool    isPasswordProtected = false,
//     String? password,
//   }) async {
//     return await _client.post('/rooms', data: {
//       'title':      title,
//       'type':       type,
//       if (category != null)     'category':      category,
//       if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
//       'seat_count': seatCount,
//       'is_password_protected': isPasswordProtected,
//       if (isPasswordProtected && password != null) 'password': password,
//     }) as Map<String, dynamic>;
//   }
//
//   Future<Map<String, dynamic>> verifyRoomPassword(String roomId, String password) async {
//     return await _client.post('/rooms/$roomId/verify-password',
//         data: {'password': password}) as Map<String, dynamic>;
//   }
//
//   Future<Map<String, dynamic>> endRoom(String roomId) async {
//     return await _client.post('/rooms/$roomId/end') as Map<String, dynamic>;
//   }
//
//   Future<void> followUser(String userId) async {
//     await _client.post('/users/$userId/follow');
//   }
//
//   Future<void> unfollowUser(String userId) async {
//     await _client.delete('/users/$userId/follow');
//   }
//
//   Future<List<Map<String, dynamic>>> getRoomViewers(String roomId) async {
//     try {
//       final res = await _client.get('/rooms/$roomId/viewers');
//       final list = res is List ? res : (res as Map)['viewers'] as List? ?? [];
//       return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
//     } catch (_) {
//       return [];
//     }
//   }
//
//   Future<List<Map<String, dynamic>>> getBackgrounds() async {
//     final res = await _client.get('/backgrounds');
//     final list = res is List ? res : (res as Map)['data'] as List? ?? [];
//     return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
//   }
//
//   Future<int> getViewerCount(String roomId) async {
//     final res = await _client.get('/rooms/$roomId/viewer-count');
//     return (res as Map<String, dynamic>)['viewer_count'] as int? ?? 0;
//   }
//
//   Future<void> heartbeat(String roomId) async {
//     await _client.post('/rooms/$roomId/heartbeat');
//   }
//
//   Future<Map<String, dynamic>> refreshToken(String roomId) async {
//     return await _client.post('/rooms/$roomId/token') as Map<String, dynamic>;
//   }
// }
import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/api_constants.dart';

class ApiClient {
  final Dio                  _dio;
  final FlutterSecureStorage _storage;

  // Prevent concurrent refresh loops
  Future<String?>? _refreshing; // shared by all requests that hit 401 at once
  final List<Function> _retryQueue = [];

  ApiClient({required FlutterSecureStorage storage})
      : _storage = storage,
        _dio = Dio(
          BaseOptions(
            baseUrl:         ApiConstants.baseUrl,
            connectTimeout:  const Duration(seconds: 10),
            receiveTimeout:  const Duration(seconds: 20),
            sendTimeout:     const Duration(seconds: 10),
            headers: {
              'Accept':       'application/json',
              'Content-Type': 'application/json',
              'Connection':   'keep-alive',
            },
            persistentConnection: true,
          ),
        ) {
    // ── HTTP adapter with connection pooling ──────────────────────────────
    _dio.httpClientAdapter = _newAdapter();

    _dio.interceptors.addAll([
      // FIRST, so it always sees responses/errors (the wrapper below ends
      // every error with handler.reject(), which skips later interceptors).
      _DedupeInterceptor(),

      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: 'auth_token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },

        onError: (error, handler) async {
          // ── Token expired (401) → refresh and retry ─────────────────────
          if (error.response?.statusCode == 401) {
            final alreadyRetried =
                error.requestOptions.extra['_token_refreshed'] == true;

            if (!alreadyRetried) {
              try {
                final newToken = await _refreshToken();
                if (newToken != null) {
                  final opts = error.requestOptions;
                  opts.headers['Authorization'] = 'Bearer $newToken';
                  opts.extra['_token_refreshed'] = true;
                  final response = await _dio.fetch(opts);
                  handler.resolve(response);
                  return;
                }
                // Refresh returned null but didn't throw — server rejected token
                // Only delete if we got a real 401 back from the refresh endpoint
              } catch (refreshErr) {
                // NEVER delete token on network error — device may just be offline.
                // Only delete if refresh got an explicit 401/403 from server.
                final isServerRejection = refreshErr is DioException
                    && (refreshErr.response?.statusCode == 401
                        || refreshErr.response?.statusCode == 403);
                if (isServerRejection) {
                  await _storage.delete(key: 'auth_token');
                }
                // Otherwise keep token — network may be temporarily down
              }
            }
            // Do NOT delete token on second 401 — could be race condition
            // Only delete on explicit server rejection during refresh above
          }

          // ── Connection errors → retry once ──────────────────────────────
          final isConnErr = error.type == DioExceptionType.connectionError
              || error.type == DioExceptionType.connectionTimeout
              || error.type == DioExceptionType.receiveTimeout
              || (error.error is SocketException);
          final alreadyRetried =
              error.requestOptions.extra['_retried'] == true;

          if (isConnErr && !alreadyRetried) {
            closeIdleConnections();
            await Future.delayed(const Duration(milliseconds: 300));
            try {
              final opts = error.requestOptions;
              opts.extra['_retried'] = true;
              final response = await _dio.fetch(opts);
              handler.resolve(response);
              return;
            } catch (_) {}
          }

          if (error.type == DioExceptionType.cancel) {
            handler.reject(error);
            return;
          }

          // Extract readable message from response
          final data    = error.response?.data;
          final message = data is Map
              ? (data['message'] as String? ?? error.message ?? 'Request failed')
              : error.message ?? 'Request failed';
          final code = data is Map ? (data['code'] as String?) : null;
          handler.reject(
            DioException(
              requestOptions: error.requestOptions,
              response:       error.response,
              type:           error.type,
              error:          code != null ? '$message|code:$code' : message,
            ),
          );
        },
      ),
    ]);
  }

  // ── Token refresh ─────────────────────────────────────────────────────────
  // Calls POST /auth/refresh with current (still valid for refresh window) token.
  // Returns new token string or null if refresh failed.

  // FIX: several requests getting 401 at the same time (e.g. app opened after
  // the token expired) each tried to refresh. The 2nd one only waited 500 ms
  // and retried with the OLD token → 401 → "Could not load ...".
  // Now every caller waits for the SAME refresh and gets the new token.
  Future<String?> _refreshToken() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<String?> _doRefresh() async {
    try {
      final currentToken = await _storage.read(key: 'auth_token');
      if (currentToken == null) return null;

      // Use a clean Dio instance to avoid interceptor loops
      final refreshDio = Dio(BaseOptions(
        baseUrl:        ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Accept':        'application/json',
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $currentToken',
        },
      ));

      final res  = await refreshDio.post('/auth/refresh');
      final data = res.data as Map<String, dynamic>?;
      final newToken = data?['token'] as String?;

      if (newToken != null) {
        await _storage.write(key: 'auth_token', value: newToken);
        return newToken;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── HTTP methods ──────────────────────────────────────────────────────────

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? params,
    CancelToken? cancelToken,
  }) async {
    final res = await _dio.get(path,
        queryParameters: params, cancelToken: cancelToken);
    return res.data;
  }

  Future<dynamic> post(
    String path, {
    Object? data,
    CancelToken? cancelToken,
  }) async {
    final res = await _dio.post(path, data: data, cancelToken: cancelToken);
    return res.data;
  }

  Future<dynamic> put(
    String path, {
    Object? data,
    CancelToken? cancelToken,
  }) async {
    final res = await _dio.put(path, data: data, cancelToken: cancelToken);
    return res.data;
  }

  Future<void> delete(String path, {CancelToken? cancelToken}) =>
      _dio.delete(path, cancelToken: cancelToken);

  static IOHttpClientAdapter _newAdapter() => IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          client.idleTimeout           = const Duration(seconds: 30);
          client.maxConnectionsPerHost = 4;
          client.connectionTimeout     = const Duration(seconds: 8);
          client.autoUncompress        = true;
          return client;
        },
      );

  /// Drops stale pooled sockets (e.g. after the network changed).
  ///
  /// dio's IOHttpClientAdapter.close() is permanent — every later request
  /// throws "Can't establish connection after the adapter was closed". So
  /// swap in a fresh adapter first, then gently close the old one (requests
  /// already in flight on it still finish).
  void closeIdleConnections() {
    try {
      final old = _dio.httpClientAdapter;
      _dio.httpClientAdapter = _newAdapter();
      old.close(force: false);
    } catch (_) {}
  }
}

// ── Deduplication interceptor ─────────────────────────────────────────────────
// Only cancels a previous request if it started within 500ms ago.
// This prevents fast-swipe stacking WITHOUT cancelling legitimate
// requests that fire after coming back from background (where the
// old _inFlight entry is stale and was never cleaned up).

/// Identical GET requests that are already in flight are JOINED instead of
/// cancelled: the second caller simply gets the first one's response.
/// (Before, the earlier request was cancelled — and the screen that made it
/// showed "Could not load ..." even though data arrived a moment later.)
class _DedupeInterceptor extends Interceptor {
  final _inFlight = <String, Completer<Response>>{};

  String _key(RequestOptions o) => '${o.method}:${o.path}:${o.queryParameters}';

  // Retries made by the auth/connection interceptor must not join themselves
  bool _isRetry(RequestOptions o) =>
      o.extra['_token_refreshed'] == true || o.extra['_retried'] == true;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method != 'GET' || _isRetry(options)) {
      handler.next(options);
      return;
    }

    final key      = _key(options);
    final existing = _inFlight[key];

    if (existing != null) {
      existing.future.timeout(const Duration(seconds: 40)).then((r) {
        handler.resolve(Response(
          requestOptions: options,
          data:           r.data,
          statusCode:     r.statusCode,
          statusMessage:  r.statusMessage,
          headers:        r.headers,
          extra:          r.extra,
        ));
      }, onError: (Object e) {
        // true → the auth/retry interceptor also handles the joined request
        // (token refresh, reconnect retry) instead of failing it straight away.
        handler.reject(
          e is DioException
              ? e.copyWith(requestOptions: options)
              : DioException(requestOptions: options, error: e),
          true,
        );
      });
      return;
    }

    _inFlight[key] = Completer<Response>();
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final c = _inFlight.remove(_key(response.requestOptions));
    if (c != null && !c.isCompleted) c.complete(response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final c = _inFlight.remove(_key(err.requestOptions));
    if (c != null && !c.isCompleted) {
      c.completeError(err);
      c.future.catchError((_) => Response(requestOptions: err.requestOptions)); // no unhandled error
    }
    handler.next(err);
  }
}

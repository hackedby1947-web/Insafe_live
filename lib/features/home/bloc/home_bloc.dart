import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

import '../../../core/api/room_api.dart';
import '../../../core/models/realtime_event.dart';
import '../../../core/services/realtime_service.dart';
import '../../../core/models/live_room.dart';

part 'home_event.dart';
part 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final RoomApi         _roomApi;
  final RealtimeService _realtime;
  StreamSubscription<RealtimeEvent>? _sub;

  /// Prevents several load-more requests running at once while the user
  /// keeps scrolling near the bottom of the grid.
  bool _loadingMore = false;

  HomeBloc({required RoomApi roomApi, required RealtimeService realtime})
      : _roomApi  = roomApi,
        _realtime = realtime,
        super(const HomeState()) {
    on<LoadHomeEvent>(_onLoad);
    on<LoadMoreRoomsEvent>(_onLoadMore);
    on<FilterRoomsEvent>(_onFilter);
    on<RefreshHomeEvent>(_onRefresh);
    on<RoomEndedEvent>(_onRoomEnded);
    on<SearchRoomsEvent>(_onSearch);
    on<ClearSearchEvent>(_onClearSearch);

    // Listen for room.ended events so ended rooms disappear instantly
    _sub = _realtime.events.listen((ev) {
      if (ev.type == 'room.ended' || ev.type == 'room.removed') {
        // room.ended — host ended manually or WS disconnect grace expired
        // room.removed — CleanupStaleRoomsJob cleared a ghost room
        final roomId = ev.data['room_id'] as String?;
        if (roomId != null) add(RoomEndedEvent(roomId));
      }
    });
  }

  Future<void> _onLoad(LoadHomeEvent e, Emitter<HomeState> emit) async {
    // Don't clear rooms while loading — keeps scroll position intact
    emit(state.copyWith(isLoading: true, error: null));
    try {
      final result = await _roomApi.getRooms(
        type: state.filterType,
      );
      emit(state.copyWith(
        rooms:     result.data,
        isLoading: false,
        hasMore:   result.hasMore,
        page:      1,
      ));
    } catch (err) {
      emit(state.copyWith(isLoading: false, error: err.toString()));
    }
  }

  Future<void> _onLoadMore(LoadMoreRoomsEvent e, Emitter<HomeState> emit) async {
    // Nothing more to load, already loading, or showing search results
    if (_loadingMore || state.isLoading || !state.hasMore || state.isSearching) {
      return;
    }
    _loadingMore = true;

    final startPage = state.page;
    final type      = state.filterType;
    final nextPage  = startPage + 1;

    try {
      final result = await _roomApi.getRooms(page: nextPage, type: type);

      // The user switched tab / refreshed / searched while we were loading:
      // this page belongs to an old list, drop it.
      if (state.page != startPage ||
          state.filterType != type ||
          state.isSearching) {
        return;
      }

      final existing = state.rooms.map((r) => r.id).toSet();
      final fresh = result.data.where((r) => !existing.contains(r.id)).toList();

      emit(state.copyWith(
        rooms:   [...state.rooms, ...fresh],
        page:    nextPage,
        hasMore: result.hasMore,
      ));
    } catch (_) {
      // Keep the current list; the next scroll near the bottom retries
    } finally {
      _loadingMore = false;
    }
  }

  Future<void> _onFilter(FilterRoomsEvent e, Emitter<HomeState> emit) async {
    if (state.filterType == e.type) return; // same tab — no reload
    emit(state.copyWith(filterType: e.type, rooms: [])); // clear only on tab switch
    add(LoadHomeEvent());
  }

  Future<void> _onRefresh(RefreshHomeEvent e, Emitter<HomeState> emit) async {
    add(LoadHomeEvent());
  }

  void _onRoomEnded(RoomEndedEvent e, Emitter<HomeState> emit) {
    final updated = state.rooms.where((r) => r.id != e.roomId).toList();
    emit(state.copyWith(rooms: updated));
  }

  Future<void> _onSearch(SearchRoomsEvent e, Emitter<HomeState> emit) async {
    if (e.query.trim().isEmpty) {
      add(ClearSearchEvent());
      return;
    }
    emit(state.copyWith(isLoading: true, searchQuery: e.query, isSearching: true));
    try {
      final result = await _roomApi.getRooms(query: e.query.trim());
      emit(state.copyWith(
        rooms:     result.data,
        isLoading: false,
        hasMore:   false, // search results are not paginated
      ));
    } catch (_) {
      emit(state.copyWith(isLoading: false));
    }
  }

  void _onClearSearch(ClearSearchEvent e, Emitter<HomeState> emit) {
    emit(state.copyWith(
      searchQuery: '',
      isSearching: false,
    ));
    add(LoadHomeEvent());
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
// import 'package:flutter_bloc/flutter_bloc.dart';
//
// import 'dart:async';
//
// import '../../../core/api/room_api.dart';
// import '../../../core/models/realtime_event.dart';
// import '../../../core/services/realtime_service.dart';
// import '../../../core/models/live_room.dart';
//
// part 'home_event.dart';
// part 'home_state.dart';
//
// class HomeBloc extends Bloc<HomeEvent, HomeState> {
//   final RoomApi         _roomApi;
//   final RealtimeService _realtime;
//   StreamSubscription<RealtimeEvent>? _sub;
//
//   HomeBloc({required RoomApi roomApi, required RealtimeService realtime})
//       : _roomApi  = roomApi,
//         _realtime = realtime,
//         super(const HomeState()) {
//     on<LoadHomeEvent>(_onLoad);
//     on<FilterRoomsEvent>(_onFilter);
//     on<RefreshHomeEvent>(_onRefresh);
//     on<RoomEndedEvent>(_onRoomEnded);
//     on<SearchRoomsEvent>(_onSearch);
//     on<ClearSearchEvent>(_onClearSearch);
//
//     // Listen for room.ended events so ended rooms disappear instantly
//     _sub = _realtime.events.listen((ev) {
//       if (ev.type == 'room.ended' || ev.type == 'room.removed') {
//         // room.ended — host ended manually or WS disconnect grace expired
//         // room.removed — CleanupStaleRoomsJob cleared a ghost room
//         final roomId = ev.data['room_id'] as String?;
//         if (roomId != null) add(RoomEndedEvent(roomId));
//       }
//     });
//   }
//
//   Future<void> _onLoad(LoadHomeEvent e, Emitter<HomeState> emit) async {
//     // Don't clear rooms while loading — keeps scroll position intact
//     emit(state.copyWith(isLoading: true, error: null));
//     try {
//       final result = await _roomApi.getRooms(
//         type: state.filterType,
//       );
//       emit(state.copyWith(
//         rooms:     result.data,
//         isLoading: false,
//         hasMore:   false,
//       ));
//     } catch (e) {
//       emit(state.copyWith(isLoading: false, error: e.toString()));
//     }
//   }
//
//   Future<void> _onFilter(FilterRoomsEvent e, Emitter<HomeState> emit) async {
//     if (state.filterType == e.type) return; // same tab — no reload
//     emit(state.copyWith(filterType: e.type, rooms: [])); // clear only on tab switch
//     add(LoadHomeEvent());
//   }
//
//   Future<void> _onRefresh(RefreshHomeEvent e, Emitter<HomeState> emit) async {
//     add(LoadHomeEvent());
//   }
//
//   void _onRoomEnded(RoomEndedEvent e, Emitter<HomeState> emit) {
//     final updated = state.rooms.where((r) => r.id != e.roomId).toList();
//     emit(state.copyWith(rooms: updated));
//   }
//
//   Future<void> _onSearch(SearchRoomsEvent e, Emitter<HomeState> emit) async {
//     if (e.query.trim().isEmpty) {
//       add(ClearSearchEvent());
//       return;
//     }
//     emit(state.copyWith(isLoading: true, searchQuery: e.query, isSearching: true));
//     try {
//       final result = await _roomApi.getRooms(query: e.query.trim());
//       emit(state.copyWith(
//         rooms:     result.data,
//         isLoading: false,
//         hasMore:   false,
//       ));
//     } catch (_) {
//       emit(state.copyWith(isLoading: false));
//     }
//   }
//
//   void _onClearSearch(ClearSearchEvent e, Emitter<HomeState> emit) {
//     emit(state.copyWith(
//       searchQuery: '',
//       isSearching: false,
//     ));
//     add(LoadHomeEvent());
//   }
//
//   @override
//   Future<void> close() {
//     _sub?.cancel();
//     return super.close();
//   }
// }
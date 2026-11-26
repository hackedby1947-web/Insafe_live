// import 'dart:convert';
// import 'dart:async';
// import 'package:dexo_live/core/api/api_client.dart';
// import 'package:dexo_live/core/di/injection.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
//
// import '../../../core/api/gift_api.dart';
// import '../../../core/api/room_api.dart';
// import '../../../core/models/ban_info.dart';
// import '../../../core/models/chat_message.dart';
// import '../../../core/models/gift.dart';
// import '../../../core/models/gift_animation.dart';
// import '../../../core/models/pk_session.dart';
// import '../../../core/models/realtime_event.dart';
// import '../../../core/models/room_seat.dart';
// import 'package:dio/dio.dart';
// import '../../../core/services/agora_service.dart';
// import '../../../core/services/beauty_service.dart';
// import '../../../core/services/realtime_service.dart';
// import '../widgets/audio_seat_board.dart' show kSeatEmojis;
// import '../../party_video/party_video_api.dart';
//
// part 'live_room_event.dart';
// part 'live_room_state.dart';
//
// class LiveRoomBloc extends Bloc<LiveRoomEvent, LiveRoomState> {
//   final RealtimeService _realtime;
//   final RoomApi         _roomApi;
//   final GiftApi         _giftApi;
//   final AgoraService    _agora;
//
//   final BeautyService  _beauty    = BeautyService();
//   final PartyVideoApi  _videoApi  = PartyVideoApi(client: getIt<ApiClient>());
//
//   AgoraService    get agora    => _agora;
//   BeautyService   get beauty   => _beauty;
//   RealtimeService get realtime => _realtime;
//
//   StreamSubscription<RealtimeEvent>? _eventSub;
//   Map<String, dynamic>?               _pendingSeatData;
//   List<CallParticipant>                _pendingCallParticipants = [];
//   Timer? _heartbeatTimer;
//   Timer? _viewerCountTimer;
//   bool   _roomJoinSent  = false;
//   bool   _joinCancelled = false; // set true when LeaveRoomEvent fires mid-join
//   bool   _isHostInBackground = false;
//   void Function(Map<String, dynamic>)? onGlobalNotify; // true while host has minimised the app
//   String? _previousRoomId;
//   CancelToken _cancelToken = CancelToken(); // cancelled on leave to free connection pool      // room we were in before this join (for deferred WS leave)
//
//   LiveRoomBloc({
//     required RealtimeService realtime,
//     required RoomApi         roomApi,
//     required GiftApi         giftApi,
//     required AgoraService    agora,
//   })  : _realtime = realtime,
//         _roomApi  = roomApi,
//         _giftApi  = giftApi,
//         _agora    = agora,
//         super(const LiveRoomState()) {
//     on<JoinRoomEvent>(_onJoin);
//     on<LeaveRoomEvent>(_onLeave);
//     on<SetHostBackgroundEvent>((e, _) => _isHostInBackground = e.isInBackground);
//     on<VerifyRoomStillLiveEvent>(_onVerifyRoom);
//     on<AgoraJoinedEvent>(_onAgoraJoined);
//     on<AgoraRemoteUserJoinedEvent>(_onRemoteJoined);
//     on<AgoraRemoteUserLeftEvent>(_onRemoteLeft);
//     on<AgoraRemoteVideoMutedEvent>(_onRemoteVideoMuted);
//     on<RealtimeEventReceived>(_onRealtime);
//     on<SendChatEvent>(_onSendChat);
//     on<SendGiftEvent>(_onSendGift);
//     on<SeatTapEvent>(_onSeatTap);
//     on<SeatRequestApproveEvent>(_onSeatApprove);
//     on<GiftAnimationDoneEvent>(_onGiftDone);
//     on<KickFromRoomEvent>(_onKickFromRoom);
//     on<BanFromRoomEvent>(_onBanFromRoom);
//     on<LockSeatEvent>(_onLockSeat);
//     on<DeboardSeatEvent>(_onDeboardSeat);
//     on<ToggleMuteEvent>(_onToggleMute);
//     on<ToggleLocalAudioMuteEvent>(_onToggleLocalAudioMute);
//     on<MuteCoHostEvent>(_onMuteCoHost);
//     on<ToggleAutoJoinEvent>(_onToggleAutoJoin);
//     on<IncreaseSeatCountEvent>(_onIncreaseSeatCount);
//     on<AssignRoomAdminEvent>(_onAssignRoomAdmin);
//     on<OpenBeautyPanelEvent>((_,__) {});
//     on<RequestCallJoinEvent>(_onRequestCall);
//     on<RespondCallRequestEvent>(_onRespondCall);
//     on<LeaveCallEvent>(_onLeaveCall);
//     on<KickFromCallEvent>(_onKickFromCall);
//     on<CallToggleCameraEvent>(_onCallToggleCamera);
//     on<CallToggleMuteEvent>(_onCallToggleMute);
//     on<StartPkSearchEvent>(_onStartPk);
//     on<StartRandomPkSearchEvent>(_onStartRandomPk);
//     on<StopRandomPkSearchEvent>(_onStopRandomPk);
//     on<PkEngineReadyEvent>((_, emit) => emit(state.copyWith(pkEngineReady: true)));
//     on<DismissPkInviteEvent>((_, emit) => emit(state.copyWith(clearPkInvite: true)));
//     on<RespondPkInviteEvent>((e, emit) {
//       _realtime.respondPk(e.pkSessionId, e.accepted);
//       emit(state.copyWith(clearRandomPkInvite: true));
//     });
//     on<FollowHostEvent>(_onFollowHost);
//     on<ToggleCameraEvent>(_onToggleCamera);
//     on<SwitchCameraEvent>(_onSwitchCamera);
//     on<SendSeatEmojiEvent>(_onSendSeatEmoji);
//     on<SeatEmojiClearEvent>((e, emit) {
//       final updated = Map<int, String>.from(state.seatEmojis)..remove(e.seatIndex);
//       emit(state.copyWith(seatEmojis: updated));
//     });
//     on<ToggleChatVisibilityEvent>((_, emit) =>
//         emit(state.copyWith(chatVisible: !state.chatVisible)));
//     on<ToggleScreenShareEvent>(_onToggleScreenShare);
//     on<PlayPartyVideoEvent>(_onPlayVideo);
//     on<PausePartyVideoEvent>(_onPauseVideo);
//     on<ResumePartyVideoEvent>(_onResumeVideo);
//     on<SeekPartyVideoEvent>(_onSeekVideo);
//     on<StopPartyVideoEvent>(_onStopVideo);
//     on<VideoPositionUpdateEvent>((e, emit) =>
//         emit(state.copyWith(videoPosition: e.position)));
//     on<SetYoutubeUrlEvent>((e, emit) => emit(state.copyWith(partyVideoUrl: e.url)));
//     on<UpdateVideoBoxOffsetEvent>((e, emit) =>
//         emit(state.copyWith(videoBoxOffset: e.offset)));
//   }
//
//   // ── Join ──────────────────────────────────────────────────────────────────
//
//   Future<void> _onJoin(JoinRoomEvent e, Emitter<LiveRoomState> emit) async {
//     // Reset cancellation flag and create fresh cancel token for this join
//     _joinCancelled = false;
//     _cancelToken   = CancelToken();
//
//     emit(state.copyWith(
//       isLoading:           true,
//       roomId:              e.roomId,
//       isHost:              e.isHost,
//       // Apply password immediately so it shows as soon as room opens
//       roomPassword:        e.roomPassword,
//       isPasswordProtected: e.roomPassword != null,
//     ));
//
//     _eventSub?.cancel();
//     _roomJoinSent = false;
//     _eventSub = _realtime.events.listen((ev) {
//       add(RealtimeEventReceived(ev));
//       // NOTE: previously this re-sent `room.join` on every 'connected' event
//       // (including WS reconnects after a network blip), which made the
//       // server re-broadcast `user.joined` to everyone else each time —
//       // causing the "X joined" chat message to repeat. The join-on-connect
//       // flow below (after Agora joins) already sends the join exactly once
//       // and sets `_roomJoinSent`, so no resend is needed here on reconnect.
//     });
//
//     // Store previous room — WS leave/join happens AFTER Agora joins
//     // This prevents leaving the old WS room before the user is fully on the new one
//     _previousRoomId = state.roomId.isNotEmpty ? state.roomId : null;
//     // Do NOT send room.join yet — deferred until after Agora joins successfully
//
//     Future.microtask(() async {
//       try {
//         final viewers = await _roomApi.getRoomViewers(e.roomId);
//         if (!isClosed) {
//           add(RealtimeEventReceived(RealtimeEvent(
//             type: 'viewers.loaded',
//             data: {'viewers': viewers},
//           )));
//         }
//       } catch (_) {}
//     });
//
//     if (e.isHost) {
//       _roomApi.heartbeat(e.roomId);
//       _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
//         _roomApi.heartbeat(e.roomId);
//       });
//     }
//
//     _viewerCountTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
//       try {
//         final count = await _roomApi.getViewerCount(e.roomId);
//         if (!isClosed) emit(state.copyWith(viewerCount: count));
//       } catch (_) {}
//     });
//
//     try {
//       final roomData = await _roomApi.getRoom(e.roomId, cancelToken: _cancelToken);
//
//       // Check if user swiped away while we were fetching
//       if (_joinCancelled || isClosed) return;
//
//       // Use cached gifts if already loaded — gifts never change per session
//       final gifts = state.availableGifts.isNotEmpty
//           ? state.availableGifts
//           : await _giftApi.getGifts();
//
//       if (_joinCancelled || isClosed) return;
//       final roomJson    = roomData['room'] as Map<String, dynamic>;
//       final isProtected = roomJson['is_password_protected'] as bool? ?? false;
//       final roomPwd     = roomData['room_password'] as String?;
//       final type        = _parseType(roomJson['type'] as String? ?? 'video');
//       final seats    = List.generate(
//         roomJson['seat_count'] as int? ?? 16,
//         RoomSeat.empty,
//       );
//
//       final token   = e.agoraToken ?? roomData['agora_token'] as String?;
//       final channel = e.channelId  ?? roomJson['agora_channel_id'] as String?;
//       final uid     = int.tryParse(roomData['current_user_id'].toString()) ?? 0;
//       final hostUid = (roomJson['host'] as Map<String, dynamic>?)?['id'] as int?;
//
//       // Build initial seats: prefer room.state data (already applied to state.seats)
//       // over the empty seats from getRoom(). room.state always has occupant data;
//       // getRoom() only returns seat_count with empty seats.
//       List<RoomSeat> initialSeats;
//       if (state.seats.any((s) => s.userId != null)) {
//         // room.state already applied occupant data — keep it, just extend if needed
//         initialSeats = List<RoomSeat>.from(state.seats);
//         final neededCount = roomJson['seat_count'] as int? ?? 16;
//         while (initialSeats.length < neededCount) {
//           initialSeats.add(RoomSeat.empty(initialSeats.length));
//         }
//       } else if (_pendingSeatData != null) {
//         // room.state arrived but wasn't applied yet — apply now
//         initialSeats = _applySeatsData(seats, _pendingSeatData!);
//       } else {
//         // No seat data from room.state yet — start empty, room.state will fill it
//         initialSeats = seats;
//       }
//       _pendingSeatData = null;
//
//       // Prefer call participants already in state (from room.state) over pending list.
//       // This prevents video room participants from disappearing after getRoom() completes.
//       final initialCallParticipants = state.callParticipants.isNotEmpty
//           ? state.callParticipants        // room.state already applied — keep it
//           : _pendingCallParticipants.isNotEmpty
//               ? _pendingCallParticipants  // pending from room.state — apply now
//               : const <CallParticipant>[];
//       _pendingCallParticipants = [];
//
//       emit(state.copyWith(
//         isLoading:           false,
//         roomType:            type,
//         host:                roomJson['host'] as Map<String, dynamic>?,
//         channelId:           channel,
//         agoraToken:          token,
//         hostUid:             hostUid,
//         availableGifts:      gifts,
//         seats:               initialSeats,
//         currentUserId:       roomData['current_user_id'].toString(),
//         isFollowingHost:     roomData['is_following'] as bool? ?? false,
//         currentBgUrl: (roomData['current_bg_url'] as String?) ?? state.currentBgUrl,
//         currentUsername:     roomData['current_username']  as String? ?? '',
//         currentUserAvatar:   roomData['current_user_avatar'] as String?,
//         currentUserLevel:    roomData['current_user_level']    as int? ?? state.currentUserLevel,
//         userCoinBalance:     roomData['user_coin_balance']     as int? ?? 0,
//         hostDiamondBalance:  roomData['host_diamond_balance']  as int? ?? 0,
//         viewerCount:         state.viewerCount > 0
//             ? state.viewerCount
//             : (roomData['viewer_count'] as int? ?? 0),
//         callParticipants:    initialCallParticipants,
//         isPasswordProtected: isProtected,
//         roomPassword:        roomPwd,
//       ));
//
//       // FIX 3: Joiner sees their own join message locally.
//       // Server broadcasts user.joined to everyone EXCEPT the joining user,
//       // so the joiner never receives it — add it locally here.
//       if (!e.isHost) {
//         final selfJoin = ChatMessage.system(
//           userId:     roomData['current_user_id'].toString(),
//           username:   roomData['current_username'] as String? ?? '',
//           avatarUrl:  roomData['current_user_avatar'] as String?,
//           systemType: 'joined',
//         );
//         final chats = List<ChatMessage>.from(state.chatMessages)..add(selfJoin);
//         emit(state.copyWith(chatMessages: chats));
//       }
//
//       final isVideo = type == RoomType.video;
//       await _agora.initialize(isVideo: isVideo);
//
//       _agora.onJoinedChannel    = () => add(AgoraJoinedEvent());
//       _agora.onUserJoined       = (u) => add(AgoraRemoteUserJoinedEvent(u));
//       _agora.onUserOffline      = (u) => add(AgoraRemoteUserLeftEvent(u));
//       _agora.onRemoteVideoMuted = (uid, muted) => add(AgoraRemoteVideoMutedEvent(uid, muted));
//       _agora.onError            = (msg) {
//         debugPrint('[LiveRoomBloc] Agora error: $msg');
//         if (!isClosed) {
//           add(RealtimeEventReceived(RealtimeEvent(
//             type: 'agora.error',
//             data: {'message': msg},
//           )));
//         }
//       };
//       _agora.onUserSpeaking = (uid) {
//         // Check if host is speaking
//         if (uid == state.hostUid) {
//           emit(state.copyWith(isHostSpeaking: true));
//           Future.delayed(const Duration(milliseconds: 800), () {
//             if (!isClosed) emit(state.copyWith(isHostSpeaking: false));
//           });
//           return;
//         }
//         // Check seat participants
//         final seats = List<RoomSeat>.from(state.seats);
//         for (var i = 0; i < seats.length; i++) {
//           final seat = seats[i];
//           if (seat.agoraUid == null) continue;
//           if (seat.agoraUid == uid) {
//             if (seat.isMuted) return;
//             seats[i] = seat.copyWith(isSpeaking: true);
//             emit(state.copyWith(seats: seats));
//             Future.delayed(const Duration(milliseconds: 600), () {
//               if (!isClosed) {
//                 final resetSeats  = List<RoomSeat>.from(state.seats);
//                 final currentSeat = resetSeats[i];
//                 if (currentSeat.agoraUid == uid) {
//                   resetSeats[i] = currentSeat.copyWith(isSpeaking: false);
//                   emit(state.copyWith(seats: resetSeats));
//                 }
//               }
//             });
//             break;
//           }
//         }
//       };
//
//       if (token != null && channel != null) {
//         // Final cancellation check before Agora join
//         if (_joinCancelled || isClosed) return;
//         debugPrint('[LiveRoomBloc] 🔑 Token: ${token.length > 8 ? "${token.substring(0, 8)}…" : "***"}'); // never log full token
//         debugPrint('[LiveRoomBloc] 📡 Channel: $channel');
//         debugPrint('[LiveRoomBloc] 👤 UID: $uid  isHost: ${e.isHost}');
//         await _agora.joinChannel(
//           token:     token,
//           channelId: channel,
//           uid:       uid,
//           isHost:    e.isHost,
//         );
//
//         // ── Agora joined — NOW switch WS rooms ──────────────────────────────
//         // User is fully on the new stream. Leave old WS room and join new one.
//         if (!_joinCancelled && !isClosed) {
//           // Leave old room first
//           if (_previousRoomId != null && _previousRoomId != e.roomId) {
//             _realtime.leaveRoom(_previousRoomId!);
//             debugPrint('[LiveRoomBloc] WS left old room: $_previousRoomId');
//           }
//           _previousRoomId = null;
//
//           // Join new room
//           if (_realtime.isConnected) {
//             _realtime.joinRoom(e.roomId);
//             _roomJoinSent = true;
//             debugPrint('[LiveRoomBloc] WS joined new room: ${e.roomId}');
//           } else {
//             _realtime.events
//                 .where((ev) => ev.type == 'connected')
//                 .first
//                 .timeout(const Duration(seconds: 8),
//                     onTimeout: () => RealtimeEvent.error('WS timeout'))
//                 .then((_) {
//               if (!_joinCancelled && !isClosed) {
//                 _realtime.joinRoom(e.roomId);
//                 _roomJoinSent = true;
//               }
//             });
//           }
//         }
//       } else {
//         debugPrint('[LiveRoomBloc] ❌ Cannot join — token=${token == null ? "null" : "***"} channel=$channel');
//       }
//     } catch (err) {
//       // Ignore cancellation — user swiped away intentionally
//       if (err is DioException && err.type == DioExceptionType.cancel) return;
//
//       final msg = err.toString().toLowerCase();
//       if (msg.contains('ended') || msg.contains('404') ||
//           msg.contains('not found') || msg.contains('has ended')) {
//         emit(state.copyWith(isLoading: false, streamEnded: true));
//       } else {
//         emit(state.copyWith(isLoading: false));
//       }
//     }
//   }
//
//   // ── Leave ─────────────────────────────────────────────────────────────────
//
//   Future<void> _onLeave(LeaveRoomEvent e, Emitter<LiveRoomState> emit) async {
//     // Cancel any in-progress join immediately — frees Dio connection pool
//     _joinCancelled = true;
//     _cancelToken.cancel('room_left');
//
//     _heartbeatTimer?.cancel();
//     _heartbeatTimer = null;
//     _viewerCountTimer?.cancel();
//     _viewerCountTimer = null;
//
//     // Cancel event subscription IMMEDIATELY — critical for feed mode.
//     // The 200ms delay was causing old bloc to still receive WS events
//     // while the new room's bloc was already joining. This caused gifts/chat
//     // to route to the wrong room on the server.
//     _eventSub?.cancel();
//     _eventSub = null;
//
//     if (state.isHost) {
//       // Step 1: Broadcast stream.end to all audience FIRST — before disconnecting
//       // This ensures audience gets the signal before WS closes
//       if (_roomJoinSent) {
//         _realtime.sendStreamEnd(e.roomId);
//         await Future.delayed(const Duration(milliseconds: 300));
//       }
//
//       // Step 2: Call REST to mark room ended and get reward
//       try {
//         final result = await _roomApi.endRoom(e.roomId);
//         final reward = result['diamond_reward'] as int? ?? 0;
//         if (reward > 0) emit(state.copyWith(diamondReward: reward));
//       } catch (_) {}
//     }
//
//     // If user was in a call, send call.leave BEFORE room.leave
//     // so other participants' tiles disappear immediately
//     if (state.isMeInCall && _roomJoinSent) {
//       _realtime.leaveCall(e.roomId);
//       debugPrint('[LiveRoomBloc] call.leave sent before room.leave');
//       await Future.delayed(const Duration(milliseconds: 100));
//     }
//
//     // Send WS leave only if we successfully joined WS
//     if (_roomJoinSent) {
//       _realtime.leaveRoom(e.roomId);
//       debugPrint('[LiveRoomBloc] WS leave sent for \${e.roomId}');
//     }
//     _roomJoinSent  = false;
//     _previousRoomId = null;
//
//     await _agora.dispose();
//   }
//
//   // ── Verify room still live after background resume ────────────────────────
//
//   Future<void> _onVerifyRoom(VerifyRoomStillLiveEvent e, Emitter<LiveRoomState> emit) async {
//     try {
//       final room = await _roomApi.getRoom(e.roomId);
//       final status = room['status'] as String? ?? 'live';
//       if (status == 'ended') {
//         debugPrint('[LiveRoomBloc] Room confirmed ended by server — showing dialog');
//         emit(state.copyWith(streamEnded: true));
//       } else {
//         debugPrint('[LiveRoomBloc] Room still live after resume ✓');
//       }
//     } on DioException catch (err) {
//       // Only treat 404 (room not found) as stream ended
//       // Transient network errors (connection timeout, etc.) are NOT treated
//       // as stream ended — this was causing hosts to see "stream ended" after
//       // accepting call requests if the network hiccuped briefly
//       if (err.response?.statusCode == 404) {
//         debugPrint('[LiveRoomBloc] Room 404 — confirming stream ended');
//         emit(state.copyWith(streamEnded: true));
//       } else {
//         debugPrint('[LiveRoomBloc] Room verify failed transiently ($err) — ignoring, room still live');
//         // Do not set streamEnded — transient error, room is still live
//       }
//     } catch (err) {
//       // Unknown error — log and ignore, don't end stream
//       debugPrint('[LiveRoomBloc] Room verify unknown error ($err) — ignoring');
//     } finally {
//       _isHostInBackground = false;
//     }
//   }
//
//   // ── Agora callbacks ───────────────────────────────────────────────────────
//
//   void _onAgoraJoined(AgoraJoinedEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(agoraJoined: true));
//   }
//
//   void _onRemoteJoined(AgoraRemoteUserJoinedEvent e, Emitter<LiveRoomState> emit) {
//     // Screen share for audio board is now WebView-based (no Agora video track)
//     // So we don't set screenShareUid here anymore
//     if (state.roomType == RoomType.video) {
//       if (e.uid == state.hostUid) {
//         emit(state.copyWith(remoteHostUid: e.uid, remoteHostCameraOff: false));
//       }
//       // Note: camera state is updated via _onRemoteVideoMuted when Agora
//       // reports whether the remote user is publishing video or not.
//       // We do NOT set isCameraOff here — let Agora tell us the actual state.
//     } else {
//       final uids = List<int>.from(state.remoteAudioUids)..add(e.uid);
//       emit(state.copyWith(remoteAudioUids: uids));
//     }
//   }
//
//   void _onRemoteLeft(AgoraRemoteUserLeftEvent e, Emitter<LiveRoomState> emit) {
//     if (state.screenShareUid == e.uid) {
//       emit(state.copyWith(clearScreenShare: true));
//       return;
//     }
//     if (state.remoteHostUid == e.uid) {
//       emit(state.copyWith(remoteHostUid: null));
//     }
//     final uids = List<int>.from(state.remoteAudioUids)..remove(e.uid);
//     emit(state.copyWith(remoteAudioUids: uids));
//   }
//
//   void _onRemoteVideoMuted(AgoraRemoteVideoMutedEvent e, Emitter<LiveRoomState> emit) {
//     if (e.uid == state.remoteHostUid || e.uid == state.hostUid) {
//       emit(state.copyWith(remoteHostCameraOff: e.isMuted));
//       return;
//     }
//     // Update call participant camera state based on Agora's report
//     // This is the source of truth — fires for ALL remote users including
//     // those already publishing when a new viewer joins
//     final participants = state.callParticipants.map((p) {
//       if (p.uid == e.uid) return p.copyWith(isCameraOff: e.isMuted);
//       return p;
//     }).toList();
//     if (participants.toString() != state.callParticipants.toString()) {
//       emit(state.copyWith(callParticipants: participants));
//     }
//   }
//
//   Future<void> _onRealtime(RealtimeEventReceived e, Emitter<LiveRoomState> emit) async {
//     final ev = e.event;
//     // Global filter: drop any broadcast event that includes a room_id
//     // that doesn't match our current room (catches cross-room leakage during transitions)
//     final evRoomId = ev.data['room_id'] as String?;
//     if (evRoomId != null && state.roomId.isNotEmpty && evRoomId != state.roomId) {
//       debugPrint('[LiveRoomBloc] Dropped ${ev.type} from wrong room $evRoomId');
//       return;
//     }
//
//     switch (ev.type) {
//       case 'chat.message':
//         // room_id filter already applied above
//         final incoming = ChatMessage.fromJson(ev.data);
//         final existing = List<ChatMessage>.from(state.chatMessages);
//         existing.add(incoming);
//         if (existing.length > 200) existing.removeAt(0);
//         emit(state.copyWith(chatMessages: existing));
//
//       case 'balance.update':
//         final newCoins = ev.data['coin_balance'] as int?;
//         if (newCoins != null) emit(state.copyWith(userCoinBalance: newCoins));
//
//       case 'diamond.update':
//         final diamonds = ev.data['diamond_balance'] as int?;
//         if (diamonds != null) emit(state.copyWith(hostDiamondBalance: diamonds));
//
//       case 'gift.error':
//         emit(state.copyWith(
//           giftError: ev.data['message'] as String? ?? 'Not enough coins.',
//         ));
//         Future.delayed(const Duration(seconds: 3), () {
//           if (!isClosed) add(RealtimeEventReceived(
//               RealtimeEvent(type: '_clear_gift_error', data: {})));
//         });
//
//       case '_clear_gift_error':
//         emit(state.copyWith(clearGiftError: true));
//
//       case 'gift.animation':
//         final animation    = GiftAnimation.fromJson(ev.data);
//         final targetUserId = ev.data['target_user_id']?.toString();
//         final coins        = (ev.data['coins'] ?? 0) as int;
//         final seats        = List<RoomSeat>.from(state.seats);
//
//         if (targetUserId != null) {
//           for (var i = 0; i < seats.length; i++) {
//             if (seats[i].userId == targetUserId) {
//               seats[i] = seats[i].copyWith(giftCoins: seats[i].giftCoins + coins);
//               break;
//             }
//           }
//         }
//
//         // Resolve target name from seats first, fallback to host
//         final tid = ev.data['target_user_id']?.toString();
//         String targetName;
//         if (tid != null) {
//           final seat = state.seats.where((s) => s.userId == tid).firstOrNull;
//           targetName = (seat?.username?.isNotEmpty == true)
//               ? seat!.username!
//               : (state.host?['display_name'] as String? ??
//                  state.host?['username']     as String? ?? 'Host');
//         } else {
//           targetName = state.host?['display_name'] as String? ??
//                        state.host?['username']     as String? ?? 'Host';
//         }
//
//         final senderLvl = ((ev.data['sender_level'] as int?) ?? 0);
//         final giftMsg = ChatMessage.gift(
//           senderId:      animation.senderId,
//           senderName:    animation.senderName,
//           senderAvatar:  animation.senderAvatar.isNotEmpty
//               ? animation.senderAvatar : null,
//           giftName:      animation.giftName,
//           giftThumbnail: animation.giftThumbnail,
//           quantity:      animation.quantity,
//           targetName:    targetName,
//           senderLevel:   senderLvl > 0 ? senderLvl : 1,
//         );
//         final giftChats = List<ChatMessage>.from(state.chatMessages)..add(giftMsg);
//         if (giftChats.length > 200) giftChats.removeAt(0);
//         emit(state.copyWith(
//           activeGift:   animation,
//           seats:        seats,
//           chatMessages: giftChats,
//         ));
//         break;
//
//       case 'viewers.loaded':
//         final list = ev.data['viewers'] as List? ?? [];
//         emit(state.copyWith(
//           activeViewers: list
//               .map((v) => Map<String, dynamic>.from(v as Map))
//               .toList(),
//         ));
//
//       case 'user.joined':
//         final joinedUserId = ev.data['user_id']?.toString() ?? '';
//         // Skip own join event
//         if (joinedUserId == state.currentUserId) break;
//         // Skip host's join event — host is not a "viewer joining"
//         final hostId = state.host?['id']?.toString();
//         if (hostId != null && joinedUserId == hostId) break;
//
//         final joined = {
//           'user_id':  ev.data['user_id'],
//           'username': ev.data['username'] as String? ?? '',
//           'avatar':   ev.data['avatar']   as String? ?? '',
//           'level':    ev.data['level']    as int?    ?? 1,
//         };
//         final newViewers = List<Map<String, dynamic>>.from(state.activeViewers);
//         if (!newViewers.any((v) => v['user_id'] == joined['user_id'])) {
//           newViewers.add(joined);
//         }
//         final joinLevel = ((ev.data['level'] as int?) ?? 0);
//         final joinMsg = ChatMessage.system(
//           userId:     joinedUserId,
//           username:   ev.data['username'] as String? ?? '',
//           avatarUrl:  ev.data['avatar']   as String?,
//           systemType: 'joined',
//           userLevel:  joinLevel > 0 ? joinLevel : 1,
//         );
//         final joinChats = List<ChatMessage>.from(state.chatMessages)..add(joinMsg);
//         if (joinChats.length > 200) joinChats.removeAt(0);
//         final joinedVc = ev.data['viewer_count'] as int?;
//         emit(state.copyWith(
//           viewerCount:   joinedVc ?? (state.viewerCount + 1),
//           activeViewers: newViewers,
//           chatMessages:  joinChats,
//         ));
//
//       case 'user.left':
//         final leftId  = ev.data['user_id'];
//         final updated = state.activeViewers
//             .where((v) => v['user_id'] != leftId)
//             .toList();
//         final leftMsg = ChatMessage.system(
//           userId:     leftId.toString(),
//           username:   ev.data['username'] as String? ?? '',
//           systemType: 'left',
//         );
//         final leftChats = List<ChatMessage>.from(state.chatMessages)..add(leftMsg);
//         if (leftChats.length > 200) leftChats.removeAt(0);
//         final leftVc = ev.data['viewer_count'] as int?;
//         final vc     = leftVc ?? (state.viewerCount - 1);
//         emit(state.copyWith(
//           viewerCount:   vc < 0 ? 0 : vc,
//           activeViewers: updated,
//           chatMessages:  leftChats,
//         ));
//
//       case 'seat.request':
//         emit(state.copyWith(
//           pendingSeatRequest: SeatRequest(
//             userId:    ev.data['user_id'].toString(),
//             username:  ev.data['username'] as String? ?? '',
//             avatarUrl: ev.data['avatar']   as String?,
//             seatIndex: ev.data['seat_index'] as int? ?? 0,
//           ),
//         ));
//
//       case 'seat.error':
//         emit(state.copyWith(
//           giftError: ev.data['message'] as String? ?? 'Cannot request seat.',
//         ));
//         Future.delayed(const Duration(seconds: 3), () {
//           if (!isClosed) add(RealtimeEventReceived(
//               RealtimeEvent(type: '_clear_gift_error', data: {})));
//         });
//
//       case 'seat.lock_changed':
//         final lockIdx  = ev.data['seat_index'] as int? ?? -1;
//         final isLocked = ev.data['is_locked']  as bool? ?? false;
//         if (lockIdx >= 0 && lockIdx < state.seats.length) {
//           final seats = List<RoomSeat>.from(state.seats);
//           seats[lockIdx] = seats[lockIdx].copyWith(isLocked: isLocked);
//           emit(state.copyWith(seats: seats));
//         }
//
//       case 'seat.deboarded':
//         final dIdx = ev.data['seat_index'] as int? ?? -1;
//         if (dIdx >= 0) {
//           _agora.setClientRole(false);
//           final seats = List<RoomSeat>.from(state.seats);
//           if (dIdx < seats.length) seats[dIdx] = RoomSeat.empty(dIdx);
//           emit(state.copyWith(seats: seats, seatRequestPending: false));
//         }
//
//       case 'agora.demote':
//         await _agora.setClientRole(false);
//
//       case 'seat.assigned':
//         emit(state.copyWith(seatRequestPending: false));
//         _updateSeat(ev.data, emit);
//
//       case 'seat.vacated':
//         _clearSeat(ev.data, emit);
//
//       case 'seat.muted':
//         final index = ev.data['seat_index'] as int? ?? -1;
//         final muted = ev.data['is_muted']   as bool? ?? false;
//         if (index >= 0 && index < state.seats.length) {
//           final seats = List<RoomSeat>.from(state.seats);
//           seats[index] = seats[index].copyWith(isMuted: muted);
//           emit(state.copyWith(seats: seats));
//         }
//         break;
//
//       case 'seat.response':
//         emit(state.copyWith(seatRequestPending: false));
//         if (ev.data['accepted'] == true) _agora.setClientRole(true, publishCamera: false);
//
//       case 'pk.random_invite':
//         // TARGET host receives this — show the top-right PkInviteOverlay
//         // (same overlay used for regular PK invites)
//         if (state.isHost) {
//           emit(state.copyWith(
//             pendingPkInvite: Map<String, dynamic>.from(ev.data),
//           ));
//           // Auto-decline after 5 seconds if not acted on
//           final inviteId = (ev.data['pk_session_id'] as String?) ?? '';
//           Future.delayed(const Duration(seconds: 6), () {
//             if (!isClosed && state.pendingPkInvite != null) {
//               if (inviteId.isNotEmpty) _realtime.respondPk(inviteId, false);
//               emit(state.copyWith(clearPkInvite: true));
//             }
//           });
//         }
//
//       case 'pk.random_searching':
//         // CHALLENGER receives this — server found a target and is waiting
//         // Just update the PK panel search status (no popup needed)
//         debugPrint('[PK] Searching: target=${ev.data['target_name']}');
//
//       case 'pk.invite':
//         if (!state.isHost) {
//           emit(state.copyWith(
//             pendingPkInvite: Map<String, dynamic>.from(ev.data),
//           ));
//         }
//
//       case 'pk.running':
//         // Audience joining a room where PK is already running
//         // Build a PkSession from the running data and join the PK channel
//         final runningSession = PkSession.fromJson(ev.data);
//         emit(state.copyWith(
//           pkBlocked:   true,
//           pkSession:   runningSession,
//           pkChannelId: runningSession.pkChannelId,
//         ));
//
//         // Set opponent stream for split screen — no channel switching needed
//         // Left side: current room's host (already subscribed via main channel)
//         // Right side: opponent host via their channel
//         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
//         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
//         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
//         if (opponentChannelId.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: opponentChannelId,
//             pkOpponentToken:     opponentToken,
//             pkOpponentStreamUid: opponentUid,
//           ));
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: opponentChannelId,
//             token:     opponentToken,
//             uid:       0,
//           );
//         }
//         break;
//
//       case 'pk.full':
//         emit(state.copyWith(clearPkInvite: true));
//
//       case 'pk.join_channel':
//         // Host stays on own channel — second engine subscribes to opponent's channel
//         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
//         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
//         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
//         if (opponentChannelId.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: opponentChannelId,
//             pkOpponentToken:     opponentToken,
//             pkOpponentStreamUid: opponentUid,
//             pkOpponentUid:       opponentUid,
//           ));
//           // Join opponent's channel as audience — uid=0 means anonymous
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: opponentChannelId,
//             token:     opponentToken,
//             uid:       0,
//           );
//         }
//
//       case 'pk.started':
//         final pkSession = PkSession.fromJson(ev.data);
//         final pkCh      = ev.data['pk_channel_id'] as String?;
//         emit(state.copyWith(
//           pkSession:   pkSession,
//           pkChannelId: pkCh ?? state.pkChannelId,
//           pkBlocked:   true,
//         ));
//
//         // Set opponent stream info — no channel switching
//         final pkOpponentCh  = ev.data['opponent_channel_id'] as String? ?? '';
//         final pkOpponentTok = ev.data['opponent_token']      as String? ?? '';
//         final pkOpponentUid = ev.data['opponent_uid']        as int?    ?? 0;
//         if (pkOpponentCh.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: pkOpponentCh,
//             pkOpponentToken:     pkOpponentTok,
//             pkOpponentStreamUid: pkOpponentUid,
//           ));
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: pkOpponentCh,
//             token:     pkOpponentTok,
//             uid:       0, // anonymous audience on opponent's channel
//           );
//         }
//
//       case 'pk.scores':
//         if (state.pkSession != null) {
//           final sc         = ev.data['scores']      as Map<String, dynamic>? ?? {};
//           final tg         = ev.data['top_gifters'] as Map<String, dynamic>? ?? {};
//           final pk         = state.pkSession!;
//           final giftersA   = (tg[pk.roomAId] as List? ?? [])
//               .whereType<Map<String, dynamic>>()
//               .map(PkGifter.fromJson).toList();
//           final giftersB   = (tg[pk.roomBId] as List? ?? [])
//               .whereType<Map<String, dynamic>>()
//               .map(PkGifter.fromJson).toList();
//           emit(state.copyWith(
//             pkSession: pk.copyWith(
//               scoreA:      (sc[pk.roomAId] as num?)?.toInt() ?? pk.scoreA,
//               scoreB:      (sc[pk.roomBId] as num?)?.toInt() ?? pk.scoreB,
//               topGiftersA: giftersA.isNotEmpty ? giftersA : null,
//               topGiftersB: giftersB.isNotEmpty ? giftersB : null,
//             ),
//           ));
//         }
//
//       case 'pk.ended':
//         if (state.pkSession != null) {
//           final winnerRoom = ev.data['winner_room_id'] as String?;
//           emit(state.copyWith(
//             pkSession: state.pkSession!.copyWith(
//               winnerRoomId: winnerRoom, remainingSeconds: 0),
//           ));
//           Future.delayed(const Duration(seconds: 5), () {
//             if (!isClosed) add(RealtimeEventReceived(
//                 RealtimeEvent(type: 'pk.clear', data: {})));
//           });
//         } else {
//           emit(state.copyWith(clearPk: true));
//         }
//
//       case 'pk.clear':
//         // Stop second engine and clear opponent stream
//         _agora.stopPkOpponentStream();
//         emit(state.copyWith(clearPk: true, clearPkOpponent: true));
//         if (false && state.channelId != null && state.agoraToken != null) {
//           // dead code — kept for reference only
//           final channelId = state.channelId!;
//           final token     = state.agoraToken!;
//           final uid       = state.hostUid ?? int.tryParse(state.currentUserId) ?? 0;
//           final amIHost   = state.isHost;
//           Future.microtask(() async {
//             await _agora.leaveChannel();
//             await _agora.joinChannel(
//               token: token, channelId: channelId,
//               uid: uid, isHost: amIHost,
//             );
//           });
//         }
//         emit(state.copyWith(clearPk: true));
//
//       case 'call.request':
//         if (state.isHost) {
//           emit(state.copyWith(
//             pendingCallRequest: CallRequest(
//               userId:    ev.data['user_id'].toString(),
//               username:  ev.data['username'] as String? ?? '',
//               avatarUrl: ev.data['avatar']   as String?,
//             ),
//           ));
//         }
//
//       case 'call.joined':
//         final newParticipant = CallParticipant(
//           uid:         ev.data['agora_uid'] as int?   ?? 0,
//           userId:      ev.data['user_id'].toString(),
//           username:    ev.data['username'] as String? ?? '',
//           avatarUrl:   ev.data['avatar']    as String?,
//           frameUrl:    ev.data['frame_url']  as String?,
//           isCameraOff: true,
//         );
//         final participants = List<CallParticipant>.from(state.callParticipants);
//         if (!participants.any((p) => p.userId == newParticipant.userId)) {
//           participants.add(newParticipant);
//         }
//         emit(state.copyWith(callParticipants: participants));
//
//       case 'call.ws_dropped':
//         // Participant WS dropped but may still be on Agora — keep tile, mark visually
//         final droppedId = ev.data['user_id']?.toString() ?? '';
//         final droppedList = state.callParticipants.map((p) {
//           if (p.userId == droppedId) return p.copyWith(wsDropped: true);
//           return p;
//         }).toList();
//         emit(state.copyWith(callParticipants: droppedList));
//
//       case 'call.left':
//       case 'call.kicked':
//         final leftUserId   = ev.data['user_id'].toString();
//         final updatedParts = state.callParticipants
//             .where((p) => p.userId != leftUserId).toList();
//         final meShouldLeave = leftUserId == state.currentUserId;
//         // Emit updated participants FIRST so host's callParticipants count is immediately correct
//         emit(state.copyWith(
//           callParticipants: updatedParts,
//           isMeInCall: meShouldLeave ? false : state.isMeInCall,
//           // Reset feedback so host can accept new requests
//           clearCallRequest: meShouldLeave ? false : state.pendingCallRequest != null,
//         ));
//         if (meShouldLeave) {
//           Future.microtask(() async {
//             await _agora.setClientRole(false);
//             await _agora.stopVideoPreview();
//           });
//         }
//
//       case 'call.accepted':
//         emit(state.copyWith(
//           isMeInCall: true, callRequestPending: false, isCameraOff: true));
//         Future.microtask(() async {
//           // Become broadcaster with mic ON, camera OFF
//           // Camera is off by default — participant taps to turn on
//           await _agora.setClientRole(true, publishCamera: false);
//           // Explicitly mute local video so Agora knows camera is off
//           await _agora.muteLocalVideo(true);
//         });
//
//       case 'call.rejected':
//         emit(state.copyWith(callRequestPending: false, callFeedback: 'rejected'));
//
//       case 'call.full':
//         emit(state.copyWith(callRequestPending: false, callFeedback: 'full'));
//
//       case 'agora.error':
//         final errMsg = ev.data['message'] as String? ?? 'Stream connection failed';
//         debugPrint('[LiveRoomBloc] agora.error: $errMsg');
//         // Do NOT set streamEnded here. Agora errors are often transient
//         // (network blip, background suspend). Only the server's room.ended
//         // event should end the stream. Setting streamEnded on every Agora
//         // error caused the host's "Stream Ended" dialog to appear on minimize,
//         // leading to accidental endRoom() calls.
//
//       case 'seat.emoji':
//         final emojiSeatIdx   = ev.data['seat_index']  as int? ?? -1;
//         final emojiIdx       = ev.data['emoji_index'] as int? ?? -1;
//         if (emojiSeatIdx >= -1 && emojiIdx >= 0 && emojiIdx < kSeatEmojis.length) {
//           final emojiChar = kSeatEmojis[emojiIdx];
//           final updated   = Map<int, String>.from(state.seatEmojis);
//           updated[emojiSeatIdx] = emojiChar;
//           emit(state.copyWith(seatEmojis: updated));
//           Future.delayed(const Duration(milliseconds: 2500), () {
//             if (!isClosed) add(SeatEmojiClearEvent(emojiSeatIdx));
//           });
//         }
//
//       case 'video.play':
//         final playUrl = ev.data['video_url'] as String? ?? '';
//         final playPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
//         final playTs  = ev.data['timestamp'] as int? ?? 0;
//         // Compute adjusted position for network delay (~0.5s average)
//         final adjustedPos = playPos + (playTs > 0
//             ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - playTs).toDouble()
//             : 0);
//         emit(state.copyWith(
//           partyVideoUrl:      playUrl,
//           videoIsPlaying:     true,
//           videoPosition:      adjustedPos.clamp(0, double.infinity),
//           videoSyncTimestamp: playTs,
//           isScreenSharing:    true,
//         ));
//
//       case 'video.pause':
//         final pausePos = (ev.data['position'] as num?)?.toDouble() ?? state.videoPosition;
//         emit(state.copyWith(videoIsPlaying: false, videoPosition: pausePos));
//
//       case 'video.seek':
//         final seekPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
//         emit(state.copyWith(videoPosition: seekPos));
//
//       case 'video.stop':
//         emit(state.copyWith(clearVideo: true));
//
//       case 'screen.share':
//         final sharing = ev.data['sharing'] as bool? ?? false;
//         final url     = ev.data['youtube_url'] as String?;
//         if (sharing && url != null && url.isNotEmpty) {
//           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: url));
//         } else {
//           emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
//         }
//
//       case 'level.up':
//         final newLvl   = ev.data['new_level'] as int? ?? 0;
//         final lvlUid   = ev.data['user_id']   as int? ?? 0;
//         // If it's the current user, update their level
//         if (lvlUid.toString() == state.currentUserId && newLvl > 0) {
//           emit(state.copyWith(currentUserLevel: newLvl));
//         }
//         // Show level-up celebration in chat overlay
//         emit(state.copyWith(levelUpEvent: LevelUpEvent(userId: lvlUid, level: newLvl)));
//         Future.delayed(const Duration(seconds: 4), () {
//           if (!isClosed) emit(state.copyWith(clearLevelUp: true));
//         });
//
//       case 'viewer.count':
//         final vc = ev.data['viewer_count'] as int?;
//         if (vc != null) emit(state.copyWith(viewerCount: vc));
//
//       case 'room.bg_change':
//         emit(state.copyWith(currentBgUrl: ev.data['bg_url'] as String?));
//
//       case 'global.notify':
//         // Fire to UI layer via callback — let screen handle overlay
//         onGlobalNotify?.call(ev.data);
//
//       case 'room.admin_off':
//         // Admin force-stopped the stream — show special message to everyone
//         emit(state.copyWith(
//           streamEnded:  true,
//           adminForcedOff: true,
//         ));
//
//       case 'seat.force_mute':
//         // Host forced our mic mute — apply locally via Agora
//         final forceMute = ev.data['mute'] as bool? ?? true;
//         if (ev.data['user_id'].toString() == state.currentUserId) {
//           await _agora.muteLocalAudio(forceMute);
//           emit(state.copyWith(isMuted: forceMute));
//         }
//
//       case 'seat.gifts.update':
//         // Update giftCoins directly on the seat model — simpler and reliable
//         final giftUserId = ev.data['user_id']?.toString() ?? '';
//         final giftTotal  = (ev.data['total_coins'] as num?)?.toInt() ?? 0;
//         final giftSeats  = List<RoomSeat>.from(state.seats);
//         final giftIdx    = giftSeats.indexWhere((s) => s.userId == giftUserId);
//         if (giftIdx >= 0) {
//           giftSeats[giftIdx] = giftSeats[giftIdx].copyWith(giftCoins: giftTotal);
//           emit(state.copyWith(seats: giftSeats));
//         }
//         // Also keep seatGiftTotals updated for AudioSeatBoard prop
//         final updatedGifts = Map<String, int>.from(state.seatGiftTotals);
//         updatedGifts[giftUserId] = giftTotal;
//         emit(state.copyWith(seatGiftTotals: updatedGifts));
//
//       case 'room.admin.changed':
//         final adminUid  = ev.data['user_id']?.toString() ?? '';
//         final isGranted = ev.data['is_admin'] as bool? ?? false;
//         emit(state.copyWith(roomAdminId: isGranted ? adminUid : ''));
//
//       case 'room.admin.status':
//         // Current user was granted/revoked admin
//         final granted = ev.data['is_admin'] as bool? ?? false;
//         if (granted) {
//           emit(state.copyWith(roomAdminId: state.currentUserId));
//           // Show notification
//         }
//
//       case 'room.auto_join':
//         emit(state.copyWith(autoJoinEnabled: ev.data['enabled'] as bool? ?? false));
//
//       case 'room.seat_count':
//         final newCount = ev.data['seat_count'] as int? ?? state.seatCount;
//         if (newCount > state.seatCount) {
//           final expanded = List<RoomSeat>.from(state.seats);
//           for (int i = state.seatCount; i < newCount; i++) {
//             expanded.add(RoomSeat.empty(i));
//           }
//           emit(state.copyWith(seatCount: newCount, seats: expanded));
//         }
//
//       case 'host.reconnecting':
//         // Host lost WS — show reconnecting indicator to audience
//         if (!state.isHost) {
//           emit(state.copyWith(hostReconnecting: true));
//         }
//
//       case 'host.reconnected':
//         // Host reconnected — clear reconnecting indicator
//         emit(state.copyWith(hostReconnecting: false));
//
//       case 'room.ended':
//         // Clear reconnecting state if stream truly ended
//         if (!state.isHost) emit(state.copyWith(hostReconnecting: false));
//         // If the host receives room.ended while they're in the background,
//         // it's almost certainly caused by the server closing the WS after the
//         // OS suspended the app. Suppress it — the host is reconnecting and
//         // the room should stay alive. Viewers (isHost == false) always see it.
//         if (state.isHost && _isHostInBackground) {
//           debugPrint('[LiveRoomBloc] room.ended suppressed — host is in background (transient WS drop)');
//           break;
//         }
//         emit(state.copyWith(streamEnded: true));
//
//       case 'mod.kicked':
//       case 'banned':
//         emit(state.copyWith(
//           isBanned: true,
//           banInfo:  BanInfo.fromJson(ev.data),
//         ));
//
//       case 'room.state':
//         // Ignore if this event is for a different room (happens during fast swipes)
//         final eventRoomId = ev.data['room_id'] as String?;
//         if (eventRoomId != null &&
//             state.roomId.isNotEmpty &&
//             eventRoomId != state.roomId) {
//           debugPrint('[LiveRoomBloc] Ignoring room.state for wrong room: $eventRoomId != ${state.roomId}');
//           break;
//         }
//         final vc      = ev.data['viewer_count'] as int?;
//         final rawChat = ev.data['recent_chat']  as List?;
//
//         // seats can arrive as Map (old WS format: {index: jsonString})
//         // OR as Map of parsed objects (new WS format: {index: {user_id:...}})
//         // Normalise to Map regardless
//         final seatsRaw = ev.data['seats'];
//         Map? rawSeats;
//         if (seatsRaw is Map) {
//           rawSeats = seatsRaw;
//         } else if (seatsRaw is List) {
//           // Convert list to index-keyed map
//           rawSeats = { for (var i = 0; i < seatsRaw.length; i++) '$i': seatsRaw[i] };
//         }
//
//         List<RoomSeat> updatedSeats = List<RoomSeat>.from(state.seats);
//
//         // Always apply seat data from room.state — late joiners must see all occupants.
//         // Previously this stored seats as 'pending' when state.seats was empty,
//         // which meant co-hosts/call participants were invisible to new joiners.
//         if (rawSeats != null && rawSeats.isNotEmpty) {
//           updatedSeats = _applySeatsData(updatedSeats, rawSeats);
//           _pendingSeatData = null; // clear any pending — room.state is authoritative
//         }
//
//         final history = (rawChat ?? [])
//             .whereType<Map<String, dynamic>>()
//             .map(ChatMessage.fromJson)
//             .toList();
//
//         final rawCallParticipants = ev.data['call_participants'] as List?;
//         List<CallParticipant> callParticipants = state.callParticipants;
//         if (rawCallParticipants != null && rawCallParticipants.isNotEmpty) {
//           callParticipants = rawCallParticipants
//               .whereType<Map<String, dynamic>>()
//               .map((p) => CallParticipant(
//                     uid:         p['agora_uid'] as int? ??
//                                  int.tryParse(p['user_id']?.toString() ?? '0') ?? 0,
//                     userId:      p['user_id']?.toString() ?? '',
//                     username:    p['username']  as String? ?? '',
//                     avatarUrl:   p['avatar']    as String?,
//                     frameUrl:    p['frame_url']  as String?,
//                     isCameraOff: p['camera_off']      as bool? ?? true,
//                     wsDropped:   p['ws_disconnected'] as bool? ?? false,
//                   ))
//               .toList();
//
//           // If getRoom hasn't completed yet (state.currentUserId empty),
//           // cache for later so they aren't lost when getRoom emits
//           if (state.currentUserId.isEmpty) {
//             _pendingCallParticipants = callParticipants;
//           }
//         }
//
//         final bgUrl       = ev.data['current_bg_url'] as String?;
//         final screenShare = ev.data['screen_share'] as Map<String, dynamic>?;
//         final ssUrl = screenShare?['youtube_url'] as String?;
//         if (screenShare != null && screenShare['sharing'] == true
//             && ssUrl != null && ssUrl.isNotEmpty) {
//           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: ssUrl));
//         }
//
//         // Late joiner video sync
//         final videoState = ev.data['video_state'] as Map<String, dynamic>?;
//         if (videoState != null && videoState['video_url'] != null) {
//           final vsUrl  = videoState['video_url'] as String;
//           final vsPos  = (videoState['position'] as num?)?.toDouble() ?? 0;
//           final vsTs   = videoState['timestamp'] as int? ?? 0;
//           final vsPlay = videoState['is_playing'] as bool? ?? false;
//           // Adjust for time elapsed since server recorded position
//           final elapsed   = vsTs > 0
//               ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - vsTs).toDouble()
//               : 0.0;
//           final syncedPos = vsPlay ? (vsPos + elapsed) : vsPos;
//           emit(state.copyWith(
//             partyVideoUrl:   vsUrl,
//             videoIsPlaying:  vsPlay,
//             videoPosition:   syncedPos.clamp(0, double.infinity),
//             isScreenSharing: true,
//           ));
//         }
//         // Apply seat_count from room.state (late joiners get current count)
//         final newSeatCount = (ev.data['seat_count'] as num?)?.toInt() ?? state.seatCount;
//         final newAutoJoin  = ev.data['auto_join'] as bool? ?? state.autoJoinEnabled;
//
//         // Expand seats list if seat count increased since we initialized
//         if (newSeatCount > updatedSeats.length) {
//           for (int i = updatedSeats.length; i < newSeatCount; i++) {
//             updatedSeats.add(RoomSeat.empty(i));
//           }
//         }
//
//         final hostFrameUrl   = ev.data['host_frame_url'] as String?;
//         final roomAdminId    = ev.data['room_admin_id']?.toString();
//         // seat_gift_totals: safely handle Map or List (PHP encodes empty array as [])
//         final _rawGifts = ev.data['seat_gift_totals'];
//         final seatGiftTotals = (_rawGifts is Map)
//             ? Map<String, int>.from(
//                 _rawGifts.map((k, v) => MapEntry(k.toString(), (v as num).toInt())))
//             : <String, int>{};
//
//         // Apply seatGiftTotals to seat.giftCoins for late joiners
//         if (seatGiftTotals.isNotEmpty) {
//           updatedSeats = updatedSeats.map((seat) {
//             if (seat.userId == null) return seat;
//             final coins = seatGiftTotals[seat.userId!];
//             if (coins == null || coins == 0) return seat;
//             return seat.copyWith(giftCoins: coins);
//           }).toList();
//         }
//
//         emit(state.copyWith(
//           viewerCount:      vc ?? state.viewerCount,
//           seats:            updatedSeats,
//           seatCount:        newSeatCount,
//           autoJoinEnabled:  newAutoJoin,
//           chatMessages:     history.isNotEmpty ? history : state.chatMessages,
//           callParticipants: callParticipants,
//           currentBgUrl:     bgUrl ?? state.currentBgUrl,
//           hostFrameUrl:     hostFrameUrl ?? state.hostFrameUrl,
//           seatGiftTotals:   seatGiftTotals.isNotEmpty ? seatGiftTotals : state.seatGiftTotals,
//         ));
//     }
//   }
//
//   void showPkRunningMessage(BuildContext context) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('PK battle in progress. Please wait.')),
//     );
//   }
//
//   List<RoomSeat> _applySeatsData(List<RoomSeat> seats, Map rawSeats) {
//     final updated = List<RoomSeat>.from(seats);
//     for (final entry in rawSeats.entries) {
//       final seatIndex = int.tryParse(entry.key.toString());
//       if (seatIndex == null) continue;
//       // Extend list if room.state has more seats than current list
//       while (updated.length <= seatIndex) {
//         updated.add(RoomSeat.empty(updated.length));
//       }
//       final raw = entry.value;
//       Map<String, dynamic> seatData;
//       if (raw is String) {
//         try {
//           seatData = Map<String, dynamic>.from(json.decode(raw) as Map);
//         } catch (_) { continue; }
//       } else if (raw is Map) {
//         seatData = Map<String, dynamic>.from(raw);
//       } else {
//         continue;
//       }
//       final userId   = seatData['user_id']?.toString();
//       final agoraUid = seatData['agora_uid'] as int?
//           ?? int.tryParse(userId ?? '');
//       final frameUrl = seatData['frame_url'] as String?;
//       updated[seatIndex] = updated[seatIndex].copyWith(
//         userId:    userId,
//         username:  seatData['username']  as String?,
//         avatarUrl: seatData['avatar']    as String?,
//         frameUrl:  frameUrl,
//         isLocked:  seatData['is_locked'] as bool? ?? false,
//         agoraUid:  agoraUid,
//       );
//     }
//     return updated;
//   }
//
//   void _onKickFromRoom(KickFromRoomEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.kickFromRoom(state.roomId, e.userId);
//
//   void _onBanFromRoom(BanFromRoomEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.banFromRoom(state.roomId, e.userId);
//
//   void _onLockSeat(LockSeatEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.lockSeat(state.roomId, e.seatIndex, e.lock);
//
//   void _onDeboardSeat(DeboardSeatEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.deboardSeat(state.roomId, e.seatIndex);
//
//   void _onSendChat(SendChatEvent e, Emitter<LiveRoomState> emit) {
//     // Guard: only send if roomId matches current state (prevents wrong-room sends during swipe)
//     if (e.roomId != state.roomId) return;
//     _realtime.sendChat(e.roomId, e.message);
//     final echo = ChatMessage(
//       id:        'local_${DateTime.now().millisecondsSinceEpoch}',
//       userId:    state.currentUserId,
//       username:  state.currentUsername.isNotEmpty ? state.currentUsername : 'You',
//       avatarUrl: state.currentUserAvatar,
//       text:      e.message,
//       userLevel: state.currentUserLevel,
//       createdAt: DateTime.now(),
//     );
//     final msgs = List<ChatMessage>.from(state.chatMessages)..add(echo);
//     if (msgs.length > 200) msgs.removeAt(0);
//     emit(state.copyWith(chatMessages: msgs));
//   }
//
//   void _onSendGift(SendGiftEvent e, Emitter<LiveRoomState> emit) {
//     // Guard: only send if roomId matches current state
//     if (e.roomId != state.roomId) return;
//     _realtime.sendGift(e.roomId, e.giftId, e.targetUserId, e.quantity);
//   }
//
//   void _onSeatTap(SeatTapEvent e, Emitter<LiveRoomState> emit) {
//     if (e.seatIndex >= state.seats.length) return;
//     final seat = state.seats[e.seatIndex];
//     if (seat.isLocked) return;
//     if (state.isHost) return;
//     if (seat.userId == state.currentUserId) {
//       _realtime.leaveSeat(state.roomId, e.seatIndex);
//       _agora.setClientRole(false);
//     } else if (seat.userId == null) {
//       if (state.seats.any((s) => s.userId == state.currentUserId)) return;
//       _realtime.requestSeat(state.roomId, e.seatIndex);
//       emit(state.copyWith(seatRequestPending: true));
//     }
//   }
//
//   void _onSeatApprove(SeatRequestApproveEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.respondSeat(state.roomId, e.userId, e.accepted, e.seatIndex);
//     emit(state.copyWith(clearSeatRequest: true));
//   }
//
//   void _onGiftDone(GiftAnimationDoneEvent e, Emitter<LiveRoomState> emit) =>
//       emit(state.copyWith(clearGift: true));
//
//   void _onSendSeatEmoji(SendSeatEmojiEvent e, Emitter<LiveRoomState> emit) {
//     // Find current user's seat index
//     int mySeatIndex = -1;
//     if (state.isHost) {
//       mySeatIndex = -1; // host uses seat index -1 (special host position)
//     } else {
//       for (var i = 0; i < state.seats.length; i++) {
//         if (state.seats[i].userId == state.currentUserId) {
//           mySeatIndex = i;
//           break;
//         }
//       }
//     }
//     if (mySeatIndex == -1 && !state.isHost) return; // not on a seat
//
//     // Show emoji locally immediately — server broadcasts index to others
//     if (e.emojiIndex >= 0 && e.emojiIndex < kSeatEmojis.length) {
//       final emojiChar = kSeatEmojis[e.emojiIndex];
//       final updated   = Map<int, String>.from(state.seatEmojis);
//       updated[mySeatIndex] = emojiChar;
//       emit(state.copyWith(seatEmojis: updated));
//       Future.delayed(const Duration(milliseconds: 2500), () {
//         if (!isClosed) add(SeatEmojiClearEvent(mySeatIndex));
//       });
//     }
//
//     _realtime.sendSeatEmoji(state.roomId, e.emojiIndex);
//   }
//
//   Future<void> _onPlayVideo(PlayPartyVideoEvent e, Emitter<LiveRoomState> emit) async {
//     try {
//       // Deduct play cost
//       final newBalance = await _videoApi.recordPlay(e.videoId);
//       emit(state.copyWith(userCoinBalance: newBalance));
//     } catch (_) {
//       // If deduction fails still try to play — server validates
//     }
//     emit(state.copyWith(
//       partyVideoUrl:   e.videoUrl,
//       videoIsPlaying:  true,
//       videoPosition:   0,
//       isScreenSharing: true,
//     ));
//     _realtime.sendVideoPlay(state.roomId, e.videoUrl, 0);
//   }
//
//   void _onPauseVideo(PausePartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoIsPlaying: false));
//     _realtime.sendVideoPause(state.roomId, state.videoPosition);
//   }
//
//   void _onResumeVideo(ResumePartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoIsPlaying: true));
//     _realtime.sendVideoPlay(state.roomId, state.partyVideoUrl ?? '', state.videoPosition);
//   }
//
//   void _onSeekVideo(SeekPartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoPosition: e.position));
//     _realtime.sendVideoSeek(state.roomId, e.position);
//   }
//
//   void _onStopVideo(StopPartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(clearVideo: true));
//     _realtime.sendVideoStop(state.roomId);
//   }
//
//   Future<void> _onToggleScreenShare(ToggleScreenShareEvent e, Emitter<LiveRoomState> emit) async {
//     if (!state.isScreenSharing) {
//       // Just set state and broadcast URL — everyone loads WebView locally
//       emit(state.copyWith(isScreenSharing: true));
//       _realtime.sendScreenShare(state.roomId, true, state.partyVideoUrl);
//     } else {
//       emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
//       _realtime.sendScreenShare(state.roomId, false, null);
//     }
//   }
//
//   Future<void> _onToggleMute(ToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
//     final muted = !state.isMuted;
//     await _agora.muteLocalAudio(muted);
//     emit(state.copyWith(isMuted: muted));
//   }
//
//   Future<void> _onToggleCamera(ToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
//     final off = !state.isCameraOff;
//     await _agora.muteLocalVideo(off);
//     emit(state.copyWith(isCameraOff: off));
//   }
//
//   Future<void> _onSwitchCamera(SwitchCameraEvent e, Emitter<LiveRoomState> emit) async =>
//       await _agora.switchCamera();
//
//   void _updateSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
//     final idx = data['seat_index'] as int?;
//     if (idx == null || idx >= state.seats.length) return;
//     final seats = List<RoomSeat>.from(state.seats);
//     final userId = data['user_id']?.toString();
//     // agora_uid can come as int or be derived from user_id
//     final agoraUid = data['agora_uid'] as int?
//         ?? int.tryParse(userId ?? '');
//     seats[idx] = seats[idx].copyWith(
//       userId:    userId,
//       username:  data['username']  as String?,
//       avatarUrl: data['avatar']    as String?,
//       frameUrl:  data['frame_url'] as String?,
//       agoraUid:  agoraUid,
//     );
//     emit(state.copyWith(seats: seats));
//   }
//
//   void _clearSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
//     final idx = data['seat_index'] as int?;
//     if (idx == null || idx >= state.seats.length) return;
//     final seats = List<RoomSeat>.from(state.seats);
//     seats[idx] = RoomSeat.empty(idx);
//     emit(state.copyWith(seats: seats));
//   }
//
//   RoomType _parseType(String type) => switch (type) {
//     'audio'       => RoomType.audio,
//     'audio_board' => RoomType.audioBoard,
//     _             => RoomType.video,
//   };
//
//   void _onRequestCall(RequestCallJoinEvent e, Emitter<LiveRoomState> emit) {
//     // Let server be the source of truth for call capacity.
//     // We only block locally if we KNOW it's full from server state.
//     // Server will respond with call.full if over limit.
//     if (state.callParticipants.length >= 3) {
//       emit(state.copyWith(callFeedback: 'full'));
//       return;
//     }
//     _realtime.sendCallRequest(state.roomId, state.currentUserId);
//     emit(state.copyWith(callRequestPending: true));
//   }
//
//   void _onRespondCall(RespondCallRequestEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.respondCallRequest(state.roomId, e.userId, e.accepted);
//     emit(state.copyWith(clearCallRequest: true));
//   }
//
//   Future<void> _onLeaveCall(LeaveCallEvent e, Emitter<LiveRoomState> emit) async {
//     _realtime.leaveCall(state.roomId);
//     await _agora.setClientRole(false);
//     await _agora.stopVideoPreview();
//     emit(state.copyWith(isMeInCall: false));
//   }
//
//   void _onKickFromCall(KickFromCallEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.kickFromCall(state.roomId, e.userId);
//
//   Future<void> _onCallToggleCamera(CallToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
//     final off = !state.isCameraOff;
//     await _agora.muteLocalVideo(off);
//     emit(state.copyWith(isCameraOff: off));
//   }
//
//   Future<void> _onCallToggleMute(CallToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
//     final muted = !state.isMuted;
//     await _agora.muteLocalAudio(muted);
//     emit(state.copyWith(isMuted: muted));
//   }
//
//   void _onStartPk(StartPkSearchEvent e, Emitter<LiveRoomState> emit) {}
//
//   void _onStartRandomPk(StartRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(isRandomPkEnabled: true));
//     _realtime.sendRandomPkToggle(state.roomId, true, state.roomType.name);
//   }
//
//   void _onStopRandomPk(StopRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(isRandomPkEnabled: false));
//     _realtime.sendRandomPkToggle(state.roomId, false, state.roomType.name);
//   }
//
//   void setMusicState(String? trackName, bool playing) {
//     emit(state.copyWith(
//       currentMusicTrack: trackName,
//       isMusicPlaying:    playing,
//       clearMusic:        trackName == null,
//     ));
//   }
//
//   void dismissPkInvite(Emitter<LiveRoomState>? emit) {}
//
//   Future<void> _onFollowHost(FollowHostEvent e, Emitter<LiveRoomState> emit) async {
//     final wasFollowing = state.isFollowingHost;
//     emit(state.copyWith(isFollowingHost: !wasFollowing));
//     try {
//       final hostId = state.hostUid?.toString() ?? '';
//       if (hostId.isEmpty) return;
//       if (wasFollowing) {
//         await _roomApi.unfollowUser(hostId);
//       } else {
//         await _roomApi.followUser(hostId);
//       }
//     } catch (_) {
//       emit(state.copyWith(isFollowingHost: wasFollowing));
//     }
//   }
//
//   // ── Feature 1: Mute all audio locally ──────────────────────────────────────
//   // Uses Agora's local audio subscription — no WS, no server call
//   Future<void> _onToggleLocalAudioMute(
//     ToggleLocalAudioMuteEvent e,
//     Emitter<LiveRoomState> emit,
//   ) async {
//     final mute = !state.isLocallyMuted;
//     await _agora.muteAllRemoteAudio(mute);
//     emit(state.copyWith(isLocallyMuted: mute));
//   }
//
//   // ── Feature 2: Mute specific co-host (host only) ────────────────────────────
//   // Global WS broadcast — affects the actual co-host's mic
//   Future<void> _onMuteCoHost(
//     MuteCoHostEvent e,
//     Emitter<LiveRoomState> emit,
//   ) async {
//     _realtime.send({
//       'type':    'seat.mute_request',
//       'room_id': state.roomId,
//       'user_id': e.userId,
//       'mute':    e.mute,
//     });
//   }
//
//   // ── Feature 3: Toggle auto seat join ────────────────────────────────────────
//   void _onToggleAutoJoin(
//     ToggleAutoJoinEvent e,
//     Emitter<LiveRoomState> emit,
//   ) {
//     final enabled = !state.autoJoinEnabled;
//     emit(state.copyWith(autoJoinEnabled: enabled));
//     _realtime.send({
//       'type':       'room.auto_join',
//       'room_id':    state.roomId,
//       'enabled':    enabled,
//     });
//   }
//
//   // ── Feature 4: Increase seat count ──────────────────────────────────────────
//   // Only increase is allowed — once set can't go down
//   Future<void> _onIncreaseSeatCount(
//     IncreaseSeatCountEvent e,
//     Emitter<LiveRoomState> emit,
//   ) async {
//     final newCount = e.targetCount;
//     // Only increase allowed, clamped to valid options
//     if (newCount <= state.seatCount || newCount > 16) return;
//
//     // Expand seats list immediately for instant UI update (host side)
//     final expanded = List<RoomSeat>.from(state.seats);
//     for (int i = state.seatCount; i < newCount; i++) {
//       expanded.add(RoomSeat.empty(i));
//     }
//     emit(state.copyWith(seatCount: newCount, seats: expanded));
//
//     // Broadcast to all in room via WS
//     _realtime.send({
//       'type':       'room.seat_count',
//       'room_id':    state.roomId,
//       'seat_count': newCount,
//     });
//   }
//
//   void _onAssignRoomAdmin(AssignRoomAdminEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.send({
//       'type':    'room.assign_admin',
//       'room_id': state.roomId,
//       'user_id': e.userId,
//       'grant':   e.grant,
//     });
//     // Update local state immediately
//     if (e.grant) {
//       emit(state.copyWith(roomAdminId: e.userId));
//     } else if (state.roomAdminId == e.userId) {
//       emit(state.copyWith(roomAdminId: ''));
//     }
//   }
//
//   Future<void> close() async {
//     _heartbeatTimer?.cancel();
//     _viewerCountTimer?.cancel();
//     _eventSub?.cancel();
//     // Full engine release only on bloc close (app exiting or user logout)
//     // Normal room transitions use dispose() which only leaves the channel
//     await _agora.release();
//     return super.close();
//   }
// }
//


// import 'dart:convert';
// import 'dart:async';
// import 'package:dexo_live/core/api/api_client.dart';
// import 'package:dexo_live/core/di/injection.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
//
// import '../../../core/api/gift_api.dart';
// import '../../../core/api/room_api.dart';
// import '../../../core/models/ban_info.dart';
// import '../../../core/models/chat_message.dart';
// import '../../../core/models/gift.dart';
// import '../../../core/models/gift_animation.dart';
// import '../../../core/models/pk_session.dart';
// import '../../../core/models/realtime_event.dart';
// import '../../../core/models/room_seat.dart';
// import 'package:dio/dio.dart';
// import '../../../core/services/agora_service.dart';
// import '../../../core/services/beauty_service.dart';
// import '../../../core/services/realtime_service.dart';
// import '../widgets/audio_seat_board.dart' show kSeatEmojis;
// import '../../party_video/party_video_api.dart';
//
// part 'live_room_event.dart';
// part 'live_room_state.dart';
//
// class LiveRoomBloc extends Bloc<LiveRoomEvent, LiveRoomState> {
//   final RealtimeService _realtime;
//   final RoomApi         _roomApi;
//   final GiftApi         _giftApi;
//   final AgoraService    _agora;
//
//   final BeautyService  _beauty    = BeautyService();
//   final PartyVideoApi  _videoApi  = PartyVideoApi(client: getIt<ApiClient>());
//
//   AgoraService    get agora    => _agora;
//   BeautyService   get beauty   => _beauty;
//   RealtimeService get realtime => _realtime;
//
//   StreamSubscription<RealtimeEvent>? _eventSub;
//   Map<String, dynamic>?               _pendingSeatData;
//   List<CallParticipant>                _pendingCallParticipants = [];
//   Timer? _heartbeatTimer;
//   Timer? _viewerCountTimer;
//   bool   _roomJoinSent  = false;
//   bool   _joinCancelled = false; // set true when LeaveRoomEvent fires mid-join
//   bool   _isHostInBackground = false;
//   void Function(Map<String, dynamic>)? onGlobalNotify; // true while host has minimised the app
//   String? _previousRoomId;
//   CancelToken _cancelToken = CancelToken(); // cancelled on leave to free connection pool      // room we were in before this join (for deferred WS leave)
//
//   LiveRoomBloc({
//     required RealtimeService realtime,
//     required RoomApi         roomApi,
//     required GiftApi         giftApi,
//     required AgoraService    agora,
//   })  : _realtime = realtime,
//         _roomApi  = roomApi,
//         _giftApi  = giftApi,
//         _agora    = agora,
//         super(const LiveRoomState()) {
//     on<JoinRoomEvent>(_onJoin);
//     on<LeaveRoomEvent>(_onLeave);
//     on<SetHostBackgroundEvent>((e, _) => _isHostInBackground = e.isInBackground);
//     on<VerifyRoomStillLiveEvent>(_onVerifyRoom);
//     on<AgoraJoinedEvent>(_onAgoraJoined);
//     on<AgoraRemoteUserJoinedEvent>(_onRemoteJoined);
//     on<AgoraRemoteUserLeftEvent>(_onRemoteLeft);
//     on<AgoraRemoteVideoMutedEvent>(_onRemoteVideoMuted);
//     on<RealtimeEventReceived>(_onRealtime);
//     on<SendChatEvent>(_onSendChat);
//     on<SendGiftEvent>(_onSendGift);
//     on<SeatTapEvent>(_onSeatTap);
//     on<SeatRequestApproveEvent>(_onSeatApprove);
//     on<GiftAnimationDoneEvent>(_onGiftDone);
//     on<KickFromRoomEvent>(_onKickFromRoom);
//     on<BanFromRoomEvent>(_onBanFromRoom);
//     on<LockSeatEvent>(_onLockSeat);
//     on<DeboardSeatEvent>(_onDeboardSeat);
//     on<ToggleMuteEvent>(_onToggleMute);
//     on<ToggleLocalAudioMuteEvent>(_onToggleLocalAudioMute);
//     on<MuteCoHostEvent>(_onMuteCoHost);
//     on<ToggleAutoJoinEvent>(_onToggleAutoJoin);
//     on<IncreaseSeatCountEvent>(_onIncreaseSeatCount);
//     on<AssignRoomAdminEvent>(_onAssignRoomAdmin);
//     on<OpenBeautyPanelEvent>((_,__) {});
//     on<RequestCallJoinEvent>(_onRequestCall);
//     on<RespondCallRequestEvent>(_onRespondCall);
//     on<LeaveCallEvent>(_onLeaveCall);
//     on<KickFromCallEvent>(_onKickFromCall);
//     on<CallToggleCameraEvent>(_onCallToggleCamera);
//     on<CallToggleMuteEvent>(_onCallToggleMute);
//     on<StartPkSearchEvent>(_onStartPk);
//     on<StartRandomPkSearchEvent>(_onStartRandomPk);
//     on<StopRandomPkSearchEvent>(_onStopRandomPk);
//     on<PkEngineReadyEvent>((_, emit) => emit(state.copyWith(pkEngineReady: true)));
//     on<DismissPkInviteEvent>((_, emit) => emit(state.copyWith(clearPkInvite: true)));
//     on<RespondPkInviteEvent>((e, emit) {
//       _realtime.respondPk(e.pkSessionId, e.accepted);
//       emit(state.copyWith(clearRandomPkInvite: true));
//     });
//     on<FollowHostEvent>(_onFollowHost);
//     on<ToggleCameraEvent>(_onToggleCamera);
//     on<SwitchCameraEvent>(_onSwitchCamera);
//     on<SendSeatEmojiEvent>(_onSendSeatEmoji);
//     on<SeatEmojiClearEvent>((e, emit) {
//       final updated = Map<int, String>.from(state.seatEmojis)..remove(e.seatIndex);
//       emit(state.copyWith(seatEmojis: updated));
//     });
//     on<ToggleChatVisibilityEvent>((_, emit) =>
//         emit(state.copyWith(chatVisible: !state.chatVisible)));
//     on<ToggleScreenShareEvent>(_onToggleScreenShare);
//     on<PlayPartyVideoEvent>(_onPlayVideo);
//     on<PausePartyVideoEvent>(_onPauseVideo);
//     on<ResumePartyVideoEvent>(_onResumeVideo);
//     on<SeekPartyVideoEvent>(_onSeekVideo);
//     on<StopPartyVideoEvent>(_onStopVideo);
//     on<VideoPositionUpdateEvent>((e, emit) =>
//         emit(state.copyWith(videoPosition: e.position)));
//     on<SetYoutubeUrlEvent>((e, emit) => emit(state.copyWith(partyVideoUrl: e.url)));
//     on<UpdateVideoBoxOffsetEvent>((e, emit) =>
//         emit(state.copyWith(videoBoxOffset: e.offset)));
//   }
//
//   // ── Join ──────────────────────────────────────────────────────────────────
//
//   Future<void> _onJoin(JoinRoomEvent e, Emitter<LiveRoomState> emit) async {
//     // Reset cancellation flag and create fresh cancel token for this join
//     _joinCancelled = false;
//     _cancelToken   = CancelToken();
//
//     emit(state.copyWith(
//       isLoading:           true,
//       roomId:              e.roomId,
//       isHost:              e.isHost,
//       // Apply password immediately so it shows as soon as room opens
//       roomPassword:        e.roomPassword,
//       isPasswordProtected: e.roomPassword != null,
//     ));
//
//     _eventSub?.cancel();
//     _roomJoinSent = false;
//     _eventSub = _realtime.events.listen((ev) {
//       add(RealtimeEventReceived(ev));
//       // NOTE: previously this re-sent `room.join` on every 'connected' event
//       // (including WS reconnects after a network blip), which made the
//       // server re-broadcast `user.joined` to everyone else each time —
//       // causing the "X joined" chat message to repeat. The join-on-connect
//       // flow below (after Agora joins) already sends the join exactly once
//       // and sets `_roomJoinSent`, so no resend is needed here on reconnect.
//     });
//
//     // Store previous room — WS leave/join happens AFTER Agora joins
//     // This prevents leaving the old WS room before the user is fully on the new one
//     _previousRoomId = state.roomId.isNotEmpty ? state.roomId : null;
//     // Do NOT send room.join yet — deferred until after Agora joins successfully
//
//     Future.microtask(() async {
//       try {
//         final viewers = await _roomApi.getRoomViewers(e.roomId);
//         if (!isClosed) {
//           add(RealtimeEventReceived(RealtimeEvent(
//             type: 'viewers.loaded',
//             data: {'viewers': viewers},
//           )));
//         }
//       } catch (_) {}
//     });
//
//     if (e.isHost) {
//       _roomApi.heartbeat(e.roomId);
//       _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
//         _roomApi.heartbeat(e.roomId);
//       });
//     }
//
//     _viewerCountTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
//       try {
//         final count = await _roomApi.getViewerCount(e.roomId);
//         if (!isClosed) emit(state.copyWith(viewerCount: count));
//       } catch (_) {}
//     });
//
//     try {
//       final roomData = await _roomApi.getRoom(e.roomId, cancelToken: _cancelToken);
//
//       // Check if user swiped away while we were fetching
//       if (_joinCancelled || isClosed) return;
//
//       // Use cached gifts if already loaded — gifts never change per session
//       final gifts = state.availableGifts.isNotEmpty
//           ? state.availableGifts
//           : await _giftApi.getGifts();
//
//       if (_joinCancelled || isClosed) return;
//       final roomJson    = roomData['room'] as Map<String, dynamic>;
//       final isProtected = roomJson['is_password_protected'] as bool? ?? false;
//       final roomPwd     = roomData['room_password'] as String?;
//       final type        = _parseType(roomJson['type'] as String? ?? 'video');
//       final seats    = List.generate(
//         roomJson['seat_count'] as int? ?? 16,
//         RoomSeat.empty,
//       );
//
//       final token   = e.agoraToken ?? roomData['agora_token'] as String?;
//       final channel = e.channelId  ?? roomJson['agora_channel_id'] as String?;
//       final uid     = int.tryParse(roomData['current_user_id'].toString()) ?? 0;
//       final hostUid = (roomJson['host'] as Map<String, dynamic>?)?['id'] as int?;
//
//       // Build initial seats: prefer room.state data (already applied to state.seats)
//       // over the empty seats from getRoom(). room.state always has occupant data;
//       // getRoom() only returns seat_count with empty seats.
//       List<RoomSeat> initialSeats;
//       if (state.seats.any((s) => s.userId != null)) {
//         // room.state already applied occupant data — keep it, just extend if needed
//         initialSeats = List<RoomSeat>.from(state.seats);
//         final neededCount = roomJson['seat_count'] as int? ?? 16;
//         while (initialSeats.length < neededCount) {
//           initialSeats.add(RoomSeat.empty(initialSeats.length));
//         }
//       } else if (_pendingSeatData != null) {
//         // room.state arrived but wasn't applied yet — apply now
//         initialSeats = _applySeatsData(seats, _pendingSeatData!);
//       } else {
//         // No seat data from room.state yet — start empty, room.state will fill it
//         initialSeats = seats;
//       }
//       _pendingSeatData = null;
//
//       // Prefer call participants already in state (from room.state) over pending list.
//       // This prevents video room participants from disappearing after getRoom() completes.
//       final initialCallParticipants = state.callParticipants.isNotEmpty
//           ? state.callParticipants        // room.state already applied — keep it
//           : _pendingCallParticipants.isNotEmpty
//               ? _pendingCallParticipants  // pending from room.state — apply now
//               : const <CallParticipant>[];
//       _pendingCallParticipants = [];
//
//       emit(state.copyWith(
//         isLoading:           false,
//         roomType:            type,
//         host:                roomJson['host'] as Map<String, dynamic>?,
//         channelId:           channel,
//         agoraToken:          token,
//         hostUid:             hostUid,
//         availableGifts:      gifts,
//         seats:               initialSeats,
//         currentUserId:       roomData['current_user_id'].toString(),
//         isFollowingHost:     roomData['is_following'] as bool? ?? false,
//         currentBgUrl: (roomData['current_bg_url'] as String?) ?? state.currentBgUrl,
//         currentUsername:     roomData['current_username']  as String? ?? '',
//         currentUserAvatar:   roomData['current_user_avatar'] as String?,
//         currentUserLevel:    roomData['current_user_level']    as int? ?? state.currentUserLevel,
//         userCoinBalance:     roomData['user_coin_balance']     as int? ?? 0,
//         hostDiamondBalance:  roomData['host_diamond_balance']  as int? ?? 0,
//         viewerCount:         state.viewerCount > 0
//             ? state.viewerCount
//             : (roomData['viewer_count'] as int? ?? 0),
//         callParticipants:    initialCallParticipants,
//         isPasswordProtected: isProtected,
//         roomPassword:        roomPwd,
//       ));
//
//       // FIX 3: Joiner sees their own join message locally.
//       // Server broadcasts user.joined to everyone EXCEPT the joining user,
//       // so the joiner never receives it — add it locally here.
//       if (!e.isHost) {
//         final selfJoin = ChatMessage.system(
//           userId:     roomData['current_user_id'].toString(),
//           username:   roomData['current_username'] as String? ?? '',
//           avatarUrl:  roomData['current_user_avatar'] as String?,
//           systemType: 'joined',
//         );
//         final chats = List<ChatMessage>.from(state.chatMessages)..add(selfJoin);
//         emit(state.copyWith(chatMessages: chats));
//       }
//
//       final isVideo = type == RoomType.video;
//       await _agora.initialize(isVideo: isVideo);
//
//       _agora.onJoinedChannel    = () => add(AgoraJoinedEvent());
//       _agora.onUserJoined       = (u) => add(AgoraRemoteUserJoinedEvent(u));
//       _agora.onUserOffline      = (u) => add(AgoraRemoteUserLeftEvent(u));
//       _agora.onRemoteVideoMuted = (uid, muted) => add(AgoraRemoteVideoMutedEvent(uid, muted));
//       _agora.onError            = (msg) {
//         debugPrint('[LiveRoomBloc] Agora error: $msg');
//         if (!isClosed) {
//           add(RealtimeEventReceived(RealtimeEvent(
//             type: 'agora.error',
//             data: {'message': msg},
//           )));
//         }
//       };
//       _agora.onUserSpeaking = (uid) {
//         // Check if host is speaking
//         if (uid == state.hostUid) {
//           emit(state.copyWith(isHostSpeaking: true));
//           Future.delayed(const Duration(milliseconds: 800), () {
//             if (!isClosed) emit(state.copyWith(isHostSpeaking: false));
//           });
//           return;
//         }
//         // Check seat participants
//         final seats = List<RoomSeat>.from(state.seats);
//         for (var i = 0; i < seats.length; i++) {
//           final seat = seats[i];
//           if (seat.agoraUid == null) continue;
//           if (seat.agoraUid == uid) {
//             if (seat.isMuted) return;
//             seats[i] = seat.copyWith(isSpeaking: true);
//             emit(state.copyWith(seats: seats));
//             Future.delayed(const Duration(milliseconds: 600), () {
//               if (!isClosed) {
//                 final resetSeats  = List<RoomSeat>.from(state.seats);
//                 final currentSeat = resetSeats[i];
//                 if (currentSeat.agoraUid == uid) {
//                   resetSeats[i] = currentSeat.copyWith(isSpeaking: false);
//                   emit(state.copyWith(seats: resetSeats));
//                 }
//               }
//             });
//             break;
//           }
//         }
//       };
//
//       if (token != null && channel != null) {
//         // Final cancellation check before Agora join
//         if (_joinCancelled || isClosed) return;
//         debugPrint('[LiveRoomBloc] 🔑 Token: ${token.length > 8 ? "${token.substring(0, 8)}…" : "***"}'); // never log full token
//         debugPrint('[LiveRoomBloc] 📡 Channel: $channel');
//         debugPrint('[LiveRoomBloc] 👤 UID: $uid  isHost: ${e.isHost}');
//         await _agora.joinChannel(
//           token:     token,
//           channelId: channel,
//           uid:       uid,
//           isHost:    e.isHost,
//         );
//
//         // ── Agora joined — NOW switch WS rooms ──────────────────────────────
//         // User is fully on the new stream. Leave old WS room and join new one.
//         if (!_joinCancelled && !isClosed) {
//           // Leave old room first
//           if (_previousRoomId != null && _previousRoomId != e.roomId) {
//             _realtime.leaveRoom(_previousRoomId!);
//             debugPrint('[LiveRoomBloc] WS left old room: $_previousRoomId');
//           }
//           _previousRoomId = null;
//
//           // Join new room
//           if (_realtime.isConnected) {
//             _realtime.joinRoom(e.roomId);
//             _roomJoinSent = true;
//             debugPrint('[LiveRoomBloc] WS joined new room: ${e.roomId}');
//           } else {
//             _realtime.events
//                 .where((ev) => ev.type == 'connected')
//                 .first
//                 .timeout(const Duration(seconds: 8),
//                     onTimeout: () => RealtimeEvent.error('WS timeout'))
//                 .then((_) {
//               if (!_joinCancelled && !isClosed) {
//                 _realtime.joinRoom(e.roomId);
//                 _roomJoinSent = true;
//               }
//             });
//           }
//         }
//       } else {
//         debugPrint('[LiveRoomBloc] ❌ Cannot join — token=${token == null ? "null" : "***"} channel=$channel');
//       }
//     } catch (err) {
//       // Ignore cancellation — user swiped away intentionally
//       if (err is DioException && err.type == DioExceptionType.cancel) return;
//
//       final msg = err.toString().toLowerCase();
//       if (msg.contains('ended') || msg.contains('404') ||
//           msg.contains('not found') || msg.contains('has ended')) {
//         emit(state.copyWith(isLoading: false, streamEnded: true));
//       } else {
//         emit(state.copyWith(isLoading: false));
//       }
//     }
//   }
//
//   // ── Leave ─────────────────────────────────────────────────────────────────
//
//   Future<void> _onLeave(LeaveRoomEvent e, Emitter<LiveRoomState> emit) async {
//     // Cancel any in-progress join immediately — frees Dio connection pool
//     _joinCancelled = true;
//     _cancelToken.cancel('room_left');
//
//     _heartbeatTimer?.cancel();
//     _heartbeatTimer = null;
//     _viewerCountTimer?.cancel();
//     _viewerCountTimer = null;
//
//     // Cancel event subscription IMMEDIATELY — critical for feed mode.
//     // The 200ms delay was causing old bloc to still receive WS events
//     // while the new room's bloc was already joining. This caused gifts/chat
//     // to route to the wrong room on the server.
//     _eventSub?.cancel();
//     _eventSub = null;
//
//     if (state.isHost) {
//       // Step 1: Broadcast stream.end to all audience FIRST — before disconnecting
//       // This ensures audience gets the signal before WS closes
//       if (_roomJoinSent) {
//         _realtime.sendStreamEnd(e.roomId);
//         await Future.delayed(const Duration(milliseconds: 300));
//       }
//
//       // Step 2: Call REST to mark room ended and get reward
//       try {
//         final result = await _roomApi.endRoom(e.roomId);
//         final reward = result['diamond_reward'] as int? ?? 0;
//         if (reward > 0) emit(state.copyWith(diamondReward: reward));
//       } catch (_) {}
//     }
//
//     // If user was in a call, send call.leave BEFORE room.leave
//     // so other participants' tiles disappear immediately
//     if (state.isMeInCall && _roomJoinSent) {
//       _realtime.leaveCall(e.roomId);
//       debugPrint('[LiveRoomBloc] call.leave sent before room.leave');
//       await Future.delayed(const Duration(milliseconds: 100));
//     }
//
//     // Send WS leave only if we successfully joined WS
//     if (_roomJoinSent) {
//       _realtime.leaveRoom(e.roomId);
//       debugPrint('[LiveRoomBloc] WS leave sent for \${e.roomId}');
//     }
//     _roomJoinSent  = false;
//     _previousRoomId = null;
//
//     await _agora.dispose();
//   }
//
//   // ── Verify room still live after background resume ────────────────────────
//
//   Future<void> _onVerifyRoom(VerifyRoomStillLiveEvent e, Emitter<LiveRoomState> emit) async {
//     try {
//       final room = await _roomApi.getRoom(e.roomId);
//       final status = room['status'] as String? ?? 'live';
//       if (status == 'ended') {
//         debugPrint('[LiveRoomBloc] Room confirmed ended by server — showing dialog');
//         emit(state.copyWith(streamEnded: true));
//       } else {
//         debugPrint('[LiveRoomBloc] Room still live after resume ✓');
//       }
//     } on DioException catch (err) {
//       // Only treat 404 (room not found) as stream ended
//       // Transient network errors (connection timeout, etc.) are NOT treated
//       // as stream ended — this was causing hosts to see "stream ended" after
//       // accepting call requests if the network hiccuped briefly
//       if (err.response?.statusCode == 404) {
//         debugPrint('[LiveRoomBloc] Room 404 — confirming stream ended');
//         emit(state.copyWith(streamEnded: true));
//       } else {
//         debugPrint('[LiveRoomBloc] Room verify failed transiently ($err) — ignoring, room still live');
//         // Do not set streamEnded — transient error, room is still live
//       }
//     } catch (err) {
//       // Unknown error — log and ignore, don't end stream
//       debugPrint('[LiveRoomBloc] Room verify unknown error ($err) — ignoring');
//     } finally {
//       _isHostInBackground = false;
//     }
//   }
//
//   // ── Agora callbacks ───────────────────────────────────────────────────────
//
//   void _onAgoraJoined(AgoraJoinedEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(agoraJoined: true));
//   }
//
//   void _onRemoteJoined(AgoraRemoteUserJoinedEvent e, Emitter<LiveRoomState> emit) {
//     // Screen share for audio board is now WebView-based (no Agora video track)
//     // So we don't set screenShareUid here anymore
//     if (state.roomType == RoomType.video) {
//       if (e.uid == state.hostUid) {
//         emit(state.copyWith(remoteHostUid: e.uid, remoteHostCameraOff: false));
//       }
//       // Note: camera state is updated via _onRemoteVideoMuted when Agora
//       // reports whether the remote user is publishing video or not.
//       // We do NOT set isCameraOff here — let Agora tell us the actual state.
//     } else {
//       final uids = List<int>.from(state.remoteAudioUids)..add(e.uid);
//       emit(state.copyWith(remoteAudioUids: uids));
//     }
//   }
//
//   void _onRemoteLeft(AgoraRemoteUserLeftEvent e, Emitter<LiveRoomState> emit) {
//     if (state.screenShareUid == e.uid) {
//       emit(state.copyWith(clearScreenShare: true));
//       return;
//     }
//     if (state.remoteHostUid == e.uid) {
//       emit(state.copyWith(remoteHostUid: null));
//     }
//     final uids = List<int>.from(state.remoteAudioUids)..remove(e.uid);
//     emit(state.copyWith(remoteAudioUids: uids));
//   }
//
//   void _onRemoteVideoMuted(AgoraRemoteVideoMutedEvent e, Emitter<LiveRoomState> emit) {
//     if (e.uid == state.remoteHostUid || e.uid == state.hostUid) {
//       emit(state.copyWith(remoteHostCameraOff: e.isMuted));
//       return;
//     }
//     // Update call participant camera state based on Agora's report
//     // This is the source of truth — fires for ALL remote users including
//     // those already publishing when a new viewer joins
//     final participants = state.callParticipants.map((p) {
//       if (p.uid == e.uid) return p.copyWith(isCameraOff: e.isMuted);
//       return p;
//     }).toList();
//     if (participants.toString() != state.callParticipants.toString()) {
//       emit(state.copyWith(callParticipants: participants));
//     }
//   }
//
//   Future<void> _onRealtime(RealtimeEventReceived e, Emitter<LiveRoomState> emit) async {
//     final ev = e.event;
//     // Global filter: drop any broadcast event that includes a room_id
//     // that doesn't match our current room (catches cross-room leakage during transitions)
//     final evRoomId = ev.data['room_id'] as String?;
//     if (evRoomId != null && state.roomId.isNotEmpty && evRoomId != state.roomId) {
//       debugPrint('[LiveRoomBloc] Dropped ${ev.type} from wrong room $evRoomId');
//       return;
//     }
//
//     switch (ev.type) {
//       case 'chat.message':
//         // room_id filter already applied above
//         final incoming = ChatMessage.fromJson(ev.data);
//         final existing = List<ChatMessage>.from(state.chatMessages);
//         existing.add(incoming);
//         if (existing.length > 200) existing.removeAt(0);
//         emit(state.copyWith(chatMessages: existing));
//
//       case 'balance.update':
//         final newCoins = ev.data['coin_balance'] as int?;
//         if (newCoins != null) emit(state.copyWith(userCoinBalance: newCoins));
//
//       case 'diamond.update':
//         final diamonds = ev.data['diamond_balance'] as int?;
//         if (diamonds != null) emit(state.copyWith(hostDiamondBalance: diamonds));
//
//       case 'gift.error':
//         emit(state.copyWith(
//           giftError: ev.data['message'] as String? ?? 'Not enough coins.',
//         ));
//         Future.delayed(const Duration(seconds: 3), () {
//           if (!isClosed) add(RealtimeEventReceived(
//               RealtimeEvent(type: '_clear_gift_error', data: {})));
//         });
//
//       case '_clear_gift_error':
//         emit(state.copyWith(clearGiftError: true));
//
//       case 'gift.animation':
//         final animation    = GiftAnimation.fromJson(ev.data);
//         final targetUserId = ev.data['target_user_id']?.toString();
//         final coins        = (ev.data['coins'] ?? 0) as int;
//         final seats        = List<RoomSeat>.from(state.seats);
//
//         if (targetUserId != null) {
//           for (var i = 0; i < seats.length; i++) {
//             if (seats[i].userId == targetUserId) {
//               seats[i] = seats[i].copyWith(giftCoins: seats[i].giftCoins + coins);
//               break;
//             }
//           }
//         }
//
//         // Resolve target name from seats first, fallback to host
//         final tid = ev.data['target_user_id']?.toString();
//         String targetName;
//         if (tid != null) {
//           final seat = state.seats.where((s) => s.userId == tid).firstOrNull;
//           targetName = (seat?.username?.isNotEmpty == true)
//               ? seat!.username!
//               : (state.host?['display_name'] as String? ??
//                  state.host?['username']     as String? ?? 'Host');
//         } else {
//           targetName = state.host?['display_name'] as String? ??
//                        state.host?['username']     as String? ?? 'Host';
//         }
//
//         final senderLvl = ((ev.data['sender_level'] as int?) ?? 0);
//         final giftMsg = ChatMessage.gift(
//           senderId:      animation.senderId,
//           senderName:    animation.senderName,
//           senderAvatar:  animation.senderAvatar.isNotEmpty
//               ? animation.senderAvatar : null,
//           giftName:      animation.giftName,
//           giftThumbnail: animation.giftThumbnail,
//           quantity:      animation.quantity,
//           targetName:    targetName,
//           senderLevel:   senderLvl > 0 ? senderLvl : 1,
//         );
//         final giftChats = List<ChatMessage>.from(state.chatMessages)..add(giftMsg);
//         if (giftChats.length > 200) giftChats.removeAt(0);
//         emit(state.copyWith(
//           activeGift:   animation,
//           seats:        seats,
//           chatMessages: giftChats,
//         ));
//         break;
//
//       case 'viewers.loaded':
//         final list = ev.data['viewers'] as List? ?? [];
//         emit(state.copyWith(
//           activeViewers: list
//               .map((v) => Map<String, dynamic>.from(v as Map))
//               .toList(),
//         ));
//
//       case 'user.joined':
//         final joinedUserId = ev.data['user_id']?.toString() ?? '';
//         // Skip own join event
//         if (joinedUserId == state.currentUserId) break;
//         // Skip host's join event — host is not a "viewer joining"
//         final hostId = state.host?['id']?.toString();
//         if (hostId != null && joinedUserId == hostId) break;
//
//         final joined = {
//           'user_id':  ev.data['user_id'],
//           'username': ev.data['username'] as String? ?? '',
//           'avatar':   ev.data['avatar']   as String? ?? '',
//           'level':    ev.data['level']    as int?    ?? 1,
//         };
//         final newViewers = List<Map<String, dynamic>>.from(state.activeViewers);
//         if (!newViewers.any((v) => v['user_id'] == joined['user_id'])) {
//           newViewers.add(joined);
//         }
//         final joinLevel = ((ev.data['level'] as int?) ?? 0);
//         final joinMsg = ChatMessage.system(
//           userId:     joinedUserId,
//           username:   ev.data['username'] as String? ?? '',
//           avatarUrl:  ev.data['avatar']   as String?,
//           systemType: 'joined',
//           userLevel:  joinLevel > 0 ? joinLevel : 1,
//         );
//         final joinChats = List<ChatMessage>.from(state.chatMessages)..add(joinMsg);
//         if (joinChats.length > 200) joinChats.removeAt(0);
//         final joinedVc = ev.data['viewer_count'] as int?;
//         emit(state.copyWith(
//           viewerCount:   joinedVc ?? (state.viewerCount + 1),
//           activeViewers: newViewers,
//           chatMessages:  joinChats,
//         ));
//
//       case 'user.left':
//         final leftId  = ev.data['user_id'];
//         final updated = state.activeViewers
//             .where((v) => v['user_id'] != leftId)
//             .toList();
//         final leftMsg = ChatMessage.system(
//           userId:     leftId.toString(),
//           username:   ev.data['username'] as String? ?? '',
//           systemType: 'left',
//         );
//         final leftChats = List<ChatMessage>.from(state.chatMessages)..add(leftMsg);
//         if (leftChats.length > 200) leftChats.removeAt(0);
//         final leftVc = ev.data['viewer_count'] as int?;
//         final vc     = leftVc ?? (state.viewerCount - 1);
//         emit(state.copyWith(
//           viewerCount:   vc < 0 ? 0 : vc,
//           activeViewers: updated,
//           chatMessages:  leftChats,
//         ));
//
//       case 'seat.request':
//         emit(state.copyWith(
//           pendingSeatRequest: SeatRequest(
//             userId:    ev.data['user_id'].toString(),
//             username:  ev.data['username'] as String? ?? '',
//             avatarUrl: ev.data['avatar']   as String?,
//             seatIndex: ev.data['seat_index'] as int? ?? 0,
//           ),
//         ));
//
//       case 'seat.error':
//         emit(state.copyWith(
//           giftError: ev.data['message'] as String? ?? 'Cannot request seat.',
//         ));
//         Future.delayed(const Duration(seconds: 3), () {
//           if (!isClosed) add(RealtimeEventReceived(
//               RealtimeEvent(type: '_clear_gift_error', data: {})));
//         });
//
//       case 'seat.lock_changed':
//         final lockIdx  = ev.data['seat_index'] as int? ?? -1;
//         final isLocked = ev.data['is_locked']  as bool? ?? false;
//         if (lockIdx >= 0 && lockIdx < state.seats.length) {
//           final seats = List<RoomSeat>.from(state.seats);
//           seats[lockIdx] = seats[lockIdx].copyWith(isLocked: isLocked);
//           emit(state.copyWith(seats: seats));
//         }
//
//       case 'seat.deboarded':
//         final dIdx = ev.data['seat_index'] as int? ?? -1;
//         if (dIdx >= 0) {
//           _agora.setClientRole(false);
//           final seats = List<RoomSeat>.from(state.seats);
//           if (dIdx < seats.length) seats[dIdx] = RoomSeat.empty(dIdx);
//           emit(state.copyWith(seats: seats, seatRequestPending: false));
//         }
//
//       case 'agora.demote':
//         await _agora.setClientRole(false);
//
//       case 'seat.assigned':
//         emit(state.copyWith(seatRequestPending: false));
//         _updateSeat(ev.data, emit);
//
//       case 'seat.vacated':
//         _clearSeat(ev.data, emit);
//
//       case 'seat.muted':
//         final index = ev.data['seat_index'] as int? ?? -1;
//         final muted = ev.data['is_muted']   as bool? ?? false;
//         if (index >= 0 && index < state.seats.length) {
//           final seats = List<RoomSeat>.from(state.seats);
//           seats[index] = seats[index].copyWith(isMuted: muted);
//           emit(state.copyWith(seats: seats));
//         }
//         break;
//
//       case 'seat.response':
//         emit(state.copyWith(seatRequestPending: false));
//         if (ev.data['accepted'] == true) _agora.setClientRole(true, publishCamera: false);
//
//       case 'pk.random_invite':
//         // TARGET host receives this — show the top-right PkInviteOverlay
//         // (same overlay used for regular PK invites)
//         if (state.isHost) {
//           emit(state.copyWith(
//             pendingPkInvite: Map<String, dynamic>.from(ev.data),
//           ));
//           // Auto-decline after 5 seconds if not acted on
//           final inviteId = (ev.data['pk_session_id'] as String?) ?? '';
//           Future.delayed(const Duration(seconds: 6), () {
//             if (!isClosed && state.pendingPkInvite != null) {
//               if (inviteId.isNotEmpty) _realtime.respondPk(inviteId, false);
//               emit(state.copyWith(clearPkInvite: true));
//             }
//           });
//         }
//
//       case 'pk.random_searching':
//         // CHALLENGER receives this — server found a target and is waiting
//         // Just update the PK panel search status (no popup needed)
//         debugPrint('[PK] Searching: target=${ev.data['target_name']}');
//
//       case 'pk.invite':
//         if (!state.isHost) {
//           emit(state.copyWith(
//             pendingPkInvite: Map<String, dynamic>.from(ev.data),
//           ));
//         }
//
//       case 'pk.running':
//         // Audience joining a room where PK is already running
//         // Build a PkSession from the running data and join the PK channel
//         final runningSession = PkSession.fromJson(ev.data);
//         emit(state.copyWith(
//           pkBlocked:   true,
//           pkSession:   runningSession,
//           pkChannelId: runningSession.pkChannelId,
//         ));
//
//         // Set opponent stream for split screen — no channel switching needed
//         // Left side: current room's host (already subscribed via main channel)
//         // Right side: opponent host via their channel
//         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
//         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
//         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
//         if (opponentChannelId.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: opponentChannelId,
//             pkOpponentToken:     opponentToken,
//             pkOpponentStreamUid: opponentUid,
//           ));
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: opponentChannelId,
//             token:     opponentToken,
//             uid:       0,
//           );
//         }
//         break;
//
//       case 'pk.full':
//         emit(state.copyWith(clearPkInvite: true));
//
//       case 'pk.join_channel':
//         // Host stays on own channel — second engine subscribes to opponent's channel
//         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
//         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
//         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
//         if (opponentChannelId.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: opponentChannelId,
//             pkOpponentToken:     opponentToken,
//             pkOpponentStreamUid: opponentUid,
//             pkOpponentUid:       opponentUid,
//           ));
//           // Join opponent's channel as audience — uid=0 means anonymous
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: opponentChannelId,
//             token:     opponentToken,
//             uid:       0,
//           );
//         }
//
//       case 'pk.started':
//         final pkSession = PkSession.fromJson(ev.data);
//         final pkCh      = ev.data['pk_channel_id'] as String?;
//         emit(state.copyWith(
//           pkSession:   pkSession,
//           pkChannelId: pkCh ?? state.pkChannelId,
//           pkBlocked:   true,
//         ));
//
//         // Set opponent stream info — no channel switching
//         final pkOpponentCh  = ev.data['opponent_channel_id'] as String? ?? '';
//         final pkOpponentTok = ev.data['opponent_token']      as String? ?? '';
//         final pkOpponentUid = ev.data['opponent_uid']        as int?    ?? 0;
//         if (pkOpponentCh.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: pkOpponentCh,
//             pkOpponentToken:     pkOpponentTok,
//             pkOpponentStreamUid: pkOpponentUid,
//           ));
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: pkOpponentCh,
//             token:     pkOpponentTok,
//             uid:       0, // anonymous audience on opponent's channel
//           );
//         }
//
//       case 'pk.scores':
//         if (state.pkSession != null) {
//           final sc         = ev.data['scores']      as Map<String, dynamic>? ?? {};
//           final tg         = ev.data['top_gifters'] as Map<String, dynamic>? ?? {};
//           final pk         = state.pkSession!;
//           final giftersA   = (tg[pk.roomAId] as List? ?? [])
//               .whereType<Map<String, dynamic>>()
//               .map(PkGifter.fromJson).toList();
//           final giftersB   = (tg[pk.roomBId] as List? ?? [])
//               .whereType<Map<String, dynamic>>()
//               .map(PkGifter.fromJson).toList();
//           emit(state.copyWith(
//             pkSession: pk.copyWith(
//               scoreA:      (sc[pk.roomAId] as num?)?.toInt() ?? pk.scoreA,
//               scoreB:      (sc[pk.roomBId] as num?)?.toInt() ?? pk.scoreB,
//               topGiftersA: giftersA.isNotEmpty ? giftersA : null,
//               topGiftersB: giftersB.isNotEmpty ? giftersB : null,
//             ),
//           ));
//         }
//
//       case 'pk.ended':
//         if (state.pkSession != null) {
//           final winnerRoom = ev.data['winner_room_id'] as String?;
//           emit(state.copyWith(
//             pkSession: state.pkSession!.copyWith(
//               winnerRoomId: winnerRoom, remainingSeconds: 0),
//           ));
//           Future.delayed(const Duration(seconds: 5), () {
//             if (!isClosed) add(RealtimeEventReceived(
//                 RealtimeEvent(type: 'pk.clear', data: {})));
//           });
//         } else {
//           emit(state.copyWith(clearPk: true));
//         }
//
//       case 'pk.clear':
//         // Stop second engine and clear opponent stream
//         _agora.stopPkOpponentStream();
//         emit(state.copyWith(clearPk: true, clearPkOpponent: true));
//         if (false && state.channelId != null && state.agoraToken != null) {
//           // dead code — kept for reference only
//           final channelId = state.channelId!;
//           final token     = state.agoraToken!;
//           final uid       = state.hostUid ?? int.tryParse(state.currentUserId) ?? 0;
//           final amIHost   = state.isHost;
//           Future.microtask(() async {
//             await _agora.leaveChannel();
//             await _agora.joinChannel(
//               token: token, channelId: channelId,
//               uid: uid, isHost: amIHost,
//             );
//           });
//         }
//         emit(state.copyWith(clearPk: true));
//
//       case 'call.request':
//         if (state.isHost) {
//           emit(state.copyWith(
//             pendingCallRequest: CallRequest(
//               userId:    ev.data['user_id'].toString(),
//               username:  ev.data['username'] as String? ?? '',
//               avatarUrl: ev.data['avatar']   as String?,
//             ),
//           ));
//         }
//
//       case 'call.joined':
//         final newParticipant = CallParticipant(
//           uid:         ev.data['agora_uid'] as int?   ?? 0,
//           userId:      ev.data['user_id'].toString(),
//           username:    ev.data['username'] as String? ?? '',
//           avatarUrl:   ev.data['avatar']    as String?,
//           frameUrl:    ev.data['frame_url']  as String?,
//           isCameraOff: true,
//         );
//         final participants = List<CallParticipant>.from(state.callParticipants);
//         if (!participants.any((p) => p.userId == newParticipant.userId)) {
//           participants.add(newParticipant);
//         }
//         emit(state.copyWith(callParticipants: participants));
//
//       case 'call.ws_dropped':
//         // Participant WS dropped but may still be on Agora — keep tile, mark visually
//         final droppedId = ev.data['user_id']?.toString() ?? '';
//         final droppedList = state.callParticipants.map((p) {
//           if (p.userId == droppedId) return p.copyWith(wsDropped: true);
//           return p;
//         }).toList();
//         emit(state.copyWith(callParticipants: droppedList));
//
//       case 'call.left':
//       case 'call.kicked':
//         final leftUserId   = ev.data['user_id'].toString();
//         final updatedParts = state.callParticipants
//             .where((p) => p.userId != leftUserId).toList();
//         final meShouldLeave = leftUserId == state.currentUserId;
//         // Emit updated participants FIRST so host's callParticipants count is immediately correct
//         emit(state.copyWith(
//           callParticipants: updatedParts,
//           isMeInCall: meShouldLeave ? false : state.isMeInCall,
//           // Reset feedback so host can accept new requests
//           clearCallRequest: meShouldLeave ? false : state.pendingCallRequest != null,
//         ));
//         if (meShouldLeave) {
//           Future.microtask(() async {
//             await _agora.setClientRole(false);
//             await _agora.stopVideoPreview();
//           });
//         }
//
//       case 'call.accepted':
//         emit(state.copyWith(
//           isMeInCall: true, callRequestPending: false, isCameraOff: true));
//         Future.microtask(() async {
//           // Become broadcaster with mic ON, camera OFF
//           // Camera is off by default — participant taps to turn on
//           await _agora.setClientRole(true, publishCamera: false);
//           // Explicitly mute local video so Agora knows camera is off
//           await _agora.muteLocalVideo(true);
//         });
//
//       case 'call.rejected':
//         emit(state.copyWith(callRequestPending: false, callFeedback: 'rejected'));
//
//       case 'call.full':
//         emit(state.copyWith(callRequestPending: false, callFeedback: 'full'));
//
//       case 'agora.error':
//         final errMsg = ev.data['message'] as String? ?? 'Stream connection failed';
//         debugPrint('[LiveRoomBloc] agora.error: $errMsg');
//         // Do NOT set streamEnded here. Agora errors are often transient
//         // (network blip, background suspend). Only the server's room.ended
//         // event should end the stream. Setting streamEnded on every Agora
//         // error caused the host's "Stream Ended" dialog to appear on minimize,
//         // leading to accidental endRoom() calls.
//
//       case 'seat.emoji':
//         final emojiSeatIdx   = ev.data['seat_index']  as int? ?? -1;
//         final emojiIdx       = ev.data['emoji_index'] as int? ?? -1;
//         if (emojiSeatIdx >= -1 && emojiIdx >= 0 && emojiIdx < kSeatEmojis.length) {
//           final emojiChar = kSeatEmojis[emojiIdx];
//           final updated   = Map<int, String>.from(state.seatEmojis);
//           updated[emojiSeatIdx] = emojiChar;
//           emit(state.copyWith(seatEmojis: updated));
//           Future.delayed(const Duration(milliseconds: 2500), () {
//             if (!isClosed) add(SeatEmojiClearEvent(emojiSeatIdx));
//           });
//         }
//
//       case 'video.play':
//         final playUrl = ev.data['video_url'] as String? ?? '';
//         final playPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
//         final playTs  = ev.data['timestamp'] as int? ?? 0;
//         // Compute adjusted position for network delay (~0.5s average)
//         final adjustedPos = playPos + (playTs > 0
//             ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - playTs).toDouble()
//             : 0);
//         emit(state.copyWith(
//           partyVideoUrl:      playUrl,
//           videoIsPlaying:     true,
//           videoPosition:      adjustedPos.clamp(0, double.infinity),
//           videoSyncTimestamp: playTs,
//           isScreenSharing:    true,
//         ));
//
//       case 'video.pause':
//         final pausePos = (ev.data['position'] as num?)?.toDouble() ?? state.videoPosition;
//         emit(state.copyWith(videoIsPlaying: false, videoPosition: pausePos));
//
//       case 'video.seek':
//         final seekPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
//         emit(state.copyWith(videoPosition: seekPos));
//
//       case 'video.stop':
//         emit(state.copyWith(clearVideo: true));
//
//       case 'screen.share':
//         final sharing = ev.data['sharing'] as bool? ?? false;
//         final url     = ev.data['youtube_url'] as String?;
//         if (sharing && url != null && url.isNotEmpty) {
//           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: url));
//         } else {
//           emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
//         }
//
//       case 'level.up':
//         final newLvl   = ev.data['new_level'] as int? ?? 0;
//         final lvlUid   = ev.data['user_id']   as int? ?? 0;
//         // If it's the current user, update their level
//         if (lvlUid.toString() == state.currentUserId && newLvl > 0) {
//           emit(state.copyWith(currentUserLevel: newLvl));
//         }
//         // Show level-up celebration in chat overlay
//         emit(state.copyWith(levelUpEvent: LevelUpEvent(userId: lvlUid, level: newLvl)));
//         Future.delayed(const Duration(seconds: 4), () {
//           if (!isClosed) emit(state.copyWith(clearLevelUp: true));
//         });
//
//       case 'viewer.count':
//         final vc = ev.data['viewer_count'] as int?;
//         if (vc != null) emit(state.copyWith(viewerCount: vc));
//
//       case 'room.bg_change':
//         emit(state.copyWith(currentBgUrl: ev.data['bg_url'] as String?));
//
//       case 'global.notify':
//         // Fire to UI layer via callback — let screen handle overlay
//         onGlobalNotify?.call(ev.data);
//
//       case 'room.admin_off':
//         // Admin force-stopped the stream — show special message to everyone
//         emit(state.copyWith(
//           streamEnded:  true,
//           adminForcedOff: true,
//         ));
//
//       case 'seat.force_mute':
//         // Host forced our mic mute — apply locally via Agora
//         final forceMute = ev.data['mute'] as bool? ?? true;
//         if (ev.data['user_id'].toString() == state.currentUserId) {
//           await _agora.muteLocalAudio(forceMute);
//           emit(state.copyWith(isMuted: forceMute));
//         }
//
//       case 'seat.gifts.update':
//         // Update giftCoins directly on the seat model — simpler and reliable
//         final giftUserId = ev.data['user_id']?.toString() ?? '';
//         final giftTotal  = (ev.data['total_coins'] as num?)?.toInt() ?? 0;
//         final giftSeats  = List<RoomSeat>.from(state.seats);
//         final giftIdx    = giftSeats.indexWhere((s) => s.userId == giftUserId);
//         if (giftIdx >= 0) {
//           giftSeats[giftIdx] = giftSeats[giftIdx].copyWith(giftCoins: giftTotal);
//           emit(state.copyWith(seats: giftSeats));
//         }
//         // Also keep seatGiftTotals updated for AudioSeatBoard prop
//         final updatedGifts = Map<String, int>.from(state.seatGiftTotals);
//         updatedGifts[giftUserId] = giftTotal;
//         emit(state.copyWith(seatGiftTotals: updatedGifts));
//
//       case 'room.admin.changed':
//         final adminUid  = ev.data['user_id']?.toString() ?? '';
//         final isGranted = ev.data['is_admin'] as bool? ?? false;
//         emit(state.copyWith(roomAdminId: isGranted ? adminUid : ''));
//
//       case 'room.admin.status':
//         // Current user was granted/revoked admin
//         final granted = ev.data['is_admin'] as bool? ?? false;
//         if (granted) {
//           emit(state.copyWith(roomAdminId: state.currentUserId));
//           // Show notification
//         }
//
//       case 'room.auto_join':
//         emit(state.copyWith(autoJoinEnabled: ev.data['enabled'] as bool? ?? false));
//
//       case 'room.seat_count':
//         final newCount = ev.data['seat_count'] as int? ?? state.seatCount;
//         if (newCount > state.seatCount) {
//           final expanded = List<RoomSeat>.from(state.seats);
//           for (int i = state.seatCount; i < newCount; i++) {
//             expanded.add(RoomSeat.empty(i));
//           }
//           emit(state.copyWith(seatCount: newCount, seats: expanded));
//         }
//
//       case 'host.reconnecting':
//         // Host lost WS — show reconnecting indicator to audience
//         if (!state.isHost) {
//           emit(state.copyWith(hostReconnecting: true));
//         }
//
//       case 'host.reconnected':
//         // Host reconnected — clear reconnecting indicator
//         emit(state.copyWith(hostReconnecting: false));
//
//       case 'room.ended':
//         // Clear reconnecting state if stream truly ended
//         if (!state.isHost) emit(state.copyWith(hostReconnecting: false));
//         // If the host receives room.ended while they're in the background,
//         // it's almost certainly caused by the server closing the WS after the
//         // OS suspended the app. Suppress it — the host is reconnecting and
//         // the room should stay alive. Viewers (isHost == false) always see it.
//         if (state.isHost && _isHostInBackground) {
//           debugPrint('[LiveRoomBloc] room.ended suppressed — host is in background (transient WS drop)');
//           break;
//         }
//         emit(state.copyWith(streamEnded: true));
//
//       case 'mod.kicked':
//       case 'banned':
//         emit(state.copyWith(
//           isBanned: true,
//           banInfo:  BanInfo.fromJson(ev.data),
//         ));
//
//       case 'room.state':
//         // Ignore if this event is for a different room (happens during fast swipes)
//         final eventRoomId = ev.data['room_id'] as String?;
//         if (eventRoomId != null &&
//             state.roomId.isNotEmpty &&
//             eventRoomId != state.roomId) {
//           debugPrint('[LiveRoomBloc] Ignoring room.state for wrong room: $eventRoomId != ${state.roomId}');
//           break;
//         }
//         final vc      = ev.data['viewer_count'] as int?;
//         final rawChat = ev.data['recent_chat']  as List?;
//
//         // seats can arrive as Map (old WS format: {index: jsonString})
//         // OR as Map of parsed objects (new WS format: {index: {user_id:...}})
//         // Normalise to Map regardless
//         final seatsRaw = ev.data['seats'];
//         Map? rawSeats;
//         if (seatsRaw is Map) {
//           rawSeats = seatsRaw;
//         } else if (seatsRaw is List) {
//           // Convert list to index-keyed map
//           rawSeats = { for (var i = 0; i < seatsRaw.length; i++) '$i': seatsRaw[i] };
//         }
//
//         List<RoomSeat> updatedSeats = List<RoomSeat>.from(state.seats);
//
//         // Always apply seat data from room.state — late joiners must see all occupants.
//         // Previously this stored seats as 'pending' when state.seats was empty,
//         // which meant co-hosts/call participants were invisible to new joiners.
//         if (rawSeats != null && rawSeats.isNotEmpty) {
//           updatedSeats = _applySeatsData(updatedSeats, rawSeats);
//           _pendingSeatData = null; // clear any pending — room.state is authoritative
//         }
//
//         final history = (rawChat ?? [])
//             .whereType<Map<String, dynamic>>()
//             .map(ChatMessage.fromJson)
//             .toList();
//
//         final rawCallParticipants = ev.data['call_participants'] as List?;
//         List<CallParticipant> callParticipants = state.callParticipants;
//         if (rawCallParticipants != null && rawCallParticipants.isNotEmpty) {
//           callParticipants = rawCallParticipants
//               .whereType<Map<String, dynamic>>()
//               .map((p) => CallParticipant(
//                     uid:         p['agora_uid'] as int? ??
//                                  int.tryParse(p['user_id']?.toString() ?? '0') ?? 0,
//                     userId:      p['user_id']?.toString() ?? '',
//                     username:    p['username']  as String? ?? '',
//                     avatarUrl:   p['avatar']    as String?,
//                     frameUrl:    p['frame_url']  as String?,
//                     isCameraOff: p['camera_off']      as bool? ?? true,
//                     wsDropped:   p['ws_disconnected'] as bool? ?? false,
//                   ))
//               .toList();
//
//           // If getRoom hasn't completed yet (state.currentUserId empty),
//           // cache for later so they aren't lost when getRoom emits
//           if (state.currentUserId.isEmpty) {
//             _pendingCallParticipants = callParticipants;
//           }
//         }
//
//         final bgUrl       = ev.data['current_bg_url'] as String?;
//         final screenShare = ev.data['screen_share'] as Map<String, dynamic>?;
//         final ssUrl = screenShare?['youtube_url'] as String?;
//         if (screenShare != null && screenShare['sharing'] == true
//             && ssUrl != null && ssUrl.isNotEmpty) {
//           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: ssUrl));
//         }
//
//         // Late joiner video sync
//         final videoState = ev.data['video_state'] as Map<String, dynamic>?;
//         if (videoState != null && videoState['video_url'] != null) {
//           final vsUrl  = videoState['video_url'] as String;
//           final vsPos  = (videoState['position'] as num?)?.toDouble() ?? 0;
//           final vsTs   = videoState['timestamp'] as int? ?? 0;
//           final vsPlay = videoState['is_playing'] as bool? ?? false;
//           // Adjust for time elapsed since server recorded position
//           final elapsed   = vsTs > 0
//               ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - vsTs).toDouble()
//               : 0.0;
//           final syncedPos = vsPlay ? (vsPos + elapsed) : vsPos;
//           emit(state.copyWith(
//             partyVideoUrl:   vsUrl,
//             videoIsPlaying:  vsPlay,
//             videoPosition:   syncedPos.clamp(0, double.infinity),
//             isScreenSharing: true,
//           ));
//         }
//         // Apply seat_count from room.state (late joiners get current count)
//         final newSeatCount = (ev.data['seat_count'] as num?)?.toInt() ?? state.seatCount;
//         final newAutoJoin  = ev.data['auto_join'] as bool? ?? state.autoJoinEnabled;
//
//         // Expand seats list if seat count increased since we initialized
//         if (newSeatCount > updatedSeats.length) {
//           for (int i = updatedSeats.length; i < newSeatCount; i++) {
//             updatedSeats.add(RoomSeat.empty(i));
//           }
//         }
//
//         final hostFrameUrl   = ev.data['host_frame_url'] as String?;
//         final roomAdminId    = ev.data['room_admin_id']?.toString();
//         // seat_gift_totals: safely handle Map or List (PHP encodes empty array as [])
//         final _rawGifts = ev.data['seat_gift_totals'];
//         final seatGiftTotals = (_rawGifts is Map)
//             ? Map<String, int>.from(
//                 _rawGifts.map((k, v) => MapEntry(k.toString(), (v as num).toInt())))
//             : <String, int>{};
//
//         // Apply seatGiftTotals to seat.giftCoins for late joiners
//         if (seatGiftTotals.isNotEmpty) {
//           updatedSeats = updatedSeats.map((seat) {
//             if (seat.userId == null) return seat;
//             final coins = seatGiftTotals[seat.userId!];
//             if (coins == null || coins == 0) return seat;
//             return seat.copyWith(giftCoins: coins);
//           }).toList();
//         }
//
//         emit(state.copyWith(
//           viewerCount:      vc ?? state.viewerCount,
//           seats:            updatedSeats,
//           seatCount:        newSeatCount,
//           autoJoinEnabled:  newAutoJoin,
//           chatMessages:     history.isNotEmpty ? history : state.chatMessages,
//           callParticipants: callParticipants,
//           currentBgUrl:     bgUrl ?? state.currentBgUrl,
//           hostFrameUrl:     hostFrameUrl ?? state.hostFrameUrl,
//           seatGiftTotals:   seatGiftTotals.isNotEmpty ? seatGiftTotals : state.seatGiftTotals,
//         ));
//     }
//   }
//
//   void showPkRunningMessage(BuildContext context) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('PK battle in progress. Please wait.')),
//     );
//   }
//
//   List<RoomSeat> _applySeatsData(List<RoomSeat> seats, Map rawSeats) {
//     final updated = List<RoomSeat>.from(seats);
//     for (final entry in rawSeats.entries) {
//       final seatIndex = int.tryParse(entry.key.toString());
//       if (seatIndex == null) continue;
//       // Extend list if room.state has more seats than current list
//       while (updated.length <= seatIndex) {
//         updated.add(RoomSeat.empty(updated.length));
//       }
//       final raw = entry.value;
//       Map<String, dynamic> seatData;
//       if (raw is String) {
//         try {
//           seatData = Map<String, dynamic>.from(json.decode(raw) as Map);
//         } catch (_) { continue; }
//       } else if (raw is Map) {
//         seatData = Map<String, dynamic>.from(raw);
//       } else {
//         continue;
//       }
//       final userId   = seatData['user_id']?.toString();
//       final agoraUid = seatData['agora_uid'] as int?
//           ?? int.tryParse(userId ?? '');
//       final frameUrl = seatData['frame_url'] as String?;
//       updated[seatIndex] = updated[seatIndex].copyWith(
//         userId:    userId,
//         username:  seatData['username']  as String?,
//         avatarUrl: seatData['avatar']    as String?,
//         frameUrl:  frameUrl,
//         isLocked:  seatData['is_locked'] as bool? ?? false,
//         agoraUid:  agoraUid,
//       );
//     }
//     return updated;
//   }
//
//   void _onKickFromRoom(KickFromRoomEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.kickFromRoom(state.roomId, e.userId);
//
//   void _onBanFromRoom(BanFromRoomEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.banFromRoom(state.roomId, e.userId);
//
//   void _onLockSeat(LockSeatEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.lockSeat(state.roomId, e.seatIndex, e.lock);
//
//   void _onDeboardSeat(DeboardSeatEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.deboardSeat(state.roomId, e.seatIndex);
//
//   void _onSendChat(SendChatEvent e, Emitter<LiveRoomState> emit) {
//     // Guard: only send if roomId matches current state (prevents wrong-room sends during swipe)
//     if (e.roomId != state.roomId) return;
//     _realtime.sendChat(e.roomId, e.message);
//     final echo = ChatMessage(
//       id:        'local_${DateTime.now().millisecondsSinceEpoch}',
//       userId:    state.currentUserId,
//       username:  state.currentUsername.isNotEmpty ? state.currentUsername : 'You',
//       avatarUrl: state.currentUserAvatar,
//       text:      e.message,
//       userLevel: state.currentUserLevel,
//       createdAt: DateTime.now(),
//     );
//     final msgs = List<ChatMessage>.from(state.chatMessages)..add(echo);
//     if (msgs.length > 200) msgs.removeAt(0);
//     emit(state.copyWith(chatMessages: msgs));
//   }
//
//   void _onSendGift(SendGiftEvent e, Emitter<LiveRoomState> emit) {
//     // Guard: only send if roomId matches current state
//     if (e.roomId != state.roomId) return;
//     _realtime.sendGift(e.roomId, e.giftId, e.targetUserId, e.quantity);
//   }
//
//   void _onSeatTap(SeatTapEvent e, Emitter<LiveRoomState> emit) {
//     if (e.seatIndex >= state.seats.length) return;
//     final seat = state.seats[e.seatIndex];
//     if (seat.isLocked) return;
//     if (state.isHost) return;
//     if (seat.userId == state.currentUserId) {
//       _realtime.leaveSeat(state.roomId, e.seatIndex);
//       _agora.setClientRole(false);
//     } else if (seat.userId == null) {
//       if (state.seats.any((s) => s.userId == state.currentUserId)) return;
//       _realtime.requestSeat(state.roomId, e.seatIndex);
//       emit(state.copyWith(seatRequestPending: true));
//     }
//   }
//
//   void _onSeatApprove(SeatRequestApproveEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.respondSeat(state.roomId, e.userId, e.accepted, e.seatIndex);
//     emit(state.copyWith(clearSeatRequest: true));
//   }
//
//   void _onGiftDone(GiftAnimationDoneEvent e, Emitter<LiveRoomState> emit) =>
//       emit(state.copyWith(clearGift: true));
//
//   void _onSendSeatEmoji(SendSeatEmojiEvent e, Emitter<LiveRoomState> emit) {
//     // Find current user's seat index
//     int mySeatIndex = -1;
//     if (state.isHost) {
//       mySeatIndex = -1; // host uses seat index -1 (special host position)
//     } else {
//       for (var i = 0; i < state.seats.length; i++) {
//         if (state.seats[i].userId == state.currentUserId) {
//           mySeatIndex = i;
//           break;
//         }
//       }
//     }
//     if (mySeatIndex == -1 && !state.isHost) return; // not on a seat
//
//     // Show emoji locally immediately — server broadcasts index to others
//     if (e.emojiIndex >= 0 && e.emojiIndex < kSeatEmojis.length) {
//       final emojiChar = kSeatEmojis[e.emojiIndex];
//       final updated   = Map<int, String>.from(state.seatEmojis);
//       updated[mySeatIndex] = emojiChar;
//       emit(state.copyWith(seatEmojis: updated));
//       Future.delayed(const Duration(milliseconds: 2500), () {
//         if (!isClosed) add(SeatEmojiClearEvent(mySeatIndex));
//       });
//     }
//
//     _realtime.sendSeatEmoji(state.roomId, e.emojiIndex);
//   }
//
//   Future<void> _onPlayVideo(PlayPartyVideoEvent e, Emitter<LiveRoomState> emit) async {
//     try {
//       // Deduct play cost
//       final newBalance = await _videoApi.recordPlay(e.videoId);
//       emit(state.copyWith(userCoinBalance: newBalance));
//     } catch (_) {
//       // If deduction fails still try to play — server validates
//     }
//     emit(state.copyWith(
//       partyVideoUrl:   e.videoUrl,
//       videoIsPlaying:  true,
//       videoPosition:   0,
//       isScreenSharing: true,
//     ));
//     _realtime.sendVideoPlay(state.roomId, e.videoUrl, 0);
//   }
//
//   void _onPauseVideo(PausePartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoIsPlaying: false));
//     _realtime.sendVideoPause(state.roomId, state.videoPosition);
//   }
//
//   void _onResumeVideo(ResumePartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoIsPlaying: true));
//     _realtime.sendVideoPlay(state.roomId, state.partyVideoUrl ?? '', state.videoPosition);
//   }
//
//   void _onSeekVideo(SeekPartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoPosition: e.position));
//     _realtime.sendVideoSeek(state.roomId, e.position);
//   }
//
//   void _onStopVideo(StopPartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(clearVideo: true));
//     _realtime.sendVideoStop(state.roomId);
//   }
//
//   Future<void> _onToggleScreenShare(ToggleScreenShareEvent e, Emitter<LiveRoomState> emit) async {
//     if (!state.isScreenSharing) {
//       // Just set state and broadcast URL — everyone loads WebView locally
//       emit(state.copyWith(isScreenSharing: true));
//       _realtime.sendScreenShare(state.roomId, true, state.partyVideoUrl);
//     } else {
//       emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
//       _realtime.sendScreenShare(state.roomId, false, null);
//     }
//   }
//
//   Future<void> _onToggleMute(ToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
//     final muted = !state.isMuted;
//     await _agora.muteLocalAudio(muted);
//     emit(state.copyWith(isMuted: muted));
//   }
//
//   Future<void> _onToggleCamera(ToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
//     final off = !state.isCameraOff;
//     await _agora.muteLocalVideo(off);
//     emit(state.copyWith(isCameraOff: off));
//   }
//
//   Future<void> _onSwitchCamera(SwitchCameraEvent e, Emitter<LiveRoomState> emit) async =>
//       await _agora.switchCamera();
//
//   void _updateSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
//     final idx = data['seat_index'] as int?;
//     if (idx == null || idx >= state.seats.length) return;
//     final seats = List<RoomSeat>.from(state.seats);
//     final userId = data['user_id']?.toString();
//     // agora_uid can come as int or be derived from user_id
//     final agoraUid = data['agora_uid'] as int?
//         ?? int.tryParse(userId ?? '');
//     seats[idx] = seats[idx].copyWith(
//       userId:    userId,
//       username:  data['username']  as String?,
//       avatarUrl: data['avatar']    as String?,
//       frameUrl:  data['frame_url'] as String?,
//       agoraUid:  agoraUid,
//     );
//     emit(state.copyWith(seats: seats));
//   }
//
//   void _clearSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
//     final idx = data['seat_index'] as int?;
//     if (idx == null || idx >= state.seats.length) return;
//     final seats = List<RoomSeat>.from(state.seats);
//     seats[idx] = RoomSeat.empty(idx);
//     emit(state.copyWith(seats: seats));
//   }
//
//   RoomType _parseType(String type) => switch (type) {
//     'audio'       => RoomType.audio,
//     'audio_board' => RoomType.audioBoard,
//     _             => RoomType.video,
//   };
//
//   void _onRequestCall(RequestCallJoinEvent e, Emitter<LiveRoomState> emit) {
//     // Let server be the source of truth for call capacity.
//     // We only block locally if we KNOW it's full from server state.
//     // Server will respond with call.full if over limit.
//     if (state.callParticipants.length >= 3) {
//       emit(state.copyWith(callFeedback: 'full'));
//       return;
//     }
//     _realtime.sendCallRequest(state.roomId, state.currentUserId);
//     emit(state.copyWith(callRequestPending: true));
//   }
//
//   void _onRespondCall(RespondCallRequestEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.respondCallRequest(state.roomId, e.userId, e.accepted);
//     emit(state.copyWith(clearCallRequest: true));
//   }
//
//   Future<void> _onLeaveCall(LeaveCallEvent e, Emitter<LiveRoomState> emit) async {
//     _realtime.leaveCall(state.roomId);
//     await _agora.setClientRole(false);
//     await _agora.stopVideoPreview();
//     emit(state.copyWith(isMeInCall: false));
//   }
//
//   void _onKickFromCall(KickFromCallEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.kickFromCall(state.roomId, e.userId);
//
//   Future<void> _onCallToggleCamera(CallToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
//     final off = !state.isCameraOff;
//     await _agora.muteLocalVideo(off);
//     emit(state.copyWith(isCameraOff: off));
//   }
//
//   Future<void> _onCallToggleMute(CallToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
//     final muted = !state.isMuted;
//     await _agora.muteLocalAudio(muted);
//     emit(state.copyWith(isMuted: muted));
//   }
//
//   void _onStartPk(StartPkSearchEvent e, Emitter<LiveRoomState> emit) {}
//
//   void _onStartRandomPk(StartRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(isRandomPkEnabled: true));
//     _realtime.sendRandomPkToggle(state.roomId, true, state.roomType.name);
//   }
//
//   void _onStopRandomPk(StopRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(isRandomPkEnabled: false));
//     _realtime.sendRandomPkToggle(state.roomId, false, state.roomType.name);
//   }
//
//   void setMusicState(String? trackName, bool playing) {
//     emit(state.copyWith(
//       currentMusicTrack: trackName,
//       isMusicPlaying:    playing,
//       clearMusic:        trackName == null,
//     ));
//   }
//
//   void dismissPkInvite(Emitter<LiveRoomState>? emit) {}
//
//   Future<void> _onFollowHost(FollowHostEvent e, Emitter<LiveRoomState> emit) async {
//     final wasFollowing = state.isFollowingHost;
//     emit(state.copyWith(isFollowingHost: !wasFollowing));
//     try {
//       final hostId = state.hostUid?.toString() ?? '';
//       if (hostId.isEmpty) return;
//       if (wasFollowing) {
//         await _roomApi.unfollowUser(hostId);
//       } else {
//         await _roomApi.followUser(hostId);
//       }
//     } catch (_) {
//       emit(state.copyWith(isFollowingHost: wasFollowing));
//     }
//   }
//
//   // ── Feature 1: Mute all audio locally ──────────────────────────────────────
//   // Uses Agora's local audio subscription — no WS, no server call
//   Future<void> _onToggleLocalAudioMute(
//     ToggleLocalAudioMuteEvent e,
//     Emitter<LiveRoomState> emit,
//   ) async {
//     final mute = !state.isLocallyMuted;
//     await _agora.muteAllRemoteAudio(mute);
//     emit(state.copyWith(isLocallyMuted: mute));
//   }
//
//   // ── Feature 2: Mute specific co-host (host only) ────────────────────────────
//   // Global WS broadcast — affects the actual co-host's mic
//   Future<void> _onMuteCoHost(
//     MuteCoHostEvent e,
//     Emitter<LiveRoomState> emit,
//   ) async {
//     _realtime.send({
//       'type':    'seat.mute_request',
//       'room_id': state.roomId,
//       'user_id': e.userId,
//       'mute':    e.mute,
//     });
//   }
//
//   // ── Feature 3: Toggle auto seat join ────────────────────────────────────────
//   void _onToggleAutoJoin(
//     ToggleAutoJoinEvent e,
//     Emitter<LiveRoomState> emit,
//   ) {
//     final enabled = !state.autoJoinEnabled;
//     emit(state.copyWith(autoJoinEnabled: enabled));
//     _realtime.send({
//       'type':       'room.auto_join',
//       'room_id':    state.roomId,
//       'enabled':    enabled,
//     });
//   }
//
//   // ── Feature 4: Increase seat count ──────────────────────────────────────────
//   // Only increase is allowed — once set can't go down
//   Future<void> _onIncreaseSeatCount(
//     IncreaseSeatCountEvent e,
//     Emitter<LiveRoomState> emit,
//   ) async {
//     final newCount = e.targetCount;
//     // Only increase allowed, clamped to valid options
//     if (newCount <= state.seatCount || newCount > 16) return;
//
//     // Expand seats list immediately for instant UI update (host side)
//     final expanded = List<RoomSeat>.from(state.seats);
//     for (int i = state.seatCount; i < newCount; i++) {
//       expanded.add(RoomSeat.empty(i));
//     }
//     emit(state.copyWith(seatCount: newCount, seats: expanded));
//
//     // Broadcast to all in room via WS
//     _realtime.send({
//       'type':       'room.seat_count',
//       'room_id':    state.roomId,
//       'seat_count': newCount,
//     });
//   }
//
//   void _onAssignRoomAdmin(AssignRoomAdminEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.send({
//       'type':    'room.assign_admin',
//       'room_id': state.roomId,
//       'user_id': e.userId,
//       'grant':   e.grant,
//     });
//     // Update local state immediately
//     if (e.grant) {
//       emit(state.copyWith(roomAdminId: e.userId));
//     } else if (state.roomAdminId == e.userId) {
//       emit(state.copyWith(roomAdminId: ''));
//     }
//   }
//
//   Future<void> close() async {
//     _heartbeatTimer?.cancel();
//     _viewerCountTimer?.cancel();
//     _eventSub?.cancel();
//     // Full engine release only on bloc close (app exiting or user logout)
//     // Normal room transitions use dispose() which only leaves the channel
//     await _agora.release();
//     return super.close();
//   }
// }
//


import 'dart:convert';
import 'dart:async';
import 'package:dexo_live/core/api/api_client.dart';
import 'package:dexo_live/core/di/injection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/gift_api.dart';
import '../../../core/api/room_api.dart';
import '../../../core/models/ban_info.dart';
import '../../../core/models/chat_message.dart';
import '../../../core/models/gift.dart';
import '../../../core/models/gift_animation.dart';
import '../../../core/models/pk_session.dart';
import '../../../core/models/realtime_event.dart';
import '../../../core/models/room_seat.dart';
import 'package:dio/dio.dart';
import '../../../core/services/agora_service.dart';
import '../../../core/services/beauty_service.dart';
import '../../../core/services/foreground_service.dart';
import '../../../core/services/realtime_service.dart';
import '../../../core/services/live_end_on_swipe.dart';
import '../../../core/constants/live_constants.dart';
import '../widgets/audio_seat_board.dart' show kSeatEmojis;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:voxa_rtc_engine/voxa_rtc_engine.dart'
    show ConnectionStateType, ConnectionChangedReasonType, LocalAudioStreamState,
         LocalAudioStreamReason, LocalVideoStreamState;
import '../../party_video/party_video_api.dart';
import '../music/room_music_controller.dart';

part 'live_room_event.dart';
part 'live_room_state.dart';

/// live_stability: show a tile right away (default avatar, then the real
/// name) when Agora reports a call guest the server has not announced yet.
const kShowPlaceholderForUnknownAgoraUsers = true;

class LiveRoomBloc extends Bloc<LiveRoomEvent, LiveRoomState> {
  final RealtimeService _realtime;
  final RoomApi         _roomApi;
  final GiftApi         _giftApi;
  final AgoraService    _agora;

  final BeautyService  _beauty    = BeautyService();
  final PartyVideoApi  _videoApi  = PartyVideoApi(client: getIt<ApiClient>());

  AgoraService    get agora    => _agora;
  BeautyService   get beauty   => _beauty;
  RealtimeService get realtime => _realtime;

  StreamSubscription<RealtimeEvent>? _eventSub;
  Map<String, dynamic>?               _pendingSeatData;
  List<CallParticipant>                _pendingCallParticipants = [];
  // Latest camera state Agora reported per remote uid (true = camera off).
  // Agora reports a stream only once when it starts, often BEFORE the
  // participant arrives via call.joined / room.state — so it is remembered
  // here and applied whenever participants are added.
  final Map<int, bool> _remoteCameraOff = {};
  // live_stability ─────────────────────────────────────────────────────────
  static const _syncInterval = LiveConstants.syncInterval;
  Timer? _syncTimer;                                   // periodic room.sync
  final Set<int> _agoraRemoteUids  = {};               // broadcasters Agora sees now
  final Set<int> _placeholderUids  = {};               // tiles made before the server event
  final Map<int, Map<String, String?>> _identityCache = {}; // uid → name/avatar/frame
  final Set<int> _identityRequested = {};
  bool _recoveringLive = false;
  // live_stability_v2 ──────────────────────────────────────────────────────
  Timer? _postConnectSync;       // one room.sync after a (re)connect
  Timer? _waitHostTimer;         // viewer waits for room.reopened
  Timer? _guestMissingTimer;     // guest not in the server's call list
  bool   _guestInServerList = true;
  bool   _guestReannounced  = false;
  Timer? _rtcBadTimer;           // RTC not connected for too long
  Timer? _mediaRecoveryTimer;    // mic / camera recovery steps
  int    _mediaRecoveryStep = 0;
  bool   _rtcRejoining   = false;
  int    _rtcRejoinCount = 0;      // capped; reset when Agora is connected
  bool   _micInterrupted = false;  // phone/VoIP call holds the mic
  bool   _tokenRenewing  = false;
  bool   _appPaused      = false;
  bool   _awaySent       = false;  // host told the server "host.away"
  bool   _serverClosedUnrecovered = false; // → endRoom(no_extend)
  bool   _chatBaselineSet = false;
  int    _lastChatMsgId   = 0;
  final Set<int> _seenChatIds      = {};
  final Set<int> _explicitLeftUids = {}; // server said left / kicked
  // ─────────────────────────────────────────────────────────────────────────
  Timer? _heartbeatTimer;
  Timer? _viewerCountTimer;
  bool   _roomJoinSent  = false;
  bool   _joinCancelled = false; // set true when LeaveRoomEvent fires mid-join
  bool   _isHostInBackground = false;
  bool   _joinStarted = false;
  // The leave button and the screen's dispose() both send LeaveRoomEvent;
  // run the leave work (WS leave, RTC dispose, host end-room) only once.
  bool   _leaveInProgress = false;
  // reconnect_chat_fix: the server answers chat / call requests with an ack
  // (room.join_ack / room.state say so). Old server → old behaviour.
  bool   _serverChatAck = false;
  bool   _serverCallAck = false;
  /// my chat messages without chat.ack yet: client_msg_id → info
  final Map<String, _PendingChat> _pendingChats = {};
  bool   _callAckReceived = false;
  bool   _callRetried     = false;
  bool   _callResendAfterJoin = false;
  bool   _joinAckSeen = false; // reset on every new socket
  void Function(Map<String, dynamic>)? onGlobalNotify; // true while host has minimised the app
  String? _previousRoomId;
  // Viewer join watchdog: if the stream has not connected in time we retry
  // once automatically, then show the "couldn't connect" state with Retry.
  static const _joinTimeout = Duration(seconds: 12);
  Timer? _joinWatchdog;
  bool   _autoRetryUsed = false;
  CancelToken _cancelToken = CancelToken(); // cancelled on leave to free connection pool      // room we were in before this join (for deferred WS leave)

  LiveRoomBloc({
    required RealtimeService realtime,
    required RoomApi         roomApi,
    required GiftApi         giftApi,
    required AgoraService    agora,
  })  : _realtime = realtime,
        _roomApi  = roomApi,
        _giftApi  = giftApi,
        _agora    = agora,
        super(const LiveRoomState()) {
    on<JoinRoomEvent>(_onJoin);
    on<LeaveRoomEvent>(_onLeave);
    on<SetHostBackgroundEvent>((e, _) => _isHostInBackground = e.isInBackground);
    on<VerifyRoomStillLiveEvent>(_onVerifyRoom);
    on<AgoraJoinedEvent>(_onAgoraJoined);
    on<RetryJoinEvent>(_onRetryJoin);
    on<AgoraRemoteUserJoinedEvent>(_onRemoteJoined);
    on<AgoraRemoteUserLeftEvent>(_onRemoteLeft);
    on<AgoraRemoteVideoMutedEvent>(_onRemoteVideoMuted);
    on<RealtimeEventReceived>(_onRealtime);
    on<SendChatEvent>(_onSendChat);
    on<SendGiftEvent>(_onSendGift);
    on<SeatTapEvent>(_onSeatTap);
    on<SeatRequestApproveEvent>(_onSeatApprove);
    on<GiftAnimationDoneEvent>(_onGiftDone);
    on<KickFromRoomEvent>(_onKickFromRoom);
    on<BanFromRoomEvent>(_onBanFromRoom);
    on<LockSeatEvent>(_onLockSeat);
    on<DeboardSeatEvent>(_onDeboardSeat);
    on<ToggleMuteEvent>(_onToggleMute);
    on<ToggleLocalAudioMuteEvent>(_onToggleLocalAudioMute);
    on<MuteCoHostEvent>(_onMuteCoHost);
    on<ToggleAutoJoinEvent>(_onToggleAutoJoin);
    on<IncreaseSeatCountEvent>(_onIncreaseSeatCount);
    on<AssignRoomAdminEvent>(_onAssignRoomAdmin);
    on<OpenBeautyPanelEvent>((_,__) {});
    on<RequestCallJoinEvent>(_onRequestCall);
    on<RespondCallRequestEvent>(_onRespondCall);
    on<LeaveCallEvent>(_onLeaveCall);
    on<KickFromCallEvent>(_onKickFromCall);
    on<CallToggleCameraEvent>(_onCallToggleCamera);
    on<CallToggleMuteEvent>(_onCallToggleMute);
    on<StartPkSearchEvent>(_onStartPk);
    on<StartRandomPkSearchEvent>(_onStartRandomPk);
    on<StopRandomPkSearchEvent>(_onStopRandomPk);
    on<PkEngineReadyEvent>((_, emit) => emit(state.copyWith(pkEngineReady: true)));
    on<DismissPkInviteEvent>((_, emit) => emit(state.copyWith(clearPkInvite: true)));
    on<RespondPkInviteEvent>((e, emit) {
      _realtime.respondPk(e.pkSessionId, e.accepted);
      emit(state.copyWith(clearRandomPkInvite: true));
    });
    on<FollowHostEvent>(_onFollowHost);
    on<ToggleCameraEvent>(_onToggleCamera);
    on<SwitchCameraEvent>(_onSwitchCamera);
    on<SendSeatEmojiEvent>(_onSendSeatEmoji);
    on<SeatEmojiClearEvent>((e, emit) {
      final updated = Map<int, String>.from(state.seatEmojis)..remove(e.seatIndex);
      emit(state.copyWith(seatEmojis: updated));
    });
    on<ToggleChatVisibilityEvent>((_, emit) =>
        emit(state.copyWith(chatVisible: !state.chatVisible)));
    on<ToggleScreenShareEvent>(_onToggleScreenShare);
    on<PlayPartyVideoEvent>(_onPlayVideo);
    on<PausePartyVideoEvent>(_onPauseVideo);
    on<ResumePartyVideoEvent>(_onResumeVideo);
    on<SeekPartyVideoEvent>(_onSeekVideo);
    on<StopPartyVideoEvent>(_onStopVideo);
    on<VideoPositionUpdateEvent>((e, emit) =>
        emit(state.copyWith(videoPosition: e.position)));
    on<SetYoutubeUrlEvent>((e, emit) => emit(state.copyWith(partyVideoUrl: e.url)));
    on<UpdateVideoBoxOffsetEvent>((e, emit) =>
        emit(state.copyWith(videoBoxOffset: e.offset)));
    // audio_board_v3
    on<RoomModerationEvent>((e, emit) {
      if (state.roomId.isEmpty) return;
      _realtime.sendModeration(state.roomId, e.action,
          userId: e.userId, seatIndex: e.seatIndex, toSeat: e.toSeat);
    });
    on<SeatInviteResponseEvent>((e, emit) {
      _realtime.respondSeatInvite(state.roomId, e.accepted);
      emit(state.copyWith(clearSeatInvite: true));
    });
    on<CancelSeatRequestEvent>((e, emit) {
      _realtime.cancelSeatRequest(state.roomId);
      emit(state.copyWith(seatRequestPending: false));
    });
    // seat_call_fix_v1: cancel my own video call request
    on<CancelCallRequestEvent>((e, emit) {
      if (!state.callRequestPending) return;
      _callRequestSentAt = null;
      _realtime.cancelCallRequest(state.roomId);
      emit(state.copyWith(callRequestPending: false));
      _toast('Request cancelled', emit);
    });
    on<SetAutoJoinEvent>((e, emit) {
      if (!state.isHost) return;
      emit(state.copyWith(autoJoinEnabled: e.enabled));
      _realtime.send({'type': 'room.auto_join', 'room_id': state.roomId, 'enabled': e.enabled});
    });
  }

  // ── live_stability_v2 ─────────────────────────────────────────────────────

  @override
  void onChange(Change<LiveRoomState> change) {
    super.onChange(change);
    final prev = change.currentState;
    final next = change.nextState;
    // H: the live is over → stop BOTH heartbeats and every live timer at once,
    // so the time on the "live ended" screen is never counted.
    if (!prev.streamEnded && next.streamEnded) {
      liveHealthLog('live over → heartbeats and live timers stopped');
      _stopLiveTimers();
    }
    // F: a re-join after a reconnect tells the server "I am a call guest".
    if (prev.isMeInCall != next.isMeInCall) {
      _realtime.rejoinInCall = next.isMeInCall;
      _ownsRejoinFlag = next.isMeInCall; // board_join_fix: only THIS bloc may clear it
      if (!next.isMeInCall) {
        _guestMissingTimer?.cancel();
        _guestMissingTimer = null;
      }
    }
  }

  void _resetV2State() {
    _stopV2Timers();
    _guestInServerList = true;
    _guestReannounced  = false;
    _mediaRecoveryStep = 0;
    _rtcRejoining      = false;
    _rtcRejoinCount    = 0;
    _micInterrupted    = false;
    _tokenRenewing     = false;
    _awaySent          = false;
    _serverClosedUnrecovered = false;
    _chatBaselineSet   = false;
    _lastChatMsgId     = 0;
    _seenChatIds.clear();
    _explicitLeftUids.clear();
  }

  void _stopV2Timers() {
    for (final t in [_postConnectSync, _waitHostTimer, _guestMissingTimer, _rtcBadTimer, _mediaRecoveryTimer]) {
      t?.cancel();
    }
    _postConnectSync = _waitHostTimer = _guestMissingTimer = _rtcBadTimer = _mediaRecoveryTimer = null;
  }

  void _stopLiveTimers() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _syncTimer?.cancel();
    _syncTimer = null;
    _stopV2Timers();
    if (state.isHost) LiveForegroundService.clearHostHeartbeat();
  }

  /// I publish audio (host, call guest, or on a seat of an audio room).
  bool get _shouldPublish {
    if (state.isHost || state.isMeInCall) return true;
    if (state.roomType != RoomType.video) {
      return state.seats.any((s) => s.userId != null && s.userId == state.currentUserId);
    }
    return false;
  }

  /// What the USER chose (the recovery restores this, never a default).
  bool get _wantMicOn    => !state.isMuted;
  bool get _wantCameraOn => state.roomType == RoomType.video &&
      (state.isHost || state.isMeInCall) && !state.isCameraOff && !_agora.isScreenSharing;

  /// Re-apply the intended mic / camera state (after resume, a call, a
  /// capture failure or an RTC re-join).
  Future<void> _reapplyMedia(String why, {bool rePublish = false}) async {
    if (isClosed || !_shouldPublish || !state.agoraJoined || state.streamEnded) return;
    liveHealthLog('re-apply media ($why) mic=$_wantMicOn camera=$_wantCameraOn');
    try {
      await _agora.recoverLocalMedia(
          micOn: _wantMicOn, cameraOn: _wantCameraOn, rePublish: rePublish);
    } catch (e) {
      liveHealthLog('re-apply media failed: ${e.runtimeType}');
    }
  }

  /// Mic / camera failed or stopped while I should publish: up to 3 steps
  /// (enable+unmute → re-publish → channel re-join), each after a delay.
  void _startMediaRecovery(String why) {
    if (_mediaRecoveryTimer != null || isClosed) return;
    if (_appPaused) {
      liveHealthLog('media problem ($why) while in background → fixed on resume');
      return;
    }
    _mediaRecoveryStep = 0;
    liveHealthLog('media recovery start ($why)');
    _mediaRecoveryTimer = Timer(LiveConstants.mediaRecoverySteps.first, () {
      if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_media.step', data: {})));
    });
  }

  bool get _localMediaOk {
    final a = _agora.localAudioState;
    final audioOk = a == LocalAudioStreamState.localAudioStreamStateRecording ||
        a == LocalAudioStreamState.localAudioStreamStateEncoding;
    if (!audioOk) return false;
    if (!_wantCameraOn) return true;
    final v = _agora.localVideoState;
    return v == LocalVideoStreamState.localVideoStreamStateCapturing ||
        v == LocalVideoStreamState.localVideoStreamStateEncoding;
  }

  /// Full Agora re-join of the same channel with a fresh token.
  Future<void> _rejoinRtc(String why, Emitter<LiveRoomState> emit) async {
    if (_rtcRejoining || isClosed || state.streamEnded || _leaveInProgress) return;
    final roomId = state.roomId;
    if (roomId.isEmpty) return;
    if (_rtcRejoinCount >= 5) {
      liveHealthLog('rtc re-join skipped ($why): 5 attempts without success');
      return;
    }
    _rtcRejoinCount++;
    _rtcRejoining = true;
    liveHealthLog('rtc re-join ($why)');
    emit(state.copyWith(rtcReconnecting: true));
    try {
      final res   = await _roomApi.refreshToken(roomId);
      final token = res['agora_token'] as String?;
      if (token == null || isClosed || state.roomId != roomId) {
        _rtcRejoining = false;
        return;
      }
      if (!isClosed) emit(state.copyWith(agoraToken: token));
      await _agora.rejoinChannel(token);
      // AgoraJoinedEvent finishes it (keeps the mute state, re-publishes).
      // If that never comes (still offline), allow a later attempt.
      Future<void>.delayed(const Duration(seconds: 15), () {
        if (!isClosed && _rtcRejoining) {
          _rtcRejoining = false;
          liveHealthLog('rtc re-join not confirmed in 15 s');
        }
      });
    } catch (e) {
      liveHealthLog('rtc re-join failed: ${e.runtimeType}');
      _rtcRejoining = false;
    }
  }

  /// Token about to expire / expired → fetch a fresh one and give it to Agora.
  Future<void> _renewRtcToken(bool willExpire, Emitter<LiveRoomState> emit) async {
    if (_tokenRenewing || isClosed || state.roomId.isEmpty) return;
    _tokenRenewing = true;
    try {
      final res   = await _roomApi.refreshToken(state.roomId);
      final token = res['agora_token'] as String?;
      if (token != null && !isClosed) {
        await _agora.renewToken(token);
        emit(state.copyWith(agoraToken: token));
        liveHealthLog('rtc token renewed (${willExpire ? "before expiry" : "after expiry"})');
      }
    } catch (e) {
      liveHealthLog('rtc token renew failed: ${e.runtimeType}');
      if (!willExpire) await _rejoinRtcLater('token expired, renew failed');
    } finally {
      _tokenRenewing = false;
    }
  }

  Future<void> _rejoinRtcLater(String why) async {
    _rtcBadTimer?.cancel();
    _rtcBadTimer = Timer(const Duration(seconds: 5), () {
      if (!isClosed) {
        add(RealtimeEventReceived(RealtimeEvent(type: '_rtc.bad_check', data: {'why': why})));
      }
    });
  }

  String get _rtcName => switch (_agora.connectionState) {
        ConnectionStateType.connectionStateConnected    => 'connected',
        ConnectionStateType.connectionStateReconnecting => 'reconnecting',
        ConnectionStateType.connectionStateFailed       => 'failed',
        ConnectionStateType.connectionStateConnecting   => 'connecting',
        _                                               => 'disconnected',
      };

  /// Viewer: the server closed the room by a job → wait for room.reopened.
  void _startWaitForHost(Emitter<LiveRoomState> emit, String why) {
    if (state.isHost || state.streamEnded) return;
    if (!state.waitingForHost) {
      liveHealthLog('viewer waiting for host ($why), up to ${LiveConstants.waitForHost.inSeconds}s');
      emit(state.copyWith(waitingForHost: true, hostReconnecting: false));
    }
    _waitHostTimer ??= Timer(LiveConstants.waitForHost, () {
      if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_wait_host.timeout', data: {})));
    });
  }

  static bool _isJobClose(Object? reason) =>
      reason == 'stale_heartbeat' || reason == 'grace_timeout' || reason == 'host_ws_drop';

  /// Guest: the server's call list (room.state / room.sync) does or does not
  /// contain me.
  void _checkGuestInList(List raw) {
    if (!state.isMeInCall) return;
    final me = state.currentUserId;
    _guestInServerList = raw.whereType<Map>().any((p) => p['user_id']?.toString() == me);
    if (_guestInServerList) {
      _guestMissingTimer?.cancel();
      _guestMissingTimer = null;
      _guestReannounced  = false;
      return;
    }
    _guestMissingTimer ??= Timer(LiveConstants.guestMissingReannounce, () {
      _guestMissingTimer = null;
      if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_guest.missing_check', data: {})));
    });
  }

  /// Leave the call role locally (stop publishing, back to audience).
  void _leaveCallLocally(String why, Emitter<LiveRoomState> emit) {
    if (!state.isMeInCall) return;
    liveHealthLog('leaving call role: $why');
    _realtime.leaveCall(state.roomId);
    emit(state.copyWith(isMeInCall: false));
    Future.microtask(() async {
      await _agora.setClientRole(false);
      await _agora.muteLocalAudio(true);
      await _agora.stopVideoPreview();
    });
  }

  bool _eligibleRemote(int uid) {
    final myUid = int.tryParse(state.currentUserId) ?? -1;
    return uid > 0 && uid != myUid && uid != state.hostUid &&
        uid != state.remoteHostUid && uid != state.screenShareUid;
  }

  CallParticipant _placeholderFor(int uid) {
    final cached = _identityCache[uid];
    return _withAgoraCamera(CallParticipant(
      uid:         uid,
      userId:      '$uid', // the Agora uid IS the user id (see joinChannel)
      username:    cached?['name'] ?? 'ID ${uid + 100000}',
      avatarUrl:   cached?['avatar'],
      frameUrl:    cached?['frame'],
      isCameraOff: true,
    ));
  }

  /// G: add chat messages missed while the socket was down (dedupe by id).
  void _appendMissedChat(List raw, Emitter<LiveRoomState> emit) {
    final me = state.currentUserId;
    final fresh = <ChatMessage>[];
    final items = raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
      ..sort((a, b) => ((a['msg_id'] as int?) ?? 0).compareTo((b['msg_id'] as int?) ?? 0));
    for (final m in items) {
      final id = m['msg_id'] as int?;
      if (id == null || _seenChatIds.contains(id)) continue;
      _rememberChatId(id);
      if (m['user_id']?.toString() == me) continue; // my own messages are already shown
      fresh.add(ChatMessage.fromJson(m));
    }
    if (fresh.isEmpty) return;
    liveHealthLog('chat gap filled: ${fresh.length} message(s)');
    final list = List<ChatMessage>.from(state.chatMessages)..addAll(fresh);
    while (list.length > 200) {
      list.removeAt(0);
    }
    emit(state.copyWith(chatMessages: list));
  }

  void _rememberChatId(int id) {
    _seenChatIds.add(id);
    if (id > _lastChatMsgId) _lastChatMsgId = id;
    if (_seenChatIds.length > 400) {
      _seenChatIds.removeWhere((x) => x < _lastChatMsgId - 300);
    }
  }

  // ── audio_board_v3: roles, mute, seat requests, music ─────────────────────

  bool _adminsOnAdmins = true;
  DateTime? _seatRequestSentAt;
  bool _ownsRejoinFlag = false;    // board_join_fix: this bloc set rejoinInCall
  bool _serverAnswersSeatTap = false; // board_join_fix: room.state join_rules
  DateTime? _seatTapAt;            // board_join_fix: waiting for the server's answer
  DateTime? _micOnSeatAt;      // seat_call_fix_v1: one mic-on per seat assignment
  DateTime? _callRequestSentAt; // seat_call_fix_v1: my pending video call request

  /// seat_call_fix_v1: seat.accepted + seat.response for the same seat
  /// assignment arrive together — switch the mic on only once.
  Future<void> _micOnForSeatOnce(Emitter<LiveRoomState> emit) async {
    final now = DateTime.now();
    if (_micOnSeatAt != null && now.difference(_micOnSeatAt!) < const Duration(seconds: 3)) return;
    _micOnSeatAt = now;
    await _micOnForSeat(emit);
  }
  /// Server config admins_can_act_on_admins (from room.state).
  bool get adminsCanActOnAdmins => _adminsOnAdmins;

  RoomMusicController? _music;
  /// In-app music player (host / seated admins).
  RoomMusicController get music => _music ??= RoomMusicController(
        agora: _agora,
        onPlayingChanged: (playing, title) {
          if (!isClosed) {
            add(RealtimeEventReceived(RealtimeEvent(
                type: '_music.local', data: {'playing': playing, 'title': title})));
          }
        },
      );
  bool get hasMusic => _music != null;

  /// uids this app has silenced locally because the host/admin muted them.
  final Set<int> _remoteMutedApplied = {};

  void _toast(String message, Emitter<LiveRoomState> emit) {
    emit(state.copyWith(modMessage: message));
    Future.delayed(const Duration(seconds: 3), () {
      if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_mod.clear', data: {})));
    });
  }

  /// New host/admin mute list → my own publishing + listener-side backstop.
  Future<void> _applyServerMuted(Map<String, String> map, Emitter<LiveRoomState> emit) async {
    final wasMe = state.serverMuted.containsKey(state.currentUserId);
    final isMe  = map.containsKey(state.currentUserId);
    emit(state.copyWith(serverMuted: Map<String, String>.from(map)));

    if (isMe && !wasMe) {
      // Stop publishing everything (mic AND music); the mic stays off after
      // an unmute — the user switches it on himself.
      await _agora.muteLocalAudio(true);
      await _agora.setServerMuted(true);
      await _music?.pauseForInterruption();
      emit(state.copyWith(isMuted: true));
      _toast(map[state.currentUserId] == 'admin'
          ? 'You were muted by an admin'
          : 'You were muted by the host', emit);
    } else if (!isMe && wasMe) {
      await _agora.setServerMuted(false);
      _toast('You can unmute now', emit);
    }

    // Backstop: silence muted users for THIS listener, restore the others.
    final want = <int>{
      for (final id in map.keys)
        if (id != state.currentUserId) (int.tryParse(id) ?? -1),
    }..remove(-1);
    for (final uid in want.difference(_remoteMutedApplied)) {
      await _agora.setRemoteAudioMuted(uid, true);
    }
    for (final uid in _remoteMutedApplied.difference(want)) {
      await _agora.setRemoteAudioMuted(uid, false);
    }
    _remoteMutedApplied
      ..clear()
      ..addAll(want);
  }

  Map<String, String> _parseMuted(Object? raw) {
    if (raw is! Map) return const {};
    return {for (final e in raw.entries) e.key.toString(): e.value.toString()};
  }

  List<SeatRequest> _parseSeatRequests(Object? raw) {
    if (raw is! List) return state.seatRequests;
    return raw.whereType<Map>().map((m) => SeatRequest(
          userId:    m['user_id'].toString(),
          username:  m['username'] as String? ?? '',
          avatarUrl: m['avatar'] as String?,
          seatIndex: (m['seat_index'] as num?)?.toInt() ?? 0,
          expiresAt: DateTime.now().add(Duration(
              seconds: (m['expires_in'] as num?)?.toInt() ?? LiveConstants.seatRequestTtl.inSeconds)),
        )).toList();
  }

  void _schedulePrune(Duration after) {
    Future.delayed(after + const Duration(milliseconds: 300), () {
      if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_seat_requests.prune', data: {})));
    });
  }

  /// room.state / room.sync: admins, my role, mutes, requests, music, settings.
  Future<void> _applyAudioBoardFields(Map<String, dynamic> d, Emitter<LiveRoomState> emit) async {
    final admins = d['admins'];
    if (admins is List) {
      final set = admins.map((x) => x.toString()).toSet();
      emit(state.copyWith(
        roomAdminIds: set,
        roomAdminId: set.contains(state.currentUserId)
            ? state.currentUserId
            : (set.isEmpty ? '' : set.last),
      ));
    } else if (d['room_admin_id'] != null) {
      // old server: one admin only
      final id = d['room_admin_id'].toString();
      emit(state.copyWith(roomAdminId: id == '0' ? '' : id,
          roomAdminIds: id == '0' ? const {} : {id}));
    }
    if (d.containsKey('muted')) await _applyServerMuted(_parseMuted(d['muted']), emit);
    if (d['admins_can_act_on_admins'] is bool) _adminsOnAdmins = d['admins_can_act_on_admins'] as bool;
    if (d['join_rules'] != null) _serverAnswersSeatTap = true; // board_join_fix
    final settings = d['settings'];
    if (settings is Map && settings['auto_join'] is bool) {
      emit(state.copyWith(autoJoinEnabled: settings['auto_join'] as bool));
    } else if (d['auto_join'] is bool) {
      emit(state.copyWith(autoJoinEnabled: d['auto_join'] as bool));
    }
    if (d.containsKey('seat_requests')) {
      final list = _parseSeatRequests(d['seat_requests']);
      emit(state.copyWith(seatRequests: list));
      if (list.isNotEmpty) _schedulePrune(LiveConstants.seatRequestTtl);
    }
    if (d.containsKey('music')) {
      final m = d['music'];
      if (m is Map && m['playing'] == true) {
        emit(state.copyWith(musicInfo: Map<String, dynamic>.from(m)));
      } else if (state.musicInfo != null && !(hasMusic && music.playing)) {
        emit(state.copyWith(clearMusicInfo: true));
      }
    }
  }

  // ── Join ──────────────────────────────────────────────────────────────────

  Future<void> _onJoin(JoinRoomEvent e, Emitter<LiveRoomState> emit) async {

    // Prevent duplicate JoinRoomEvent
    if (_joinStarted && state.roomId == e.roomId) {
      debugPrint(
        '[LiveRoomBloc] ⚠️ Duplicate JoinRoomEvent ignored: ${e.roomId}',
      );
      return;
    }

    _joinStarted = true;
    _leaveInProgress = false; // a new visit may be left again
    _remoteCameraOff.clear(); // camera reports belong to the previous room
    _clearPlaceholderTracking(); // no ghost tiles from the previous room
    _recoveringLive = false;
    _resetV2State(); // live_stability_v2
    // board_join_fix: entering a room = audience; no "I am a call guest" flag
    // may come from another room or another bloc.
    _realtime.rejoinInCall = false;
    _ownsRejoinFlag = false;
    // Reset cancellation flag and create fresh cancel token for this join
    _joinCancelled = false;
    _cancelToken   = CancelToken();

    // ── Join timing (see logcat: [JoinTiming]) ──────────────────────────────
    final sw = Stopwatch()..start();
    void lap(String step) => debugPrint('[JoinTiming] $step: ${sw.elapsedMilliseconds} ms');

    // FIX: this was read AFTER the emit below had already set roomId to the
    // new room, so "previous room" was always the new room → the old WS room
    // was never left when switching rooms.
    final previousRoom = state.roomId.isNotEmpty && state.roomId != e.roomId ? state.roomId : null;

    emit(state.copyWith(
      isLoading:           true,
      joinFailed:          false,
      roomId:              e.roomId,
      isHost:              e.isHost,
      // Apply password immediately so it shows as soon as room opens
      roomPassword:        e.roomPassword,
      isPasswordProtected: e.roomPassword != null,
    ));

    _eventSub?.cancel();
    _roomJoinSent = false;
    _eventSub = _realtime.events.listen((ev) {
      add(RealtimeEventReceived(ev));
      // NOTE: previously this re-sent `room.join` on every 'connected' event
      // (including WS reconnects after a network blip), which made the
      // server re-broadcast `user.joined` to everyone else each time —
      // causing the "X joined" chat message to repeat. The join-on-connect
      // flow below (after Agora joins) already sends the join exactly once
      // and sets `_roomJoinSent`, so no resend is needed here on reconnect.
    });

    // Store previous room — WS leave/join happens AFTER Agora joins
    // This prevents leaving the old WS room before the user is fully on the new one
    _previousRoomId = previousRoom;
    // Do NOT send room.join yet — deferred until after Agora joins successfully

    Future.microtask(() async {
      try {
        final viewers = await _roomApi.getRoomViewers(e.roomId);
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(
            type: 'viewers.loaded',
            data: {'viewers': viewers},
          )));
        }
      } catch (_) {}
    });

    // Cancel any timers left from a previous join so they never pile up
    // or keep polling an old room.
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _viewerCountTimer?.cancel();
    _viewerCountTimer = null;

    if (e.isHost) {
      _sendHeartbeat(e.roomId);
      _heartbeatTimer = Timer.periodic(LiveConstants.heartbeatInterval, (_) {
        _sendHeartbeat(e.roomId);
      });
      // live_stability: second heartbeat from the foreground-service isolate,
      // which keeps running when this isolate's timers are throttled.
      LiveForegroundService.setHostHeartbeat(e.roomId);
    }

    // live_stability: periodic re-sync of call participants (safety net — a
    // lost WS event can never leave a tile or name missing for long).
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(_syncInterval, (_) {
      if (!isClosed) {
        add(RealtimeEventReceived(const RealtimeEvent(type: '_sync.tick', data: {})));
      }
    });

    // FIX: calling emit() from a timer after _onJoin finished throws
    // ("emit was called after an event handler completed") → the count never
    // updated. Route it through the existing 'viewer.count' event instead.
    _viewerCountTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      try {
        final count = await _roomApi.getViewerCount(e.roomId);
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(
            type: 'viewer.count', data: {'viewer_count': count},
          )));
        }
      } catch (_) {}
    });

    try {
      // SPEED: room info and gift list are fetched AT THE SAME TIME
      // (before: one after the other). A gift-list error no longer blocks joining.
      final Future<List<Gift>> giftsFuture = state.availableGifts.isNotEmpty
          ? Future.value(state.availableGifts)
          : _giftApi.getGiftsCached().catchError((_) => <Gift>[]);

      final roomData = await _roomApi.getRoom(e.roomId, cancelToken: _cancelToken);
      lap('room info');

      // Check if user swiped away while we were fetching
      if (_joinCancelled || isClosed) return;

      // SPEED: don't hold the room (and audio/board UI) back for the gift
      // list — it is only needed when the gift panel opens. Show the room
      // now and fill gifts in as soon as they arrive.
      final gifts = state.availableGifts;
      if (gifts.isEmpty) {
        giftsFuture.then((loaded) {
          lap('gifts');
          if (!isClosed && loaded.isNotEmpty) {
            add(RealtimeEventReceived(RealtimeEvent(
              type: '_gifts.loaded',
              data: {'gifts': loaded},
            )));
          }
        });
      }

      final roomJson    = roomData['room'] as Map<String, dynamic>;
      final isProtected = roomJson['is_password_protected'] as bool? ?? false;
      final roomPwd     = roomData['room_password'] as String?;
      final type        = _parseType(roomJson['type'] as String? ?? 'video');
      final seats    = List.generate(
        roomJson['seat_count'] as int? ?? 16,
        RoomSeat.empty,
      );

      final token   = e.agoraToken ?? roomData['agora_token'] as String?;
      final channel = e.channelId  ?? roomJson['agora_channel_id'] as String?;
      final uid     = int.tryParse(roomData['current_user_id'].toString()) ?? 0;
      final hostUid = (roomJson['host'] as Map<String, dynamic>?)?['id'] as int?;

      // Build initial seats: prefer room.state data (already applied to state.seats)
      // over the empty seats from getRoom(). room.state always has occupant data;
      // getRoom() only returns seat_count with empty seats.
      List<RoomSeat> initialSeats;
      if (state.seats.any((s) => s.userId != null)) {
        // room.state already applied occupant data — keep it, just extend if needed
        initialSeats = List<RoomSeat>.from(state.seats);
        final neededCount = roomJson['seat_count'] as int? ?? 16;
        while (initialSeats.length < neededCount) {
          initialSeats.add(RoomSeat.empty(initialSeats.length));
        }
      } else if (_pendingSeatData != null) {
        // room.state arrived but wasn't applied yet — apply now
        initialSeats = _applySeatsData(seats, _pendingSeatData!);
      } else {
        // No seat data from room.state yet — start empty, room.state will fill it
        initialSeats = seats;
      }
      _pendingSeatData = null;

      // Prefer call participants already in state (from room.state) over pending list.
      // This prevents video room participants from disappearing after getRoom() completes.
      final initialCallParticipants = state.callParticipants.isNotEmpty
          ? state.callParticipants        // room.state already applied — keep it
          : _pendingCallParticipants.isNotEmpty
          ? _pendingCallParticipants  // pending from room.state — apply now
          : const <CallParticipant>[];
      _pendingCallParticipants = [];

      emit(state.copyWith(
        isLoading:           false,
        roomType:            type,
        host:                roomJson['host'] as Map<String, dynamic>?,
        roomStartedAt:       _startOnDeviceClock(
            roomJson['started_at'], roomData['server_time']),
        channelId:           channel,
        agoraToken:          token,
        hostUid:             hostUid,
        availableGifts:      gifts,
        seats:               initialSeats,
        currentUserId:       roomData['current_user_id'].toString(),
        isFollowingHost:     roomData['is_following'] as bool? ?? false,
        currentBgUrl: (roomData['current_bg_url'] as String?) ?? state.currentBgUrl,
        currentUsername:     roomData['current_username']  as String? ?? '',
        currentUserAvatar:   roomData['current_user_avatar'] as String?,
        currentUserFrame:    roomData['current_user_frame']  as String?,
        currentUserLevel:    roomData['current_user_level']    as int? ?? state.currentUserLevel,
        userCoinBalance:     roomData['user_coin_balance']     as int? ?? 0,
        hostDiamondBalance:  roomData['host_diamond_balance']  as int? ?? 0,
        viewerCount:         state.viewerCount > 0
            ? state.viewerCount
            : (roomData['viewer_count'] as int? ?? 0),
        callParticipants:    initialCallParticipants,
        isPasswordProtected: isProtected,
        roomPassword:        roomPwd,
      ));

      // FIX 3: Joiner sees their own join message locally.
      // Server broadcasts user.joined to everyone EXCEPT the joining user,
      // so the joiner never receives it — add it locally here.
      // if (!e.isHost) {
      //   final selfJoin = ChatMessage.system(
      //     userId:     roomData['current_user_id'].toString(),
      //     username:   roomData['current_username'] as String? ?? '',
      //     avatarUrl:  roomData['current_user_avatar'] as String?,
      //     systemType: 'joined',
      //   );
      //   final chats = List<ChatMessage>.from(state.chatMessages)..add(selfJoin);
      //   emit(state.copyWith(chatMessages: chats));
      // }

      // ── Add own join message only once ───────────────────────────────
      if (!e.isHost) {
        final selfUserId = roomData['current_user_id'].toString();

        final alreadyJoined = state.chatMessages.any(
              (msg) =>
          msg.systemType == 'joined' &&
              msg.userId == selfUserId,
        );

        if (!alreadyJoined) {
          final selfJoin = ChatMessage.system(
            userId: selfUserId,
            username: roomData['current_username'] as String? ?? '',
            avatarUrl: roomData['current_user_avatar'] as String?,
            systemType: 'joined',
          );

          final chats = List<ChatMessage>.from(state.chatMessages)
            ..add(selfJoin);

          if (chats.length > 200) {
            chats.removeAt(0);
          }

          emit(state.copyWith(chatMessages: chats));
        }
      }

      // final isVideo = type == RoomType.video;
      // await _agora.initialize(isVideo: isVideo);
      //
      // _agora.onJoinedChannel    = () => add(AgoraJoinedEvent());
      // _agora.onUserJoined       = (u) => add(AgoraRemoteUserJoinedEvent(u));
      // _agora.onUserOffline      = (u) => add(AgoraRemoteUserLeftEvent(u));
      // _agora.onRemoteVideoMuted = (uid, muted) => add(AgoraRemoteVideoMutedEvent(uid, muted));
      final isVideo = type == RoomType.video;

      // SPEED (audio rooms): join the WS room NOW, in parallel with the audio
      // engine. Seats, chat and gifts appear immediately instead of waiting
      // for the audio connection. (Video rooms keep the old order because of
      // the swipe feed.)
      if (!isVideo) _joinWsRoom(e.roomId);

      await _agora.initialize(isVideo: isVideo);
      lap('engine ready');

      // AgoraService is a shared singleton. If this room was left while the
      // engine was initializing (fast swipe), stop here — otherwise this stale
      // join would overwrite the callbacks of the room that is now active and
      // leave it stuck on "Connecting…".
      if (_joinCancelled || isClosed) return;

      _agora.onJoinedChannel    = () { if (!isClosed) add(AgoraJoinedEvent()); };
      _agora.onUserJoined       = (u) { if (!isClosed) add(AgoraRemoteUserJoinedEvent(u)); };
      _agora.onUserOffline      = (u) { if (!isClosed) add(AgoraRemoteUserLeftEvent(u)); };
      _agora.onRemoteVideoMuted = (uid, muted) {
        if (!isClosed) add(AgoraRemoteVideoMutedEvent(uid, muted));
      };
      _agora.onError            = (msg) {
        debugPrint('[LiveRoomBloc] Agora error: $msg');
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(
            type: 'agora.error',
            data: {'message': msg},
          )));
        }
      };
      // Speaking updates arrive long after _onJoin has finished, so they must
      // go through an event — emitting with _onJoin's emitter from here threw
      // "emit was called after an event handler completed".
      _agora.onUserSpeaking = (uid) {
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(
            type: '_agora.speaking',
            data: {'uid': uid},
          )));
        }
      };
      // board_join_fix: a remote uid really publishes audio
      _agora.onRemotePublishing = (uid) {
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(type: '_agora.publishing', data: {'uid': uid})));
        }
      };
      // live_stability_v2: Agora health → this room (through events, never
      // emitting from a callback).
      _agora.onConnectionState = (s, r) {
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(
              type: '_agora.conn', data: {'state': s, 'reason': r})));
        }
      };
      _agora.onLocalAudioState = (s, r) {
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(
              type: '_agora.audio', data: {'state': s, 'reason': r})));
        }
      };
      _agora.onLocalVideoState = (s, r) {
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(
              type: '_agora.video', data: {'state': s, 'reason': r})));
        }
      };
      _agora.onRejoined = () {
        if (!isClosed) {
          add(RealtimeEventReceived(const RealtimeEvent(type: '_agora.rejoined', data: {})));
        }
      };
      _agora.onTokenNeeded = (willExpire) {
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(
              type: '_agora.token', data: {'will_expire': willExpire})));
        }
      };
      // audio_board_v3: music file state → the in-app player of THIS room
      _agora.onMixingState = (s, r) {
        if (!isClosed) _music?.onMixingState(s, r);
      };

      if (token != null && channel != null) {
        // Final cancellation check before Agora join
        if (_joinCancelled || isClosed) return;
        debugPrint('[LiveRoomBloc] 🔑 Token: ${token.length > 8 ? "${token.substring(0, 8)}…" : "***"}'); // never log full token
        debugPrint('[LiveRoomBloc] 📡 Channel: $channel');
        debugPrint('[LiveRoomBloc] 👤 UID: $uid  isHost: ${e.isHost}');
        // Viewers sit on the "Connecting…" screen until the stream joins,
        // so make sure that wait can never be endless.
        if (!e.isHost && isVideo) _startJoinWatchdog();
        await _agora.joinChannel(
          token:     token,
          channelId: channel,
          uid:       uid,
          isHost:    e.isHost,
        );
        lap('audio/video channel joined');

        // ── Agora joined — NOW switch WS rooms ──────────────────────────────
        // User is fully on the new stream. Leave old WS room and join new one.
        if (!_joinCancelled && !isClosed) {
          // Leave old room first
          if (_previousRoomId != null && _previousRoomId != e.roomId) {
            _realtime.leaveRoom(_previousRoomId!);
            debugPrint('[LiveRoomBloc] WS left old room: $_previousRoomId');
          }
          _previousRoomId = null;

          // Join new room (audio rooms already joined above)
          if (_roomJoinSent) {
            // nothing to do
          } else if (_realtime.isConnected) {
            _realtime.joinRoom(e.roomId);
            _roomJoinSent = true;
            debugPrint('[LiveRoomBloc] WS joined new room: ${e.roomId}');
          } else {
            _realtime.events
                .where((ev) => ev.type == 'connected')
                .first
                .timeout(const Duration(seconds: 8),
                onTimeout: () => RealtimeEvent.error('WS timeout'))
                .then((_) {
              if (!_joinCancelled && !isClosed) {
                _realtime.joinRoom(e.roomId);
                _roomJoinSent = true;
              }
            });
          }
        }
      } else {
        debugPrint('[LiveRoomBloc] ❌ Cannot join — token=${token == null ? "null" : "***"} channel=$channel');
        // Previously this left viewers on "Connecting…" forever.
        if (!e.isHost && !_joinCancelled && !isClosed &&
            state.roomType == RoomType.video) {
          emit(state.copyWith(joinFailed: true));
        }
      }
    } catch (err) {
      // Ignore cancellation — user swiped away intentionally
      if (err is DioException && err.type == DioExceptionType.cancel) return;

      // audio_board_v3: banned from THIS live (server: 403 code room_banned)
      if (err is DioException && err.response?.statusCode == 403) {
        final body = err.response?.data;
        if (body is Map && body['code'] == 'room_banned') {
          emit(state.copyWith(
            isLoading: false,
            isBanned:  true,
            banInfo:   BanInfo(reason: body['message'] as String? ?? 'You cannot join this room.'),
          ));
          return;
        }
      }

      final msg = err.toString().toLowerCase();
      if (msg.contains('ended') || msg.contains('404') ||
          msg.contains('not found') || msg.contains('has ended')) {
        emit(state.copyWith(isLoading: false, streamEnded: true));
      } else {
        _joinWatchdog?.cancel();
        // Video viewers get the Retry state instead of an endless
        // "Connecting…". Audio/board rooms keep their old behavior (the room
        // still opens). roomType is still the default (video) if the room
        // info itself failed to load, so that case also shows Retry.
        emit(state.copyWith(
          isLoading:  false,
          joinFailed: !e.isHost && !_joinCancelled &&
                  state.roomType == RoomType.video
              ? true
              : null,
        ));
      }
    }
  }

  /// The live's start time expressed on THIS phone's clock, so
  /// `DateTime.now() - start` is right even if the phone clock is wrong.
  /// Uses the server's `server_time` when the API sends it (older servers
  /// don't → plain started_at, as before).
  DateTime? _startOnDeviceClock(Object? startedAtRaw, Object? serverTimeRaw) {
    final started = DateTime.tryParse(startedAtRaw?.toString() ?? '');
    if (started == null) return null;
    final serverNow = DateTime.tryParse(serverTimeRaw?.toString() ?? '');
    if (serverNow == null) return started.toLocal();
    final offset = DateTime.now().difference(serverNow); // phone − server
    return started.add(offset).toLocal();
  }

  void _startJoinWatchdog() {
    _joinWatchdog?.cancel();
    _joinWatchdog = Timer(_joinTimeout, () {
      if (isClosed || _joinCancelled || state.agoraJoined) return;
      add(RealtimeEventReceived(
          RealtimeEvent(type: '_join.timeout', data: {})));
    });
  }

  /// Re-runs the whole viewer join for the current room: fresh room info and
  /// token, then the RTC join. Used by the Retry button and the single
  /// automatic retry after a timeout.
  Future<void> _onRetryJoin(RetryJoinEvent e, Emitter<LiveRoomState> emit) async {
    final roomId = state.roomId;
    if (roomId.isEmpty || state.isHost || state.agoraJoined || _joinCancelled) {
      return;
    }
    _joinWatchdog?.cancel();
    emit(state.copyWith(joinFailed: false, isLoading: true));
    // Drop any half-finished RTC join before starting again.
    await _agora.dispose();
    if (isClosed || _joinCancelled) return;
    _joinStarted = false; // allow JoinRoomEvent for the same room again
    add(JoinRoomEvent(roomId, false, roomPassword: state.roomPassword));
  }

  /// Heartbeat. A failed heartbeat (e.g. network drop) is logged instead of
  /// surfacing as an unhandled async error every 30 s.
  /// live_stability: the answer is no longer ignored — if the server says the
  /// room is closed and the host did not end it, try to recover (the server
  /// reopens a job-closed room when the host is back in time).
  void _sendHeartbeat(String roomId) {
    // live_stability_v2: also report RTC health (added fields; logged only).
    _roomApi.heartbeat(roomId,
        rtc: state.agoraJoined ? _rtcName : null,
        publishing: state.agoraJoined ? _localMediaOk : null).then((res) {
      final status = res['room_status'] as String?;
      liveHealthLog('heartbeat ok (room_status=${status ?? "?"})');
      LiveForegroundService.setHostHeartbeat(roomId); // refresh data for the isolate
      LiveEndOnSwipe.refreshToken(); // live_auto_end_v1: keep the saved token fresh
      if (status != null && status != 'live' && !isClosed &&
          state.roomId == roomId && !_leaveInProgress) {
        add(RealtimeEventReceived(RealtimeEvent(
          type: '_host.room_closed',
          data: {'reason': res['end_reason'] ?? 'heartbeat'},
        )));
      }
    }).catchError((Object err) {
      liveHealthLog('heartbeat failed: ${err.runtimeType}');
      debugPrint('[LiveRoomBloc] heartbeat failed: $err');
    });
  }

  /// live_stability: forget Agora-only tiles (leave / room switch).
  void _clearPlaceholderTracking() {
    _agoraRemoteUids.clear();
    _placeholderUids.clear();
    _identityRequested.clear();
  }

  /// Server participant list → CallParticipant (same mapping as room.state).
  List<CallParticipant> _participantsFromServer(List raw) => raw
      .whereType<Map>()
      .map((m) => Map<String, dynamic>.from(m))
      .map((p) => _withAgoraCamera(CallParticipant(
            uid:         int.tryParse(p['agora_uid']?.toString() ?? '') ??
                int.tryParse(p['user_id']?.toString() ?? '0') ?? 0,
            userId:      p['user_id']?.toString() ?? '',
            username:    p['username']  as String? ?? '',
            avatarUrl:   p['avatar']    as String?,
            frameUrl:    p['frame_url'] as String?,
            isCameraOff: p['camera_off']      as bool? ?? true,
            wsDropped:   p['ws_disconnected'] as bool? ?? false,
          )))
      .toList();

  /// live_stability_v2: a tile disappears only when BOTH the server list lacks
  /// the user AND Agora no longer has that uid — or when the server explicitly
  /// said "left" / "kicked". A guest the server forgot (socket down longer
  /// than the grace) but who still talks in Agora keeps a tile (marked
  /// dropped); a broadcaster Agora reports with no tile at all gets one.
  List<CallParticipant> _mergePlaceholders(List<CallParticipant> server) {
    final out = List<CallParticipant>.from(server);
    bool has(int uid) => out.any((p) => p.uid == uid || p.userId == '$uid');
    for (final p in server) {
      _placeholderUids.remove(p.uid);   // the real record is there
      _explicitLeftUids.remove(p.uid);
    }
    // Tiles the server no longer lists: keep them while Agora still has them.
    for (final p in state.callParticipants) {
      if (has(p.uid)) continue;
      if (!_explicitLeftUids.contains(p.uid) &&
          _agoraRemoteUids.contains(p.uid) && _eligibleRemote(p.uid)) {
        out.add(p.wsDropped ? p : p.copyWith(wsDropped: true));
        _placeholderUids.add(p.uid); // Agora "offline" removes it now
      } else {
        _placeholderUids.remove(p.uid);
      }
    }
    // Agora broadcasters with no tile at all (onUserJoined comes only once).
    if (kShowPlaceholderForUnknownAgoraUsers) {
      for (final uid in _agoraRemoteUids) {
        if (has(uid) || _explicitLeftUids.contains(uid) || !_eligibleRemote(uid)) continue;
        out.add(_placeholderFor(uid));
        _placeholderUids.add(uid);
        _resolveIdentity(uid);
        liveHealthLog('placeholder tile re-created for uid=$uid (Agora has him, server list not)');
      }
    }
    return out;
  }

  /// One /users/{id} request per uid per session, retried once.
  Future<void> _resolveIdentity(int uid) async {
    if (!_identityRequested.add(uid) || _identityCache.containsKey(uid)) return;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final u = await _roomApi.getUserBrief('$uid');
        final name = (u['display_name'] as String?)?.trim().isNotEmpty == true
            ? u['display_name'] as String
            : (u['username'] as String?);
        _identityCache[uid] = {
          'name':   name,
          'avatar': u['avatar_url'] as String?,
          'frame':  u['frame_url'] as String?,
        };
        if (!isClosed) {
          add(RealtimeEventReceived(RealtimeEvent(type: '_placeholder.identity', data: {'uid': uid})));
        }
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
  }

  /// live_stability: Agora reports a broadcaster that is not me, not the host
  /// and not in callParticipants → show a tile now (audio was heard but no
  /// tile / no name before).
  void _maybeAddPlaceholder(int uid, Emitter<LiveRoomState> emit) {
    _agoraRemoteUids.add(uid);
    _explicitLeftUids.remove(uid); // a new Agora join = a new broadcast
    if (!kShowPlaceholderForUnknownAgoraUsers) return;
    if (!_eligibleRemote(uid)) return;
    if (state.callParticipants.any((p) => p.uid == uid || p.userId == '$uid')) return;
    final placeholder = _placeholderFor(uid);
    _placeholderUids.add(uid);
    emit(state.copyWith(
        callParticipants: List<CallParticipant>.from(state.callParticipants)..add(placeholder)));
    liveHealthLog('placeholder tile for uid=$uid (not announced by server yet)');
    _resolveIdentity(uid);
  }

  // ── Leave ─────────────────────────────────────────────────────────────────

  Future<void> _onLeave(LeaveRoomEvent e, Emitter<LiveRoomState> emit) async {
    if (_leaveInProgress) return; // duplicate leave for the same visit
    _leaveInProgress = true;
    // Cancel any in-progress join immediately — frees Dio connection pool
    _joinCancelled = true;
    _cancelToken.cancel('room_left');
    _joinWatchdog?.cancel();
    _joinWatchdog  = null;
    _autoRetryUsed = false;

    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _viewerCountTimer?.cancel();
    _viewerCountTimer = null;
    _syncTimer?.cancel();
    _syncTimer = null;
    _clearPlaceholderTracking();
    if (state.isHost) LiveForegroundService.clearHostHeartbeat();
    _stopV2Timers();                 // live_stability_v2
    if (_ownsRejoinFlag) _realtime.rejoinInCall = false; // board_join_fix: never another bloc's flag
    _ownsRejoinFlag = false;
    await _music?.stop();            // audio_board_v3: leaving the room stops the music
    _remoteMutedApplied.clear();

    // Cancel event subscription IMMEDIATELY — critical for feed mode.
    // The 200ms delay was causing old bloc to still receive WS events
    // while the new room's bloc was already joining. This caused gifts/chat
    // to route to the wrong room on the server.
    _eventSub?.cancel();
    _eventSub = null;

    if (state.isHost) {
      // Step 1: Broadcast stream.end to all audience FIRST — before disconnecting
      // This ensures audience gets the signal before WS closes
      if (_roomJoinSent) {
        _realtime.sendStreamEnd(e.roomId);
        await Future.delayed(const Duration(milliseconds: 300));
      }

      // Step 2: Call REST to mark room ended and get reward
      try {
        // live_stability_v2: no_extend when the live was already over (server
        // close this app could not recover) — the dialog time is not live time.
        final result = await _roomApi.endRoom(e.roomId, noExtend: _serverClosedUnrecovered);
        final reward = result['diamond_reward'] as int? ?? 0;
        if (reward > 0) emit(state.copyWith(diamondReward: reward));
      } catch (_) {}
      // live_auto_end_v1: ended normally → nothing is sent on a later swipe.
      // (Stopped AFTER the end request: a swipe during it still ends the live;
      // the server ends it only once.)
      LiveEndOnSwipe.stop();
    }

    // If user was in a call, send call.leave BEFORE room.leave
    // so other participants' tiles disappear immediately
    if (state.isMeInCall && _roomJoinSent) {
      _realtime.leaveCall(e.roomId);
      debugPrint('[LiveRoomBloc] call.leave sent before room.leave');
      await Future.delayed(const Duration(milliseconds: 100));
    }

    // Send WS leave only if we successfully joined WS
    if (_roomJoinSent) {
      _realtime.leaveRoom(e.roomId);
      debugPrint('[LiveRoomBloc] WS leave sent for \${e.roomId}');
    }
    _roomJoinSent  = false;
    _joinStarted    = false;
    _previousRoomId = null;

    await _agora.dispose();
  }

  // ── Verify room still live after background resume ────────────────────────

  Future<void> _onVerifyRoom(VerifyRoomStillLiveEvent e, Emitter<LiveRoomState> emit) async {
    // Host is back (screen on / app resumed): report "still here" FIRST.
    // If the phone blocked the network in the background, the server may
    // have closed the room at the last heartbeat; a fresh heartbeat lets
    // /rooms/{id}/end extend ended_at to the real end ("host_late") instead
    // of cutting the live at the moment the screen went off.
    try {
      await _roomApi.heartbeat(e.roomId);
    } catch (err) {
      debugPrint('[LiveRoomBloc] resume heartbeat failed: $err');
    }
    try {
      final room = await _roomApi.getRoom(e.roomId);
      // live_stability: GET /rooms/{id} returns {room: {status: …}, …}; the
      // old code read room['status'] (always null → "live"), so the host was
      // never told that the server had closed the room.
      final roomMap = room['room'] is Map ? room['room'] as Map : room;
      final status = roomMap['status'] as String? ?? 'live';
      if (status == 'ended') {
        debugPrint('[LiveRoomBloc] Room confirmed ended by server — trying to recover');
        add(RealtimeEventReceived(RealtimeEvent(
          type: '_host.room_closed', data: {'reason': roomMap['end_reason'] ?? 'verify'},
        )));
      } else {
        debugPrint('[LiveRoomBloc] Room still live after resume ✓');
      }
    } on DioException catch (err) {
      // Only treat 404 (room not found) as stream ended
      // Transient network errors (connection timeout, etc.) are NOT treated
      // as stream ended — this was causing hosts to see "stream ended" after
      // accepting call requests if the network hiccuped briefly
      if (err.response?.statusCode == 404) {
        debugPrint('[LiveRoomBloc] Room 404 — confirming stream ended');
        _serverClosedUnrecovered = true; // live_stability_v2
        emit(state.copyWith(streamEnded: true));
      } else {
        debugPrint('[LiveRoomBloc] Room verify failed transiently ($err) — ignoring, room still live');
        // Do not set streamEnded — transient error, room is still live
      }
    } catch (err) {
      // Unknown error — log and ignore, don't end stream
      debugPrint('[LiveRoomBloc] Room verify unknown error ($err) — ignoring');
    } finally {
      _isHostInBackground = false;
    }
  }

  // ── Agora callbacks ───────────────────────────────────────────────────────

  void _onAgoraJoined(AgoraJoinedEvent e, Emitter<LiveRoomState> emit) {
    _joinWatchdog?.cancel();
    _joinWatchdog = null;
    // live_stability_v2: Android 14+ — start/upgrade the foreground service
    // with the mic/camera types now that the permissions are granted.
    LiveForegroundService.ensureMediaTypes();
    // live_auto_end_v1: host is live → removing the app from recent apps
    // ends it (native service; no duplicate start on an RTC re-join)
    if (state.isHost) {
      LiveEndOnSwipe.start(roomId: state.roomId, isVideo: state.roomType == RoomType.video);
    }
    if (_rtcRejoining) {
      // A recovery re-join of the SAME room: keep the user's mute / camera
      // choice and publish again (do not reset to "unmuted").
      _rtcRejoining = false;
      liveHealthLog('rtc re-join done → re-publish with the user\'s choice');
      emit(state.copyWith(agoraJoined: true, joinFailed: false, rtcReconnecting: false));
      // Host: joinChannel already publishes as broadcaster. Guest / seat:
      // the re-join is as audience → publish again.
      _reapplyMedia('rtc re-join', rePublish: !state.isHost);
      return;
    }
    emit(state.copyWith(agoraJoined: true, isMuted: false, joinFailed: false));
    // FIX: the mute flag of the PREVIOUS room was kept → host's mic silent
    // while the button showed "Mute". Every room starts un-muted.
    if (state.isHost) _agora.muteLocalAudio(false);
  }

  /// Leave the previous WS room (if any) and join [roomId] once.
  void _joinWsRoom(String roomId) {
    if (_roomJoinSent) return;
    if (_previousRoomId != null && _previousRoomId != roomId) {
      _realtime.leaveRoom(_previousRoomId!);
    }
    _previousRoomId = null;
    if (_realtime.isConnected) {
      _realtime.joinRoom(roomId);
      _roomJoinSent = true;
      debugPrint('[LiveRoomBloc] WS joined room early: $roomId');
    } else {
      _realtime.events
          .where((ev) => ev.type == 'connected')
          .first
          .timeout(const Duration(seconds: 8),
              onTimeout: () => RealtimeEvent.error('WS timeout'))
          .then((_) {
        if (!_joinCancelled && !isClosed && !_roomJoinSent) {
          _realtime.joinRoom(roomId);
          _roomJoinSent = true;
        }
      });
    }
  }

  // ── Mic helpers ─────────────────────────────────────────────────────────
  // Leaving a seat: stop publishing AND mute the mic stream, so nobody can
  // hear this user any more ("after leaving the seat everyone still hears me").
  Future<void> _micOffAfterSeat() async {
    await _music?.stop(); // audio_board_v3: leaving the seat stops the music
    await _agora.setClientRole(false);
    await _agora.muteLocalAudio(true);
  }

  // Getting a seat: publish and start UN-muted (button shows "Mute").
  Future<void> _micOnForSeat(Emitter<LiveRoomState> emit) async {
    await _agora.setClientRole(true, publishCamera: false);
    await _agora.muteLocalAudio(false);
    if (!isClosed) emit(state.copyWith(isMuted: false));
  }

  void _onRemoteJoined(AgoraRemoteUserJoinedEvent e, Emitter<LiveRoomState> emit) {
    // Screen share for audio board is now WebView-based (no Agora video track)
    // So we don't set screenShareUid here anymore
    if (state.roomType == RoomType.video) {
      if (e.uid == state.hostUid) {
        emit(state.copyWith(remoteHostUid: e.uid, remoteHostCameraOff: false));
      } else {
        // board_join_fix: NOT here any more. voxa reports every participant
        // (audience too) as "joined", so every viewer became a call tile —
        // "viewer put into the call by himself". A tile is made only when the
        // uid really publishes (_agora.publishing / video decoding below).
      }
      // Note: camera state is updated via _onRemoteVideoMuted when Agora
      // reports whether the remote user is publishing video or not.
      // We do NOT set isCameraOff here — let Agora tell us the actual state.
    } else {
      final uids = List<int>.from(state.remoteAudioUids)..add(e.uid);
      emit(state.copyWith(remoteAudioUids: uids));
    }
  }

  void _onRemoteLeft(AgoraRemoteUserLeftEvent e, Emitter<LiveRoomState> emit) {
    // live_stability: Agora says this uid is gone. Drop its tile if it was only
    // a placeholder (the server never confirmed it) — no ghost tiles.
    _agoraRemoteUids.remove(e.uid);
    _explicitLeftUids.remove(e.uid); // live_stability_v2
    if (_placeholderUids.remove(e.uid)) {
      emit(state.copyWith(
          callParticipants: state.callParticipants.where((p) => p.uid != e.uid).toList()));
    }
    if (state.screenShareUid == e.uid) {
      emit(state.copyWith(clearScreenShare: true));
      return;
    }
    if (state.remoteHostUid == e.uid) {
      emit(state.copyWith(remoteHostUid: null));
    }
    _remoteCameraOff.remove(e.uid); // their stream is gone
    final uids = List<int>.from(state.remoteAudioUids)..remove(e.uid);
    emit(state.copyWith(remoteAudioUids: uids));
  }

  void _onRemoteVideoMuted(AgoraRemoteVideoMutedEvent e, Emitter<LiveRoomState> emit) {
    if (e.uid == state.remoteHostUid || e.uid == state.hostUid) {
      emit(state.copyWith(remoteHostCameraOff: e.isMuted));
      return;
    }
    // Update call participant camera state based on Agora's report
    // This is the source of truth — fires for ALL remote users including
    // those already publishing when a new viewer joins.
    // Remember it: the participant may not be in the list yet (late joiner,
    // room switch) — it is applied when call.joined / room.state adds them.
    _remoteCameraOff[e.uid] = e.isMuted;
    // board_join_fix: video decoding = this uid really publishes (a guest)
    if (!e.isMuted && state.roomType == RoomType.video) _maybeAddPlaceholder(e.uid, emit);
    var changed = false;
    final participants = state.callParticipants.map((p) {
      if (p.uid == e.uid && p.isCameraOff != e.isMuted) {
        changed = true;
        return p.copyWith(isCameraOff: e.isMuted);
      }
      return p;
    }).toList();
    if (changed) {
      emit(state.copyWith(callParticipants: participants));
    }
  }

  /// Applies the camera state Agora already reported for this participant
  /// (if any) — Agora is the source of truth over the WS default.
  CallParticipant _withAgoraCamera(CallParticipant p) {
    final off = _remoteCameraOff[p.uid];
    return off == null || off == p.isCameraOff ? p : p.copyWith(isCameraOff: off);
  }

  Future<void> _onRealtime(RealtimeEventReceived e, Emitter<LiveRoomState> emit) async {
    final ev = e.event;
    // Global filter: drop any broadcast event that includes a room_id
    // that doesn't match our current room (catches cross-room leakage during transitions)
    final evRoomId = ev.data['room_id'] as String?;
    if (evRoomId != null && state.roomId.isNotEmpty && evRoomId != state.roomId) {
      debugPrint('[LiveRoomBloc] Dropped ${ev.type} from wrong room $evRoomId');
      return;
    }

    switch (ev.type) {
      case 'chat.message':
      // room_id filter already applied above
        // live_stability_v2: msg_id (added by the new server) → remember the
        // newest id for the reconnect gap, and never show a message twice.
        final chatMsgId = ev.data['msg_id'] as int?;
        if (chatMsgId != null) {
          if (_seenChatIds.contains(chatMsgId)) break;
          _rememberChatId(chatMsgId);
        }
        final incoming = ChatMessage.fromJson(ev.data);
        final existing = List<ChatMessage>.from(state.chatMessages);
        existing.add(incoming);
        if (existing.length > 200) existing.removeAt(0);
        emit(state.copyWith(chatMessages: existing));

      case 'balance.update':
        final newCoins = ev.data['coin_balance'] as int?;
        if (newCoins != null) emit(state.copyWith(userCoinBalance: newCoins));

      case 'diamond.update':
        final diamonds = ev.data['diamond_balance'] as int?;
        if (diamonds != null) emit(state.copyWith(hostDiamondBalance: diamonds));

      case 'error':
      // Server rejected something (e.g. gift.send) — surface the reason.
        debugPrint('[Gift] server error: ${ev.data}');
        emit(state.copyWith(
          giftError: (ev.data['message'] ?? ev.data['error'] ?? ev.data['detail'] ?? 'Server error: ${ev.data}').toString(),
        ));
        Future.delayed(const Duration(seconds: 4), () {
          if (!isClosed) add(RealtimeEventReceived(
              RealtimeEvent(type: '_clear_gift_error', data: {})));
        });

      case 'gift.error':
        debugPrint('[Gift] gift.error: ${ev.data}');
        emit(state.copyWith(
          giftError: ev.data['message'] as String? ?? 'Not enough coins.',
        ));
        Future.delayed(const Duration(seconds: 3), () {
          if (!isClosed) add(RealtimeEventReceived(
              RealtimeEvent(type: '_clear_gift_error', data: {})));
        });

      case '_clear_gift_error':
        emit(state.copyWith(clearGiftError: true));

      // ── Internal: speaking indicators (from AgoraService.onUserSpeaking) ──
      case '_agora.speaking':
        final speakUid = ev.data['uid'] as int? ?? 0;
        if (speakUid == state.hostUid) {
          emit(state.copyWith(isHostSpeaking: true));
          Future.delayed(const Duration(milliseconds: 800), () {
            if (!isClosed) {
              add(RealtimeEventReceived(RealtimeEvent(
                  type: '_agora.host_speaking_off', data: {})));
            }
          });
          break;
        }
        final speakSeats = List<RoomSeat>.from(state.seats);
        for (var i = 0; i < speakSeats.length; i++) {
          final seat = speakSeats[i];
          if (seat.agoraUid == null) continue;
          if (seat.agoraUid == speakUid) {
            if (seat.isMuted) break;
            speakSeats[i] = seat.copyWith(isSpeaking: true);
            emit(state.copyWith(seats: speakSeats));
            Future.delayed(const Duration(milliseconds: 600), () {
              if (!isClosed) {
                add(RealtimeEventReceived(RealtimeEvent(
                  type: '_agora.seat_speaking_off',
                  data: {'seat_index': i, 'uid': speakUid},
                )));
              }
            });
            break;
          }
        }

      case '_clear_level_up':
        emit(state.copyWith(clearLevelUp: true));

      // ── Internal: gift list finished loading in the background ──
      case '_gifts.loaded':
        final loadedGifts = ev.data['gifts'];
        if (loadedGifts is List<Gift> && state.availableGifts.isEmpty) {
          emit(state.copyWith(availableGifts: loadedGifts));
        }

      // ── Internal: viewer join watchdog fired ──
      case '_join.timeout':
        if (state.agoraJoined || state.isHost || _joinCancelled) break;
        if (!_autoRetryUsed) {
          _autoRetryUsed = true;
          debugPrint('[LiveRoomBloc] ⏱ join timed out — retrying once');
          add(RetryJoinEvent());
        } else {
          debugPrint('[LiveRoomBloc] ⏱ join timed out again — showing Retry');
          emit(state.copyWith(joinFailed: true, isLoading: false));
        }

      case '_pk.invite_expired':
        // Same as before: auto-decline if the invite is still pending.
        if (state.pendingPkInvite != null) {
          final expiredId = ev.data['pk_session_id'] as String? ?? '';
          if (expiredId.isNotEmpty) _realtime.respondPk(expiredId, false);
          emit(state.copyWith(clearPkInvite: true));
        }

      case '_agora.host_speaking_off':
        emit(state.copyWith(isHostSpeaking: false));

      case '_agora.seat_speaking_off':
        final offIdx = ev.data['seat_index'] as int? ?? -1;
        final offUid = ev.data['uid'] as int?;
        if (offIdx >= 0 && offIdx < state.seats.length &&
            state.seats[offIdx].agoraUid == offUid) {
          final resetSeats = List<RoomSeat>.from(state.seats);
          resetSeats[offIdx] = resetSeats[offIdx].copyWith(isSpeaking: false);
          emit(state.copyWith(seats: resetSeats));
        }

      // case 'gift.animation':
      //   debugPrint('[Gift] gift.animation received: ${ev.data}');
      //   // final animation    = GiftAnimation.fromJson(ev.data);
      //   final animation = GiftAnimation.fromJson(ev.data);
      //   final targetUserId = ev.data['target_user_id']?.toString();
      //   final coins        = (ev.data['coins'] as num?)?.toInt() ?? 0;
      //   // final seats        = List<RoomSeat>.from(state.seats);
      //   final seats     = List<RoomSeat>.from(state.seats);
      //
      //
      //   if (targetUserId != null) {
      //     for (var i = 0; i < seats.length; i++) {
      //       if (seats[i].userId == targetUserId) {
      //         seats[i] = seats[i].copyWith(giftCoins: seats[i].giftCoins + coins);
      //         break;
      //       }
      //     }
      //   }
      //
      //   // Resolve target name from seats first, fallback to host
      //   final tid = ev.data['target_user_id']?.toString();
      //   String targetName;
      //   if (tid != null) {
      //     final seat = state.seats.where((s) => s.userId == tid).firstOrNull;
      //     targetName = (seat?.username?.isNotEmpty == true)
      //         ? seat!.username!
      //         : (state.host?['display_name'] as String? ??
      //         state.host?['username']     as String? ?? 'Host');
      //   } else {
      //     targetName = state.host?['display_name'] as String? ??
      //         state.host?['username']     as String? ?? 'Host';
      //   }
      //
      //   final senderLvl = ((ev.data['sender_level'] as int?) ?? 0);
      //   final giftMsg = ChatMessage.gift(
      //     senderId:      animation.senderId,
      //     senderName:    animation.senderName,
      //     senderAvatar:  animation.senderAvatar.isNotEmpty
      //         ? animation.senderAvatar : null,
      //     giftName:      animation.giftName,
      //     giftThumbnail: animation.giftThumbnail,
      //     quantity:      animation.quantity,
      //     targetName:    targetName,
      //     senderLevel:   senderLvl > 0 ? senderLvl : 1,
      //   );
      //   final giftChats = List<ChatMessage>.from(state.chatMessages)..add(giftMsg);
      //   if (giftChats.length > 200) giftChats.removeAt(0);
      //   emit(state.copyWith(
      //     activeGift:   animation,
      //     seats:        seats,
      //     chatMessages: giftChats,
      //   ));
      //   break;
      case 'gift.animation':
        debugPrint('[Gift] gift.animation received: ${ev.data}');
        final animation = GiftAnimation.fromJson(ev.data);
        // NOTE: seat giftCoins ekhane add kora hobe na.
        // Total shudhu 'seat.gifts.update' (server-er absolute value) theke ashbe,
        // noile ekই gift-er jonno double count hoy (1K dile 2K).

        // Resolve target name from seats first, fallback to host
        final tid = ev.data['target_user_id']?.toString();
        String targetName;
        if (tid != null) {
          final seat = state.seats.where((s) => s.userId == tid).firstOrNull;
          targetName = (seat?.username?.isNotEmpty == true)
              ? seat!.username!
              : (state.host?['display_name'] as String? ??
              state.host?['username'] as String? ??
              'Host');
        } else {
          targetName = state.host?['display_name'] as String? ??
              state.host?['username'] as String? ??
              'Host';
        }

        final senderLvl = ((ev.data['sender_level'] as int?) ?? 0);
        final giftMsg = ChatMessage.gift(
          senderId:      animation.senderId,
          senderName:    animation.senderName,
          senderAvatar:  animation.senderAvatar.isNotEmpty
              ? animation.senderAvatar
              : null,
          giftName:      animation.giftName,
          giftThumbnail: animation.giftThumbnail,
          quantity:      animation.quantity,
          targetName:    targetName,
          senderLevel:   senderLvl > 0 ? senderLvl : 1,
        );
        final giftChats = List<ChatMessage>.from(state.chatMessages)..add(giftMsg);
        if (giftChats.length > 200) giftChats.removeAt(0);
        emit(state.copyWith(
          activeGift:   animation,
          chatMessages: giftChats,
        ));
        break;

      case 'viewers.loaded':
        final list = ev.data['viewers'] as List? ?? [];
        emit(state.copyWith(
          activeViewers: list
              .map((v) => Map<String, dynamic>.from(v as Map))
              .toList(),
        ));

      case 'user.joined':
        final joinedUserId = ev.data['user_id']?.toString() ?? '';
        // Skip own join event
        if (joinedUserId == state.currentUserId) break;
        // Skip host's join event — host is not a "viewer joining"
        final hostId = state.host?['id']?.toString();
        if (hostId != null && joinedUserId == hostId) break;

        final joined = {
          'user_id':  ev.data['user_id'],
          'username': ev.data['username'] as String? ?? '',
          'avatar':   ev.data['avatar']   as String? ?? '',
          'frame_url': ev.data['frame_url'] as String? ?? '',
          'level':    ev.data['level']    as int?    ?? 1,
        };
        final newViewers = List<Map<String, dynamic>>.from(state.activeViewers);
        if (!newViewers.any((v) => v['user_id'] == joined['user_id'])) {
          newViewers.add(joined);
        }
        final joinLevel = ((ev.data['level'] as int?) ?? 0);
        final joinMsg = ChatMessage.system(
          userId:     joinedUserId,
          username:   ev.data['username'] as String? ?? '',
          avatarUrl:  ev.data['avatar']   as String?,
          systemType: 'joined',
          userLevel:  joinLevel > 0 ? joinLevel : 1,
        );
        final joinChats = List<ChatMessage>.from(state.chatMessages)..add(joinMsg);
        if (joinChats.length > 200) joinChats.removeAt(0);
        final joinedVc = ev.data['viewer_count'] as int?;
        emit(state.copyWith(
          viewerCount:   joinedVc ?? (state.viewerCount + 1),
          activeViewers: newViewers,
          chatMessages:  joinChats,
        ));

      case 'user.left':
        final leftId  = ev.data['user_id'];
        final updated = state.activeViewers
            .where((v) => v['user_id'] != leftId)
            .toList();
        final leftMsg = ChatMessage.system(
          userId:     leftId.toString(),
          username:   ev.data['username'] as String? ?? '',
          systemType: 'left',
        );
        final leftChats = List<ChatMessage>.from(state.chatMessages)..add(leftMsg);
        if (leftChats.length > 200) leftChats.removeAt(0);
        final leftVc = ev.data['viewer_count'] as int?;
        final vc     = leftVc ?? (state.viewerCount - 1);
        emit(state.copyWith(
          viewerCount:   vc < 0 ? 0 : vc,
          activeViewers: updated,
          chatMessages:  leftChats,
        ));

      case 'seat.request':
        final newReq = SeatRequest(
          userId:    ev.data['user_id'].toString(),
          username:  ev.data['username'] as String? ?? '',
          avatarUrl: ev.data['avatar']   as String?,
          seatIndex: ev.data['seat_index'] as int? ?? 0,
          expiresAt: DateTime.now().add(Duration(seconds:
              (ev.data['expires_in'] as num?)?.toInt() ?? LiveConstants.seatRequestTtl.inSeconds)),
        );
        emit(state.copyWith(
          pendingSeatRequest: newReq,
          // audio_board_v3: the request list (host + admins), one per user
          seatRequests: [
            ...state.seatRequests.where((r) => r.userId != newReq.userId),
            newReq,
          ],
        ));
        _schedulePrune(newReq.expiresAt.difference(DateTime.now()));

      case 'seat.error':
        _seatTapAt = null; // board_join_fix: answered
        emit(state.copyWith(
          giftError: ev.data['message'] as String? ?? 'Cannot request seat.',
        ));
        Future.delayed(const Duration(seconds: 3), () {
          if (!isClosed) add(RealtimeEventReceived(
              RealtimeEvent(type: '_clear_gift_error', data: {})));
        });

      case 'seat.lock_changed':
        final lockIdx  = ev.data['seat_index'] as int? ?? -1;
        final isLocked = ev.data['is_locked']  as bool? ?? false;
        if (lockIdx >= 0 && lockIdx < state.seats.length) {
          final seats = List<RoomSeat>.from(state.seats);
          seats[lockIdx] = seats[lockIdx].copyWith(isLocked: isLocked);
          emit(state.copyWith(seats: seats));
        }

      case 'seat.deboarded':
        final dIdx = ev.data['seat_index'] as int? ?? -1;
        if (dIdx >= 0) {
          _micOffAfterSeat();
          final seats = List<RoomSeat>.from(state.seats);
          if (dIdx < seats.length) seats[dIdx] = RoomSeat.empty(dIdx);
          emit(state.copyWith(seats: seats, seatRequestPending: false));
        }

      case 'agora.demote':
        await _micOffAfterSeat();

      case 'seat.assigned':
        emit(state.copyWith(seatRequestPending: false));
        _updateSeat(ev.data, emit);

      case 'seat.vacated':
        _clearSeat(ev.data, emit);

      case 'seat.muted':
        final index = ev.data['seat_index'] as int? ?? -1;
        final muted = ev.data['is_muted']   as bool? ?? false;
        if (index >= 0 && index < state.seats.length) {
          final seats = List<RoomSeat>.from(state.seats);
          seats[index] = seats[index].copyWith(isMuted: muted);
          emit(state.copyWith(seats: seats));
        }
        break;

      // seat_call_fix_v1: the server's direct-seat answer (Auto Join ON). The
      // old server sends only this one; the new one also sends seat.response
      // → the mic is switched on once.
      case 'seat.accepted':
        _seatTapAt = null; // board_join_fix: answered
        liveHealthLog('seat tap answer: assigned (seat ${ev.data['seat_index']})');
        emit(state.copyWith(seatRequestPending: false));
        await _micOnForSeatOnce(emit);

      // ── board_join_fix ────────────────────────────────────────────────────
      case 'seat.request_queued':
        liveHealthLog('seat tap answer: queued for the host');
        if (!state.seats.any((s) => s.userId == state.currentUserId)) _startSeatWaiting(emit);

      case '_seat_tap.timeout':
        if (_seatTapAt == null) break;
        _seatTapAt = null;
        liveHealthLog('seat tap answer: none in ${LiveConstants.seatTapAnswerTimeout.inSeconds}s');
        _toast('No answer from the server. Please try again.', emit);

      case 'seat.response':
        _seatTapAt = null; // board_join_fix: answered
        if (ev.data['accepted'] == true) liveHealthLog('seat tap answer: assigned');
        emit(state.copyWith(seatRequestPending: false));
        if (ev.data['accepted'] == true) {
          await _micOnForSeatOnce(emit);
        } else if (ev.data['reason'] is String) {
          _toast(ev.data['reason'] as String, emit); // audio_board_v3
        } else {
          _toast('Your seat request was declined', emit);
        }

      // ── audio_board_v3 ────────────────────────────────────────────────────
      case 'seat.rejected':
        _seatTapAt = null; // board_join_fix: answered
        liveHealthLog('seat tap answer: rejected (${ev.data['code'] ?? ev.data['reason'] ?? '-'})');
        emit(state.copyWith(seatRequestPending: false));
        _toast(ev.data['reason'] as String? ?? 'Seat already taken', emit);

      case 'seat.request_resolved':
        final resolvedId = ev.data['user_id']?.toString() ?? '';
        emit(state.copyWith(
          seatRequests: state.seatRequests.where((r) => r.userId != resolvedId).toList(),
          clearSeatRequest: state.pendingSeatRequest?.userId == resolvedId,
        ));

      case '_seat_requests.prune':
        final now = DateTime.now();
        if (state.seatRequests.any((r) => r.expiresAt.isBefore(now))) {
          emit(state.copyWith(
              seatRequests: state.seatRequests.where((r) => r.expiresAt.isAfter(now)).toList()));
        }

      case 'seat.invite':
        if (state.seats.any((x) => x.userId == state.currentUserId)) break;
        emit(state.copyWith(pendingSeatInvite: Map<String, dynamic>.from(ev.data)));
        Future.delayed(LiveConstants.seatInviteTtl, () {
          if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_seat_invite.expire', data: {})));
        });

      case '_seat_invite.expire':
        if (state.pendingSeatInvite != null) emit(state.copyWith(clearSeatInvite: true));

      case 'seat.moved':
        // The server moved a seated user; move the tile here first so the
        // old "vacated" event that follows does not switch his mic off.
        final from = (ev.data['from'] as num?)?.toInt() ?? -1;
        final to   = (ev.data['to'] as num?)?.toInt() ?? -1;
        if (from < 0 || to < 0 || from >= state.seats.length || to >= state.seats.length) break;
        final moved = List<RoomSeat>.from(state.seats);
        final src = moved[from];
        moved[to] = RoomSeat.empty(to).copyWith(
          userId: src.userId, username: src.username, avatarUrl: src.avatarUrl,
          frameUrl: src.frameUrl, agoraUid: src.agoraUid, giftCoins: src.giftCoins,
        );
        moved[from] = RoomSeat.empty(from);
        emit(state.copyWith(seats: moved));

      case 'room.muted_changed':
        await _applyServerMuted(_parseMuted(ev.data['all']), emit);

      case 'room.admin_changed':
        final adminList = (ev.data['admins'] as List?)?.map((x) => x.toString()).toSet();
        if (adminList != null) {
          final wasAdmin = state.isRoomAdmin;
          emit(state.copyWith(
            roomAdminIds: adminList,
            roomAdminId: adminList.contains(state.currentUserId)
                ? state.currentUserId
                : (adminList.isEmpty ? '' : adminList.last),
          ));
          if (!state.isHost && wasAdmin != state.isRoomAdmin) {
            _toast(state.isRoomAdmin ? 'You are now an admin of this room' : 'You are no longer an admin', emit);
          }
        }

      case 'room.settings':
        if (ev.data['auto_join'] is bool) {
          emit(state.copyWith(autoJoinEnabled: ev.data['auto_join'] as bool));
        }

      case 'room.banned_list':
        emit(state.copyWith(bannedUsers: [
          for (final u in (ev.data['users'] as List? ?? const []))
            if (u is Map) Map<String, dynamic>.from(u),
        ]));

      case 'room.mod_result':
        final msg = ev.data['message'] as String? ?? '';
        if (msg.isNotEmpty) _toast(msg, emit);

      case 'music.state':
        if (ev.data['playing'] == true) {
          emit(state.copyWith(musicInfo: Map<String, dynamic>.from(ev.data)));
        } else if (state.musicInfo?['user_id']?.toString() == ev.data['user_id']?.toString()) {
          emit(state.copyWith(clearMusicInfo: true));
        }

      case '_music.local':
        final mPlaying = ev.data['playing'] == true;
        final mTitle   = ev.data['title'] as String?;
        emit(state.copyWith(
          currentMusicTrack: mTitle,
          isMusicPlaying:    mPlaying,
          clearMusic:        mTitle == null,
        ));
        _realtime.sendMusicState(state.roomId, playing: mPlaying, title: mTitle);

      case '_agora.publishing':
        // board_join_fix: only a uid that PUBLISHES can get a call tile
        final pubUid = ev.data['uid'] as int? ?? 0;
        if (state.roomType == RoomType.video && pubUid != state.hostUid &&
            pubUid != state.remoteHostUid) {
          _maybeAddPlaceholder(pubUid, emit);
        }

      case '_mod.clear':
        if (state.modMessage != null) emit(state.copyWith(clearModMessage: true));

      case 'room.banned':
        if (state.isHost) break;
        emit(state.copyWith(
          isBanned: true,
          banInfo: BanInfo(reason: ev.data['message'] as String? ?? 'You cannot join this room.'),
        ));

      case 'pk.random_invite':
      // TARGET host receives this — show the top-right PkInviteOverlay
      // (same overlay used for regular PK invites)
        if (state.isHost) {
          emit(state.copyWith(
            pendingPkInvite: Map<String, dynamic>.from(ev.data),
          ));
          // Auto-decline after 5 seconds if not acted on
          final inviteId = (ev.data['pk_session_id'] as String?) ?? '';
          // Runs after this handler has finished, so clear via an event
          // instead of emitting with this handler's emitter.
          Future.delayed(const Duration(seconds: 6), () {
            if (!isClosed && state.pendingPkInvite != null) {
              add(RealtimeEventReceived(RealtimeEvent(
                type: '_pk.invite_expired',
                data: {'pk_session_id': inviteId},
              )));
            }
          });
        }

      case 'pk.random_searching':
      // CHALLENGER receives this — server found a target and is waiting
      // Just update the PK panel search status (no popup needed)
        debugPrint('[PK] Searching: target=${ev.data['target_name']}');

      case 'pk.invite':
        if (!state.isHost) {
          emit(state.copyWith(
            pendingPkInvite: Map<String, dynamic>.from(ev.data),
          ));
        }

      case 'pk.running':
      // Audience joining a room where PK is already running
      // Build a PkSession from the running data and join the PK channel
        final runningSession = PkSession.fromJson(ev.data);
        emit(state.copyWith(
          pkBlocked:   true,
          pkSession:   runningSession,
          pkChannelId: runningSession.pkChannelId,
        ));

        // Set opponent stream for split screen — no channel switching needed
        // Left side: current room's host (already subscribed via main channel)
        // Right side: opponent host via their channel
        final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
        final opponentToken     = ev.data['opponent_token']      as String? ?? '';
        final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
        if (opponentChannelId.isNotEmpty) {
          emit(state.copyWith(
            pkOpponentChannelId: opponentChannelId,
            pkOpponentToken:     opponentToken,
            pkOpponentStreamUid: opponentUid,
          ));
          _agora.onPkEngineReady = () {
            if (!isClosed) add(PkEngineReadyEvent());
          };
          await _agora.startPkOpponentStream(
            channelId: opponentChannelId,
            token:     opponentToken,
            uid:       0,
          );
        }
        break;

      case 'pk.full':
        emit(state.copyWith(clearPkInvite: true));

      case 'pk.join_channel':
      // Host stays on own channel — second engine subscribes to opponent's channel
        final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
        final opponentToken     = ev.data['opponent_token']      as String? ?? '';
        final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
        if (opponentChannelId.isNotEmpty) {
          emit(state.copyWith(
            pkOpponentChannelId: opponentChannelId,
            pkOpponentToken:     opponentToken,
            pkOpponentStreamUid: opponentUid,
            pkOpponentUid:       opponentUid,
          ));
          // Join opponent's channel as audience — uid=0 means anonymous
          _agora.onPkEngineReady = () {
            if (!isClosed) add(PkEngineReadyEvent());
          };
          await _agora.startPkOpponentStream(
            channelId: opponentChannelId,
            token:     opponentToken,
            uid:       0,
          );
        }

      case 'pk.started':
        final pkSession = PkSession.fromJson(ev.data);
        final pkCh      = ev.data['pk_channel_id'] as String?;
        emit(state.copyWith(
          pkSession:   pkSession,
          pkChannelId: pkCh ?? state.pkChannelId,
          pkBlocked:   true,
        ));

        // Set opponent stream info — no channel switching
        final pkOpponentCh  = ev.data['opponent_channel_id'] as String? ?? '';
        final pkOpponentTok = ev.data['opponent_token']      as String? ?? '';
        final pkOpponentUid = ev.data['opponent_uid']        as int?    ?? 0;
        if (pkOpponentCh.isNotEmpty) {
          emit(state.copyWith(
            pkOpponentChannelId: pkOpponentCh,
            pkOpponentToken:     pkOpponentTok,
            pkOpponentStreamUid: pkOpponentUid,
          ));
          _agora.onPkEngineReady = () {
            if (!isClosed) add(PkEngineReadyEvent());
          };
          await _agora.startPkOpponentStream(
            channelId: pkOpponentCh,
            token:     pkOpponentTok,
            uid:       0, // anonymous audience on opponent's channel
          );
        }

      case 'pk.scores':
        if (state.pkSession != null) {
          final sc         = ev.data['scores']      as Map<String, dynamic>? ?? {};
          final tg         = ev.data['top_gifters'] as Map<String, dynamic>? ?? {};
          final pk         = state.pkSession!;
          final giftersA   = (tg[pk.roomAId] as List? ?? [])
              .whereType<Map<String, dynamic>>()
              .map(PkGifter.fromJson).toList();
          final giftersB   = (tg[pk.roomBId] as List? ?? [])
              .whereType<Map<String, dynamic>>()
              .map(PkGifter.fromJson).toList();
          emit(state.copyWith(
            pkSession: pk.copyWith(
              scoreA:      (sc[pk.roomAId] as num?)?.toInt() ?? pk.scoreA,
              scoreB:      (sc[pk.roomBId] as num?)?.toInt() ?? pk.scoreB,
              topGiftersA: giftersA.isNotEmpty ? giftersA : null,
              topGiftersB: giftersB.isNotEmpty ? giftersB : null,
            ),
          ));
        }

      case 'pk.ended':
        if (state.pkSession != null) {
          final winnerRoom = ev.data['winner_room_id'] as String?;
          emit(state.copyWith(
            pkSession: state.pkSession!.copyWith(
                winnerRoomId: winnerRoom, remainingSeconds: 0),
          ));
          Future.delayed(const Duration(seconds: 5), () {
            if (!isClosed) add(RealtimeEventReceived(
                RealtimeEvent(type: 'pk.clear', data: {})));
          });
        } else {
          emit(state.copyWith(clearPk: true));
        }

      case 'pk.clear':
      // Stop second engine and clear opponent stream
        _agora.stopPkOpponentStream();
        emit(state.copyWith(clearPk: true, clearPkOpponent: true));
        if (false && state.channelId != null && state.agoraToken != null) {
          // dead code — kept for reference only
          final channelId = state.channelId!;
          final token     = state.agoraToken!;
          final uid       = state.hostUid ?? int.tryParse(state.currentUserId) ?? 0;
          final amIHost   = state.isHost;
          Future.microtask(() async {
            await _agora.leaveChannel();
            await _agora.joinChannel(
              token: token, channelId: channelId,
              uid: uid, isHost: amIHost,
            );
          });
        }
        emit(state.copyWith(clearPk: true));

      case 'call.request':
        if (state.isHost) {
          final reqUserId = ev.data['user_id'].toString();
          // reconnect_chat_fix: the server re-delivers pending requests after
          // my re-join → one entry per user, the open dialog stays as it is.
          if (state.callRequestIds.contains(reqUserId) && state.pendingCallRequest != null) break;
          emit(state.copyWith(
            pendingCallRequest: CallRequest(
              userId:    reqUserId,
              username:  ev.data['username'] as String? ?? '',
              avatarUrl: ev.data['avatar']   as String?,
            ),
            // seat_call_fix_v1: open requests (a dialog closes when its
            // request is decided, cancelled or expires)
            callRequestIds: {...state.callRequestIds, reqUserId},
          ));
          final reqTtl = (ev.data['expires_in'] as num?)?.toInt() ?? LiveConstants.callRequestTtl.inSeconds;
          Future.delayed(Duration(seconds: reqTtl), () {
            if (!isClosed) {
              add(RealtimeEventReceived(RealtimeEvent(
                  type: '_call_request_host.expired', data: {'user_id': reqUserId})));
            }
          });
        }

      case 'call.joined':
        // agora_uid may be missing or a string → fall back to user_id
        // (the Agora uid IS the user id, see joinChannel in _onJoin), the
        // same way room.state does. Camera: Agora's report if it came first.
        final newParticipant = _withAgoraCamera(CallParticipant(
          uid:         int.tryParse(ev.data['agora_uid']?.toString() ?? '') ??
              int.tryParse(ev.data['user_id']?.toString() ?? '') ?? 0,
          userId:      ev.data['user_id'].toString(),
          username:    ev.data['username'] as String? ?? '',
          avatarUrl:   ev.data['avatar']    as String?,
          frameUrl:    ev.data['frame_url']  as String?,
          isCameraOff: true,
        ));
        _explicitLeftUids.remove(newParticipant.uid); // live_stability_v2
        final participants = List<CallParticipant>.from(state.callParticipants);
        // live_stability: replace an Agora-only placeholder with the real record
        // (same user id = same Agora uid) instead of keeping the nameless tile.
        final phIndex = participants.indexWhere((p) =>
            (p.userId == newParticipant.userId || p.uid == newParticipant.uid) &&
            _placeholderUids.contains(p.uid));
        if (phIndex != -1) {
          _placeholderUids.remove(participants[phIndex].uid);
          participants[phIndex] = newParticipant;
        } else if (!participants.any((p) => p.userId == newParticipant.userId)) {
          participants.add(newParticipant);
        } else {
          // Re-announce after a reconnect: refresh name/avatar, clear "dropped".
          final i = participants.indexWhere((p) => p.userId == newParticipant.userId);
          if (participants[i].wsDropped || participants[i].username.isEmpty) {
            participants[i] = newParticipant;
          }
        }
        emit(state.copyWith(callParticipants: participants));

      case 'call.ws_dropped':
      // Participant WS dropped but may still be on Agora — keep tile, mark visually
        final droppedId = ev.data['user_id']?.toString() ?? '';
        final droppedList = state.callParticipants.map((p) {
          if (p.userId == droppedId) return p.copyWith(wsDropped: true);
          return p;
        }).toList();
        emit(state.copyWith(callParticipants: droppedList));

      case 'call.left':
      case 'call.kicked':
        final leftUserId   = ev.data['user_id'].toString();
        // live_stability_v2: reason ws_closed / ws_timeout (added by the new
        // server) = only the guest's SOCKET is gone; he may still talk in
        // Agora. Keep the tile (marked dropped) while Agora still has him.
        final leftUid  = int.tryParse(leftUserId) ?? -1;
        final softLeft = ev.type == 'call.left' &&
            (ev.data['reason'] == 'ws_closed' || ev.data['reason'] == 'ws_timeout');
        if (softLeft && leftUserId == state.currentUserId) {
          break; // my own socket was the one down; the guest check handles it
        }
        if (softLeft && _agoraRemoteUids.contains(leftUid) && _eligibleRemote(leftUid)) {
          liveHealthLog('call.left (${ev.data['reason']}) for uid=$leftUid — Agora still has him, tile kept');
          _placeholderUids.add(leftUid);
          emit(state.copyWith(
            callParticipants: state.callParticipants
                .map((p) => p.userId == leftUserId ? p.copyWith(wsDropped: true) : p)
                .toList(),
          ));
          break;
        }
        if (!softLeft) _explicitLeftUids.add(leftUid);
        final updatedParts = state.callParticipants
            .where((p) => p.userId != leftUserId).toList();
        final meShouldLeave = leftUserId == state.currentUserId;
        // Emit updated participants FIRST so host's callParticipants count is immediately correct
        emit(state.copyWith(
          callParticipants: updatedParts,
          isMeInCall: meShouldLeave ? false : state.isMeInCall,
          // Reset feedback so host can accept new requests
          clearCallRequest: meShouldLeave ? false : state.pendingCallRequest != null,
        ));
        if (meShouldLeave) {
          Future.microtask(() async {
            await _agora.setClientRole(false);
            await _agora.muteLocalAudio(true);   // FIX: mic off after leaving the call
            await _agora.stopVideoPreview();
          });
        }

      case 'call.accepted':
        // seat_call_fix_v1: join ONLY while my request is pending. An accept
        // that arrives after a reject / my cancel / the expiry, or without a
        // request (late or duplicate accept, old dialog on the host) used to
        // put me in the call. Now it is refused and the server is told, so
        // every phone shows the same state.
        if (!state.callRequestPending || state.isMeInCall) {
          if (!state.isMeInCall) {
            liveHealthLog('call.accepted without a pending request → ignored, call.leave sent');
            _realtime.leaveCall(state.roomId);
          }
          break;
        }
        _callRequestSentAt = null;
        emit(state.copyWith(
            isMeInCall: true, callRequestPending: false, isCameraOff: true));
        Future.microtask(() async {
          // Become broadcaster with mic ON, camera OFF
          // Camera is off by default — participant taps to turn on
          await _agora.setClientRole(true, publishCamera: false);
          await _agora.muteLocalAudio(false);    // mic ON when the call starts
          // Explicitly mute local video so Agora knows camera is off
          await _agora.muteLocalVideo(true);
        });

      case 'call.rejected':
        _callRequestSentAt = null; // seat_call_fix_v1: final — a late accept is ignored
        emit(state.copyWith(callRequestPending: false, callFeedback: 'rejected'));

      // ── seat_call_fix_v1 ──────────────────────────────────────────────────
      case '_call_request.expired':
        if (!state.callRequestPending) break;
        _callRequestSentAt = null;
        _realtime.cancelCallRequest(state.roomId);
        emit(state.copyWith(callRequestPending: false));
        _toast('Request expired', emit);

      case 'call.request_cancelled':
        // host: the requester cancelled / left → close that request
        final cancelledId = ev.data['user_id']?.toString() ?? '';
        emit(state.copyWith(
          callRequestIds: Set<String>.from(state.callRequestIds)..remove(cancelledId),
          clearCallRequest: state.pendingCallRequest?.userId == cancelledId,
        ));

      case '_call_request_host.expired':
        final expiredId = ev.data['user_id']?.toString() ?? '';
        if (!state.callRequestIds.contains(expiredId)) break;
        emit(state.copyWith(
          callRequestIds: Set<String>.from(state.callRequestIds)..remove(expiredId),
          clearCallRequest: state.pendingCallRequest?.userId == expiredId,
        ));

      case 'call.full':
        emit(state.copyWith(callRequestPending: false, callFeedback: 'full'));

      case 'agora.error':
        final errMsg = ev.data['message'] as String? ?? 'Stream connection failed';
        debugPrint('[LiveRoomBloc] agora.error: $errMsg');
    // Do NOT set streamEnded here. Agora errors are often transient
    // (network blip, background suspend). Only the server's room.ended
    // event should end the stream. Setting streamEnded on every Agora
    // error caused the host's "Stream Ended" dialog to appear on minimize,
    // leading to accidental endRoom() calls.

      case 'seat.emoji':
        final emojiSeatIdx   = ev.data['seat_index']  as int? ?? -1;
        final emojiIdx       = ev.data['emoji_index'] as int? ?? -1;
        if (emojiSeatIdx >= -1 && emojiIdx >= 0 && emojiIdx < kSeatEmojis.length) {
          final emojiChar = kSeatEmojis[emojiIdx];
          final updated   = Map<int, String>.from(state.seatEmojis);
          updated[emojiSeatIdx] = emojiChar;
          emit(state.copyWith(seatEmojis: updated));
          Future.delayed(const Duration(milliseconds: 2500), () {
            if (!isClosed) add(SeatEmojiClearEvent(emojiSeatIdx));
          });
        }

      case 'video.play':
        final playUrl = ev.data['video_url'] as String? ?? '';
        final playPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
        final playTs  = ev.data['timestamp'] as int? ?? 0;
        // Compute adjusted position for network delay (~0.5s average)
        final adjustedPos = playPos + (playTs > 0
            ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - playTs).toDouble()
            : 0);
        emit(state.copyWith(
          partyVideoUrl:      playUrl,
          videoIsPlaying:     true,
          videoPosition:      adjustedPos.clamp(0, double.infinity),
          videoSyncTimestamp: playTs,
          isScreenSharing:    true,
        ));

      case 'video.pause':
        final pausePos = (ev.data['position'] as num?)?.toDouble() ?? state.videoPosition;
        emit(state.copyWith(videoIsPlaying: false, videoPosition: pausePos));

      case 'video.seek':
        final seekPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
        emit(state.copyWith(videoPosition: seekPos));

      case 'video.stop':
        emit(state.copyWith(clearVideo: true));

      case 'screen.share':
        final sharing = ev.data['sharing'] as bool? ?? false;
        final url     = ev.data['youtube_url'] as String?;
        if (sharing && url != null && url.isNotEmpty) {
          emit(state.copyWith(isScreenSharing: true, partyVideoUrl: url));
        } else {
          emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
        }

      case 'level.up':
        final newLvl   = ev.data['new_level'] as int? ?? 0;
        final lvlUid   = ev.data['user_id']   as int? ?? 0;
        // If it's the current user, update their level
        if (lvlUid.toString() == state.currentUserId && newLvl > 0) {
          emit(state.copyWith(currentUserLevel: newLvl));
        }
        // Show level-up celebration in chat overlay
        emit(state.copyWith(levelUpEvent: LevelUpEvent(userId: lvlUid, level: newLvl)));
        Future.delayed(const Duration(seconds: 4), () {
          if (!isClosed) {
            add(RealtimeEventReceived(
                RealtimeEvent(type: '_clear_level_up', data: {})));
          }
        });

      case 'viewer.count':
        final vc = ev.data['viewer_count'] as int?;
        if (vc != null) emit(state.copyWith(viewerCount: vc));

      case 'room.bg_change':
        emit(state.copyWith(currentBgUrl: ev.data['bg_url'] as String?));

      case 'global.notify':
      // Fire to UI layer via callback — let screen handle overlay
        onGlobalNotify?.call(ev.data);

      case 'room.admin_off':
      // Admin force-stopped the stream — show special message to everyone
        emit(state.copyWith(
          streamEnded:  true,
          adminForcedOff: true,
        ));

      case 'seat.force_mute':
      // Host forced our mic mute — apply locally via Agora
        final forceMute = ev.data['mute'] as bool? ?? true;
        if (ev.data['user_id'].toString() == state.currentUserId) {
          await _agora.muteLocalAudio(forceMute);
          emit(state.copyWith(isMuted: forceMute));
        }

      case 'seat.gifts.update':
      // Update giftCoins directly on the seat model — simpler and reliable
        final giftUserId = ev.data['user_id']?.toString() ?? '';
        final giftTotal  = (ev.data['total_coins'] as num?)?.toInt() ?? 0;
        final giftSeats  = List<RoomSeat>.from(state.seats);
        final giftIdx    = giftSeats.indexWhere((s) => s.userId == giftUserId);
        if (giftIdx >= 0) {
          giftSeats[giftIdx] = giftSeats[giftIdx].copyWith(giftCoins: giftTotal);
          emit(state.copyWith(seats: giftSeats));
        }
        // Also keep seatGiftTotals updated for AudioSeatBoard prop
        final updatedGifts = Map<String, int>.from(state.seatGiftTotals);
        updatedGifts[giftUserId] = giftTotal;
        emit(state.copyWith(seatGiftTotals: updatedGifts));

      case 'room.admin.changed':
        final adminUid  = ev.data['user_id']?.toString() ?? '';
        final isGranted = ev.data['is_admin'] as bool? ?? false;
        // audio_board_v3: keep the admin SET too (the new server also sends
        // room.admin_changed with the full list right after this).
        final legacySet = Set<String>.from(state.roomAdminIds);
        isGranted ? legacySet.add(adminUid) : legacySet.remove(adminUid);
        emit(state.copyWith(
          roomAdminId: isGranted ? adminUid : (legacySet.isEmpty ? '' : legacySet.last),
          roomAdminIds: legacySet,
        ));

      case 'room.admin.status':
      // Current user was granted/revoked admin
        final granted = ev.data['is_admin'] as bool? ?? false;
        if (granted) {
          emit(state.copyWith(roomAdminId: state.currentUserId,
              roomAdminIds: {...state.roomAdminIds, state.currentUserId}));
          // Show notification
        } else if (state.roomAdminIds.contains(state.currentUserId) ||
            state.roomAdminId == state.currentUserId) {
          // audio_board_v3: revoke was ignored before
          final left = Set<String>.from(state.roomAdminIds)..remove(state.currentUserId);
          emit(state.copyWith(roomAdminIds: left,
              roomAdminId: left.isEmpty ? '' : left.last));
        }

      case 'room.auto_join':
        emit(state.copyWith(autoJoinEnabled: ev.data['enabled'] as bool? ?? false));

      case 'room.seat_count':
        final newCount = ev.data['seat_count'] as int? ?? state.seatCount;
        if (newCount > state.seatCount) {
          final expanded = List<RoomSeat>.from(state.seats);
          for (int i = state.seatCount; i < newCount; i++) {
            expanded.add(RoomSeat.empty(i));
          }
          emit(state.copyWith(seatCount: newCount, seats: expanded));
        }

      case 'host.reconnecting':
      // Host lost WS — show reconnecting indicator to audience
        if (!state.isHost) {
          emit(state.copyWith(hostReconnecting: true));
        }

      case 'host.reconnected':
      // Host reconnected — clear reconnecting indicator
        emit(state.copyWith(hostReconnecting: false));

      case 'room.ended':
      // Clear reconnecting state if stream truly ended
        if (!state.isHost) emit(state.copyWith(hostReconnecting: false));
        // If the host receives room.ended while they're in the background,
        // it's almost certainly caused by the server closing the WS after the
        // OS suspended the app. Suppress it — the host is reconnecting and
        // the room should stay alive. Viewers (isHost == false) always see it.
        if (state.isHost && _isHostInBackground) {
          debugPrint('[LiveRoomBloc] room.ended suppressed — host is in background (transient WS drop)');
          break;
        }
        // live_stability: the server closed the host's room (job) while the
        // host is still here → try to recover first instead of ending at once.
        if (state.isHost && !_leaveInProgress) {
          add(RealtimeEventReceived(RealtimeEvent(
            type: '_host.room_closed', data: {'reason': ev.data['end_reason'] ?? 'room.ended'},
          )));
          break;
        }
        // live_stability_v2: a JOB closed the room (host connection lost), not
        // the host's own End live → wait for the host instead of leaving now.
        // (The host's End live sends room.ended WITHOUT end_reason → leave.)
        if (_isJobClose(ev.data['end_reason'])) {
          _startWaitForHost(emit, 'room.ended ${ev.data['end_reason']}');
          break;
        }
        emit(state.copyWith(streamEnded: true));

      // ── live_stability ────────────────────────────────────────────────────
      case 'room.removed':
        // Sent by the server jobs to everyone when a room closes (room_id of
        // other rooms is already filtered out above).
        if (ev.data['room_id'] != state.roomId || state.streamEnded) break;
        if (state.isHost) {
          if (!_isHostInBackground && !_leaveInProgress) {
            add(RealtimeEventReceived(RealtimeEvent(
              type: '_host.room_closed', data: {'reason': 'room.removed'},
            )));
          }
        } else {
          // live_stability_v2: only the jobs send room.removed → wait for host.
          _startWaitForHost(emit, 'room.removed');
        }

      case 'room.reopened':
        liveHealthLog('room reopened by server');
        if (!state.isHost && state.waitingForHost) {
          // live_stability_v2: the SAME live continues → back into the room.
          _waitHostTimer?.cancel();
          _waitHostTimer = null;
          liveHealthLog('viewer: host is back → re-join and re-sync');
          _realtime.joinRoom(state.roomId);
          _postConnectSync?.cancel();
          _postConnectSync = Timer(LiveConstants.syncAfterConnect, () {
            if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_post_connect.sync', data: {})));
          });
        }
        emit(state.copyWith(hostReconnecting: false, liveRecovering: false, waitingForHost: false));

      case 'connected':
        _joinAckSeen = false; // reconnect_chat_fix
        if (_roomJoinSent && !_leaveInProgress) {
          // RealtimeService already re-sent room.join (→ room.state replaces the
          // participant list). live_stability_v2: ONE room.sync a moment later
          // (after the join reached the server) with the chat gap request —
          // sending it at once made the server answer in_room=false and the
          // app joined a second time.
          liveHealthLog('socket back → re-sync room ${state.roomId} in ${LiveConstants.syncAfterConnect.inMilliseconds} ms');
          _postConnectSync?.cancel();
          _postConnectSync = Timer(LiveConstants.syncAfterConnect, () {
            if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_post_connect.sync', data: {})));
          });
          // reconnect_chat_fix: "Reconnecting..." stays until the server
          // confirms the re-join (room.join_ack / room.state), and host.away /
          // host.back go out after that (before, they reached the server
          // before the join and were dropped) — see _onJoinConfirmed.
        }

      // ── reconnect_chat_fix ────────────────────────────────────────────────
      case 'room.join_ack':
        if (ev.data['room_id'] != state.roomId) break;
        _onJoinConfirmed(ev.data, 'room.join_ack', emit);

      case 'chat.ack':
        final ackId = ev.data['client_msg_id']?.toString() ?? '';
        final pend  = _pendingChats[ackId];
        if (pend == null) break;
        if (ev.data['ok'] == true) {
          _pendingChats.remove(ackId);
          final mid = ev.data['msg_id'];
          if (mid is int && mid > 0) _rememberChatId(mid); // gap fill never repeats it
          _setChatStatus(ackId, null, emit);
        } else if (ev.data['code'] == 'not_in_room') {
          liveHealthLog('chat: server says not in room → re-join, then resend');
          pend.needsResend = true;
          _realtime.joinRoom(state.roomId);
        } else {
          pend.resent = true; // silenced / too fast: final, no resend
          _setChatStatus(ackId, 'failed', emit);
        }

      case '_chat.ack_timeout':
        final toId = ev.data['id']?.toString() ?? '';
        final p = _pendingChats[toId];
        if (p == null || p.sentAt != ev.data['at']) break;
        liveHealthLog('chat: no ack in ${LiveConstants.chatAckTimeout.inSeconds} s → not sent');
        _setChatStatus(toId, 'failed', emit);

      case 'call.request_ack':
        if (!state.callRequestPending) break;
        if (ev.data['ok'] == true) {
          _callAckReceived = true;
          emit(state.copyWith(callRequestSending: false));
          if (ev.data['delivered'] == false) {
            // Kept pending on the server; the host gets it when he is back.
            _toast('Host is reconnecting, please try again', emit);
          } else {
            _toast('Request sent', emit);
          }
        } else if (ev.data['code'] == 'not_in_room') {
          liveHealthLog('call request: server says not in room → re-join, then retry');
          _callResendAfterJoin = true;
          _realtime.joinRoom(state.roomId);
        }

      case '_call_request.ack_check':
        if (!state.callRequestPending || _callAckReceived ||
            _callRequestSentAt != ev.data['at']) break;
        if (!_callRetried) {
          _callRetried = true;
          liveHealthLog('call request: no ack in ${LiveConstants.callRequestAckTimeout.inSeconds} s → retry once');
          _realtime.sendCallRequest(state.roomId, state.currentUserId);
          _scheduleCallAckCheck();
        } else {
          liveHealthLog('call request: still no ack → give up');
          _callRequestSentAt = null;
          _realtime.cancelCallRequest(state.roomId);
          emit(state.copyWith(callRequestPending: false, callRequestSending: false));
          _toast('Host is reconnecting, please try again', emit);
        }

      // ── live_stability_v2 ─────────────────────────────────────────────────
      case '_post_connect.sync':
        _postConnectSync = null;
        if (!_roomJoinSent || _leaveInProgress || state.roomId.isEmpty) break;
        _realtime.sendRoomSync(state.roomId,
            sinceMsgId: _chatBaselineSet ? _lastChatMsgId : null);

      case '_wait_host.timeout':
        _waitHostTimer = null;
        if (!state.waitingForHost || state.streamEnded) break;
        liveHealthLog('viewer: host did not come back → leaving');
        emit(state.copyWith(waitingForHost: false, streamEnded: true));

      case 'host.away':
        if (!state.isHost && !state.hostAway) {
          liveHealthLog('host is away (background)');
          emit(state.copyWith(hostAway: true));
        }

      case 'host.back':
        if (!state.isHost && state.hostAway) {
          liveHealthLog('host is back');
          emit(state.copyWith(hostAway: false));
        }

      case 'call.rejoin_refused':
        _leaveCallLocally('server refused the call re-join', emit);

      case '_guest.missing_check':
        if (!state.isMeInCall || _guestInServerList || state.streamEnded) break;
        if (!_guestReannounced) {
          _guestReannounced = true;
          liveHealthLog('guest: not in the server call list → re-announce');
          _realtime.joinRoom(state.roomId); // carries in_call=true
          _guestMissingTimer ??= Timer(LiveConstants.guestMissingLeave, () {
            _guestMissingTimer = null;
            if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_guest.missing_check', data: {})));
          });
        } else {
          _leaveCallLocally('still not in the server call list', emit);
        }

      case '_app.lifecycle':
        final life = ev.data['state'] as String? ?? '';
        liveHealthLog('lifecycle → $life (host=${state.isHost} inCall=${state.isMeInCall})');
        if (life == 'paused') {
          _appPaused = true;
          if (state.isHost && _roomJoinSent && !state.streamEnded) {
            _realtime.send({'type': 'host.away', 'room_id': state.roomId, 'reason': 'background'});
            _awaySent = true;
          }
        } else if (life == 'resumed') {
          _appPaused = false;
          if (state.isHost && _awaySent) {
            _realtime.send({'type': 'host.back', 'room_id': state.roomId});
            _awaySent = false;
          }
          // Mic / camera back to the user's choice after a call or another app.
          Future<void>.delayed(const Duration(milliseconds: 800), () {
            if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_media.reapply', data: {'why': 'resume'})));
          });
        }

      case '_media.reapply':
        await _reapplyMedia(ev.data['why'] as String? ?? 'request');

      case '_media.step':
        _mediaRecoveryTimer = null;
        if (!_shouldPublish || state.streamEnded || _localMediaOk) {
          _mediaRecoveryStep = 0;
          break;
        }
        final step = _mediaRecoveryStep++;
        liveHealthLog('media recovery step ${step + 1}');
        if (step == 0) {
          await _reapplyMedia('recovery step 1');
        } else if (step == 1) {
          await _reapplyMedia('recovery step 2', rePublish: !state.isHost);
        } else if (_micInterrupted) {
          // A phone / WhatsApp call still holds the mic: a channel re-join
          // cannot help and would blink the stream for viewers. Resume and
          // the "mic back" event re-apply it.
          liveHealthLog('mic still interrupted by a call → no re-join, waiting');
        } else {
          await _rejoinRtc('media capture did not recover', emit);
        }
        if (_mediaRecoveryStep < LiveConstants.mediaRecoverySteps.length && !isClosed) {
          _mediaRecoveryTimer = Timer(LiveConstants.mediaRecoverySteps[_mediaRecoveryStep], () {
            if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_media.step', data: {})));
          });
        } else {
          _mediaRecoveryStep = 0;
        }

      case '_agora.audio':
        final aState  = ev.data['state'] as LocalAudioStreamState?;
        final aReason = ev.data['reason'] as LocalAudioStreamReason?;
        if (aState == LocalAudioStreamState.localAudioStreamStateRecording ||
            aState == LocalAudioStreamState.localAudioStreamStateEncoding) {
          if (_micInterrupted) {
            liveHealthLog('mic is back after the interruption (call ended)');
            _micInterrupted = false;
            await _reapplyMedia('call ended'); // the user's mute choice again
            if (!state.amServerMuted) await _music?.resumeAfterInterruption(); // audio_board_v3
          }
          break; // capture is fine
        }
        _micInterrupted = aReason == LocalAudioStreamReason.localAudioStreamReasonInterrupted;
        // audio_board_v3: a call holds the mic → pause the music, resume after
        if (_micInterrupted) await _music?.pauseForInterruption();
        final audioBroken = aState == LocalAudioStreamState.localAudioStreamStateFailed ||
            (aState == LocalAudioStreamState.localAudioStreamStateStopped &&
                aReason != null && aReason != LocalAudioStreamReason.localAudioStreamReasonOk);
        if (audioBroken && _shouldPublish && _wantMicOn && state.agoraJoined) {
          _startMediaRecovery('mic ${aState?.name} ${aReason?.name}');
        }

      case '_agora.video':
        final vState = ev.data['state'] as LocalVideoStreamState?;
        if (vState == LocalVideoStreamState.localVideoStreamStateFailed &&
            _wantCameraOn && state.agoraJoined) {
          _startMediaRecovery('camera failed');
        }

      case '_agora.rejoined':
        liveHealthLog('agora rejoined after network loss → re-apply media');
        if (state.rtcReconnecting) emit(state.copyWith(rtcReconnecting: false));
        await _reapplyMedia('agora rejoined');

      case '_agora.token':
        await _renewRtcToken(ev.data['will_expire'] == true, emit);

      case '_agora.conn':
        final cState  = ev.data['state'] as ConnectionStateType?;
        final cReason = ev.data['reason'] as ConnectionChangedReasonType?;
        liveHealthLog('agora connection ${cState?.name} (${cReason?.name})');
        if (!state.agoraJoined || state.streamEnded) break;
        if (cState == ConnectionStateType.connectionStateConnected) {
          _rtcBadTimer?.cancel();
          _rtcBadTimer = null;
          _rtcRejoinCount = 0;
          if (state.rtcReconnecting) emit(state.copyWith(rtcReconnecting: false));
        } else if (cState == ConnectionStateType.connectionStateReconnecting ||
            cState == ConnectionStateType.connectionStateConnecting) {
          if (!state.rtcReconnecting) emit(state.copyWith(rtcReconnecting: true));
          // Agora retries by itself; if it is still not back in time, re-join.
          _rtcBadTimer ??= Timer(LiveConstants.rtcBadRejoin, () {
            _rtcBadTimer = null;
            if (!isClosed) add(RealtimeEventReceived(const RealtimeEvent(type: '_rtc.bad_check', data: {'why': 'rtc reconnecting too long'})));
          });
        } else if (cState == ConnectionStateType.connectionStateFailed) {
          if (cReason == ConnectionChangedReasonType.connectionChangedBannedByServer) break;
          await _rejoinRtc('agora failed (${cReason?.name})', emit);
        }

      case '_rtc.bad_check':
        _rtcBadTimer = null;
        if (state.streamEnded || _leaveInProgress || !state.agoraJoined) break;
        if (_agora.connectionState != ConnectionStateType.connectionStateConnected) {
          await _rejoinRtc(ev.data['why'] as String? ?? 'rtc bad', emit);
        }

      case 'disconnected':
        if (_roomJoinSent && !_leaveInProgress && !state.wsReconnecting) {
          liveHealthLog('socket lost in room ${state.roomId} → reconnecting');
          emit(state.copyWith(wsReconnecting: true));
        }

      case '_sync.tick':
        if (!_roomJoinSent || _leaveInProgress || state.roomId.isEmpty) break;
        if (_realtime.isConnected) {
          _realtime.sendRoomSync(state.roomId);
        } else if (!state.wsReconnecting) {
          emit(state.copyWith(wsReconnecting: true));
        }

      case 'room.sync':
        if (ev.data['room_id'] != state.roomId) break;
        // reconnect_chat_fix: only an answer that says "you are in the room"
        // clears "Reconnecting..." (throttled answers carry in_room too).
        if (state.wsReconnecting && ev.data['in_room'] != false) {
          emit(state.copyWith(wsReconnecting: false));
        }
        if (state.isHost && ev.data['call_requests'] is List) {
          _mergeHostCallRequests(ev.data['call_requests'] as List);
        }
        final syncStatus = ev.data['status'] as String? ?? 'live';
        if (syncStatus != 'live') {
          liveHealthLog('room.sync says room is $syncStatus');
          if (state.isHost) {
            if (!_isHostInBackground && !_leaveInProgress) {
              add(RealtimeEventReceived(RealtimeEvent(
                type: '_host.room_closed', data: {'reason': ev.data['end_reason'] ?? 'sync'},
              )));
            }
          } else if (state.waitingForHost) {
            // live_stability_v2: already waiting for the host — keep waiting.
          } else if (_isJobClose(ev.data['end_reason'])) {
            _startWaitForHost(emit, 'room.sync ${ev.data['end_reason']}');
          } else if (!state.streamEnded) {
            emit(state.copyWith(hostReconnecting: false, streamEnded: true));
          }
          break;
        }
        if (ev.data['in_room'] == false && _roomJoinSent) {
          liveHealthLog('room.sync: this socket is not in the room on the server → re-join');
          _realtime.joinRoom(state.roomId);
        }
        // live_stability_v2: throttled answer (new server) carries no state.
        if (ev.data['throttled'] == true) break;
        // audio_board_v3: admins, mutes, auto join, music, requests
        if (ev.data.containsKey('admins')) await _applyAudioBoardFields(ev.data, emit);
        if (state.waitingForHost) {
          // The room is live again (reopen event lost) → stop waiting.
          _waitHostTimer?.cancel();
          _waitHostTimer = null;
          emit(state.copyWith(waitingForHost: false));
        }
        final syncAway = ev.data['host_away'];
        if (!state.isHost && syncAway is bool && syncAway != state.hostAway) {
          emit(state.copyWith(hostAway: syncAway));
        }
        final missed = ev.data['missed_chat'] as List?;
        if (missed != null) _appendMissedChat(missed, emit);
        final syncRaw = ev.data['call_participants'] as List?;
        if (syncRaw != null) _checkGuestInList(syncRaw);
        if (syncRaw != null && state.roomType == RoomType.video) {
          final merged = _mergePlaceholders(_participantsFromServer(syncRaw));
          // Only emit when something really changed → no tile flicker.
          if (!listEquals(merged, state.callParticipants)) {
            liveHealthLog('room.sync fixed call participants (${state.callParticipants.length} → ${merged.length})');
            emit(state.copyWith(callParticipants: merged));
          }
        }

      case '_placeholder.identity':
        final pUid = ev.data['uid'] as int? ?? 0;
        final id   = _identityCache[pUid];
        if (id == null || !_placeholderUids.contains(pUid)) break;
        emit(state.copyWith(
          callParticipants: state.callParticipants.map((p) => p.uid == pUid
              ? CallParticipant(
                  uid: p.uid, userId: p.userId,
                  username: id['name'] ?? p.username,
                  avatarUrl: id['avatar'] ?? p.avatarUrl,
                  frameUrl: id['frame'] ?? p.frameUrl,
                  isMuted: p.isMuted, isCameraOff: p.isCameraOff, wsDropped: p.wsDropped)
              : p).toList(),
        ));

      case '_host.room_closed':
        // The server says the host's room is closed, but the host did not end
        // it. Ask the server again with a heartbeat (it reopens a job-closed
        // room when the host is back in time). Never keep streaming into a
        // closed room: if it cannot be recovered, end cleanly.
        if (!state.isHost || _leaveInProgress || _recoveringLive || state.streamEnded) break;
        _recoveringLive = true;
        liveHealthLog('room closed by server (${ev.data['reason']}) → trying to recover');
        emit(state.copyWith(liveRecovering: true));
        var recovered = false;
        for (var attempt = 0; attempt < 3 && !recovered && !isClosed && !_leaveInProgress; attempt++) {
          try {
            final hb = await _roomApi.heartbeat(state.roomId);
            recovered = hb['room_status'] == 'live';
          } catch (_) {}
          if (!recovered) await Future<void>.delayed(const Duration(seconds: 3));
        }
        _recoveringLive = false;
        if (isClosed || _leaveInProgress) break;
        if (recovered) {
          liveHealthLog('live recovered — same room reopened');
          _realtime.joinRoom(state.roomId); // back into the WS room (Agora never stopped)
          emit(state.copyWith(liveRecovering: false));
        } else {
          liveHealthLog('live could not be recovered → closing the live screen');
          _serverClosedUnrecovered = true; // live_stability_v2 → endRoom(no_extend)
          emit(state.copyWith(liveRecovering: false, streamEnded: true));
        }

      case 'mod.kicked':
        // audio_board_v3: clear message (old servers send none)
        emit(state.copyWith(
          isBanned: true,
          banInfo:  BanInfo(reason: ev.data['message'] as String? ?? 'You were removed from this room.'),
        ));

      case 'banned':
        emit(state.copyWith(
          isBanned: true,
          banInfo:  BanInfo.fromJson(ev.data),
        ));

      case 'room.state':
      // Ignore if this event is for a different room (happens during fast swipes)
        final eventRoomId = ev.data['room_id'] as String?;
        if (eventRoomId != null &&
            state.roomId.isNotEmpty &&
            eventRoomId != state.roomId) {
          debugPrint('[LiveRoomBloc] Ignoring room.state for wrong room: $eventRoomId != ${state.roomId}');
          break;
        }
        _onJoinConfirmed(ev.data, 'room.state', emit); // reconnect_chat_fix
        if (state.isHost && ev.data['call_requests'] is List) {
          _mergeHostCallRequests(ev.data['call_requests'] as List);
        }
        final vc      = ev.data['viewer_count'] as int?;
        final rawChat = ev.data['recent_chat']  as List?;
        // live_stability_v2: first room.state of this visit → newest chat id
        // is the starting point (no history for a fresh joiner); later
        // room.state (re-join) must NOT move it, or the gap would be skipped.
        final stateLastMsg = ev.data['last_msg_id'];
        if (!_chatBaselineSet && stateLastMsg is int) {
          _chatBaselineSet = true;
          if (stateLastMsg > _lastChatMsgId) _lastChatMsgId = stateLastMsg;
        }
        final stateAway = ev.data['host_away'];
        if (!state.isHost && stateAway is bool && stateAway != state.hostAway) {
          emit(state.copyWith(hostAway: stateAway));
        }

        // seats can arrive as Map (old WS format: {index: jsonString})
        // OR as Map of parsed objects (new WS format: {index: {user_id:...}})
        // Normalise to Map regardless
        final seatsRaw = ev.data['seats'];
        Map? rawSeats;
        if (seatsRaw is Map) {
          rawSeats = seatsRaw;
        } else if (seatsRaw is List) {
          // Convert list to index-keyed map
          rawSeats = { for (var i = 0; i < seatsRaw.length; i++) '$i': seatsRaw[i] };
        }

        List<RoomSeat> updatedSeats = List<RoomSeat>.from(state.seats);

        // Always apply seat data from room.state — late joiners must see all occupants.
        // Previously this stored seats as 'pending' when state.seats was empty,
        // which meant co-hosts/call participants were invisible to new joiners.
        if (rawSeats != null && rawSeats.isNotEmpty) {
          updatedSeats = _applySeatsData(updatedSeats, rawSeats);
          _pendingSeatData = null; // clear any pending — room.state is authoritative
        }

        final history = (rawChat ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ChatMessage.fromJson)
            .toList();

        final rawCallParticipants = ev.data['call_participants'] as List?;
        List<CallParticipant> callParticipants = state.callParticipants;
        // if (rawCallParticipants != null && rawCallParticipants.isNotEmpty) {
        if (rawCallParticipants != null) {
          // live_stability: same mapping as before, plus keep Agora-only
          // placeholders the server does not list (yet). Applied as a full
          // replace, so a re-join after reconnect never duplicates tiles.
          callParticipants = _mergePlaceholders(_participantsFromServer(rawCallParticipants));
          liveHealthLog('room.state applied (${callParticipants.length} call participants)');
          _checkGuestInList(rawCallParticipants); // live_stability_v2

          // If getRoom hasn't completed yet (state.currentUserId empty),
          // cache for later so they aren't lost when getRoom emits
          if (state.currentUserId.isEmpty) {
            _pendingCallParticipants = callParticipants;
          }
        }

        final bgUrl       = ev.data['current_bg_url'] as String?;
        final screenShare = ev.data['screen_share'] as Map<String, dynamic>?;
        final ssUrl = screenShare?['youtube_url'] as String?;
        if (screenShare != null && screenShare['sharing'] == true
            && ssUrl != null && ssUrl.isNotEmpty) {
          emit(state.copyWith(isScreenSharing: true, partyVideoUrl: ssUrl));
        }

        // Late joiner video sync
        final videoState = ev.data['video_state'] as Map<String, dynamic>?;
        if (videoState != null && videoState['video_url'] != null) {
          final vsUrl  = videoState['video_url'] as String;
          final vsPos  = (videoState['position'] as num?)?.toDouble() ?? 0;
          final vsTs   = videoState['timestamp'] as int? ?? 0;
          final vsPlay = videoState['is_playing'] as bool? ?? false;
          // Adjust for time elapsed since server recorded position
          final elapsed   = vsTs > 0
              ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - vsTs).toDouble()
              : 0.0;
          final syncedPos = vsPlay ? (vsPos + elapsed) : vsPos;
          emit(state.copyWith(
            partyVideoUrl:   vsUrl,
            videoIsPlaying:  vsPlay,
            videoPosition:   syncedPos.clamp(0, double.infinity),
            isScreenSharing: true,
          ));
        }
        // Apply seat_count from room.state (late joiners get current count)
        final newSeatCount = (ev.data['seat_count'] as num?)?.toInt() ?? state.seatCount;
        final newAutoJoin  = ev.data['auto_join'] as bool? ?? state.autoJoinEnabled;

        // Expand seats list if seat count increased since we initialized
        if (newSeatCount > updatedSeats.length) {
          for (int i = updatedSeats.length; i < newSeatCount; i++) {
            updatedSeats.add(RoomSeat.empty(i));
          }
        }

        final hostFrameUrl   = ev.data['host_frame_url'] as String?;
        final roomAdminId    = ev.data['room_admin_id']?.toString();
        // seat_gift_totals: safely handle Map or List (PHP encodes empty array as [])
        final _rawGifts = ev.data['seat_gift_totals'];
        final seatGiftTotals = (_rawGifts is Map)
            ? Map<String, int>.from(
            _rawGifts.map((k, v) => MapEntry(k.toString(), (v as num).toInt())))
            : <String, int>{};

        // Apply seatGiftTotals to seat.giftCoins for late joiners
        if (seatGiftTotals.isNotEmpty) {
          updatedSeats = updatedSeats.map((seat) {
            if (seat.userId == null) return seat;
            final coins = seatGiftTotals[seat.userId!];
            if (coins == null || coins == 0) return seat;
            return seat.copyWith(giftCoins: coins);
          }).toList();
        }

        emit(state.copyWith(
          viewerCount:      vc ?? state.viewerCount,
          seats:            updatedSeats,
          seatCount:        newSeatCount,
          autoJoinEnabled:  newAutoJoin,
          chatMessages:     history.isNotEmpty ? history : state.chatMessages,
          callParticipants: callParticipants,
          currentBgUrl:     bgUrl ?? state.currentBgUrl,
          hostFrameUrl:     hostFrameUrl ?? state.hostFrameUrl,
          seatGiftTotals:   seatGiftTotals.isNotEmpty ? seatGiftTotals : state.seatGiftTotals,
        ));
        // audio_board_v3: admins (was parsed and dropped: late joiners never
        // saw the admin), my role, mutes, requests, music, settings
        if (roomAdminId != null || ev.data.containsKey('admins')) {
          await _applyAudioBoardFields(ev.data, emit);
        }
    }
  }

  void showPkRunningMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('PK battle in progress. Please wait.')),
    );
  }

  List<RoomSeat> _applySeatsData(List<RoomSeat> seats, Map rawSeats) {
    final updated = List<RoomSeat>.from(seats);
    for (final entry in rawSeats.entries) {
      final seatIndex = int.tryParse(entry.key.toString());
      if (seatIndex == null) continue;
      // Extend list if room.state has more seats than current list
      while (updated.length <= seatIndex) {
        updated.add(RoomSeat.empty(updated.length));
      }
      final raw = entry.value;
      Map<String, dynamic> seatData;
      if (raw is String) {
        try {
          seatData = Map<String, dynamic>.from(json.decode(raw) as Map);
        } catch (_) { continue; }
      } else if (raw is Map) {
        seatData = Map<String, dynamic>.from(raw);
      } else {
        continue;
      }
      final userId   = seatData['user_id']?.toString();
      final agoraUid = seatData['agora_uid'] as int?
          ?? int.tryParse(userId ?? '');
      final frameUrl = seatData['frame_url'] as String?;
      updated[seatIndex] = updated[seatIndex].copyWith(
        userId:    userId,
        username:  seatData['username']  as String?,
        avatarUrl: seatData['avatar']    as String?,
        frameUrl:  frameUrl,
        isLocked:  seatData['is_locked'] as bool? ?? false,
        agoraUid:  agoraUid,
      );
    }
    return updated;
  }

  void _onKickFromRoom(KickFromRoomEvent e, Emitter<LiveRoomState> emit) =>
      _realtime.kickFromRoom(state.roomId, e.userId);

  void _onBanFromRoom(BanFromRoomEvent e, Emitter<LiveRoomState> emit) =>
      _realtime.banFromRoom(state.roomId, e.userId);

  void _onLockSeat(LockSeatEvent e, Emitter<LiveRoomState> emit) =>
      _realtime.lockSeat(state.roomId, e.seatIndex, e.lock);

  void _onDeboardSeat(DeboardSeatEvent e, Emitter<LiveRoomState> emit) =>
      _realtime.deboardSeat(state.roomId, e.seatIndex);

  void _onSendChat(SendChatEvent e, Emitter<LiveRoomState> emit) {
    // Guard: only send if roomId matches current state (prevents wrong-room sends during swipe)
    if (e.roomId != state.roomId) return;
    // reconnect_chat_fix: an id per message → server dedupe + chat.ack.
    final cmid = 'c${state.currentUserId}_${DateTime.now().microsecondsSinceEpoch}';
    final sentNow = _realtime.sendChat(e.roomId, e.message, clientMsgId: cmid);
    final trackAck = _serverChatAck;
    if (trackAck) {
      final p = _PendingChat(e.message, DateTime.now());
      _pendingChats[cmid] = p;
      if (!sentNow) p.needsResend = true; // socket down → resend after re-join
      _scheduleChatAckTimeout(cmid, p);
    }
    // Resolve the current user's frame for the local echo so it matches
    // everywhere else in the room. The host is NEVER inside state.seats
    // (host occupies the separate top slot, not one of the numbered
    // seats), so we must check state.hostFrameUrl first — falling back
    // to state.seats only for co-hosts sitting in a regular seat.
    // FIX: viewers who are not on a seat (every video-room viewer) got NO
    // frame on their own comment. Fall back to the user's own profile frame.
    final seatFrame = state.seats
        .where((s) => s.userId == state.currentUserId)
        .firstOrNull
        ?.frameUrl;
    String? nonEmpty(String? v) => (v != null && v.isNotEmpty) ? v : null;
    final myFrame = state.isHost
        ? (nonEmpty(state.hostFrameUrl) ?? nonEmpty(state.currentUserFrame))
        : (nonEmpty(seatFrame) ?? nonEmpty(state.currentUserFrame));
    final echo = ChatMessage(
      id:        trackAck ? cmid : 'local_${DateTime.now().millisecondsSinceEpoch}',
      userId:    state.currentUserId,
      username:  state.currentUsername.isNotEmpty ? state.currentUsername : 'You',
      avatarUrl: state.currentUserAvatar,
      frameUrl:  myFrame,
      text:      e.message,
      userLevel: state.currentUserLevel,
      createdAt: DateTime.now(),
      sendStatus: trackAck ? 'pending' : null, // reconnect_chat_fix
    );
    final msgs = List<ChatMessage>.from(state.chatMessages)..add(echo);
    if (msgs.length > 200) msgs.removeAt(0);
    emit(state.copyWith(chatMessages: msgs));
  }

  // ── reconnect_chat_fix helpers ───────────────────────────────────────────

  void _scheduleChatAckTimeout(String cmid, _PendingChat p) {
    final at = DateTime.now();
    p.sentAt = at;
    Future.delayed(LiveConstants.chatAckTimeout, () {
      if (!isClosed) {
        add(RealtimeEventReceived(RealtimeEvent(
            type: '_chat.ack_timeout', data: {'id': cmid, 'at': at})));
      }
    });
  }

  void _setChatStatus(String cmid, String? status, Emitter<LiveRoomState> emit) {
    var changed = false;
    final list = state.chatMessages.map((m) {
      if (m.id != cmid || m.sendStatus == status) return m;
      changed = true;
      return m.withSendStatus(status);
    }).toList();
    if (changed) emit(state.copyWith(chatMessages: list));
  }

  void _scheduleCallAckCheck() {
    final at = _callRequestSentAt;
    Future.delayed(LiveConstants.callRequestAckTimeout, () {
      if (!isClosed) {
        add(RealtimeEventReceived(RealtimeEvent(
            type: '_call_request.ack_check', data: {'at': at})));
      }
    });
  }

  /// The server answered my (re-)join: clear "Reconnecting...", tell the
  /// host state again, resend unconfirmed chat once, retry a call request.
  void _onJoinConfirmed(Map<String, dynamic> data, String how, Emitter<LiveRoomState> emit) {
    if (data['chat_ack'] == true) _serverChatAck = true;
    if (data['call_ack'] == true) _serverCallAck = true;
    if (!_roomJoinSent || _leaveInProgress) return;
    if (state.wsReconnecting) {
      liveHealthLog('re-join confirmed ($how) → Reconnecting label off');
      emit(state.copyWith(wsReconnecting: false));
    }
    // Host: re-assert away / back on the confirmed socket, once per join
    // (new server: on room.join_ack; old server: on room.state).
    final reassert = how == 'room.join_ack' || !_joinAckSeen;
    if (how == 'room.join_ack') _joinAckSeen = true;
    if (state.isHost && reassert) {
      if (_appPaused) {
        _realtime.send({'type': 'host.away', 'room_id': state.roomId, 'reason': 'background'});
        _awaySent = true;
      } else if (_awaySent) {
        _realtime.send({'type': 'host.back', 'room_id': state.roomId});
        _awaySent = false;
      }
    }
    // Chat: unconfirmed messages of the last 60 s → resend ONCE (same id,
    // the server drops a copy it already has).
    final now = DateTime.now();
    _pendingChats.removeWhere((_, p) => now.difference(p.createdAt) > LiveConstants.chatResendWindow);
    _pendingChats.forEach((cmid, p) {
      if (p.resent) return;
      p.resent = true;
      p.needsResend = false;
      liveHealthLog('chat: resend unconfirmed message after re-join');
      _realtime.sendChat(state.roomId, p.text, clientMsgId: cmid);
      _setChatStatus(cmid, 'pending', emit);
      _scheduleChatAckTimeout(cmid, p);
    });
    // Call request refused with not_in_room → send it again now.
    if (_callResendAfterJoin && state.callRequestPending) {
      _callResendAfterJoin = false;
      liveHealthLog('call request: re-sent after re-join');
      _realtime.sendCallRequest(state.roomId, state.currentUserId);
    }
  }

  /// Host: pending call requests from room.state / room.sync — one per user.
  void _mergeHostCallRequests(List raw) {
    for (final r in raw.whereType<Map>()) {
      final uid = r['user_id']?.toString() ?? '';
      if (uid.isEmpty || state.callRequestIds.contains(uid)) continue;
      add(RealtimeEventReceived(RealtimeEvent(
          type: 'call.request', data: Map<String, dynamic>.from(r)..['room_id'] = state.roomId)));
    }
  }

  void _onSendGift(SendGiftEvent e, Emitter<LiveRoomState> emit) {
    // Guard: only send if roomId matches current state
    debugPrint('[Gift] send: room=${e.roomId} stateRoom=${state.roomId} '
        'gift=${e.giftId} target=${e.targetUserId} qty=${e.quantity}');
    if (e.roomId != state.roomId) {
      debugPrint('[Gift] send BLOCKED: roomId mismatch');
      return;
    }
    _realtime.sendGift(e.roomId, e.giftId, e.targetUserId, e.quantity);
  }

  void _onSeatTap(SeatTapEvent e, Emitter<LiveRoomState> emit) {
    if (e.seatIndex >= state.seats.length) return;
    final seat = state.seats[e.seatIndex];
    if (seat.isLocked) return;
    if (state.isHost) return;
    if (seat.userId == state.currentUserId) {
      _realtime.leaveSeat(state.roomId, e.seatIndex);
      _micOffAfterSeat();
    } else if (seat.userId == null) {
      if (state.seats.any((s) => s.userId == state.currentUserId)) return;
      // audio_board_v3: tapping again while waiting cancels the request
      if (state.seatRequestPending) {
        add(CancelSeatRequestEvent());
        _toast('Seat request cancelled', emit);
        return;
      }
      if (_seatTapAt != null &&
          DateTime.now().difference(_seatTapAt!) < LiveConstants.seatTapAnswerTimeout) {
        return; // already waiting for the server's answer
      }
      // board_join_fix: ONE event for every tap — seat.auto_take. EVERY
      // server version decides from its OWN Auto Join value: ON → seats me
      // now (seat.accepted / seat.response), OFF → turns it into a normal
      // request for the host (and admins). No local decision from a flag the
      // app may have missed (that left users on "Waiting for host").
      liveHealthLog('seat tap → seat.auto_take seat=${e.seatIndex} (server decides)');
      _realtime.sendSeatAutoTake(state.roomId, e.seatIndex);
      final tapAt = DateTime.now();
      _seatTapAt = tapAt;
      if (!_serverAnswersSeatTap && !state.autoJoinEnabled) {
        // older server: it never says "queued" → show the waiting state now
        // (as before), with the 60 s expiry
        _startSeatWaiting(emit);
      } else {
        // new server: wait for its answer (seat.accepted / request_queued /
        // rejected); never stay stuck
        Future.delayed(LiveConstants.seatTapAnswerTimeout, () {
          if (!isClosed && _seatTapAt == tapAt) {
            add(RealtimeEventReceived(const RealtimeEvent(type: '_seat_tap.timeout', data: {})));
          }
        });
      }
    }
  }

  /// board_join_fix: the request is QUEUED for the host → waiting state (60 s).
  void _startSeatWaiting(Emitter<LiveRoomState> emit) {
    _seatTapAt = null;
    emit(state.copyWith(seatRequestPending: true));
    _toast('Seat request sent. Tap an empty seat again to cancel.', emit);
    final sentAt = DateTime.now();
    _seatRequestSentAt = sentAt;
    Future.delayed(LiveConstants.seatRequestTtl, () {
      if (!isClosed && state.seatRequestPending && _seatRequestSentAt == sentAt) {
        add(RealtimeEventReceived(const RealtimeEvent(
            type: 'seat.response', data: {'accepted': false, 'reason': 'Your seat request expired'})));
      }
    });
  }

  void _onSeatApprove(SeatRequestApproveEvent e, Emitter<LiveRoomState> emit) {
    _realtime.respondSeat(state.roomId, e.userId, e.accepted, e.seatIndex);
    emit(state.copyWith(clearSeatRequest: true));
  }

  void _onGiftDone(GiftAnimationDoneEvent e, Emitter<LiveRoomState> emit) =>
      emit(state.copyWith(clearGift: true));

  void _onSendSeatEmoji(SendSeatEmojiEvent e, Emitter<LiveRoomState> emit) {
    // Find current user's seat index
    int mySeatIndex = -1;
    if (state.isHost) {
      mySeatIndex = -1; // host uses seat index -1 (special host position)
    } else {
      for (var i = 0; i < state.seats.length; i++) {
        if (state.seats[i].userId == state.currentUserId) {
          mySeatIndex = i;
          break;
        }
      }
    }
    if (mySeatIndex == -1 && !state.isHost) return; // not on a seat

    // Show emoji locally immediately — server broadcasts index to others
    if (e.emojiIndex >= 0 && e.emojiIndex < kSeatEmojis.length) {
      final emojiChar = kSeatEmojis[e.emojiIndex];
      final updated   = Map<int, String>.from(state.seatEmojis);
      updated[mySeatIndex] = emojiChar;
      emit(state.copyWith(seatEmojis: updated));
      Future.delayed(const Duration(milliseconds: 2500), () {
        if (!isClosed) add(SeatEmojiClearEvent(mySeatIndex));
      });
    }

    _realtime.sendSeatEmoji(state.roomId, e.emojiIndex);
  }

  Future<void> _onPlayVideo(PlayPartyVideoEvent e, Emitter<LiveRoomState> emit) async {
    try {
      // Deduct play cost
      final newBalance = await _videoApi.recordPlay(e.videoId);
      emit(state.copyWith(userCoinBalance: newBalance));
    } catch (_) {
      // If deduction fails still try to play — server validates
    }
    emit(state.copyWith(
      partyVideoUrl:   e.videoUrl,
      videoIsPlaying:  true,
      videoPosition:   0,
      isScreenSharing: true,
    ));
    _realtime.sendVideoPlay(state.roomId, e.videoUrl, 0);
  }

  void _onPauseVideo(PausePartyVideoEvent e, Emitter<LiveRoomState> emit) {
    emit(state.copyWith(videoIsPlaying: false));
    _realtime.sendVideoPause(state.roomId, state.videoPosition);
  }

  void _onResumeVideo(ResumePartyVideoEvent e, Emitter<LiveRoomState> emit) {
    emit(state.copyWith(videoIsPlaying: true));
    _realtime.sendVideoPlay(state.roomId, state.partyVideoUrl ?? '', state.videoPosition);
  }

  void _onSeekVideo(SeekPartyVideoEvent e, Emitter<LiveRoomState> emit) {
    emit(state.copyWith(videoPosition: e.position));
    _realtime.sendVideoSeek(state.roomId, e.position);
  }

  void _onStopVideo(StopPartyVideoEvent e, Emitter<LiveRoomState> emit) {
    emit(state.copyWith(clearVideo: true));
    _realtime.sendVideoStop(state.roomId);
  }

  Future<void> _onToggleScreenShare(ToggleScreenShareEvent e, Emitter<LiveRoomState> emit) async {
    if (!state.isScreenSharing) {
      // Just set state and broadcast URL — everyone loads WebView locally
      emit(state.copyWith(isScreenSharing: true));
      _realtime.sendScreenShare(state.roomId, true, state.partyVideoUrl);
    } else {
      emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
      _realtime.sendScreenShare(state.roomId, false, null);
    }
  }

  Future<void> _onToggleMute(ToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
    final muted = !state.isMuted;
    // audio_board_v3: muted by the host/admin → the user cannot unmute
    if (!muted && state.amServerMuted) {
      _toast(state.serverMuted[state.currentUserId] == 'admin'
          ? 'You were muted by an admin' : 'You were muted by the host', emit);
      return;
    }
    await _agora.muteLocalAudio(muted);
    emit(state.copyWith(isMuted: muted));
  }

  Future<void> _onToggleCamera(ToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
    final off = !state.isCameraOff;
    await _agora.muteLocalVideo(off);
    emit(state.copyWith(isCameraOff: off));
  }

  Future<void> _onSwitchCamera(SwitchCameraEvent e, Emitter<LiveRoomState> emit) async =>
      await _agora.switchCamera();

  void _updateSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
    final idx = data['seat_index'] as int?;
    if (idx == null || idx >= state.seats.length) return;
    final seats = List<RoomSeat>.from(state.seats);
    final userId = data['user_id']?.toString();
    // agora_uid can come as int or be derived from user_id
    final agoraUid = data['agora_uid'] as int?
        ?? int.tryParse(userId ?? '');
    seats[idx] = seats[idx].copyWith(
      userId:    userId,
      username:  data['username']  as String?,
      avatarUrl: data['avatar']    as String?,
      frameUrl:  data['frame_url'] as String?,
      agoraUid:  agoraUid,
    );
    emit(state.copyWith(seats: seats));
  }

  void _clearSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
    final idx = data['seat_index'] as int?;
    if (idx == null || idx >= state.seats.length) return;
    final seats = List<RoomSeat>.from(state.seats);

    // FIX: when MY seat is freed by the server (cleanup, reconnect, kicked by
    // another path) the app kept broadcasting → others still heard my mic.
    final wasMine = !state.isHost && seats[idx].userId == state.currentUserId;

    seats[idx] = RoomSeat.empty(idx);
    emit(state.copyWith(seats: seats));

    if (wasMine) {
      _micOffAfterSeat();
    }
  }

  RoomType _parseType(String type) => switch (type) {
    'audio'       => RoomType.audio,
    'audio_board' => RoomType.audioBoard,
    _             => RoomType.video,
  };

  void _onRequestCall(RequestCallJoinEvent e, Emitter<LiveRoomState> emit) {
    // Let server be the source of truth for call capacity.
    // We only block locally if we KNOW it's full from server state.
    // Server will respond with call.full if over limit.
    if (state.callParticipants.length >= 3) {
      emit(state.copyWith(callFeedback: 'full'));
      return;
    }
    // board_join_fix: the ONLY place a call request is sent — the user tapped "Join Call"
    liveHealthLog('call request sent (user tapped Join Call)');
    final sentNow = _realtime.sendCallRequest(state.roomId, state.currentUserId);
    // reconnect_chat_fix: new server → "Sending…" until call.request_ack;
    // no ack in 5 s → retry once (socket down → re-sent after the re-join).
    _callAckReceived     = false;
    _callRetried         = false;
    _callResendAfterJoin = !sentNow;
    emit(state.copyWith(callRequestPending: true, callRequestSending: _serverCallAck));
    // seat_call_fix_v1: the request expires (server: 60 s) — no join after that
    final sentAt = DateTime.now();
    _callRequestSentAt = sentAt;
    if (_serverCallAck) _scheduleCallAckCheck();
    Future.delayed(LiveConstants.callRequestTtl, () {
      if (!isClosed && state.callRequestPending && _callRequestSentAt == sentAt) {
        add(RealtimeEventReceived(const RealtimeEvent(type: '_call_request.expired', data: {})));
      }
    });
  }

  void _onRespondCall(RespondCallRequestEvent e, Emitter<LiveRoomState> emit) {
    _realtime.respondCallRequest(state.roomId, e.userId, e.accepted);
    emit(state.copyWith(
      clearCallRequest: true,
      // seat_call_fix_v1: this request is decided → its dialog closes
      callRequestIds: Set<String>.from(state.callRequestIds)..remove(e.userId),
    ));
  }

  Future<void> _onLeaveCall(LeaveCallEvent e, Emitter<LiveRoomState> emit) async {
    _realtime.leaveCall(state.roomId);
    await _agora.setClientRole(false);
    await _agora.stopVideoPreview();
    emit(state.copyWith(isMeInCall: false));
  }

  void _onKickFromCall(KickFromCallEvent e, Emitter<LiveRoomState> emit) =>
      _realtime.kickFromCall(state.roomId, e.userId);

  Future<void> _onCallToggleCamera(CallToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
    final off = !state.isCameraOff;
    await _agora.muteLocalVideo(off);
    emit(state.copyWith(isCameraOff: off));
  }

  Future<void> _onCallToggleMute(CallToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
    final muted = !state.isMuted;
    if (!muted && state.amServerMuted) return; // audio_board_v3
    await _agora.muteLocalAudio(muted);
    emit(state.copyWith(isMuted: muted));
  }

  void _onStartPk(StartPkSearchEvent e, Emitter<LiveRoomState> emit) {}

  void _onStartRandomPk(StartRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
    emit(state.copyWith(isRandomPkEnabled: true));
    _realtime.sendRandomPkToggle(state.roomId, true, state.roomType.name);
  }

  void _onStopRandomPk(StopRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
    emit(state.copyWith(isRandomPkEnabled: false));
    _realtime.sendRandomPkToggle(state.roomId, false, state.roomType.name);
  }

  void setMusicState(String? trackName, bool playing) {
    emit(state.copyWith(
      currentMusicTrack: trackName,
      isMusicPlaying:    playing,
      clearMusic:        trackName == null,
    ));
  }

  void dismissPkInvite(Emitter<LiveRoomState>? emit) {}

  Future<void> _onFollowHost(FollowHostEvent e, Emitter<LiveRoomState> emit) async {
    final wasFollowing = state.isFollowingHost;
    emit(state.copyWith(isFollowingHost: !wasFollowing));
    try {
      final hostId = state.hostUid?.toString() ?? '';
      if (hostId.isEmpty) return;
      if (wasFollowing) {
        await _roomApi.unfollowUser(hostId);
      } else {
        await _roomApi.followUser(hostId);
      }
    } catch (_) {
      emit(state.copyWith(isFollowingHost: wasFollowing));
    }
  }

  // ── Feature 1: Mute all audio locally ──────────────────────────────────────
  // Uses Agora's local audio subscription — no WS, no server call
  Future<void> _onToggleLocalAudioMute(
      ToggleLocalAudioMuteEvent e,
      Emitter<LiveRoomState> emit,
      ) async {
    final mute = !state.isLocallyMuted;
    await _agora.muteAllRemoteAudio(mute);
    emit(state.copyWith(isLocallyMuted: mute));
  }

  // ── Feature 2: Mute specific co-host (host only) ────────────────────────────
  // Global WS broadcast — affects the actual co-host's mic
  Future<void> _onMuteCoHost(
      MuteCoHostEvent e,
      Emitter<LiveRoomState> emit,
      ) async {
    _realtime.send({
      'type':    'seat.mute_request',
      'room_id': state.roomId,
      'user_id': e.userId,
      'mute':    e.mute,
    });
  }

  // ── Feature 3: Toggle auto seat join ────────────────────────────────────────
  void _onToggleAutoJoin(
      ToggleAutoJoinEvent e,
      Emitter<LiveRoomState> emit,
      ) {
    final enabled = !state.autoJoinEnabled;
    emit(state.copyWith(autoJoinEnabled: enabled));
    _realtime.send({
      'type':       'room.auto_join',
      'room_id':    state.roomId,
      'enabled':    enabled,
    });
  }

  // ── Feature 4: Increase seat count ──────────────────────────────────────────
  // Only increase is allowed — once set can't go down
  Future<void> _onIncreaseSeatCount(
      IncreaseSeatCountEvent e,
      Emitter<LiveRoomState> emit,
      ) async {
    final newCount = e.targetCount;
    // Only increase allowed, clamped to valid options
    if (newCount <= state.seatCount || newCount > 16) return;

    // Expand seats list immediately for instant UI update (host side)
    final expanded = List<RoomSeat>.from(state.seats);
    for (int i = state.seatCount; i < newCount; i++) {
      expanded.add(RoomSeat.empty(i));
    }
    emit(state.copyWith(seatCount: newCount, seats: expanded));

    // Broadcast to all in room via WS
    _realtime.send({
      'type':       'room.seat_count',
      'room_id':    state.roomId,
      'seat_count': newCount,
    });
  }

  void _onAssignRoomAdmin(AssignRoomAdminEvent e, Emitter<LiveRoomState> emit) {
    _realtime.send({
      'type':    'room.assign_admin',
      'room_id': state.roomId,
      'user_id': e.userId,
      'grant':   e.grant,
    });
    // audio_board_v3: no optimistic update any more — the server answers with
    // room.admin.changed (old and new server) and may refuse (admin limit),
    // which left a wrong "Admin" badge before.
  }

  Future<void> close() async {
    _heartbeatTimer?.cancel();
    _viewerCountTimer?.cancel();
    _joinWatchdog?.cancel();
    _eventSub?.cancel();
    // live_stability_v2: no timer may outlive the bloc (sync timer was missing
    // here), and the isolate must stop heartbeating for a room nobody shows.
    _syncTimer?.cancel();
    _stopV2Timers();
    if (state.isHost) LiveForegroundService.clearHostHeartbeat();
    if (_ownsRejoinFlag) _realtime.rejoinInCall = false; // board_join_fix: never another bloc's flag
    _ownsRejoinFlag = false;
    // audio_board_v3: release the music player (its stop also ends the mix)
    final m = _music;
    _music = null;
    if (m != null) {
      if (m.playing) await m.stop();
      m.dispose();
    }
    // Full engine release only on bloc close (app exiting or user logout)
    // Normal room transitions use dispose() which only leaves the channel
    // await _agora.release();
    return super.close();
  }
}
// // import 'dart:convert';
// // import 'dart:async';
// // import 'package:dexo_live/core/api/api_client.dart';
// // import 'package:dexo_live/core/di/injection.dart';
// // import 'package:flutter/material.dart';
// // import 'package:flutter_bloc/flutter_bloc.dart';
// //
// // import '../../../core/api/gift_api.dart';
// // import '../../../core/api/room_api.dart';
// // import '../../../core/models/ban_info.dart';
// // import '../../../core/models/chat_message.dart';
// // import '../../../core/models/gift.dart';
// // import '../../../core/models/gift_animation.dart';
// // import '../../../core/models/pk_session.dart';
// // import '../../../core/models/realtime_event.dart';
// // import '../../../core/models/room_seat.dart';
// // import 'package:dio/dio.dart';
// // import '../../../core/services/agora_service.dart';
// // import '../../../core/services/beauty_service.dart';
// // import '../../../core/services/realtime_service.dart';
// // import '../widgets/audio_seat_board.dart' show kSeatEmojis;
// // import '../../party_video/party_video_api.dart';
// //
// // part 'live_room_event.dart';
// // part 'live_room_state.dart';
// //
// // class LiveRoomBloc extends Bloc<LiveRoomEvent, LiveRoomState> {
// //   final RealtimeService _realtime;
// //   final RoomApi         _roomApi;
// //   final GiftApi         _giftApi;
// //   final AgoraService    _agora;
// //
// //   final BeautyService  _beauty    = BeautyService();
// //   final PartyVideoApi  _videoApi  = PartyVideoApi(client: getIt<ApiClient>());
// //
// //   AgoraService    get agora    => _agora;
// //   BeautyService   get beauty   => _beauty;
// //   RealtimeService get realtime => _realtime;
// //
// //   StreamSubscription<RealtimeEvent>? _eventSub;
// //   Map<String, dynamic>?               _pendingSeatData;
// //   List<CallParticipant>                _pendingCallParticipants = [];
// //   Timer? _heartbeatTimer;
// //   Timer? _viewerCountTimer;
// //   bool   _roomJoinSent  = false;
// //   bool   _joinCancelled = false; // set true when LeaveRoomEvent fires mid-join
// //   bool   _isHostInBackground = false;
// //   void Function(Map<String, dynamic>)? onGlobalNotify; // true while host has minimised the app
// //   String? _previousRoomId;
// //   CancelToken _cancelToken = CancelToken(); // cancelled on leave to free connection pool      // room we were in before this join (for deferred WS leave)
// //
// //   LiveRoomBloc({
// //     required RealtimeService realtime,
// //     required RoomApi         roomApi,
// //     required GiftApi         giftApi,
// //     required AgoraService    agora,
// //   })  : _realtime = realtime,
// //         _roomApi  = roomApi,
// //         _giftApi  = giftApi,
// //         _agora    = agora,
// //         super(const LiveRoomState()) {
// //     on<JoinRoomEvent>(_onJoin);
// //     on<LeaveRoomEvent>(_onLeave);
// //     on<SetHostBackgroundEvent>((e, _) => _isHostInBackground = e.isInBackground);
// //     on<VerifyRoomStillLiveEvent>(_onVerifyRoom);
// //     on<AgoraJoinedEvent>(_onAgoraJoined);
// //     on<AgoraRemoteUserJoinedEvent>(_onRemoteJoined);
// //     on<AgoraRemoteUserLeftEvent>(_onRemoteLeft);
// //     on<AgoraRemoteVideoMutedEvent>(_onRemoteVideoMuted);
// //     on<RealtimeEventReceived>(_onRealtime);
// //     on<SendChatEvent>(_onSendChat);
// //     on<SendGiftEvent>(_onSendGift);
// //     on<SeatTapEvent>(_onSeatTap);
// //     on<SeatRequestApproveEvent>(_onSeatApprove);
// //     on<GiftAnimationDoneEvent>(_onGiftDone);
// //     on<KickFromRoomEvent>(_onKickFromRoom);
// //     on<BanFromRoomEvent>(_onBanFromRoom);
// //     on<LockSeatEvent>(_onLockSeat);
// //     on<DeboardSeatEvent>(_onDeboardSeat);
// //     on<ToggleMuteEvent>(_onToggleMute);
// //     on<ToggleLocalAudioMuteEvent>(_onToggleLocalAudioMute);
// //     on<MuteCoHostEvent>(_onMuteCoHost);
// //     on<ToggleAutoJoinEvent>(_onToggleAutoJoin);
// //     on<IncreaseSeatCountEvent>(_onIncreaseSeatCount);
// //     on<AssignRoomAdminEvent>(_onAssignRoomAdmin);
// //     on<OpenBeautyPanelEvent>((_,__) {});
// //     on<RequestCallJoinEvent>(_onRequestCall);
// //     on<RespondCallRequestEvent>(_onRespondCall);
// //     on<LeaveCallEvent>(_onLeaveCall);
// //     on<KickFromCallEvent>(_onKickFromCall);
// //     on<CallToggleCameraEvent>(_onCallToggleCamera);
// //     on<CallToggleMuteEvent>(_onCallToggleMute);
// //     on<StartPkSearchEvent>(_onStartPk);
// //     on<StartRandomPkSearchEvent>(_onStartRandomPk);
// //     on<StopRandomPkSearchEvent>(_onStopRandomPk);
// //     on<PkEngineReadyEvent>((_, emit) => emit(state.copyWith(pkEngineReady: true)));
// //     on<DismissPkInviteEvent>((_, emit) => emit(state.copyWith(clearPkInvite: true)));
// //     on<RespondPkInviteEvent>((e, emit) {
// //       _realtime.respondPk(e.pkSessionId, e.accepted);
// //       emit(state.copyWith(clearRandomPkInvite: true));
// //     });
// //     on<FollowHostEvent>(_onFollowHost);
// //     on<ToggleCameraEvent>(_onToggleCamera);
// //     on<SwitchCameraEvent>(_onSwitchCamera);
// //     on<SendSeatEmojiEvent>(_onSendSeatEmoji);
// //     on<SeatEmojiClearEvent>((e, emit) {
// //       final updated = Map<int, String>.from(state.seatEmojis)..remove(e.seatIndex);
// //       emit(state.copyWith(seatEmojis: updated));
// //     });
// //     on<ToggleChatVisibilityEvent>((_, emit) =>
// //         emit(state.copyWith(chatVisible: !state.chatVisible)));
// //     on<ToggleScreenShareEvent>(_onToggleScreenShare);
// //     on<PlayPartyVideoEvent>(_onPlayVideo);
// //     on<PausePartyVideoEvent>(_onPauseVideo);
// //     on<ResumePartyVideoEvent>(_onResumeVideo);
// //     on<SeekPartyVideoEvent>(_onSeekVideo);
// //     on<StopPartyVideoEvent>(_onStopVideo);
// //     on<VideoPositionUpdateEvent>((e, emit) =>
// //         emit(state.copyWith(videoPosition: e.position)));
// //     on<SetYoutubeUrlEvent>((e, emit) => emit(state.copyWith(partyVideoUrl: e.url)));
// //     on<UpdateVideoBoxOffsetEvent>((e, emit) =>
// //         emit(state.copyWith(videoBoxOffset: e.offset)));
// //   }
// //
// //   // ── Join ──────────────────────────────────────────────────────────────────
// //
// //   Future<void> _onJoin(JoinRoomEvent e, Emitter<LiveRoomState> emit) async {
// //     // Reset cancellation flag and create fresh cancel token for this join
// //     _joinCancelled = false;
// //     _cancelToken   = CancelToken();
// //
// //     emit(state.copyWith(
// //       isLoading:           true,
// //       roomId:              e.roomId,
// //       isHost:              e.isHost,
// //       // Apply password immediately so it shows as soon as room opens
// //       roomPassword:        e.roomPassword,
// //       isPasswordProtected: e.roomPassword != null,
// //     ));
// //
// //     _eventSub?.cancel();
// //     _roomJoinSent = false;
// //     _eventSub = _realtime.events.listen((ev) {
// //       add(RealtimeEventReceived(ev));
// //       // NOTE: previously this re-sent `room.join` on every 'connected' event
// //       // (including WS reconnects after a network blip), which made the
// //       // server re-broadcast `user.joined` to everyone else each time —
// //       // causing the "X joined" chat message to repeat. The join-on-connect
// //       // flow below (after Agora joins) already sends the join exactly once
// //       // and sets `_roomJoinSent`, so no resend is needed here on reconnect.
// //     });
// //
// //     // Store previous room — WS leave/join happens AFTER Agora joins
// //     // This prevents leaving the old WS room before the user is fully on the new one
// //     _previousRoomId = state.roomId.isNotEmpty ? state.roomId : null;
// //     // Do NOT send room.join yet — deferred until after Agora joins successfully
// //
// //     Future.microtask(() async {
// //       try {
// //         final viewers = await _roomApi.getRoomViewers(e.roomId);
// //         if (!isClosed) {
// //           add(RealtimeEventReceived(RealtimeEvent(
// //             type: 'viewers.loaded',
// //             data: {'viewers': viewers},
// //           )));
// //         }
// //       } catch (_) {}
// //     });
// //
// //     if (e.isHost) {
// //       _roomApi.heartbeat(e.roomId);
// //       _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
// //         _roomApi.heartbeat(e.roomId);
// //       });
// //     }
// //
// //     _viewerCountTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
// //       try {
// //         final count = await _roomApi.getViewerCount(e.roomId);
// //         if (!isClosed) emit(state.copyWith(viewerCount: count));
// //       } catch (_) {}
// //     });
// //
// //     try {
// //       final roomData = await _roomApi.getRoom(e.roomId, cancelToken: _cancelToken);
// //
// //       // Check if user swiped away while we were fetching
// //       if (_joinCancelled || isClosed) return;
// //
// //       // Use cached gifts if already loaded — gifts never change per session
// //       final gifts = state.availableGifts.isNotEmpty
// //           ? state.availableGifts
// //           : await _giftApi.getGifts();
// //
// //       if (_joinCancelled || isClosed) return;
// //       final roomJson    = roomData['room'] as Map<String, dynamic>;
// //       final isProtected = roomJson['is_password_protected'] as bool? ?? false;
// //       final roomPwd     = roomData['room_password'] as String?;
// //       final type        = _parseType(roomJson['type'] as String? ?? 'video');
// //       final seats    = List.generate(
// //         roomJson['seat_count'] as int? ?? 16,
// //         RoomSeat.empty,
// //       );
// //
// //       final token   = e.agoraToken ?? roomData['agora_token'] as String?;
// //       final channel = e.channelId  ?? roomJson['agora_channel_id'] as String?;
// //       final uid     = int.tryParse(roomData['current_user_id'].toString()) ?? 0;
// //       final hostUid = (roomJson['host'] as Map<String, dynamic>?)?['id'] as int?;
// //
// //       // Build initial seats: prefer room.state data (already applied to state.seats)
// //       // over the empty seats from getRoom(). room.state always has occupant data;
// //       // getRoom() only returns seat_count with empty seats.
// //       List<RoomSeat> initialSeats;
// //       if (state.seats.any((s) => s.userId != null)) {
// //         // room.state already applied occupant data — keep it, just extend if needed
// //         initialSeats = List<RoomSeat>.from(state.seats);
// //         final neededCount = roomJson['seat_count'] as int? ?? 16;
// //         while (initialSeats.length < neededCount) {
// //           initialSeats.add(RoomSeat.empty(initialSeats.length));
// //         }
// //       } else if (_pendingSeatData != null) {
// //         // room.state arrived but wasn't applied yet — apply now
// //         initialSeats = _applySeatsData(seats, _pendingSeatData!);
// //       } else {
// //         // No seat data from room.state yet — start empty, room.state will fill it
// //         initialSeats = seats;
// //       }
// //       _pendingSeatData = null;
// //
// //       // Prefer call participants already in state (from room.state) over pending list.
// //       // This prevents video room participants from disappearing after getRoom() completes.
// //       final initialCallParticipants = state.callParticipants.isNotEmpty
// //           ? state.callParticipants        // room.state already applied — keep it
// //           : _pendingCallParticipants.isNotEmpty
// //               ? _pendingCallParticipants  // pending from room.state — apply now
// //               : const <CallParticipant>[];
// //       _pendingCallParticipants = [];
// //
// //       emit(state.copyWith(
// //         isLoading:           false,
// //         roomType:            type,
// //         host:                roomJson['host'] as Map<String, dynamic>?,
// //         channelId:           channel,
// //         agoraToken:          token,
// //         hostUid:             hostUid,
// //         availableGifts:      gifts,
// //         seats:               initialSeats,
// //         currentUserId:       roomData['current_user_id'].toString(),
// //         isFollowingHost:     roomData['is_following'] as bool? ?? false,
// //         currentBgUrl: (roomData['current_bg_url'] as String?) ?? state.currentBgUrl,
// //         currentUsername:     roomData['current_username']  as String? ?? '',
// //         currentUserAvatar:   roomData['current_user_avatar'] as String?,
// //         currentUserLevel:    roomData['current_user_level']    as int? ?? state.currentUserLevel,
// //         userCoinBalance:     roomData['user_coin_balance']     as int? ?? 0,
// //         hostDiamondBalance:  roomData['host_diamond_balance']  as int? ?? 0,
// //         viewerCount:         state.viewerCount > 0
// //             ? state.viewerCount
// //             : (roomData['viewer_count'] as int? ?? 0),
// //         callParticipants:    initialCallParticipants,
// //         isPasswordProtected: isProtected,
// //         roomPassword:        roomPwd,
// //       ));
// //
// //       // FIX 3: Joiner sees their own join message locally.
// //       // Server broadcasts user.joined to everyone EXCEPT the joining user,
// //       // so the joiner never receives it — add it locally here.
// //       if (!e.isHost) {
// //         final selfJoin = ChatMessage.system(
// //           userId:     roomData['current_user_id'].toString(),
// //           username:   roomData['current_username'] as String? ?? '',
// //           avatarUrl:  roomData['current_user_avatar'] as String?,
// //           systemType: 'joined',
// //         );
// //         final chats = List<ChatMessage>.from(state.chatMessages)..add(selfJoin);
// //         emit(state.copyWith(chatMessages: chats));
// //       }
// //
// //       final isVideo = type == RoomType.video;
// //       await _agora.initialize(isVideo: isVideo);
// //
// //       _agora.onJoinedChannel    = () => add(AgoraJoinedEvent());
// //       _agora.onUserJoined       = (u) => add(AgoraRemoteUserJoinedEvent(u));
// //       _agora.onUserOffline      = (u) => add(AgoraRemoteUserLeftEvent(u));
// //       _agora.onRemoteVideoMuted = (uid, muted) => add(AgoraRemoteVideoMutedEvent(uid, muted));
// //       _agora.onError            = (msg) {
// //         debugPrint('[LiveRoomBloc] Agora error: $msg');
// //         if (!isClosed) {
// //           add(RealtimeEventReceived(RealtimeEvent(
// //             type: 'agora.error',
// //             data: {'message': msg},
// //           )));
// //         }
// //       };
// //       _agora.onUserSpeaking = (uid) {
// //         // Check if host is speaking
// //         if (uid == state.hostUid) {
// //           emit(state.copyWith(isHostSpeaking: true));
// //           Future.delayed(const Duration(milliseconds: 800), () {
// //             if (!isClosed) emit(state.copyWith(isHostSpeaking: false));
// //           });
// //           return;
// //         }
// //         // Check seat participants
// //         final seats = List<RoomSeat>.from(state.seats);
// //         for (var i = 0; i < seats.length; i++) {
// //           final seat = seats[i];
// //           if (seat.agoraUid == null) continue;
// //           if (seat.agoraUid == uid) {
// //             if (seat.isMuted) return;
// //             seats[i] = seat.copyWith(isSpeaking: true);
// //             emit(state.copyWith(seats: seats));
// //             Future.delayed(const Duration(milliseconds: 600), () {
// //               if (!isClosed) {
// //                 final resetSeats  = List<RoomSeat>.from(state.seats);
// //                 final currentSeat = resetSeats[i];
// //                 if (currentSeat.agoraUid == uid) {
// //                   resetSeats[i] = currentSeat.copyWith(isSpeaking: false);
// //                   emit(state.copyWith(seats: resetSeats));
// //                 }
// //               }
// //             });
// //             break;
// //           }
// //         }
// //       };
// //
// //       if (token != null && channel != null) {
// //         // Final cancellation check before Agora join
// //         if (_joinCancelled || isClosed) return;
// //         debugPrint('[LiveRoomBloc] 🔑 Token: ${token.length > 8 ? "${token.substring(0, 8)}…" : "***"}'); // never log full token
// //         debugPrint('[LiveRoomBloc] 📡 Channel: $channel');
// //         debugPrint('[LiveRoomBloc] 👤 UID: $uid  isHost: ${e.isHost}');
// //         await _agora.joinChannel(
// //           token:     token,
// //           channelId: channel,
// //           uid:       uid,
// //           isHost:    e.isHost,
// //         );
// //
// //         // ── Agora joined — NOW switch WS rooms ──────────────────────────────
// //         // User is fully on the new stream. Leave old WS room and join new one.
// //         if (!_joinCancelled && !isClosed) {
// //           // Leave old room first
// //           if (_previousRoomId != null && _previousRoomId != e.roomId) {
// //             _realtime.leaveRoom(_previousRoomId!);
// //             debugPrint('[LiveRoomBloc] WS left old room: $_previousRoomId');
// //           }
// //           _previousRoomId = null;
// //
// //           // Join new room
// //           if (_realtime.isConnected) {
// //             _realtime.joinRoom(e.roomId);
// //             _roomJoinSent = true;
// //             debugPrint('[LiveRoomBloc] WS joined new room: ${e.roomId}');
// //           } else {
// //             _realtime.events
// //                 .where((ev) => ev.type == 'connected')
// //                 .first
// //                 .timeout(const Duration(seconds: 8),
// //                     onTimeout: () => RealtimeEvent.error('WS timeout'))
// //                 .then((_) {
// //               if (!_joinCancelled && !isClosed) {
// //                 _realtime.joinRoom(e.roomId);
// //                 _roomJoinSent = true;
// //               }
// //             });
// //           }
// //         }
// //       } else {
// //         debugPrint('[LiveRoomBloc] ❌ Cannot join — token=${token == null ? "null" : "***"} channel=$channel');
// //       }
// //     } catch (err) {
// //       // Ignore cancellation — user swiped away intentionally
// //       if (err is DioException && err.type == DioExceptionType.cancel) return;
// //
// //       final msg = err.toString().toLowerCase();
// //       if (msg.contains('ended') || msg.contains('404') ||
// //           msg.contains('not found') || msg.contains('has ended')) {
// //         emit(state.copyWith(isLoading: false, streamEnded: true));
// //       } else {
// //         emit(state.copyWith(isLoading: false));
// //       }
// //     }
// //   }
// //
// //   // ── Leave ─────────────────────────────────────────────────────────────────
// //
// //   Future<void> _onLeave(LeaveRoomEvent e, Emitter<LiveRoomState> emit) async {
// //     // Cancel any in-progress join immediately — frees Dio connection pool
// //     _joinCancelled = true;
// //     _cancelToken.cancel('room_left');
// //
// //     _heartbeatTimer?.cancel();
// //     _heartbeatTimer = null;
// //     _viewerCountTimer?.cancel();
// //     _viewerCountTimer = null;
// //
// //     // Cancel event subscription IMMEDIATELY — critical for feed mode.
// //     // The 200ms delay was causing old bloc to still receive WS events
// //     // while the new room's bloc was already joining. This caused gifts/chat
// //     // to route to the wrong room on the server.
// //     _eventSub?.cancel();
// //     _eventSub = null;
// //
// //     if (state.isHost) {
// //       // Step 1: Broadcast stream.end to all audience FIRST — before disconnecting
// //       // This ensures audience gets the signal before WS closes
// //       if (_roomJoinSent) {
// //         _realtime.sendStreamEnd(e.roomId);
// //         await Future.delayed(const Duration(milliseconds: 300));
// //       }
// //
// //       // Step 2: Call REST to mark room ended and get reward
// //       try {
// //         final result = await _roomApi.endRoom(e.roomId);
// //         final reward = result['diamond_reward'] as int? ?? 0;
// //         if (reward > 0) emit(state.copyWith(diamondReward: reward));
// //       } catch (_) {}
// //     }
// //
// //     // If user was in a call, send call.leave BEFORE room.leave
// //     // so other participants' tiles disappear immediately
// //     if (state.isMeInCall && _roomJoinSent) {
// //       _realtime.leaveCall(e.roomId);
// //       debugPrint('[LiveRoomBloc] call.leave sent before room.leave');
// //       await Future.delayed(const Duration(milliseconds: 100));
// //     }
// //
// //     // Send WS leave only if we successfully joined WS
// //     if (_roomJoinSent) {
// //       _realtime.leaveRoom(e.roomId);
// //       debugPrint('[LiveRoomBloc] WS leave sent for \${e.roomId}');
// //     }
// //     _roomJoinSent  = false;
// //     _previousRoomId = null;
// //
// //     await _agora.dispose();
// //   }
// //
// //   // ── Verify room still live after background resume ────────────────────────
// //
// //   Future<void> _onVerifyRoom(VerifyRoomStillLiveEvent e, Emitter<LiveRoomState> emit) async {
// //     try {
// //       final room = await _roomApi.getRoom(e.roomId);
// //       final status = room['status'] as String? ?? 'live';
// //       if (status == 'ended') {
// //         debugPrint('[LiveRoomBloc] Room confirmed ended by server — showing dialog');
// //         emit(state.copyWith(streamEnded: true));
// //       } else {
// //         debugPrint('[LiveRoomBloc] Room still live after resume ✓');
// //       }
// //     } on DioException catch (err) {
// //       // Only treat 404 (room not found) as stream ended
// //       // Transient network errors (connection timeout, etc.) are NOT treated
// //       // as stream ended — this was causing hosts to see "stream ended" after
// //       // accepting call requests if the network hiccuped briefly
// //       if (err.response?.statusCode == 404) {
// //         debugPrint('[LiveRoomBloc] Room 404 — confirming stream ended');
// //         emit(state.copyWith(streamEnded: true));
// //       } else {
// //         debugPrint('[LiveRoomBloc] Room verify failed transiently ($err) — ignoring, room still live');
// //         // Do not set streamEnded — transient error, room is still live
// //       }
// //     } catch (err) {
// //       // Unknown error — log and ignore, don't end stream
// //       debugPrint('[LiveRoomBloc] Room verify unknown error ($err) — ignoring');
// //     } finally {
// //       _isHostInBackground = false;
// //     }
// //   }
// //
// //   // ── Agora callbacks ───────────────────────────────────────────────────────
// //
// //   void _onAgoraJoined(AgoraJoinedEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(agoraJoined: true));
// //   }
// //
// //   void _onRemoteJoined(AgoraRemoteUserJoinedEvent e, Emitter<LiveRoomState> emit) {
// //     // Screen share for audio board is now WebView-based (no Agora video track)
// //     // So we don't set screenShareUid here anymore
// //     if (state.roomType == RoomType.video) {
// //       if (e.uid == state.hostUid) {
// //         emit(state.copyWith(remoteHostUid: e.uid, remoteHostCameraOff: false));
// //       }
// //       // Note: camera state is updated via _onRemoteVideoMuted when Agora
// //       // reports whether the remote user is publishing video or not.
// //       // We do NOT set isCameraOff here — let Agora tell us the actual state.
// //     } else {
// //       final uids = List<int>.from(state.remoteAudioUids)..add(e.uid);
// //       emit(state.copyWith(remoteAudioUids: uids));
// //     }
// //   }
// //
// //   void _onRemoteLeft(AgoraRemoteUserLeftEvent e, Emitter<LiveRoomState> emit) {
// //     if (state.screenShareUid == e.uid) {
// //       emit(state.copyWith(clearScreenShare: true));
// //       return;
// //     }
// //     if (state.remoteHostUid == e.uid) {
// //       emit(state.copyWith(remoteHostUid: null));
// //     }
// //     final uids = List<int>.from(state.remoteAudioUids)..remove(e.uid);
// //     emit(state.copyWith(remoteAudioUids: uids));
// //   }
// //
// //   void _onRemoteVideoMuted(AgoraRemoteVideoMutedEvent e, Emitter<LiveRoomState> emit) {
// //     if (e.uid == state.remoteHostUid || e.uid == state.hostUid) {
// //       emit(state.copyWith(remoteHostCameraOff: e.isMuted));
// //       return;
// //     }
// //     // Update call participant camera state based on Agora's report
// //     // This is the source of truth — fires for ALL remote users including
// //     // those already publishing when a new viewer joins
// //     final participants = state.callParticipants.map((p) {
// //       if (p.uid == e.uid) return p.copyWith(isCameraOff: e.isMuted);
// //       return p;
// //     }).toList();
// //     if (participants.toString() != state.callParticipants.toString()) {
// //       emit(state.copyWith(callParticipants: participants));
// //     }
// //   }
// //
// //   Future<void> _onRealtime(RealtimeEventReceived e, Emitter<LiveRoomState> emit) async {
// //     final ev = e.event;
// //     // Global filter: drop any broadcast event that includes a room_id
// //     // that doesn't match our current room (catches cross-room leakage during transitions)
// //     final evRoomId = ev.data['room_id'] as String?;
// //     if (evRoomId != null && state.roomId.isNotEmpty && evRoomId != state.roomId) {
// //       debugPrint('[LiveRoomBloc] Dropped ${ev.type} from wrong room $evRoomId');
// //       return;
// //     }
// //
// //     switch (ev.type) {
// //       case 'chat.message':
// //         // room_id filter already applied above
// //         final incoming = ChatMessage.fromJson(ev.data);
// //         final existing = List<ChatMessage>.from(state.chatMessages);
// //         existing.add(incoming);
// //         if (existing.length > 200) existing.removeAt(0);
// //         emit(state.copyWith(chatMessages: existing));
// //
// //       case 'balance.update':
// //         final newCoins = ev.data['coin_balance'] as int?;
// //         if (newCoins != null) emit(state.copyWith(userCoinBalance: newCoins));
// //
// //       case 'diamond.update':
// //         final diamonds = ev.data['diamond_balance'] as int?;
// //         if (diamonds != null) emit(state.copyWith(hostDiamondBalance: diamonds));
// //
// //       case 'gift.error':
// //         emit(state.copyWith(
// //           giftError: ev.data['message'] as String? ?? 'Not enough coins.',
// //         ));
// //         Future.delayed(const Duration(seconds: 3), () {
// //           if (!isClosed) add(RealtimeEventReceived(
// //               RealtimeEvent(type: '_clear_gift_error', data: {})));
// //         });
// //
// //       case '_clear_gift_error':
// //         emit(state.copyWith(clearGiftError: true));
// //
// //       case 'gift.animation':
// //         final animation    = GiftAnimation.fromJson(ev.data);
// //         final targetUserId = ev.data['target_user_id']?.toString();
// //         final coins        = (ev.data['coins'] ?? 0) as int;
// //         final seats        = List<RoomSeat>.from(state.seats);
// //
// //         if (targetUserId != null) {
// //           for (var i = 0; i < seats.length; i++) {
// //             if (seats[i].userId == targetUserId) {
// //               seats[i] = seats[i].copyWith(giftCoins: seats[i].giftCoins + coins);
// //               break;
// //             }
// //           }
// //         }
// //
// //         // Resolve target name from seats first, fallback to host
// //         final tid = ev.data['target_user_id']?.toString();
// //         String targetName;
// //         if (tid != null) {
// //           final seat = state.seats.where((s) => s.userId == tid).firstOrNull;
// //           targetName = (seat?.username?.isNotEmpty == true)
// //               ? seat!.username!
// //               : (state.host?['display_name'] as String? ??
// //                  state.host?['username']     as String? ?? 'Host');
// //         } else {
// //           targetName = state.host?['display_name'] as String? ??
// //                        state.host?['username']     as String? ?? 'Host';
// //         }
// //
// //         final senderLvl = ((ev.data['sender_level'] as int?) ?? 0);
// //         final giftMsg = ChatMessage.gift(
// //           senderId:      animation.senderId,
// //           senderName:    animation.senderName,
// //           senderAvatar:  animation.senderAvatar.isNotEmpty
// //               ? animation.senderAvatar : null,
// //           giftName:      animation.giftName,
// //           giftThumbnail: animation.giftThumbnail,
// //           quantity:      animation.quantity,
// //           targetName:    targetName,
// //           senderLevel:   senderLvl > 0 ? senderLvl : 1,
// //         );
// //         final giftChats = List<ChatMessage>.from(state.chatMessages)..add(giftMsg);
// //         if (giftChats.length > 200) giftChats.removeAt(0);
// //         emit(state.copyWith(
// //           activeGift:   animation,
// //           seats:        seats,
// //           chatMessages: giftChats,
// //         ));
// //         break;
// //
// //       case 'viewers.loaded':
// //         final list = ev.data['viewers'] as List? ?? [];
// //         emit(state.copyWith(
// //           activeViewers: list
// //               .map((v) => Map<String, dynamic>.from(v as Map))
// //               .toList(),
// //         ));
// //
// //       case 'user.joined':
// //         final joinedUserId = ev.data['user_id']?.toString() ?? '';
// //         // Skip own join event
// //         if (joinedUserId == state.currentUserId) break;
// //         // Skip host's join event — host is not a "viewer joining"
// //         final hostId = state.host?['id']?.toString();
// //         if (hostId != null && joinedUserId == hostId) break;
// //
// //         final joined = {
// //           'user_id':  ev.data['user_id'],
// //           'username': ev.data['username'] as String? ?? '',
// //           'avatar':   ev.data['avatar']   as String? ?? '',
// //           'level':    ev.data['level']    as int?    ?? 1,
// //         };
// //         final newViewers = List<Map<String, dynamic>>.from(state.activeViewers);
// //         if (!newViewers.any((v) => v['user_id'] == joined['user_id'])) {
// //           newViewers.add(joined);
// //         }
// //         final joinLevel = ((ev.data['level'] as int?) ?? 0);
// //         final joinMsg = ChatMessage.system(
// //           userId:     joinedUserId,
// //           username:   ev.data['username'] as String? ?? '',
// //           avatarUrl:  ev.data['avatar']   as String?,
// //           systemType: 'joined',
// //           userLevel:  joinLevel > 0 ? joinLevel : 1,
// //         );
// //         final joinChats = List<ChatMessage>.from(state.chatMessages)..add(joinMsg);
// //         if (joinChats.length > 200) joinChats.removeAt(0);
// //         final joinedVc = ev.data['viewer_count'] as int?;
// //         emit(state.copyWith(
// //           viewerCount:   joinedVc ?? (state.viewerCount + 1),
// //           activeViewers: newViewers,
// //           chatMessages:  joinChats,
// //         ));
// //
// //       case 'user.left':
// //         final leftId  = ev.data['user_id'];
// //         final updated = state.activeViewers
// //             .where((v) => v['user_id'] != leftId)
// //             .toList();
// //         final leftMsg = ChatMessage.system(
// //           userId:     leftId.toString(),
// //           username:   ev.data['username'] as String? ?? '',
// //           systemType: 'left',
// //         );
// //         final leftChats = List<ChatMessage>.from(state.chatMessages)..add(leftMsg);
// //         if (leftChats.length > 200) leftChats.removeAt(0);
// //         final leftVc = ev.data['viewer_count'] as int?;
// //         final vc     = leftVc ?? (state.viewerCount - 1);
// //         emit(state.copyWith(
// //           viewerCount:   vc < 0 ? 0 : vc,
// //           activeViewers: updated,
// //           chatMessages:  leftChats,
// //         ));
// //
// //       case 'seat.request':
// //         emit(state.copyWith(
// //           pendingSeatRequest: SeatRequest(
// //             userId:    ev.data['user_id'].toString(),
// //             username:  ev.data['username'] as String? ?? '',
// //             avatarUrl: ev.data['avatar']   as String?,
// //             seatIndex: ev.data['seat_index'] as int? ?? 0,
// //           ),
// //         ));
// //
// //       case 'seat.error':
// //         emit(state.copyWith(
// //           giftError: ev.data['message'] as String? ?? 'Cannot request seat.',
// //         ));
// //         Future.delayed(const Duration(seconds: 3), () {
// //           if (!isClosed) add(RealtimeEventReceived(
// //               RealtimeEvent(type: '_clear_gift_error', data: {})));
// //         });
// //
// //       case 'seat.lock_changed':
// //         final lockIdx  = ev.data['seat_index'] as int? ?? -1;
// //         final isLocked = ev.data['is_locked']  as bool? ?? false;
// //         if (lockIdx >= 0 && lockIdx < state.seats.length) {
// //           final seats = List<RoomSeat>.from(state.seats);
// //           seats[lockIdx] = seats[lockIdx].copyWith(isLocked: isLocked);
// //           emit(state.copyWith(seats: seats));
// //         }
// //
// //       case 'seat.deboarded':
// //         final dIdx = ev.data['seat_index'] as int? ?? -1;
// //         if (dIdx >= 0) {
// //           _agora.setClientRole(false);
// //           final seats = List<RoomSeat>.from(state.seats);
// //           if (dIdx < seats.length) seats[dIdx] = RoomSeat.empty(dIdx);
// //           emit(state.copyWith(seats: seats, seatRequestPending: false));
// //         }
// //
// //       case 'agora.demote':
// //         await _agora.setClientRole(false);
// //
// //       case 'seat.assigned':
// //         emit(state.copyWith(seatRequestPending: false));
// //         _updateSeat(ev.data, emit);
// //
// //       case 'seat.vacated':
// //         _clearSeat(ev.data, emit);
// //
// //       case 'seat.muted':
// //         final index = ev.data['seat_index'] as int? ?? -1;
// //         final muted = ev.data['is_muted']   as bool? ?? false;
// //         if (index >= 0 && index < state.seats.length) {
// //           final seats = List<RoomSeat>.from(state.seats);
// //           seats[index] = seats[index].copyWith(isMuted: muted);
// //           emit(state.copyWith(seats: seats));
// //         }
// //         break;
// //
// //       case 'seat.response':
// //         emit(state.copyWith(seatRequestPending: false));
// //         if (ev.data['accepted'] == true) _agora.setClientRole(true, publishCamera: false);
// //
// //       case 'pk.random_invite':
// //         // TARGET host receives this — show the top-right PkInviteOverlay
// //         // (same overlay used for regular PK invites)
// //         if (state.isHost) {
// //           emit(state.copyWith(
// //             pendingPkInvite: Map<String, dynamic>.from(ev.data),
// //           ));
// //           // Auto-decline after 5 seconds if not acted on
// //           final inviteId = (ev.data['pk_session_id'] as String?) ?? '';
// //           Future.delayed(const Duration(seconds: 6), () {
// //             if (!isClosed && state.pendingPkInvite != null) {
// //               if (inviteId.isNotEmpty) _realtime.respondPk(inviteId, false);
// //               emit(state.copyWith(clearPkInvite: true));
// //             }
// //           });
// //         }
// //
// //       case 'pk.random_searching':
// //         // CHALLENGER receives this — server found a target and is waiting
// //         // Just update the PK panel search status (no popup needed)
// //         debugPrint('[PK] Searching: target=${ev.data['target_name']}');
// //
// //       case 'pk.invite':
// //         if (!state.isHost) {
// //           emit(state.copyWith(
// //             pendingPkInvite: Map<String, dynamic>.from(ev.data),
// //           ));
// //         }
// //
// //       case 'pk.running':
// //         // Audience joining a room where PK is already running
// //         // Build a PkSession from the running data and join the PK channel
// //         final runningSession = PkSession.fromJson(ev.data);
// //         emit(state.copyWith(
// //           pkBlocked:   true,
// //           pkSession:   runningSession,
// //           pkChannelId: runningSession.pkChannelId,
// //         ));
// //
// //         // Set opponent stream for split screen — no channel switching needed
// //         // Left side: current room's host (already subscribed via main channel)
// //         // Right side: opponent host via their channel
// //         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
// //         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
// //         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
// //         if (opponentChannelId.isNotEmpty) {
// //           emit(state.copyWith(
// //             pkOpponentChannelId: opponentChannelId,
// //             pkOpponentToken:     opponentToken,
// //             pkOpponentStreamUid: opponentUid,
// //           ));
// //           _agora.onPkEngineReady = () {
// //             if (!isClosed) add(PkEngineReadyEvent());
// //           };
// //           await _agora.startPkOpponentStream(
// //             channelId: opponentChannelId,
// //             token:     opponentToken,
// //             uid:       0,
// //           );
// //         }
// //         break;
// //
// //       case 'pk.full':
// //         emit(state.copyWith(clearPkInvite: true));
// //
// //       case 'pk.join_channel':
// //         // Host stays on own channel — second engine subscribes to opponent's channel
// //         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
// //         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
// //         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
// //         if (opponentChannelId.isNotEmpty) {
// //           emit(state.copyWith(
// //             pkOpponentChannelId: opponentChannelId,
// //             pkOpponentToken:     opponentToken,
// //             pkOpponentStreamUid: opponentUid,
// //             pkOpponentUid:       opponentUid,
// //           ));
// //           // Join opponent's channel as audience — uid=0 means anonymous
// //           _agora.onPkEngineReady = () {
// //             if (!isClosed) add(PkEngineReadyEvent());
// //           };
// //           await _agora.startPkOpponentStream(
// //             channelId: opponentChannelId,
// //             token:     opponentToken,
// //             uid:       0,
// //           );
// //         }
// //
// //       case 'pk.started':
// //         final pkSession = PkSession.fromJson(ev.data);
// //         final pkCh      = ev.data['pk_channel_id'] as String?;
// //         emit(state.copyWith(
// //           pkSession:   pkSession,
// //           pkChannelId: pkCh ?? state.pkChannelId,
// //           pkBlocked:   true,
// //         ));
// //
// //         // Set opponent stream info — no channel switching
// //         final pkOpponentCh  = ev.data['opponent_channel_id'] as String? ?? '';
// //         final pkOpponentTok = ev.data['opponent_token']      as String? ?? '';
// //         final pkOpponentUid = ev.data['opponent_uid']        as int?    ?? 0;
// //         if (pkOpponentCh.isNotEmpty) {
// //           emit(state.copyWith(
// //             pkOpponentChannelId: pkOpponentCh,
// //             pkOpponentToken:     pkOpponentTok,
// //             pkOpponentStreamUid: pkOpponentUid,
// //           ));
// //           _agora.onPkEngineReady = () {
// //             if (!isClosed) add(PkEngineReadyEvent());
// //           };
// //           await _agora.startPkOpponentStream(
// //             channelId: pkOpponentCh,
// //             token:     pkOpponentTok,
// //             uid:       0, // anonymous audience on opponent's channel
// //           );
// //         }
// //
// //       case 'pk.scores':
// //         if (state.pkSession != null) {
// //           final sc         = ev.data['scores']      as Map<String, dynamic>? ?? {};
// //           final tg         = ev.data['top_gifters'] as Map<String, dynamic>? ?? {};
// //           final pk         = state.pkSession!;
// //           final giftersA   = (tg[pk.roomAId] as List? ?? [])
// //               .whereType<Map<String, dynamic>>()
// //               .map(PkGifter.fromJson).toList();
// //           final giftersB   = (tg[pk.roomBId] as List? ?? [])
// //               .whereType<Map<String, dynamic>>()
// //               .map(PkGifter.fromJson).toList();
// //           emit(state.copyWith(
// //             pkSession: pk.copyWith(
// //               scoreA:      (sc[pk.roomAId] as num?)?.toInt() ?? pk.scoreA,
// //               scoreB:      (sc[pk.roomBId] as num?)?.toInt() ?? pk.scoreB,
// //               topGiftersA: giftersA.isNotEmpty ? giftersA : null,
// //               topGiftersB: giftersB.isNotEmpty ? giftersB : null,
// //             ),
// //           ));
// //         }
// //
// //       case 'pk.ended':
// //         if (state.pkSession != null) {
// //           final winnerRoom = ev.data['winner_room_id'] as String?;
// //           emit(state.copyWith(
// //             pkSession: state.pkSession!.copyWith(
// //               winnerRoomId: winnerRoom, remainingSeconds: 0),
// //           ));
// //           Future.delayed(const Duration(seconds: 5), () {
// //             if (!isClosed) add(RealtimeEventReceived(
// //                 RealtimeEvent(type: 'pk.clear', data: {})));
// //           });
// //         } else {
// //           emit(state.copyWith(clearPk: true));
// //         }
// //
// //       case 'pk.clear':
// //         // Stop second engine and clear opponent stream
// //         _agora.stopPkOpponentStream();
// //         emit(state.copyWith(clearPk: true, clearPkOpponent: true));
// //         if (false && state.channelId != null && state.agoraToken != null) {
// //           // dead code — kept for reference only
// //           final channelId = state.channelId!;
// //           final token     = state.agoraToken!;
// //           final uid       = state.hostUid ?? int.tryParse(state.currentUserId) ?? 0;
// //           final amIHost   = state.isHost;
// //           Future.microtask(() async {
// //             await _agora.leaveChannel();
// //             await _agora.joinChannel(
// //               token: token, channelId: channelId,
// //               uid: uid, isHost: amIHost,
// //             );
// //           });
// //         }
// //         emit(state.copyWith(clearPk: true));
// //
// //       case 'call.request':
// //         if (state.isHost) {
// //           emit(state.copyWith(
// //             pendingCallRequest: CallRequest(
// //               userId:    ev.data['user_id'].toString(),
// //               username:  ev.data['username'] as String? ?? '',
// //               avatarUrl: ev.data['avatar']   as String?,
// //             ),
// //           ));
// //         }
// //
// //       case 'call.joined':
// //         final newParticipant = CallParticipant(
// //           uid:         ev.data['agora_uid'] as int?   ?? 0,
// //           userId:      ev.data['user_id'].toString(),
// //           username:    ev.data['username'] as String? ?? '',
// //           avatarUrl:   ev.data['avatar']    as String?,
// //           frameUrl:    ev.data['frame_url']  as String?,
// //           isCameraOff: true,
// //         );
// //         final participants = List<CallParticipant>.from(state.callParticipants);
// //         if (!participants.any((p) => p.userId == newParticipant.userId)) {
// //           participants.add(newParticipant);
// //         }
// //         emit(state.copyWith(callParticipants: participants));
// //
// //       case 'call.ws_dropped':
// //         // Participant WS dropped but may still be on Agora — keep tile, mark visually
// //         final droppedId = ev.data['user_id']?.toString() ?? '';
// //         final droppedList = state.callParticipants.map((p) {
// //           if (p.userId == droppedId) return p.copyWith(wsDropped: true);
// //           return p;
// //         }).toList();
// //         emit(state.copyWith(callParticipants: droppedList));
// //
// //       case 'call.left':
// //       case 'call.kicked':
// //         final leftUserId   = ev.data['user_id'].toString();
// //         final updatedParts = state.callParticipants
// //             .where((p) => p.userId != leftUserId).toList();
// //         final meShouldLeave = leftUserId == state.currentUserId;
// //         // Emit updated participants FIRST so host's callParticipants count is immediately correct
// //         emit(state.copyWith(
// //           callParticipants: updatedParts,
// //           isMeInCall: meShouldLeave ? false : state.isMeInCall,
// //           // Reset feedback so host can accept new requests
// //           clearCallRequest: meShouldLeave ? false : state.pendingCallRequest != null,
// //         ));
// //         if (meShouldLeave) {
// //           Future.microtask(() async {
// //             await _agora.setClientRole(false);
// //             await _agora.stopVideoPreview();
// //           });
// //         }
// //
// //       case 'call.accepted':
// //         emit(state.copyWith(
// //           isMeInCall: true, callRequestPending: false, isCameraOff: true));
// //         Future.microtask(() async {
// //           // Become broadcaster with mic ON, camera OFF
// //           // Camera is off by default — participant taps to turn on
// //           await _agora.setClientRole(true, publishCamera: false);
// //           // Explicitly mute local video so Agora knows camera is off
// //           await _agora.muteLocalVideo(true);
// //         });
// //
// //       case 'call.rejected':
// //         emit(state.copyWith(callRequestPending: false, callFeedback: 'rejected'));
// //
// //       case 'call.full':
// //         emit(state.copyWith(callRequestPending: false, callFeedback: 'full'));
// //
// //       case 'agora.error':
// //         final errMsg = ev.data['message'] as String? ?? 'Stream connection failed';
// //         debugPrint('[LiveRoomBloc] agora.error: $errMsg');
// //         // Do NOT set streamEnded here. Agora errors are often transient
// //         // (network blip, background suspend). Only the server's room.ended
// //         // event should end the stream. Setting streamEnded on every Agora
// //         // error caused the host's "Stream Ended" dialog to appear on minimize,
// //         // leading to accidental endRoom() calls.
// //
// //       case 'seat.emoji':
// //         final emojiSeatIdx   = ev.data['seat_index']  as int? ?? -1;
// //         final emojiIdx       = ev.data['emoji_index'] as int? ?? -1;
// //         if (emojiSeatIdx >= -1 && emojiIdx >= 0 && emojiIdx < kSeatEmojis.length) {
// //           final emojiChar = kSeatEmojis[emojiIdx];
// //           final updated   = Map<int, String>.from(state.seatEmojis);
// //           updated[emojiSeatIdx] = emojiChar;
// //           emit(state.copyWith(seatEmojis: updated));
// //           Future.delayed(const Duration(milliseconds: 2500), () {
// //             if (!isClosed) add(SeatEmojiClearEvent(emojiSeatIdx));
// //           });
// //         }
// //
// //       case 'video.play':
// //         final playUrl = ev.data['video_url'] as String? ?? '';
// //         final playPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
// //         final playTs  = ev.data['timestamp'] as int? ?? 0;
// //         // Compute adjusted position for network delay (~0.5s average)
// //         final adjustedPos = playPos + (playTs > 0
// //             ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - playTs).toDouble()
// //             : 0);
// //         emit(state.copyWith(
// //           partyVideoUrl:      playUrl,
// //           videoIsPlaying:     true,
// //           videoPosition:      adjustedPos.clamp(0, double.infinity),
// //           videoSyncTimestamp: playTs,
// //           isScreenSharing:    true,
// //         ));
// //
// //       case 'video.pause':
// //         final pausePos = (ev.data['position'] as num?)?.toDouble() ?? state.videoPosition;
// //         emit(state.copyWith(videoIsPlaying: false, videoPosition: pausePos));
// //
// //       case 'video.seek':
// //         final seekPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
// //         emit(state.copyWith(videoPosition: seekPos));
// //
// //       case 'video.stop':
// //         emit(state.copyWith(clearVideo: true));
// //
// //       case 'screen.share':
// //         final sharing = ev.data['sharing'] as bool? ?? false;
// //         final url     = ev.data['youtube_url'] as String?;
// //         if (sharing && url != null && url.isNotEmpty) {
// //           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: url));
// //         } else {
// //           emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
// //         }
// //
// //       case 'level.up':
// //         final newLvl   = ev.data['new_level'] as int? ?? 0;
// //         final lvlUid   = ev.data['user_id']   as int? ?? 0;
// //         // If it's the current user, update their level
// //         if (lvlUid.toString() == state.currentUserId && newLvl > 0) {
// //           emit(state.copyWith(currentUserLevel: newLvl));
// //         }
// //         // Show level-up celebration in chat overlay
// //         emit(state.copyWith(levelUpEvent: LevelUpEvent(userId: lvlUid, level: newLvl)));
// //         Future.delayed(const Duration(seconds: 4), () {
// //           if (!isClosed) emit(state.copyWith(clearLevelUp: true));
// //         });
// //
// //       case 'viewer.count':
// //         final vc = ev.data['viewer_count'] as int?;
// //         if (vc != null) emit(state.copyWith(viewerCount: vc));
// //
// //       case 'room.bg_change':
// //         emit(state.copyWith(currentBgUrl: ev.data['bg_url'] as String?));
// //
// //       case 'global.notify':
// //         // Fire to UI layer via callback — let screen handle overlay
// //         onGlobalNotify?.call(ev.data);
// //
// //       case 'room.admin_off':
// //         // Admin force-stopped the stream — show special message to everyone
// //         emit(state.copyWith(
// //           streamEnded:  true,
// //           adminForcedOff: true,
// //         ));
// //
// //       case 'seat.force_mute':
// //         // Host forced our mic mute — apply locally via Agora
// //         final forceMute = ev.data['mute'] as bool? ?? true;
// //         if (ev.data['user_id'].toString() == state.currentUserId) {
// //           await _agora.muteLocalAudio(forceMute);
// //           emit(state.copyWith(isMuted: forceMute));
// //         }
// //
// //       case 'seat.gifts.update':
// //         // Update giftCoins directly on the seat model — simpler and reliable
// //         final giftUserId = ev.data['user_id']?.toString() ?? '';
// //         final giftTotal  = (ev.data['total_coins'] as num?)?.toInt() ?? 0;
// //         final giftSeats  = List<RoomSeat>.from(state.seats);
// //         final giftIdx    = giftSeats.indexWhere((s) => s.userId == giftUserId);
// //         if (giftIdx >= 0) {
// //           giftSeats[giftIdx] = giftSeats[giftIdx].copyWith(giftCoins: giftTotal);
// //           emit(state.copyWith(seats: giftSeats));
// //         }
// //         // Also keep seatGiftTotals updated for AudioSeatBoard prop
// //         final updatedGifts = Map<String, int>.from(state.seatGiftTotals);
// //         updatedGifts[giftUserId] = giftTotal;
// //         emit(state.copyWith(seatGiftTotals: updatedGifts));
// //
// //       case 'room.admin.changed':
// //         final adminUid  = ev.data['user_id']?.toString() ?? '';
// //         final isGranted = ev.data['is_admin'] as bool? ?? false;
// //         emit(state.copyWith(roomAdminId: isGranted ? adminUid : ''));
// //
// //       case 'room.admin.status':
// //         // Current user was granted/revoked admin
// //         final granted = ev.data['is_admin'] as bool? ?? false;
// //         if (granted) {
// //           emit(state.copyWith(roomAdminId: state.currentUserId));
// //           // Show notification
// //         }
// //
// //       case 'room.auto_join':
// //         emit(state.copyWith(autoJoinEnabled: ev.data['enabled'] as bool? ?? false));
// //
// //       case 'room.seat_count':
// //         final newCount = ev.data['seat_count'] as int? ?? state.seatCount;
// //         if (newCount > state.seatCount) {
// //           final expanded = List<RoomSeat>.from(state.seats);
// //           for (int i = state.seatCount; i < newCount; i++) {
// //             expanded.add(RoomSeat.empty(i));
// //           }
// //           emit(state.copyWith(seatCount: newCount, seats: expanded));
// //         }
// //
// //       case 'host.reconnecting':
// //         // Host lost WS — show reconnecting indicator to audience
// //         if (!state.isHost) {
// //           emit(state.copyWith(hostReconnecting: true));
// //         }
// //
// //       case 'host.reconnected':
// //         // Host reconnected — clear reconnecting indicator
// //         emit(state.copyWith(hostReconnecting: false));
// //
// //       case 'room.ended':
// //         // Clear reconnecting state if stream truly ended
// //         if (!state.isHost) emit(state.copyWith(hostReconnecting: false));
// //         // If the host receives room.ended while they're in the background,
// //         // it's almost certainly caused by the server closing the WS after the
// //         // OS suspended the app. Suppress it — the host is reconnecting and
// //         // the room should stay alive. Viewers (isHost == false) always see it.
// //         if (state.isHost && _isHostInBackground) {
// //           debugPrint('[LiveRoomBloc] room.ended suppressed — host is in background (transient WS drop)');
// //           break;
// //         }
// //         emit(state.copyWith(streamEnded: true));
// //
// //       case 'mod.kicked':
// //       case 'banned':
// //         emit(state.copyWith(
// //           isBanned: true,
// //           banInfo:  BanInfo.fromJson(ev.data),
// //         ));
// //
// //       case 'room.state':
// //         // Ignore if this event is for a different room (happens during fast swipes)
// //         final eventRoomId = ev.data['room_id'] as String?;
// //         if (eventRoomId != null &&
// //             state.roomId.isNotEmpty &&
// //             eventRoomId != state.roomId) {
// //           debugPrint('[LiveRoomBloc] Ignoring room.state for wrong room: $eventRoomId != ${state.roomId}');
// //           break;
// //         }
// //         final vc      = ev.data['viewer_count'] as int?;
// //         final rawChat = ev.data['recent_chat']  as List?;
// //
// //         // seats can arrive as Map (old WS format: {index: jsonString})
// //         // OR as Map of parsed objects (new WS format: {index: {user_id:...}})
// //         // Normalise to Map regardless
// //         final seatsRaw = ev.data['seats'];
// //         Map? rawSeats;
// //         if (seatsRaw is Map) {
// //           rawSeats = seatsRaw;
// //         } else if (seatsRaw is List) {
// //           // Convert list to index-keyed map
// //           rawSeats = { for (var i = 0; i < seatsRaw.length; i++) '$i': seatsRaw[i] };
// //         }
// //
// //         List<RoomSeat> updatedSeats = List<RoomSeat>.from(state.seats);
// //
// //         // Always apply seat data from room.state — late joiners must see all occupants.
// //         // Previously this stored seats as 'pending' when state.seats was empty,
// //         // which meant co-hosts/call participants were invisible to new joiners.
// //         if (rawSeats != null && rawSeats.isNotEmpty) {
// //           updatedSeats = _applySeatsData(updatedSeats, rawSeats);
// //           _pendingSeatData = null; // clear any pending — room.state is authoritative
// //         }
// //
// //         final history = (rawChat ?? [])
// //             .whereType<Map<String, dynamic>>()
// //             .map(ChatMessage.fromJson)
// //             .toList();
// //
// //         final rawCallParticipants = ev.data['call_participants'] as List?;
// //         List<CallParticipant> callParticipants = state.callParticipants;
// //         if (rawCallParticipants != null && rawCallParticipants.isNotEmpty) {
// //           callParticipants = rawCallParticipants
// //               .whereType<Map<String, dynamic>>()
// //               .map((p) => CallParticipant(
// //                     uid:         p['agora_uid'] as int? ??
// //                                  int.tryParse(p['user_id']?.toString() ?? '0') ?? 0,
// //                     userId:      p['user_id']?.toString() ?? '',
// //                     username:    p['username']  as String? ?? '',
// //                     avatarUrl:   p['avatar']    as String?,
// //                     frameUrl:    p['frame_url']  as String?,
// //                     isCameraOff: p['camera_off']      as bool? ?? true,
// //                     wsDropped:   p['ws_disconnected'] as bool? ?? false,
// //                   ))
// //               .toList();
// //
// //           // If getRoom hasn't completed yet (state.currentUserId empty),
// //           // cache for later so they aren't lost when getRoom emits
// //           if (state.currentUserId.isEmpty) {
// //             _pendingCallParticipants = callParticipants;
// //           }
// //         }
// //
// //         final bgUrl       = ev.data['current_bg_url'] as String?;
// //         final screenShare = ev.data['screen_share'] as Map<String, dynamic>?;
// //         final ssUrl = screenShare?['youtube_url'] as String?;
// //         if (screenShare != null && screenShare['sharing'] == true
// //             && ssUrl != null && ssUrl.isNotEmpty) {
// //           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: ssUrl));
// //         }
// //
// //         // Late joiner video sync
// //         final videoState = ev.data['video_state'] as Map<String, dynamic>?;
// //         if (videoState != null && videoState['video_url'] != null) {
// //           final vsUrl  = videoState['video_url'] as String;
// //           final vsPos  = (videoState['position'] as num?)?.toDouble() ?? 0;
// //           final vsTs   = videoState['timestamp'] as int? ?? 0;
// //           final vsPlay = videoState['is_playing'] as bool? ?? false;
// //           // Adjust for time elapsed since server recorded position
// //           final elapsed   = vsTs > 0
// //               ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - vsTs).toDouble()
// //               : 0.0;
// //           final syncedPos = vsPlay ? (vsPos + elapsed) : vsPos;
// //           emit(state.copyWith(
// //             partyVideoUrl:   vsUrl,
// //             videoIsPlaying:  vsPlay,
// //             videoPosition:   syncedPos.clamp(0, double.infinity),
// //             isScreenSharing: true,
// //           ));
// //         }
// //         // Apply seat_count from room.state (late joiners get current count)
// //         final newSeatCount = (ev.data['seat_count'] as num?)?.toInt() ?? state.seatCount;
// //         final newAutoJoin  = ev.data['auto_join'] as bool? ?? state.autoJoinEnabled;
// //
// //         // Expand seats list if seat count increased since we initialized
// //         if (newSeatCount > updatedSeats.length) {
// //           for (int i = updatedSeats.length; i < newSeatCount; i++) {
// //             updatedSeats.add(RoomSeat.empty(i));
// //           }
// //         }
// //
// //         final hostFrameUrl   = ev.data['host_frame_url'] as String?;
// //         final roomAdminId    = ev.data['room_admin_id']?.toString();
// //         // seat_gift_totals: safely handle Map or List (PHP encodes empty array as [])
// //         final _rawGifts = ev.data['seat_gift_totals'];
// //         final seatGiftTotals = (_rawGifts is Map)
// //             ? Map<String, int>.from(
// //                 _rawGifts.map((k, v) => MapEntry(k.toString(), (v as num).toInt())))
// //             : <String, int>{};
// //
// //         // Apply seatGiftTotals to seat.giftCoins for late joiners
// //         if (seatGiftTotals.isNotEmpty) {
// //           updatedSeats = updatedSeats.map((seat) {
// //             if (seat.userId == null) return seat;
// //             final coins = seatGiftTotals[seat.userId!];
// //             if (coins == null || coins == 0) return seat;
// //             return seat.copyWith(giftCoins: coins);
// //           }).toList();
// //         }
// //
// //         emit(state.copyWith(
// //           viewerCount:      vc ?? state.viewerCount,
// //           seats:            updatedSeats,
// //           seatCount:        newSeatCount,
// //           autoJoinEnabled:  newAutoJoin,
// //           chatMessages:     history.isNotEmpty ? history : state.chatMessages,
// //           callParticipants: callParticipants,
// //           currentBgUrl:     bgUrl ?? state.currentBgUrl,
// //           hostFrameUrl:     hostFrameUrl ?? state.hostFrameUrl,
// //           seatGiftTotals:   seatGiftTotals.isNotEmpty ? seatGiftTotals : state.seatGiftTotals,
// //         ));
// //     }
// //   }
// //
// //   void showPkRunningMessage(BuildContext context) {
// //     ScaffoldMessenger.of(context).showSnackBar(
// //       const SnackBar(content: Text('PK battle in progress. Please wait.')),
// //     );
// //   }
// //
// //   List<RoomSeat> _applySeatsData(List<RoomSeat> seats, Map rawSeats) {
// //     final updated = List<RoomSeat>.from(seats);
// //     for (final entry in rawSeats.entries) {
// //       final seatIndex = int.tryParse(entry.key.toString());
// //       if (seatIndex == null) continue;
// //       // Extend list if room.state has more seats than current list
// //       while (updated.length <= seatIndex) {
// //         updated.add(RoomSeat.empty(updated.length));
// //       }
// //       final raw = entry.value;
// //       Map<String, dynamic> seatData;
// //       if (raw is String) {
// //         try {
// //           seatData = Map<String, dynamic>.from(json.decode(raw) as Map);
// //         } catch (_) { continue; }
// //       } else if (raw is Map) {
// //         seatData = Map<String, dynamic>.from(raw);
// //       } else {
// //         continue;
// //       }
// //       final userId   = seatData['user_id']?.toString();
// //       final agoraUid = seatData['agora_uid'] as int?
// //           ?? int.tryParse(userId ?? '');
// //       final frameUrl = seatData['frame_url'] as String?;
// //       updated[seatIndex] = updated[seatIndex].copyWith(
// //         userId:    userId,
// //         username:  seatData['username']  as String?,
// //         avatarUrl: seatData['avatar']    as String?,
// //         frameUrl:  frameUrl,
// //         isLocked:  seatData['is_locked'] as bool? ?? false,
// //         agoraUid:  agoraUid,
// //       );
// //     }
// //     return updated;
// //   }
// //
// //   void _onKickFromRoom(KickFromRoomEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.kickFromRoom(state.roomId, e.userId);
// //
// //   void _onBanFromRoom(BanFromRoomEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.banFromRoom(state.roomId, e.userId);
// //
// //   void _onLockSeat(LockSeatEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.lockSeat(state.roomId, e.seatIndex, e.lock);
// //
// //   void _onDeboardSeat(DeboardSeatEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.deboardSeat(state.roomId, e.seatIndex);
// //
// //   void _onSendChat(SendChatEvent e, Emitter<LiveRoomState> emit) {
// //     // Guard: only send if roomId matches current state (prevents wrong-room sends during swipe)
// //     if (e.roomId != state.roomId) return;
// //     _realtime.sendChat(e.roomId, e.message);
// //     final echo = ChatMessage(
// //       id:        'local_${DateTime.now().millisecondsSinceEpoch}',
// //       userId:    state.currentUserId,
// //       username:  state.currentUsername.isNotEmpty ? state.currentUsername : 'You',
// //       avatarUrl: state.currentUserAvatar,
// //       text:      e.message,
// //       userLevel: state.currentUserLevel,
// //       createdAt: DateTime.now(),
// //     );
// //     final msgs = List<ChatMessage>.from(state.chatMessages)..add(echo);
// //     if (msgs.length > 200) msgs.removeAt(0);
// //     emit(state.copyWith(chatMessages: msgs));
// //   }
// //
// //   void _onSendGift(SendGiftEvent e, Emitter<LiveRoomState> emit) {
// //     // Guard: only send if roomId matches current state
// //     if (e.roomId != state.roomId) return;
// //     _realtime.sendGift(e.roomId, e.giftId, e.targetUserId, e.quantity);
// //   }
// //
// //   void _onSeatTap(SeatTapEvent e, Emitter<LiveRoomState> emit) {
// //     if (e.seatIndex >= state.seats.length) return;
// //     final seat = state.seats[e.seatIndex];
// //     if (seat.isLocked) return;
// //     if (state.isHost) return;
// //     if (seat.userId == state.currentUserId) {
// //       _realtime.leaveSeat(state.roomId, e.seatIndex);
// //       _agora.setClientRole(false);
// //     } else if (seat.userId == null) {
// //       if (state.seats.any((s) => s.userId == state.currentUserId)) return;
// //       _realtime.requestSeat(state.roomId, e.seatIndex);
// //       emit(state.copyWith(seatRequestPending: true));
// //     }
// //   }
// //
// //   void _onSeatApprove(SeatRequestApproveEvent e, Emitter<LiveRoomState> emit) {
// //     _realtime.respondSeat(state.roomId, e.userId, e.accepted, e.seatIndex);
// //     emit(state.copyWith(clearSeatRequest: true));
// //   }
// //
// //   void _onGiftDone(GiftAnimationDoneEvent e, Emitter<LiveRoomState> emit) =>
// //       emit(state.copyWith(clearGift: true));
// //
// //   void _onSendSeatEmoji(SendSeatEmojiEvent e, Emitter<LiveRoomState> emit) {
// //     // Find current user's seat index
// //     int mySeatIndex = -1;
// //     if (state.isHost) {
// //       mySeatIndex = -1; // host uses seat index -1 (special host position)
// //     } else {
// //       for (var i = 0; i < state.seats.length; i++) {
// //         if (state.seats[i].userId == state.currentUserId) {
// //           mySeatIndex = i;
// //           break;
// //         }
// //       }
// //     }
// //     if (mySeatIndex == -1 && !state.isHost) return; // not on a seat
// //
// //     // Show emoji locally immediately — server broadcasts index to others
// //     if (e.emojiIndex >= 0 && e.emojiIndex < kSeatEmojis.length) {
// //       final emojiChar = kSeatEmojis[e.emojiIndex];
// //       final updated   = Map<int, String>.from(state.seatEmojis);
// //       updated[mySeatIndex] = emojiChar;
// //       emit(state.copyWith(seatEmojis: updated));
// //       Future.delayed(const Duration(milliseconds: 2500), () {
// //         if (!isClosed) add(SeatEmojiClearEvent(mySeatIndex));
// //       });
// //     }
// //
// //     _realtime.sendSeatEmoji(state.roomId, e.emojiIndex);
// //   }
// //
// //   Future<void> _onPlayVideo(PlayPartyVideoEvent e, Emitter<LiveRoomState> emit) async {
// //     try {
// //       // Deduct play cost
// //       final newBalance = await _videoApi.recordPlay(e.videoId);
// //       emit(state.copyWith(userCoinBalance: newBalance));
// //     } catch (_) {
// //       // If deduction fails still try to play — server validates
// //     }
// //     emit(state.copyWith(
// //       partyVideoUrl:   e.videoUrl,
// //       videoIsPlaying:  true,
// //       videoPosition:   0,
// //       isScreenSharing: true,
// //     ));
// //     _realtime.sendVideoPlay(state.roomId, e.videoUrl, 0);
// //   }
// //
// //   void _onPauseVideo(PausePartyVideoEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(videoIsPlaying: false));
// //     _realtime.sendVideoPause(state.roomId, state.videoPosition);
// //   }
// //
// //   void _onResumeVideo(ResumePartyVideoEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(videoIsPlaying: true));
// //     _realtime.sendVideoPlay(state.roomId, state.partyVideoUrl ?? '', state.videoPosition);
// //   }
// //
// //   void _onSeekVideo(SeekPartyVideoEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(videoPosition: e.position));
// //     _realtime.sendVideoSeek(state.roomId, e.position);
// //   }
// //
// //   void _onStopVideo(StopPartyVideoEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(clearVideo: true));
// //     _realtime.sendVideoStop(state.roomId);
// //   }
// //
// //   Future<void> _onToggleScreenShare(ToggleScreenShareEvent e, Emitter<LiveRoomState> emit) async {
// //     if (!state.isScreenSharing) {
// //       // Just set state and broadcast URL — everyone loads WebView locally
// //       emit(state.copyWith(isScreenSharing: true));
// //       _realtime.sendScreenShare(state.roomId, true, state.partyVideoUrl);
// //     } else {
// //       emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
// //       _realtime.sendScreenShare(state.roomId, false, null);
// //     }
// //   }
// //
// //   Future<void> _onToggleMute(ToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
// //     final muted = !state.isMuted;
// //     await _agora.muteLocalAudio(muted);
// //     emit(state.copyWith(isMuted: muted));
// //   }
// //
// //   Future<void> _onToggleCamera(ToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
// //     final off = !state.isCameraOff;
// //     await _agora.muteLocalVideo(off);
// //     emit(state.copyWith(isCameraOff: off));
// //   }
// //
// //   Future<void> _onSwitchCamera(SwitchCameraEvent e, Emitter<LiveRoomState> emit) async =>
// //       await _agora.switchCamera();
// //
// //   void _updateSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
// //     final idx = data['seat_index'] as int?;
// //     if (idx == null || idx >= state.seats.length) return;
// //     final seats = List<RoomSeat>.from(state.seats);
// //     final userId = data['user_id']?.toString();
// //     // agora_uid can come as int or be derived from user_id
// //     final agoraUid = data['agora_uid'] as int?
// //         ?? int.tryParse(userId ?? '');
// //     seats[idx] = seats[idx].copyWith(
// //       userId:    userId,
// //       username:  data['username']  as String?,
// //       avatarUrl: data['avatar']    as String?,
// //       frameUrl:  data['frame_url'] as String?,
// //       agoraUid:  agoraUid,
// //     );
// //     emit(state.copyWith(seats: seats));
// //   }
// //
// //   void _clearSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
// //     final idx = data['seat_index'] as int?;
// //     if (idx == null || idx >= state.seats.length) return;
// //     final seats = List<RoomSeat>.from(state.seats);
// //     seats[idx] = RoomSeat.empty(idx);
// //     emit(state.copyWith(seats: seats));
// //   }
// //
// //   RoomType _parseType(String type) => switch (type) {
// //     'audio'       => RoomType.audio,
// //     'audio_board' => RoomType.audioBoard,
// //     _             => RoomType.video,
// //   };
// //
// //   void _onRequestCall(RequestCallJoinEvent e, Emitter<LiveRoomState> emit) {
// //     // Let server be the source of truth for call capacity.
// //     // We only block locally if we KNOW it's full from server state.
// //     // Server will respond with call.full if over limit.
// //     if (state.callParticipants.length >= 3) {
// //       emit(state.copyWith(callFeedback: 'full'));
// //       return;
// //     }
// //     _realtime.sendCallRequest(state.roomId, state.currentUserId);
// //     emit(state.copyWith(callRequestPending: true));
// //   }
// //
// //   void _onRespondCall(RespondCallRequestEvent e, Emitter<LiveRoomState> emit) {
// //     _realtime.respondCallRequest(state.roomId, e.userId, e.accepted);
// //     emit(state.copyWith(clearCallRequest: true));
// //   }
// //
// //   Future<void> _onLeaveCall(LeaveCallEvent e, Emitter<LiveRoomState> emit) async {
// //     _realtime.leaveCall(state.roomId);
// //     await _agora.setClientRole(false);
// //     await _agora.stopVideoPreview();
// //     emit(state.copyWith(isMeInCall: false));
// //   }
// //
// //   void _onKickFromCall(KickFromCallEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.kickFromCall(state.roomId, e.userId);
// //
// //   Future<void> _onCallToggleCamera(CallToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
// //     final off = !state.isCameraOff;
// //     await _agora.muteLocalVideo(off);
// //     emit(state.copyWith(isCameraOff: off));
// //   }
// //
// //   Future<void> _onCallToggleMute(CallToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
// //     final muted = !state.isMuted;
// //     await _agora.muteLocalAudio(muted);
// //     emit(state.copyWith(isMuted: muted));
// //   }
// //
// //   void _onStartPk(StartPkSearchEvent e, Emitter<LiveRoomState> emit) {}
// //
// //   void _onStartRandomPk(StartRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(isRandomPkEnabled: true));
// //     _realtime.sendRandomPkToggle(state.roomId, true, state.roomType.name);
// //   }
// //
// //   void _onStopRandomPk(StopRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(isRandomPkEnabled: false));
// //     _realtime.sendRandomPkToggle(state.roomId, false, state.roomType.name);
// //   }
// //
// //   void setMusicState(String? trackName, bool playing) {
// //     emit(state.copyWith(
// //       currentMusicTrack: trackName,
// //       isMusicPlaying:    playing,
// //       clearMusic:        trackName == null,
// //     ));
// //   }
// //
// //   void dismissPkInvite(Emitter<LiveRoomState>? emit) {}
// //
// //   Future<void> _onFollowHost(FollowHostEvent e, Emitter<LiveRoomState> emit) async {
// //     final wasFollowing = state.isFollowingHost;
// //     emit(state.copyWith(isFollowingHost: !wasFollowing));
// //     try {
// //       final hostId = state.hostUid?.toString() ?? '';
// //       if (hostId.isEmpty) return;
// //       if (wasFollowing) {
// //         await _roomApi.unfollowUser(hostId);
// //       } else {
// //         await _roomApi.followUser(hostId);
// //       }
// //     } catch (_) {
// //       emit(state.copyWith(isFollowingHost: wasFollowing));
// //     }
// //   }
// //
// //   // ── Feature 1: Mute all audio locally ──────────────────────────────────────
// //   // Uses Agora's local audio subscription — no WS, no server call
// //   Future<void> _onToggleLocalAudioMute(
// //     ToggleLocalAudioMuteEvent e,
// //     Emitter<LiveRoomState> emit,
// //   ) async {
// //     final mute = !state.isLocallyMuted;
// //     await _agora.muteAllRemoteAudio(mute);
// //     emit(state.copyWith(isLocallyMuted: mute));
// //   }
// //
// //   // ── Feature 2: Mute specific co-host (host only) ────────────────────────────
// //   // Global WS broadcast — affects the actual co-host's mic
// //   Future<void> _onMuteCoHost(
// //     MuteCoHostEvent e,
// //     Emitter<LiveRoomState> emit,
// //   ) async {
// //     _realtime.send({
// //       'type':    'seat.mute_request',
// //       'room_id': state.roomId,
// //       'user_id': e.userId,
// //       'mute':    e.mute,
// //     });
// //   }
// //
// //   // ── Feature 3: Toggle auto seat join ────────────────────────────────────────
// //   void _onToggleAutoJoin(
// //     ToggleAutoJoinEvent e,
// //     Emitter<LiveRoomState> emit,
// //   ) {
// //     final enabled = !state.autoJoinEnabled;
// //     emit(state.copyWith(autoJoinEnabled: enabled));
// //     _realtime.send({
// //       'type':       'room.auto_join',
// //       'room_id':    state.roomId,
// //       'enabled':    enabled,
// //     });
// //   }
// //
// //   // ── Feature 4: Increase seat count ──────────────────────────────────────────
// //   // Only increase is allowed — once set can't go down
// //   Future<void> _onIncreaseSeatCount(
// //     IncreaseSeatCountEvent e,
// //     Emitter<LiveRoomState> emit,
// //   ) async {
// //     final newCount = e.targetCount;
// //     // Only increase allowed, clamped to valid options
// //     if (newCount <= state.seatCount || newCount > 16) return;
// //
// //     // Expand seats list immediately for instant UI update (host side)
// //     final expanded = List<RoomSeat>.from(state.seats);
// //     for (int i = state.seatCount; i < newCount; i++) {
// //       expanded.add(RoomSeat.empty(i));
// //     }
// //     emit(state.copyWith(seatCount: newCount, seats: expanded));
// //
// //     // Broadcast to all in room via WS
// //     _realtime.send({
// //       'type':       'room.seat_count',
// //       'room_id':    state.roomId,
// //       'seat_count': newCount,
// //     });
// //   }
// //
// //   void _onAssignRoomAdmin(AssignRoomAdminEvent e, Emitter<LiveRoomState> emit) {
// //     _realtime.send({
// //       'type':    'room.assign_admin',
// //       'room_id': state.roomId,
// //       'user_id': e.userId,
// //       'grant':   e.grant,
// //     });
// //     // Update local state immediately
// //     if (e.grant) {
// //       emit(state.copyWith(roomAdminId: e.userId));
// //     } else if (state.roomAdminId == e.userId) {
// //       emit(state.copyWith(roomAdminId: ''));
// //     }
// //   }
// //
// //   Future<void> close() async {
// //     _heartbeatTimer?.cancel();
// //     _viewerCountTimer?.cancel();
// //     _eventSub?.cancel();
// //     // Full engine release only on bloc close (app exiting or user logout)
// //     // Normal room transitions use dispose() which only leaves the channel
// //     await _agora.release();
// //     return super.close();
// //   }
// // }
// //
//
//
// // import 'dart:convert';
// // import 'dart:async';
// // import 'package:dexo_live/core/api/api_client.dart';
// // import 'package:dexo_live/core/di/injection.dart';
// // import 'package:flutter/material.dart';
// // import 'package:flutter_bloc/flutter_bloc.dart';
// //
// // import '../../../core/api/gift_api.dart';
// // import '../../../core/api/room_api.dart';
// // import '../../../core/models/ban_info.dart';
// // import '../../../core/models/chat_message.dart';
// // import '../../../core/models/gift.dart';
// // import '../../../core/models/gift_animation.dart';
// // import '../../../core/models/pk_session.dart';
// // import '../../../core/models/realtime_event.dart';
// // import '../../../core/models/room_seat.dart';
// // import 'package:dio/dio.dart';
// // import '../../../core/services/agora_service.dart';
// // import '../../../core/services/beauty_service.dart';
// // import '../../../core/services/realtime_service.dart';
// // import '../widgets/audio_seat_board.dart' show kSeatEmojis;
// // import '../../party_video/party_video_api.dart';
// //
// // part 'live_room_event.dart';
// // part 'live_room_state.dart';
// //
// // class LiveRoomBloc extends Bloc<LiveRoomEvent, LiveRoomState> {
// //   final RealtimeService _realtime;
// //   final RoomApi         _roomApi;
// //   final GiftApi         _giftApi;
// //   final AgoraService    _agora;
// //
// //   final BeautyService  _beauty    = BeautyService();
// //   final PartyVideoApi  _videoApi  = PartyVideoApi(client: getIt<ApiClient>());
// //
// //   AgoraService    get agora    => _agora;
// //   BeautyService   get beauty   => _beauty;
// //   RealtimeService get realtime => _realtime;
// //
// //   StreamSubscription<RealtimeEvent>? _eventSub;
// //   Map<String, dynamic>?               _pendingSeatData;
// //   List<CallParticipant>                _pendingCallParticipants = [];
// //   Timer? _heartbeatTimer;
// //   Timer? _viewerCountTimer;
// //   bool   _roomJoinSent  = false;
// //   bool   _joinCancelled = false; // set true when LeaveRoomEvent fires mid-join
// //   bool   _isHostInBackground = false;
// //   void Function(Map<String, dynamic>)? onGlobalNotify; // true while host has minimised the app
// //   String? _previousRoomId;
// //   CancelToken _cancelToken = CancelToken(); // cancelled on leave to free connection pool      // room we were in before this join (for deferred WS leave)
// //
// //   LiveRoomBloc({
// //     required RealtimeService realtime,
// //     required RoomApi         roomApi,
// //     required GiftApi         giftApi,
// //     required AgoraService    agora,
// //   })  : _realtime = realtime,
// //         _roomApi  = roomApi,
// //         _giftApi  = giftApi,
// //         _agora    = agora,
// //         super(const LiveRoomState()) {
// //     on<JoinRoomEvent>(_onJoin);
// //     on<LeaveRoomEvent>(_onLeave);
// //     on<SetHostBackgroundEvent>((e, _) => _isHostInBackground = e.isInBackground);
// //     on<VerifyRoomStillLiveEvent>(_onVerifyRoom);
// //     on<AgoraJoinedEvent>(_onAgoraJoined);
// //     on<AgoraRemoteUserJoinedEvent>(_onRemoteJoined);
// //     on<AgoraRemoteUserLeftEvent>(_onRemoteLeft);
// //     on<AgoraRemoteVideoMutedEvent>(_onRemoteVideoMuted);
// //     on<RealtimeEventReceived>(_onRealtime);
// //     on<SendChatEvent>(_onSendChat);
// //     on<SendGiftEvent>(_onSendGift);
// //     on<SeatTapEvent>(_onSeatTap);
// //     on<SeatRequestApproveEvent>(_onSeatApprove);
// //     on<GiftAnimationDoneEvent>(_onGiftDone);
// //     on<KickFromRoomEvent>(_onKickFromRoom);
// //     on<BanFromRoomEvent>(_onBanFromRoom);
// //     on<LockSeatEvent>(_onLockSeat);
// //     on<DeboardSeatEvent>(_onDeboardSeat);
// //     on<ToggleMuteEvent>(_onToggleMute);
// //     on<ToggleLocalAudioMuteEvent>(_onToggleLocalAudioMute);
// //     on<MuteCoHostEvent>(_onMuteCoHost);
// //     on<ToggleAutoJoinEvent>(_onToggleAutoJoin);
// //     on<IncreaseSeatCountEvent>(_onIncreaseSeatCount);
// //     on<AssignRoomAdminEvent>(_onAssignRoomAdmin);
// //     on<OpenBeautyPanelEvent>((_,__) {});
// //     on<RequestCallJoinEvent>(_onRequestCall);
// //     on<RespondCallRequestEvent>(_onRespondCall);
// //     on<LeaveCallEvent>(_onLeaveCall);
// //     on<KickFromCallEvent>(_onKickFromCall);
// //     on<CallToggleCameraEvent>(_onCallToggleCamera);
// //     on<CallToggleMuteEvent>(_onCallToggleMute);
// //     on<StartPkSearchEvent>(_onStartPk);
// //     on<StartRandomPkSearchEvent>(_onStartRandomPk);
// //     on<StopRandomPkSearchEvent>(_onStopRandomPk);
// //     on<PkEngineReadyEvent>((_, emit) => emit(state.copyWith(pkEngineReady: true)));
// //     on<DismissPkInviteEvent>((_, emit) => emit(state.copyWith(clearPkInvite: true)));
// //     on<RespondPkInviteEvent>((e, emit) {
// //       _realtime.respondPk(e.pkSessionId, e.accepted);
// //       emit(state.copyWith(clearRandomPkInvite: true));
// //     });
// //     on<FollowHostEvent>(_onFollowHost);
// //     on<ToggleCameraEvent>(_onToggleCamera);
// //     on<SwitchCameraEvent>(_onSwitchCamera);
// //     on<SendSeatEmojiEvent>(_onSendSeatEmoji);
// //     on<SeatEmojiClearEvent>((e, emit) {
// //       final updated = Map<int, String>.from(state.seatEmojis)..remove(e.seatIndex);
// //       emit(state.copyWith(seatEmojis: updated));
// //     });
// //     on<ToggleChatVisibilityEvent>((_, emit) =>
// //         emit(state.copyWith(chatVisible: !state.chatVisible)));
// //     on<ToggleScreenShareEvent>(_onToggleScreenShare);
// //     on<PlayPartyVideoEvent>(_onPlayVideo);
// //     on<PausePartyVideoEvent>(_onPauseVideo);
// //     on<ResumePartyVideoEvent>(_onResumeVideo);
// //     on<SeekPartyVideoEvent>(_onSeekVideo);
// //     on<StopPartyVideoEvent>(_onStopVideo);
// //     on<VideoPositionUpdateEvent>((e, emit) =>
// //         emit(state.copyWith(videoPosition: e.position)));
// //     on<SetYoutubeUrlEvent>((e, emit) => emit(state.copyWith(partyVideoUrl: e.url)));
// //     on<UpdateVideoBoxOffsetEvent>((e, emit) =>
// //         emit(state.copyWith(videoBoxOffset: e.offset)));
// //   }
// //
// //   // ── Join ──────────────────────────────────────────────────────────────────
// //
// //   Future<void> _onJoin(JoinRoomEvent e, Emitter<LiveRoomState> emit) async {
// //     // Reset cancellation flag and create fresh cancel token for this join
// //     _joinCancelled = false;
// //     _cancelToken   = CancelToken();
// //
// //     emit(state.copyWith(
// //       isLoading:           true,
// //       roomId:              e.roomId,
// //       isHost:              e.isHost,
// //       // Apply password immediately so it shows as soon as room opens
// //       roomPassword:        e.roomPassword,
// //       isPasswordProtected: e.roomPassword != null,
// //     ));
// //
// //     _eventSub?.cancel();
// //     _roomJoinSent = false;
// //     _eventSub = _realtime.events.listen((ev) {
// //       add(RealtimeEventReceived(ev));
// //       // NOTE: previously this re-sent `room.join` on every 'connected' event
// //       // (including WS reconnects after a network blip), which made the
// //       // server re-broadcast `user.joined` to everyone else each time —
// //       // causing the "X joined" chat message to repeat. The join-on-connect
// //       // flow below (after Agora joins) already sends the join exactly once
// //       // and sets `_roomJoinSent`, so no resend is needed here on reconnect.
// //     });
// //
// //     // Store previous room — WS leave/join happens AFTER Agora joins
// //     // This prevents leaving the old WS room before the user is fully on the new one
// //     _previousRoomId = state.roomId.isNotEmpty ? state.roomId : null;
// //     // Do NOT send room.join yet — deferred until after Agora joins successfully
// //
// //     Future.microtask(() async {
// //       try {
// //         final viewers = await _roomApi.getRoomViewers(e.roomId);
// //         if (!isClosed) {
// //           add(RealtimeEventReceived(RealtimeEvent(
// //             type: 'viewers.loaded',
// //             data: {'viewers': viewers},
// //           )));
// //         }
// //       } catch (_) {}
// //     });
// //
// //     if (e.isHost) {
// //       _roomApi.heartbeat(e.roomId);
// //       _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
// //         _roomApi.heartbeat(e.roomId);
// //       });
// //     }
// //
// //     _viewerCountTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
// //       try {
// //         final count = await _roomApi.getViewerCount(e.roomId);
// //         if (!isClosed) emit(state.copyWith(viewerCount: count));
// //       } catch (_) {}
// //     });
// //
// //     try {
// //       final roomData = await _roomApi.getRoom(e.roomId, cancelToken: _cancelToken);
// //
// //       // Check if user swiped away while we were fetching
// //       if (_joinCancelled || isClosed) return;
// //
// //       // Use cached gifts if already loaded — gifts never change per session
// //       final gifts = state.availableGifts.isNotEmpty
// //           ? state.availableGifts
// //           : await _giftApi.getGifts();
// //
// //       if (_joinCancelled || isClosed) return;
// //       final roomJson    = roomData['room'] as Map<String, dynamic>;
// //       final isProtected = roomJson['is_password_protected'] as bool? ?? false;
// //       final roomPwd     = roomData['room_password'] as String?;
// //       final type        = _parseType(roomJson['type'] as String? ?? 'video');
// //       final seats    = List.generate(
// //         roomJson['seat_count'] as int? ?? 16,
// //         RoomSeat.empty,
// //       );
// //
// //       final token   = e.agoraToken ?? roomData['agora_token'] as String?;
// //       final channel = e.channelId  ?? roomJson['agora_channel_id'] as String?;
// //       final uid     = int.tryParse(roomData['current_user_id'].toString()) ?? 0;
// //       final hostUid = (roomJson['host'] as Map<String, dynamic>?)?['id'] as int?;
// //
// //       // Build initial seats: prefer room.state data (already applied to state.seats)
// //       // over the empty seats from getRoom(). room.state always has occupant data;
// //       // getRoom() only returns seat_count with empty seats.
// //       List<RoomSeat> initialSeats;
// //       if (state.seats.any((s) => s.userId != null)) {
// //         // room.state already applied occupant data — keep it, just extend if needed
// //         initialSeats = List<RoomSeat>.from(state.seats);
// //         final neededCount = roomJson['seat_count'] as int? ?? 16;
// //         while (initialSeats.length < neededCount) {
// //           initialSeats.add(RoomSeat.empty(initialSeats.length));
// //         }
// //       } else if (_pendingSeatData != null) {
// //         // room.state arrived but wasn't applied yet — apply now
// //         initialSeats = _applySeatsData(seats, _pendingSeatData!);
// //       } else {
// //         // No seat data from room.state yet — start empty, room.state will fill it
// //         initialSeats = seats;
// //       }
// //       _pendingSeatData = null;
// //
// //       // Prefer call participants already in state (from room.state) over pending list.
// //       // This prevents video room participants from disappearing after getRoom() completes.
// //       final initialCallParticipants = state.callParticipants.isNotEmpty
// //           ? state.callParticipants        // room.state already applied — keep it
// //           : _pendingCallParticipants.isNotEmpty
// //               ? _pendingCallParticipants  // pending from room.state — apply now
// //               : const <CallParticipant>[];
// //       _pendingCallParticipants = [];
// //
// //       emit(state.copyWith(
// //         isLoading:           false,
// //         roomType:            type,
// //         host:                roomJson['host'] as Map<String, dynamic>?,
// //         channelId:           channel,
// //         agoraToken:          token,
// //         hostUid:             hostUid,
// //         availableGifts:      gifts,
// //         seats:               initialSeats,
// //         currentUserId:       roomData['current_user_id'].toString(),
// //         isFollowingHost:     roomData['is_following'] as bool? ?? false,
// //         currentBgUrl: (roomData['current_bg_url'] as String?) ?? state.currentBgUrl,
// //         currentUsername:     roomData['current_username']  as String? ?? '',
// //         currentUserAvatar:   roomData['current_user_avatar'] as String?,
// //         currentUserLevel:    roomData['current_user_level']    as int? ?? state.currentUserLevel,
// //         userCoinBalance:     roomData['user_coin_balance']     as int? ?? 0,
// //         hostDiamondBalance:  roomData['host_diamond_balance']  as int? ?? 0,
// //         viewerCount:         state.viewerCount > 0
// //             ? state.viewerCount
// //             : (roomData['viewer_count'] as int? ?? 0),
// //         callParticipants:    initialCallParticipants,
// //         isPasswordProtected: isProtected,
// //         roomPassword:        roomPwd,
// //       ));
// //
// //       // FIX 3: Joiner sees their own join message locally.
// //       // Server broadcasts user.joined to everyone EXCEPT the joining user,
// //       // so the joiner never receives it — add it locally here.
// //       if (!e.isHost) {
// //         final selfJoin = ChatMessage.system(
// //           userId:     roomData['current_user_id'].toString(),
// //           username:   roomData['current_username'] as String? ?? '',
// //           avatarUrl:  roomData['current_user_avatar'] as String?,
// //           systemType: 'joined',
// //         );
// //         final chats = List<ChatMessage>.from(state.chatMessages)..add(selfJoin);
// //         emit(state.copyWith(chatMessages: chats));
// //       }
// //
// //       final isVideo = type == RoomType.video;
// //       await _agora.initialize(isVideo: isVideo);
// //
// //       _agora.onJoinedChannel    = () => add(AgoraJoinedEvent());
// //       _agora.onUserJoined       = (u) => add(AgoraRemoteUserJoinedEvent(u));
// //       _agora.onUserOffline      = (u) => add(AgoraRemoteUserLeftEvent(u));
// //       _agora.onRemoteVideoMuted = (uid, muted) => add(AgoraRemoteVideoMutedEvent(uid, muted));
// //       _agora.onError            = (msg) {
// //         debugPrint('[LiveRoomBloc] Agora error: $msg');
// //         if (!isClosed) {
// //           add(RealtimeEventReceived(RealtimeEvent(
// //             type: 'agora.error',
// //             data: {'message': msg},
// //           )));
// //         }
// //       };
// //       _agora.onUserSpeaking = (uid) {
// //         // Check if host is speaking
// //         if (uid == state.hostUid) {
// //           emit(state.copyWith(isHostSpeaking: true));
// //           Future.delayed(const Duration(milliseconds: 800), () {
// //             if (!isClosed) emit(state.copyWith(isHostSpeaking: false));
// //           });
// //           return;
// //         }
// //         // Check seat participants
// //         final seats = List<RoomSeat>.from(state.seats);
// //         for (var i = 0; i < seats.length; i++) {
// //           final seat = seats[i];
// //           if (seat.agoraUid == null) continue;
// //           if (seat.agoraUid == uid) {
// //             if (seat.isMuted) return;
// //             seats[i] = seat.copyWith(isSpeaking: true);
// //             emit(state.copyWith(seats: seats));
// //             Future.delayed(const Duration(milliseconds: 600), () {
// //               if (!isClosed) {
// //                 final resetSeats  = List<RoomSeat>.from(state.seats);
// //                 final currentSeat = resetSeats[i];
// //                 if (currentSeat.agoraUid == uid) {
// //                   resetSeats[i] = currentSeat.copyWith(isSpeaking: false);
// //                   emit(state.copyWith(seats: resetSeats));
// //                 }
// //               }
// //             });
// //             break;
// //           }
// //         }
// //       };
// //
// //       if (token != null && channel != null) {
// //         // Final cancellation check before Agora join
// //         if (_joinCancelled || isClosed) return;
// //         debugPrint('[LiveRoomBloc] 🔑 Token: ${token.length > 8 ? "${token.substring(0, 8)}…" : "***"}'); // never log full token
// //         debugPrint('[LiveRoomBloc] 📡 Channel: $channel');
// //         debugPrint('[LiveRoomBloc] 👤 UID: $uid  isHost: ${e.isHost}');
// //         await _agora.joinChannel(
// //           token:     token,
// //           channelId: channel,
// //           uid:       uid,
// //           isHost:    e.isHost,
// //         );
// //
// //         // ── Agora joined — NOW switch WS rooms ──────────────────────────────
// //         // User is fully on the new stream. Leave old WS room and join new one.
// //         if (!_joinCancelled && !isClosed) {
// //           // Leave old room first
// //           if (_previousRoomId != null && _previousRoomId != e.roomId) {
// //             _realtime.leaveRoom(_previousRoomId!);
// //             debugPrint('[LiveRoomBloc] WS left old room: $_previousRoomId');
// //           }
// //           _previousRoomId = null;
// //
// //           // Join new room
// //           if (_realtime.isConnected) {
// //             _realtime.joinRoom(e.roomId);
// //             _roomJoinSent = true;
// //             debugPrint('[LiveRoomBloc] WS joined new room: ${e.roomId}');
// //           } else {
// //             _realtime.events
// //                 .where((ev) => ev.type == 'connected')
// //                 .first
// //                 .timeout(const Duration(seconds: 8),
// //                     onTimeout: () => RealtimeEvent.error('WS timeout'))
// //                 .then((_) {
// //               if (!_joinCancelled && !isClosed) {
// //                 _realtime.joinRoom(e.roomId);
// //                 _roomJoinSent = true;
// //               }
// //             });
// //           }
// //         }
// //       } else {
// //         debugPrint('[LiveRoomBloc] ❌ Cannot join — token=${token == null ? "null" : "***"} channel=$channel');
// //       }
// //     } catch (err) {
// //       // Ignore cancellation — user swiped away intentionally
// //       if (err is DioException && err.type == DioExceptionType.cancel) return;
// //
// //       final msg = err.toString().toLowerCase();
// //       if (msg.contains('ended') || msg.contains('404') ||
// //           msg.contains('not found') || msg.contains('has ended')) {
// //         emit(state.copyWith(isLoading: false, streamEnded: true));
// //       } else {
// //         emit(state.copyWith(isLoading: false));
// //       }
// //     }
// //   }
// //
// //   // ── Leave ─────────────────────────────────────────────────────────────────
// //
// //   Future<void> _onLeave(LeaveRoomEvent e, Emitter<LiveRoomState> emit) async {
// //     // Cancel any in-progress join immediately — frees Dio connection pool
// //     _joinCancelled = true;
// //     _cancelToken.cancel('room_left');
// //
// //     _heartbeatTimer?.cancel();
// //     _heartbeatTimer = null;
// //     _viewerCountTimer?.cancel();
// //     _viewerCountTimer = null;
// //
// //     // Cancel event subscription IMMEDIATELY — critical for feed mode.
// //     // The 200ms delay was causing old bloc to still receive WS events
// //     // while the new room's bloc was already joining. This caused gifts/chat
// //     // to route to the wrong room on the server.
// //     _eventSub?.cancel();
// //     _eventSub = null;
// //
// //     if (state.isHost) {
// //       // Step 1: Broadcast stream.end to all audience FIRST — before disconnecting
// //       // This ensures audience gets the signal before WS closes
// //       if (_roomJoinSent) {
// //         _realtime.sendStreamEnd(e.roomId);
// //         await Future.delayed(const Duration(milliseconds: 300));
// //       }
// //
// //       // Step 2: Call REST to mark room ended and get reward
// //       try {
// //         final result = await _roomApi.endRoom(e.roomId);
// //         final reward = result['diamond_reward'] as int? ?? 0;
// //         if (reward > 0) emit(state.copyWith(diamondReward: reward));
// //       } catch (_) {}
// //     }
// //
// //     // If user was in a call, send call.leave BEFORE room.leave
// //     // so other participants' tiles disappear immediately
// //     if (state.isMeInCall && _roomJoinSent) {
// //       _realtime.leaveCall(e.roomId);
// //       debugPrint('[LiveRoomBloc] call.leave sent before room.leave');
// //       await Future.delayed(const Duration(milliseconds: 100));
// //     }
// //
// //     // Send WS leave only if we successfully joined WS
// //     if (_roomJoinSent) {
// //       _realtime.leaveRoom(e.roomId);
// //       debugPrint('[LiveRoomBloc] WS leave sent for \${e.roomId}');
// //     }
// //     _roomJoinSent  = false;
// //     _previousRoomId = null;
// //
// //     await _agora.dispose();
// //   }
// //
// //   // ── Verify room still live after background resume ────────────────────────
// //
// //   Future<void> _onVerifyRoom(VerifyRoomStillLiveEvent e, Emitter<LiveRoomState> emit) async {
// //     try {
// //       final room = await _roomApi.getRoom(e.roomId);
// //       final status = room['status'] as String? ?? 'live';
// //       if (status == 'ended') {
// //         debugPrint('[LiveRoomBloc] Room confirmed ended by server — showing dialog');
// //         emit(state.copyWith(streamEnded: true));
// //       } else {
// //         debugPrint('[LiveRoomBloc] Room still live after resume ✓');
// //       }
// //     } on DioException catch (err) {
// //       // Only treat 404 (room not found) as stream ended
// //       // Transient network errors (connection timeout, etc.) are NOT treated
// //       // as stream ended — this was causing hosts to see "stream ended" after
// //       // accepting call requests if the network hiccuped briefly
// //       if (err.response?.statusCode == 404) {
// //         debugPrint('[LiveRoomBloc] Room 404 — confirming stream ended');
// //         emit(state.copyWith(streamEnded: true));
// //       } else {
// //         debugPrint('[LiveRoomBloc] Room verify failed transiently ($err) — ignoring, room still live');
// //         // Do not set streamEnded — transient error, room is still live
// //       }
// //     } catch (err) {
// //       // Unknown error — log and ignore, don't end stream
// //       debugPrint('[LiveRoomBloc] Room verify unknown error ($err) — ignoring');
// //     } finally {
// //       _isHostInBackground = false;
// //     }
// //   }
// //
// //   // ── Agora callbacks ───────────────────────────────────────────────────────
// //
// //   void _onAgoraJoined(AgoraJoinedEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(agoraJoined: true));
// //   }
// //
// //   void _onRemoteJoined(AgoraRemoteUserJoinedEvent e, Emitter<LiveRoomState> emit) {
// //     // Screen share for audio board is now WebView-based (no Agora video track)
// //     // So we don't set screenShareUid here anymore
// //     if (state.roomType == RoomType.video) {
// //       if (e.uid == state.hostUid) {
// //         emit(state.copyWith(remoteHostUid: e.uid, remoteHostCameraOff: false));
// //       }
// //       // Note: camera state is updated via _onRemoteVideoMuted when Agora
// //       // reports whether the remote user is publishing video or not.
// //       // We do NOT set isCameraOff here — let Agora tell us the actual state.
// //     } else {
// //       final uids = List<int>.from(state.remoteAudioUids)..add(e.uid);
// //       emit(state.copyWith(remoteAudioUids: uids));
// //     }
// //   }
// //
// //   void _onRemoteLeft(AgoraRemoteUserLeftEvent e, Emitter<LiveRoomState> emit) {
// //     if (state.screenShareUid == e.uid) {
// //       emit(state.copyWith(clearScreenShare: true));
// //       return;
// //     }
// //     if (state.remoteHostUid == e.uid) {
// //       emit(state.copyWith(remoteHostUid: null));
// //     }
// //     final uids = List<int>.from(state.remoteAudioUids)..remove(e.uid);
// //     emit(state.copyWith(remoteAudioUids: uids));
// //   }
// //
// //   void _onRemoteVideoMuted(AgoraRemoteVideoMutedEvent e, Emitter<LiveRoomState> emit) {
// //     if (e.uid == state.remoteHostUid || e.uid == state.hostUid) {
// //       emit(state.copyWith(remoteHostCameraOff: e.isMuted));
// //       return;
// //     }
// //     // Update call participant camera state based on Agora's report
// //     // This is the source of truth — fires for ALL remote users including
// //     // those already publishing when a new viewer joins
// //     final participants = state.callParticipants.map((p) {
// //       if (p.uid == e.uid) return p.copyWith(isCameraOff: e.isMuted);
// //       return p;
// //     }).toList();
// //     if (participants.toString() != state.callParticipants.toString()) {
// //       emit(state.copyWith(callParticipants: participants));
// //     }
// //   }
// //
// //   Future<void> _onRealtime(RealtimeEventReceived e, Emitter<LiveRoomState> emit) async {
// //     final ev = e.event;
// //     // Global filter: drop any broadcast event that includes a room_id
// //     // that doesn't match our current room (catches cross-room leakage during transitions)
// //     final evRoomId = ev.data['room_id'] as String?;
// //     if (evRoomId != null && state.roomId.isNotEmpty && evRoomId != state.roomId) {
// //       debugPrint('[LiveRoomBloc] Dropped ${ev.type} from wrong room $evRoomId');
// //       return;
// //     }
// //
// //     switch (ev.type) {
// //       case 'chat.message':
// //         // room_id filter already applied above
// //         final incoming = ChatMessage.fromJson(ev.data);
// //         final existing = List<ChatMessage>.from(state.chatMessages);
// //         existing.add(incoming);
// //         if (existing.length > 200) existing.removeAt(0);
// //         emit(state.copyWith(chatMessages: existing));
// //
// //       case 'balance.update':
// //         final newCoins = ev.data['coin_balance'] as int?;
// //         if (newCoins != null) emit(state.copyWith(userCoinBalance: newCoins));
// //
// //       case 'diamond.update':
// //         final diamonds = ev.data['diamond_balance'] as int?;
// //         if (diamonds != null) emit(state.copyWith(hostDiamondBalance: diamonds));
// //
// //       case 'gift.error':
// //         emit(state.copyWith(
// //           giftError: ev.data['message'] as String? ?? 'Not enough coins.',
// //         ));
// //         Future.delayed(const Duration(seconds: 3), () {
// //           if (!isClosed) add(RealtimeEventReceived(
// //               RealtimeEvent(type: '_clear_gift_error', data: {})));
// //         });
// //
// //       case '_clear_gift_error':
// //         emit(state.copyWith(clearGiftError: true));
// //
// //       case 'gift.animation':
// //         final animation    = GiftAnimation.fromJson(ev.data);
// //         final targetUserId = ev.data['target_user_id']?.toString();
// //         final coins        = (ev.data['coins'] ?? 0) as int;
// //         final seats        = List<RoomSeat>.from(state.seats);
// //
// //         if (targetUserId != null) {
// //           for (var i = 0; i < seats.length; i++) {
// //             if (seats[i].userId == targetUserId) {
// //               seats[i] = seats[i].copyWith(giftCoins: seats[i].giftCoins + coins);
// //               break;
// //             }
// //           }
// //         }
// //
// //         // Resolve target name from seats first, fallback to host
// //         final tid = ev.data['target_user_id']?.toString();
// //         String targetName;
// //         if (tid != null) {
// //           final seat = state.seats.where((s) => s.userId == tid).firstOrNull;
// //           targetName = (seat?.username?.isNotEmpty == true)
// //               ? seat!.username!
// //               : (state.host?['display_name'] as String? ??
// //                  state.host?['username']     as String? ?? 'Host');
// //         } else {
// //           targetName = state.host?['display_name'] as String? ??
// //                        state.host?['username']     as String? ?? 'Host';
// //         }
// //
// //         final senderLvl = ((ev.data['sender_level'] as int?) ?? 0);
// //         final giftMsg = ChatMessage.gift(
// //           senderId:      animation.senderId,
// //           senderName:    animation.senderName,
// //           senderAvatar:  animation.senderAvatar.isNotEmpty
// //               ? animation.senderAvatar : null,
// //           giftName:      animation.giftName,
// //           giftThumbnail: animation.giftThumbnail,
// //           quantity:      animation.quantity,
// //           targetName:    targetName,
// //           senderLevel:   senderLvl > 0 ? senderLvl : 1,
// //         );
// //         final giftChats = List<ChatMessage>.from(state.chatMessages)..add(giftMsg);
// //         if (giftChats.length > 200) giftChats.removeAt(0);
// //         emit(state.copyWith(
// //           activeGift:   animation,
// //           seats:        seats,
// //           chatMessages: giftChats,
// //         ));
// //         break;
// //
// //       case 'viewers.loaded':
// //         final list = ev.data['viewers'] as List? ?? [];
// //         emit(state.copyWith(
// //           activeViewers: list
// //               .map((v) => Map<String, dynamic>.from(v as Map))
// //               .toList(),
// //         ));
// //
// //       case 'user.joined':
// //         final joinedUserId = ev.data['user_id']?.toString() ?? '';
// //         // Skip own join event
// //         if (joinedUserId == state.currentUserId) break;
// //         // Skip host's join event — host is not a "viewer joining"
// //         final hostId = state.host?['id']?.toString();
// //         if (hostId != null && joinedUserId == hostId) break;
// //
// //         final joined = {
// //           'user_id':  ev.data['user_id'],
// //           'username': ev.data['username'] as String? ?? '',
// //           'avatar':   ev.data['avatar']   as String? ?? '',
// //           'level':    ev.data['level']    as int?    ?? 1,
// //         };
// //         final newViewers = List<Map<String, dynamic>>.from(state.activeViewers);
// //         if (!newViewers.any((v) => v['user_id'] == joined['user_id'])) {
// //           newViewers.add(joined);
// //         }
// //         final joinLevel = ((ev.data['level'] as int?) ?? 0);
// //         final joinMsg = ChatMessage.system(
// //           userId:     joinedUserId,
// //           username:   ev.data['username'] as String? ?? '',
// //           avatarUrl:  ev.data['avatar']   as String?,
// //           systemType: 'joined',
// //           userLevel:  joinLevel > 0 ? joinLevel : 1,
// //         );
// //         final joinChats = List<ChatMessage>.from(state.chatMessages)..add(joinMsg);
// //         if (joinChats.length > 200) joinChats.removeAt(0);
// //         final joinedVc = ev.data['viewer_count'] as int?;
// //         emit(state.copyWith(
// //           viewerCount:   joinedVc ?? (state.viewerCount + 1),
// //           activeViewers: newViewers,
// //           chatMessages:  joinChats,
// //         ));
// //
// //       case 'user.left':
// //         final leftId  = ev.data['user_id'];
// //         final updated = state.activeViewers
// //             .where((v) => v['user_id'] != leftId)
// //             .toList();
// //         final leftMsg = ChatMessage.system(
// //           userId:     leftId.toString(),
// //           username:   ev.data['username'] as String? ?? '',
// //           systemType: 'left',
// //         );
// //         final leftChats = List<ChatMessage>.from(state.chatMessages)..add(leftMsg);
// //         if (leftChats.length > 200) leftChats.removeAt(0);
// //         final leftVc = ev.data['viewer_count'] as int?;
// //         final vc     = leftVc ?? (state.viewerCount - 1);
// //         emit(state.copyWith(
// //           viewerCount:   vc < 0 ? 0 : vc,
// //           activeViewers: updated,
// //           chatMessages:  leftChats,
// //         ));
// //
// //       case 'seat.request':
// //         emit(state.copyWith(
// //           pendingSeatRequest: SeatRequest(
// //             userId:    ev.data['user_id'].toString(),
// //             username:  ev.data['username'] as String? ?? '',
// //             avatarUrl: ev.data['avatar']   as String?,
// //             seatIndex: ev.data['seat_index'] as int? ?? 0,
// //           ),
// //         ));
// //
// //       case 'seat.error':
// //         emit(state.copyWith(
// //           giftError: ev.data['message'] as String? ?? 'Cannot request seat.',
// //         ));
// //         Future.delayed(const Duration(seconds: 3), () {
// //           if (!isClosed) add(RealtimeEventReceived(
// //               RealtimeEvent(type: '_clear_gift_error', data: {})));
// //         });
// //
// //       case 'seat.lock_changed':
// //         final lockIdx  = ev.data['seat_index'] as int? ?? -1;
// //         final isLocked = ev.data['is_locked']  as bool? ?? false;
// //         if (lockIdx >= 0 && lockIdx < state.seats.length) {
// //           final seats = List<RoomSeat>.from(state.seats);
// //           seats[lockIdx] = seats[lockIdx].copyWith(isLocked: isLocked);
// //           emit(state.copyWith(seats: seats));
// //         }
// //
// //       case 'seat.deboarded':
// //         final dIdx = ev.data['seat_index'] as int? ?? -1;
// //         if (dIdx >= 0) {
// //           _agora.setClientRole(false);
// //           final seats = List<RoomSeat>.from(state.seats);
// //           if (dIdx < seats.length) seats[dIdx] = RoomSeat.empty(dIdx);
// //           emit(state.copyWith(seats: seats, seatRequestPending: false));
// //         }
// //
// //       case 'agora.demote':
// //         await _agora.setClientRole(false);
// //
// //       case 'seat.assigned':
// //         emit(state.copyWith(seatRequestPending: false));
// //         _updateSeat(ev.data, emit);
// //
// //       case 'seat.vacated':
// //         _clearSeat(ev.data, emit);
// //
// //       case 'seat.muted':
// //         final index = ev.data['seat_index'] as int? ?? -1;
// //         final muted = ev.data['is_muted']   as bool? ?? false;
// //         if (index >= 0 && index < state.seats.length) {
// //           final seats = List<RoomSeat>.from(state.seats);
// //           seats[index] = seats[index].copyWith(isMuted: muted);
// //           emit(state.copyWith(seats: seats));
// //         }
// //         break;
// //
// //       case 'seat.response':
// //         emit(state.copyWith(seatRequestPending: false));
// //         if (ev.data['accepted'] == true) _agora.setClientRole(true, publishCamera: false);
// //
// //       case 'pk.random_invite':
// //         // TARGET host receives this — show the top-right PkInviteOverlay
// //         // (same overlay used for regular PK invites)
// //         if (state.isHost) {
// //           emit(state.copyWith(
// //             pendingPkInvite: Map<String, dynamic>.from(ev.data),
// //           ));
// //           // Auto-decline after 5 seconds if not acted on
// //           final inviteId = (ev.data['pk_session_id'] as String?) ?? '';
// //           Future.delayed(const Duration(seconds: 6), () {
// //             if (!isClosed && state.pendingPkInvite != null) {
// //               if (inviteId.isNotEmpty) _realtime.respondPk(inviteId, false);
// //               emit(state.copyWith(clearPkInvite: true));
// //             }
// //           });
// //         }
// //
// //       case 'pk.random_searching':
// //         // CHALLENGER receives this — server found a target and is waiting
// //         // Just update the PK panel search status (no popup needed)
// //         debugPrint('[PK] Searching: target=${ev.data['target_name']}');
// //
// //       case 'pk.invite':
// //         if (!state.isHost) {
// //           emit(state.copyWith(
// //             pendingPkInvite: Map<String, dynamic>.from(ev.data),
// //           ));
// //         }
// //
// //       case 'pk.running':
// //         // Audience joining a room where PK is already running
// //         // Build a PkSession from the running data and join the PK channel
// //         final runningSession = PkSession.fromJson(ev.data);
// //         emit(state.copyWith(
// //           pkBlocked:   true,
// //           pkSession:   runningSession,
// //           pkChannelId: runningSession.pkChannelId,
// //         ));
// //
// //         // Set opponent stream for split screen — no channel switching needed
// //         // Left side: current room's host (already subscribed via main channel)
// //         // Right side: opponent host via their channel
// //         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
// //         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
// //         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
// //         if (opponentChannelId.isNotEmpty) {
// //           emit(state.copyWith(
// //             pkOpponentChannelId: opponentChannelId,
// //             pkOpponentToken:     opponentToken,
// //             pkOpponentStreamUid: opponentUid,
// //           ));
// //           _agora.onPkEngineReady = () {
// //             if (!isClosed) add(PkEngineReadyEvent());
// //           };
// //           await _agora.startPkOpponentStream(
// //             channelId: opponentChannelId,
// //             token:     opponentToken,
// //             uid:       0,
// //           );
// //         }
// //         break;
// //
// //       case 'pk.full':
// //         emit(state.copyWith(clearPkInvite: true));
// //
// //       case 'pk.join_channel':
// //         // Host stays on own channel — second engine subscribes to opponent's channel
// //         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
// //         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
// //         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
// //         if (opponentChannelId.isNotEmpty) {
// //           emit(state.copyWith(
// //             pkOpponentChannelId: opponentChannelId,
// //             pkOpponentToken:     opponentToken,
// //             pkOpponentStreamUid: opponentUid,
// //             pkOpponentUid:       opponentUid,
// //           ));
// //           // Join opponent's channel as audience — uid=0 means anonymous
// //           _agora.onPkEngineReady = () {
// //             if (!isClosed) add(PkEngineReadyEvent());
// //           };
// //           await _agora.startPkOpponentStream(
// //             channelId: opponentChannelId,
// //             token:     opponentToken,
// //             uid:       0,
// //           );
// //         }
// //
// //       case 'pk.started':
// //         final pkSession = PkSession.fromJson(ev.data);
// //         final pkCh      = ev.data['pk_channel_id'] as String?;
// //         emit(state.copyWith(
// //           pkSession:   pkSession,
// //           pkChannelId: pkCh ?? state.pkChannelId,
// //           pkBlocked:   true,
// //         ));
// //
// //         // Set opponent stream info — no channel switching
// //         final pkOpponentCh  = ev.data['opponent_channel_id'] as String? ?? '';
// //         final pkOpponentTok = ev.data['opponent_token']      as String? ?? '';
// //         final pkOpponentUid = ev.data['opponent_uid']        as int?    ?? 0;
// //         if (pkOpponentCh.isNotEmpty) {
// //           emit(state.copyWith(
// //             pkOpponentChannelId: pkOpponentCh,
// //             pkOpponentToken:     pkOpponentTok,
// //             pkOpponentStreamUid: pkOpponentUid,
// //           ));
// //           _agora.onPkEngineReady = () {
// //             if (!isClosed) add(PkEngineReadyEvent());
// //           };
// //           await _agora.startPkOpponentStream(
// //             channelId: pkOpponentCh,
// //             token:     pkOpponentTok,
// //             uid:       0, // anonymous audience on opponent's channel
// //           );
// //         }
// //
// //       case 'pk.scores':
// //         if (state.pkSession != null) {
// //           final sc         = ev.data['scores']      as Map<String, dynamic>? ?? {};
// //           final tg         = ev.data['top_gifters'] as Map<String, dynamic>? ?? {};
// //           final pk         = state.pkSession!;
// //           final giftersA   = (tg[pk.roomAId] as List? ?? [])
// //               .whereType<Map<String, dynamic>>()
// //               .map(PkGifter.fromJson).toList();
// //           final giftersB   = (tg[pk.roomBId] as List? ?? [])
// //               .whereType<Map<String, dynamic>>()
// //               .map(PkGifter.fromJson).toList();
// //           emit(state.copyWith(
// //             pkSession: pk.copyWith(
// //               scoreA:      (sc[pk.roomAId] as num?)?.toInt() ?? pk.scoreA,
// //               scoreB:      (sc[pk.roomBId] as num?)?.toInt() ?? pk.scoreB,
// //               topGiftersA: giftersA.isNotEmpty ? giftersA : null,
// //               topGiftersB: giftersB.isNotEmpty ? giftersB : null,
// //             ),
// //           ));
// //         }
// //
// //       case 'pk.ended':
// //         if (state.pkSession != null) {
// //           final winnerRoom = ev.data['winner_room_id'] as String?;
// //           emit(state.copyWith(
// //             pkSession: state.pkSession!.copyWith(
// //               winnerRoomId: winnerRoom, remainingSeconds: 0),
// //           ));
// //           Future.delayed(const Duration(seconds: 5), () {
// //             if (!isClosed) add(RealtimeEventReceived(
// //                 RealtimeEvent(type: 'pk.clear', data: {})));
// //           });
// //         } else {
// //           emit(state.copyWith(clearPk: true));
// //         }
// //
// //       case 'pk.clear':
// //         // Stop second engine and clear opponent stream
// //         _agora.stopPkOpponentStream();
// //         emit(state.copyWith(clearPk: true, clearPkOpponent: true));
// //         if (false && state.channelId != null && state.agoraToken != null) {
// //           // dead code — kept for reference only
// //           final channelId = state.channelId!;
// //           final token     = state.agoraToken!;
// //           final uid       = state.hostUid ?? int.tryParse(state.currentUserId) ?? 0;
// //           final amIHost   = state.isHost;
// //           Future.microtask(() async {
// //             await _agora.leaveChannel();
// //             await _agora.joinChannel(
// //               token: token, channelId: channelId,
// //               uid: uid, isHost: amIHost,
// //             );
// //           });
// //         }
// //         emit(state.copyWith(clearPk: true));
// //
// //       case 'call.request':
// //         if (state.isHost) {
// //           emit(state.copyWith(
// //             pendingCallRequest: CallRequest(
// //               userId:    ev.data['user_id'].toString(),
// //               username:  ev.data['username'] as String? ?? '',
// //               avatarUrl: ev.data['avatar']   as String?,
// //             ),
// //           ));
// //         }
// //
// //       case 'call.joined':
// //         final newParticipant = CallParticipant(
// //           uid:         ev.data['agora_uid'] as int?   ?? 0,
// //           userId:      ev.data['user_id'].toString(),
// //           username:    ev.data['username'] as String? ?? '',
// //           avatarUrl:   ev.data['avatar']    as String?,
// //           frameUrl:    ev.data['frame_url']  as String?,
// //           isCameraOff: true,
// //         );
// //         final participants = List<CallParticipant>.from(state.callParticipants);
// //         if (!participants.any((p) => p.userId == newParticipant.userId)) {
// //           participants.add(newParticipant);
// //         }
// //         emit(state.copyWith(callParticipants: participants));
// //
// //       case 'call.ws_dropped':
// //         // Participant WS dropped but may still be on Agora — keep tile, mark visually
// //         final droppedId = ev.data['user_id']?.toString() ?? '';
// //         final droppedList = state.callParticipants.map((p) {
// //           if (p.userId == droppedId) return p.copyWith(wsDropped: true);
// //           return p;
// //         }).toList();
// //         emit(state.copyWith(callParticipants: droppedList));
// //
// //       case 'call.left':
// //       case 'call.kicked':
// //         final leftUserId   = ev.data['user_id'].toString();
// //         final updatedParts = state.callParticipants
// //             .where((p) => p.userId != leftUserId).toList();
// //         final meShouldLeave = leftUserId == state.currentUserId;
// //         // Emit updated participants FIRST so host's callParticipants count is immediately correct
// //         emit(state.copyWith(
// //           callParticipants: updatedParts,
// //           isMeInCall: meShouldLeave ? false : state.isMeInCall,
// //           // Reset feedback so host can accept new requests
// //           clearCallRequest: meShouldLeave ? false : state.pendingCallRequest != null,
// //         ));
// //         if (meShouldLeave) {
// //           Future.microtask(() async {
// //             await _agora.setClientRole(false);
// //             await _agora.stopVideoPreview();
// //           });
// //         }
// //
// //       case 'call.accepted':
// //         emit(state.copyWith(
// //           isMeInCall: true, callRequestPending: false, isCameraOff: true));
// //         Future.microtask(() async {
// //           // Become broadcaster with mic ON, camera OFF
// //           // Camera is off by default — participant taps to turn on
// //           await _agora.setClientRole(true, publishCamera: false);
// //           // Explicitly mute local video so Agora knows camera is off
// //           await _agora.muteLocalVideo(true);
// //         });
// //
// //       case 'call.rejected':
// //         emit(state.copyWith(callRequestPending: false, callFeedback: 'rejected'));
// //
// //       case 'call.full':
// //         emit(state.copyWith(callRequestPending: false, callFeedback: 'full'));
// //
// //       case 'agora.error':
// //         final errMsg = ev.data['message'] as String? ?? 'Stream connection failed';
// //         debugPrint('[LiveRoomBloc] agora.error: $errMsg');
// //         // Do NOT set streamEnded here. Agora errors are often transient
// //         // (network blip, background suspend). Only the server's room.ended
// //         // event should end the stream. Setting streamEnded on every Agora
// //         // error caused the host's "Stream Ended" dialog to appear on minimize,
// //         // leading to accidental endRoom() calls.
// //
// //       case 'seat.emoji':
// //         final emojiSeatIdx   = ev.data['seat_index']  as int? ?? -1;
// //         final emojiIdx       = ev.data['emoji_index'] as int? ?? -1;
// //         if (emojiSeatIdx >= -1 && emojiIdx >= 0 && emojiIdx < kSeatEmojis.length) {
// //           final emojiChar = kSeatEmojis[emojiIdx];
// //           final updated   = Map<int, String>.from(state.seatEmojis);
// //           updated[emojiSeatIdx] = emojiChar;
// //           emit(state.copyWith(seatEmojis: updated));
// //           Future.delayed(const Duration(milliseconds: 2500), () {
// //             if (!isClosed) add(SeatEmojiClearEvent(emojiSeatIdx));
// //           });
// //         }
// //
// //       case 'video.play':
// //         final playUrl = ev.data['video_url'] as String? ?? '';
// //         final playPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
// //         final playTs  = ev.data['timestamp'] as int? ?? 0;
// //         // Compute adjusted position for network delay (~0.5s average)
// //         final adjustedPos = playPos + (playTs > 0
// //             ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - playTs).toDouble()
// //             : 0);
// //         emit(state.copyWith(
// //           partyVideoUrl:      playUrl,
// //           videoIsPlaying:     true,
// //           videoPosition:      adjustedPos.clamp(0, double.infinity),
// //           videoSyncTimestamp: playTs,
// //           isScreenSharing:    true,
// //         ));
// //
// //       case 'video.pause':
// //         final pausePos = (ev.data['position'] as num?)?.toDouble() ?? state.videoPosition;
// //         emit(state.copyWith(videoIsPlaying: false, videoPosition: pausePos));
// //
// //       case 'video.seek':
// //         final seekPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
// //         emit(state.copyWith(videoPosition: seekPos));
// //
// //       case 'video.stop':
// //         emit(state.copyWith(clearVideo: true));
// //
// //       case 'screen.share':
// //         final sharing = ev.data['sharing'] as bool? ?? false;
// //         final url     = ev.data['youtube_url'] as String?;
// //         if (sharing && url != null && url.isNotEmpty) {
// //           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: url));
// //         } else {
// //           emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
// //         }
// //
// //       case 'level.up':
// //         final newLvl   = ev.data['new_level'] as int? ?? 0;
// //         final lvlUid   = ev.data['user_id']   as int? ?? 0;
// //         // If it's the current user, update their level
// //         if (lvlUid.toString() == state.currentUserId && newLvl > 0) {
// //           emit(state.copyWith(currentUserLevel: newLvl));
// //         }
// //         // Show level-up celebration in chat overlay
// //         emit(state.copyWith(levelUpEvent: LevelUpEvent(userId: lvlUid, level: newLvl)));
// //         Future.delayed(const Duration(seconds: 4), () {
// //           if (!isClosed) emit(state.copyWith(clearLevelUp: true));
// //         });
// //
// //       case 'viewer.count':
// //         final vc = ev.data['viewer_count'] as int?;
// //         if (vc != null) emit(state.copyWith(viewerCount: vc));
// //
// //       case 'room.bg_change':
// //         emit(state.copyWith(currentBgUrl: ev.data['bg_url'] as String?));
// //
// //       case 'global.notify':
// //         // Fire to UI layer via callback — let screen handle overlay
// //         onGlobalNotify?.call(ev.data);
// //
// //       case 'room.admin_off':
// //         // Admin force-stopped the stream — show special message to everyone
// //         emit(state.copyWith(
// //           streamEnded:  true,
// //           adminForcedOff: true,
// //         ));
// //
// //       case 'seat.force_mute':
// //         // Host forced our mic mute — apply locally via Agora
// //         final forceMute = ev.data['mute'] as bool? ?? true;
// //         if (ev.data['user_id'].toString() == state.currentUserId) {
// //           await _agora.muteLocalAudio(forceMute);
// //           emit(state.copyWith(isMuted: forceMute));
// //         }
// //
// //       case 'seat.gifts.update':
// //         // Update giftCoins directly on the seat model — simpler and reliable
// //         final giftUserId = ev.data['user_id']?.toString() ?? '';
// //         final giftTotal  = (ev.data['total_coins'] as num?)?.toInt() ?? 0;
// //         final giftSeats  = List<RoomSeat>.from(state.seats);
// //         final giftIdx    = giftSeats.indexWhere((s) => s.userId == giftUserId);
// //         if (giftIdx >= 0) {
// //           giftSeats[giftIdx] = giftSeats[giftIdx].copyWith(giftCoins: giftTotal);
// //           emit(state.copyWith(seats: giftSeats));
// //         }
// //         // Also keep seatGiftTotals updated for AudioSeatBoard prop
// //         final updatedGifts = Map<String, int>.from(state.seatGiftTotals);
// //         updatedGifts[giftUserId] = giftTotal;
// //         emit(state.copyWith(seatGiftTotals: updatedGifts));
// //
// //       case 'room.admin.changed':
// //         final adminUid  = ev.data['user_id']?.toString() ?? '';
// //         final isGranted = ev.data['is_admin'] as bool? ?? false;
// //         emit(state.copyWith(roomAdminId: isGranted ? adminUid : ''));
// //
// //       case 'room.admin.status':
// //         // Current user was granted/revoked admin
// //         final granted = ev.data['is_admin'] as bool? ?? false;
// //         if (granted) {
// //           emit(state.copyWith(roomAdminId: state.currentUserId));
// //           // Show notification
// //         }
// //
// //       case 'room.auto_join':
// //         emit(state.copyWith(autoJoinEnabled: ev.data['enabled'] as bool? ?? false));
// //
// //       case 'room.seat_count':
// //         final newCount = ev.data['seat_count'] as int? ?? state.seatCount;
// //         if (newCount > state.seatCount) {
// //           final expanded = List<RoomSeat>.from(state.seats);
// //           for (int i = state.seatCount; i < newCount; i++) {
// //             expanded.add(RoomSeat.empty(i));
// //           }
// //           emit(state.copyWith(seatCount: newCount, seats: expanded));
// //         }
// //
// //       case 'host.reconnecting':
// //         // Host lost WS — show reconnecting indicator to audience
// //         if (!state.isHost) {
// //           emit(state.copyWith(hostReconnecting: true));
// //         }
// //
// //       case 'host.reconnected':
// //         // Host reconnected — clear reconnecting indicator
// //         emit(state.copyWith(hostReconnecting: false));
// //
// //       case 'room.ended':
// //         // Clear reconnecting state if stream truly ended
// //         if (!state.isHost) emit(state.copyWith(hostReconnecting: false));
// //         // If the host receives room.ended while they're in the background,
// //         // it's almost certainly caused by the server closing the WS after the
// //         // OS suspended the app. Suppress it — the host is reconnecting and
// //         // the room should stay alive. Viewers (isHost == false) always see it.
// //         if (state.isHost && _isHostInBackground) {
// //           debugPrint('[LiveRoomBloc] room.ended suppressed — host is in background (transient WS drop)');
// //           break;
// //         }
// //         emit(state.copyWith(streamEnded: true));
// //
// //       case 'mod.kicked':
// //       case 'banned':
// //         emit(state.copyWith(
// //           isBanned: true,
// //           banInfo:  BanInfo.fromJson(ev.data),
// //         ));
// //
// //       case 'room.state':
// //         // Ignore if this event is for a different room (happens during fast swipes)
// //         final eventRoomId = ev.data['room_id'] as String?;
// //         if (eventRoomId != null &&
// //             state.roomId.isNotEmpty &&
// //             eventRoomId != state.roomId) {
// //           debugPrint('[LiveRoomBloc] Ignoring room.state for wrong room: $eventRoomId != ${state.roomId}');
// //           break;
// //         }
// //         final vc      = ev.data['viewer_count'] as int?;
// //         final rawChat = ev.data['recent_chat']  as List?;
// //
// //         // seats can arrive as Map (old WS format: {index: jsonString})
// //         // OR as Map of parsed objects (new WS format: {index: {user_id:...}})
// //         // Normalise to Map regardless
// //         final seatsRaw = ev.data['seats'];
// //         Map? rawSeats;
// //         if (seatsRaw is Map) {
// //           rawSeats = seatsRaw;
// //         } else if (seatsRaw is List) {
// //           // Convert list to index-keyed map
// //           rawSeats = { for (var i = 0; i < seatsRaw.length; i++) '$i': seatsRaw[i] };
// //         }
// //
// //         List<RoomSeat> updatedSeats = List<RoomSeat>.from(state.seats);
// //
// //         // Always apply seat data from room.state — late joiners must see all occupants.
// //         // Previously this stored seats as 'pending' when state.seats was empty,
// //         // which meant co-hosts/call participants were invisible to new joiners.
// //         if (rawSeats != null && rawSeats.isNotEmpty) {
// //           updatedSeats = _applySeatsData(updatedSeats, rawSeats);
// //           _pendingSeatData = null; // clear any pending — room.state is authoritative
// //         }
// //
// //         final history = (rawChat ?? [])
// //             .whereType<Map<String, dynamic>>()
// //             .map(ChatMessage.fromJson)
// //             .toList();
// //
// //         final rawCallParticipants = ev.data['call_participants'] as List?;
// //         List<CallParticipant> callParticipants = state.callParticipants;
// //         if (rawCallParticipants != null && rawCallParticipants.isNotEmpty) {
// //           callParticipants = rawCallParticipants
// //               .whereType<Map<String, dynamic>>()
// //               .map((p) => CallParticipant(
// //                     uid:         p['agora_uid'] as int? ??
// //                                  int.tryParse(p['user_id']?.toString() ?? '0') ?? 0,
// //                     userId:      p['user_id']?.toString() ?? '',
// //                     username:    p['username']  as String? ?? '',
// //                     avatarUrl:   p['avatar']    as String?,
// //                     frameUrl:    p['frame_url']  as String?,
// //                     isCameraOff: p['camera_off']      as bool? ?? true,
// //                     wsDropped:   p['ws_disconnected'] as bool? ?? false,
// //                   ))
// //               .toList();
// //
// //           // If getRoom hasn't completed yet (state.currentUserId empty),
// //           // cache for later so they aren't lost when getRoom emits
// //           if (state.currentUserId.isEmpty) {
// //             _pendingCallParticipants = callParticipants;
// //           }
// //         }
// //
// //         final bgUrl       = ev.data['current_bg_url'] as String?;
// //         final screenShare = ev.data['screen_share'] as Map<String, dynamic>?;
// //         final ssUrl = screenShare?['youtube_url'] as String?;
// //         if (screenShare != null && screenShare['sharing'] == true
// //             && ssUrl != null && ssUrl.isNotEmpty) {
// //           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: ssUrl));
// //         }
// //
// //         // Late joiner video sync
// //         final videoState = ev.data['video_state'] as Map<String, dynamic>?;
// //         if (videoState != null && videoState['video_url'] != null) {
// //           final vsUrl  = videoState['video_url'] as String;
// //           final vsPos  = (videoState['position'] as num?)?.toDouble() ?? 0;
// //           final vsTs   = videoState['timestamp'] as int? ?? 0;
// //           final vsPlay = videoState['is_playing'] as bool? ?? false;
// //           // Adjust for time elapsed since server recorded position
// //           final elapsed   = vsTs > 0
// //               ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - vsTs).toDouble()
// //               : 0.0;
// //           final syncedPos = vsPlay ? (vsPos + elapsed) : vsPos;
// //           emit(state.copyWith(
// //             partyVideoUrl:   vsUrl,
// //             videoIsPlaying:  vsPlay,
// //             videoPosition:   syncedPos.clamp(0, double.infinity),
// //             isScreenSharing: true,
// //           ));
// //         }
// //         // Apply seat_count from room.state (late joiners get current count)
// //         final newSeatCount = (ev.data['seat_count'] as num?)?.toInt() ?? state.seatCount;
// //         final newAutoJoin  = ev.data['auto_join'] as bool? ?? state.autoJoinEnabled;
// //
// //         // Expand seats list if seat count increased since we initialized
// //         if (newSeatCount > updatedSeats.length) {
// //           for (int i = updatedSeats.length; i < newSeatCount; i++) {
// //             updatedSeats.add(RoomSeat.empty(i));
// //           }
// //         }
// //
// //         final hostFrameUrl   = ev.data['host_frame_url'] as String?;
// //         final roomAdminId    = ev.data['room_admin_id']?.toString();
// //         // seat_gift_totals: safely handle Map or List (PHP encodes empty array as [])
// //         final _rawGifts = ev.data['seat_gift_totals'];
// //         final seatGiftTotals = (_rawGifts is Map)
// //             ? Map<String, int>.from(
// //                 _rawGifts.map((k, v) => MapEntry(k.toString(), (v as num).toInt())))
// //             : <String, int>{};
// //
// //         // Apply seatGiftTotals to seat.giftCoins for late joiners
// //         if (seatGiftTotals.isNotEmpty) {
// //           updatedSeats = updatedSeats.map((seat) {
// //             if (seat.userId == null) return seat;
// //             final coins = seatGiftTotals[seat.userId!];
// //             if (coins == null || coins == 0) return seat;
// //             return seat.copyWith(giftCoins: coins);
// //           }).toList();
// //         }
// //
// //         emit(state.copyWith(
// //           viewerCount:      vc ?? state.viewerCount,
// //           seats:            updatedSeats,
// //           seatCount:        newSeatCount,
// //           autoJoinEnabled:  newAutoJoin,
// //           chatMessages:     history.isNotEmpty ? history : state.chatMessages,
// //           callParticipants: callParticipants,
// //           currentBgUrl:     bgUrl ?? state.currentBgUrl,
// //           hostFrameUrl:     hostFrameUrl ?? state.hostFrameUrl,
// //           seatGiftTotals:   seatGiftTotals.isNotEmpty ? seatGiftTotals : state.seatGiftTotals,
// //         ));
// //     }
// //   }
// //
// //   void showPkRunningMessage(BuildContext context) {
// //     ScaffoldMessenger.of(context).showSnackBar(
// //       const SnackBar(content: Text('PK battle in progress. Please wait.')),
// //     );
// //   }
// //
// //   List<RoomSeat> _applySeatsData(List<RoomSeat> seats, Map rawSeats) {
// //     final updated = List<RoomSeat>.from(seats);
// //     for (final entry in rawSeats.entries) {
// //       final seatIndex = int.tryParse(entry.key.toString());
// //       if (seatIndex == null) continue;
// //       // Extend list if room.state has more seats than current list
// //       while (updated.length <= seatIndex) {
// //         updated.add(RoomSeat.empty(updated.length));
// //       }
// //       final raw = entry.value;
// //       Map<String, dynamic> seatData;
// //       if (raw is String) {
// //         try {
// //           seatData = Map<String, dynamic>.from(json.decode(raw) as Map);
// //         } catch (_) { continue; }
// //       } else if (raw is Map) {
// //         seatData = Map<String, dynamic>.from(raw);
// //       } else {
// //         continue;
// //       }
// //       final userId   = seatData['user_id']?.toString();
// //       final agoraUid = seatData['agora_uid'] as int?
// //           ?? int.tryParse(userId ?? '');
// //       final frameUrl = seatData['frame_url'] as String?;
// //       updated[seatIndex] = updated[seatIndex].copyWith(
// //         userId:    userId,
// //         username:  seatData['username']  as String?,
// //         avatarUrl: seatData['avatar']    as String?,
// //         frameUrl:  frameUrl,
// //         isLocked:  seatData['is_locked'] as bool? ?? false,
// //         agoraUid:  agoraUid,
// //       );
// //     }
// //     return updated;
// //   }
// //
// //   void _onKickFromRoom(KickFromRoomEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.kickFromRoom(state.roomId, e.userId);
// //
// //   void _onBanFromRoom(BanFromRoomEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.banFromRoom(state.roomId, e.userId);
// //
// //   void _onLockSeat(LockSeatEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.lockSeat(state.roomId, e.seatIndex, e.lock);
// //
// //   void _onDeboardSeat(DeboardSeatEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.deboardSeat(state.roomId, e.seatIndex);
// //
// //   void _onSendChat(SendChatEvent e, Emitter<LiveRoomState> emit) {
// //     // Guard: only send if roomId matches current state (prevents wrong-room sends during swipe)
// //     if (e.roomId != state.roomId) return;
// //     _realtime.sendChat(e.roomId, e.message);
// //     final echo = ChatMessage(
// //       id:        'local_${DateTime.now().millisecondsSinceEpoch}',
// //       userId:    state.currentUserId,
// //       username:  state.currentUsername.isNotEmpty ? state.currentUsername : 'You',
// //       avatarUrl: state.currentUserAvatar,
// //       text:      e.message,
// //       userLevel: state.currentUserLevel,
// //       createdAt: DateTime.now(),
// //     );
// //     final msgs = List<ChatMessage>.from(state.chatMessages)..add(echo);
// //     if (msgs.length > 200) msgs.removeAt(0);
// //     emit(state.copyWith(chatMessages: msgs));
// //   }
// //
// //   void _onSendGift(SendGiftEvent e, Emitter<LiveRoomState> emit) {
// //     // Guard: only send if roomId matches current state
// //     if (e.roomId != state.roomId) return;
// //     _realtime.sendGift(e.roomId, e.giftId, e.targetUserId, e.quantity);
// //   }
// //
// //   void _onSeatTap(SeatTapEvent e, Emitter<LiveRoomState> emit) {
// //     if (e.seatIndex >= state.seats.length) return;
// //     final seat = state.seats[e.seatIndex];
// //     if (seat.isLocked) return;
// //     if (state.isHost) return;
// //     if (seat.userId == state.currentUserId) {
// //       _realtime.leaveSeat(state.roomId, e.seatIndex);
// //       _agora.setClientRole(false);
// //     } else if (seat.userId == null) {
// //       if (state.seats.any((s) => s.userId == state.currentUserId)) return;
// //       _realtime.requestSeat(state.roomId, e.seatIndex);
// //       emit(state.copyWith(seatRequestPending: true));
// //     }
// //   }
// //
// //   void _onSeatApprove(SeatRequestApproveEvent e, Emitter<LiveRoomState> emit) {
// //     _realtime.respondSeat(state.roomId, e.userId, e.accepted, e.seatIndex);
// //     emit(state.copyWith(clearSeatRequest: true));
// //   }
// //
// //   void _onGiftDone(GiftAnimationDoneEvent e, Emitter<LiveRoomState> emit) =>
// //       emit(state.copyWith(clearGift: true));
// //
// //   void _onSendSeatEmoji(SendSeatEmojiEvent e, Emitter<LiveRoomState> emit) {
// //     // Find current user's seat index
// //     int mySeatIndex = -1;
// //     if (state.isHost) {
// //       mySeatIndex = -1; // host uses seat index -1 (special host position)
// //     } else {
// //       for (var i = 0; i < state.seats.length; i++) {
// //         if (state.seats[i].userId == state.currentUserId) {
// //           mySeatIndex = i;
// //           break;
// //         }
// //       }
// //     }
// //     if (mySeatIndex == -1 && !state.isHost) return; // not on a seat
// //
// //     // Show emoji locally immediately — server broadcasts index to others
// //     if (e.emojiIndex >= 0 && e.emojiIndex < kSeatEmojis.length) {
// //       final emojiChar = kSeatEmojis[e.emojiIndex];
// //       final updated   = Map<int, String>.from(state.seatEmojis);
// //       updated[mySeatIndex] = emojiChar;
// //       emit(state.copyWith(seatEmojis: updated));
// //       Future.delayed(const Duration(milliseconds: 2500), () {
// //         if (!isClosed) add(SeatEmojiClearEvent(mySeatIndex));
// //       });
// //     }
// //
// //     _realtime.sendSeatEmoji(state.roomId, e.emojiIndex);
// //   }
// //
// //   Future<void> _onPlayVideo(PlayPartyVideoEvent e, Emitter<LiveRoomState> emit) async {
// //     try {
// //       // Deduct play cost
// //       final newBalance = await _videoApi.recordPlay(e.videoId);
// //       emit(state.copyWith(userCoinBalance: newBalance));
// //     } catch (_) {
// //       // If deduction fails still try to play — server validates
// //     }
// //     emit(state.copyWith(
// //       partyVideoUrl:   e.videoUrl,
// //       videoIsPlaying:  true,
// //       videoPosition:   0,
// //       isScreenSharing: true,
// //     ));
// //     _realtime.sendVideoPlay(state.roomId, e.videoUrl, 0);
// //   }
// //
// //   void _onPauseVideo(PausePartyVideoEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(videoIsPlaying: false));
// //     _realtime.sendVideoPause(state.roomId, state.videoPosition);
// //   }
// //
// //   void _onResumeVideo(ResumePartyVideoEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(videoIsPlaying: true));
// //     _realtime.sendVideoPlay(state.roomId, state.partyVideoUrl ?? '', state.videoPosition);
// //   }
// //
// //   void _onSeekVideo(SeekPartyVideoEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(videoPosition: e.position));
// //     _realtime.sendVideoSeek(state.roomId, e.position);
// //   }
// //
// //   void _onStopVideo(StopPartyVideoEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(clearVideo: true));
// //     _realtime.sendVideoStop(state.roomId);
// //   }
// //
// //   Future<void> _onToggleScreenShare(ToggleScreenShareEvent e, Emitter<LiveRoomState> emit) async {
// //     if (!state.isScreenSharing) {
// //       // Just set state and broadcast URL — everyone loads WebView locally
// //       emit(state.copyWith(isScreenSharing: true));
// //       _realtime.sendScreenShare(state.roomId, true, state.partyVideoUrl);
// //     } else {
// //       emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
// //       _realtime.sendScreenShare(state.roomId, false, null);
// //     }
// //   }
// //
// //   Future<void> _onToggleMute(ToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
// //     final muted = !state.isMuted;
// //     await _agora.muteLocalAudio(muted);
// //     emit(state.copyWith(isMuted: muted));
// //   }
// //
// //   Future<void> _onToggleCamera(ToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
// //     final off = !state.isCameraOff;
// //     await _agora.muteLocalVideo(off);
// //     emit(state.copyWith(isCameraOff: off));
// //   }
// //
// //   Future<void> _onSwitchCamera(SwitchCameraEvent e, Emitter<LiveRoomState> emit) async =>
// //       await _agora.switchCamera();
// //
// //   void _updateSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
// //     final idx = data['seat_index'] as int?;
// //     if (idx == null || idx >= state.seats.length) return;
// //     final seats = List<RoomSeat>.from(state.seats);
// //     final userId = data['user_id']?.toString();
// //     // agora_uid can come as int or be derived from user_id
// //     final agoraUid = data['agora_uid'] as int?
// //         ?? int.tryParse(userId ?? '');
// //     seats[idx] = seats[idx].copyWith(
// //       userId:    userId,
// //       username:  data['username']  as String?,
// //       avatarUrl: data['avatar']    as String?,
// //       frameUrl:  data['frame_url'] as String?,
// //       agoraUid:  agoraUid,
// //     );
// //     emit(state.copyWith(seats: seats));
// //   }
// //
// //   void _clearSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
// //     final idx = data['seat_index'] as int?;
// //     if (idx == null || idx >= state.seats.length) return;
// //     final seats = List<RoomSeat>.from(state.seats);
// //     seats[idx] = RoomSeat.empty(idx);
// //     emit(state.copyWith(seats: seats));
// //   }
// //
// //   RoomType _parseType(String type) => switch (type) {
// //     'audio'       => RoomType.audio,
// //     'audio_board' => RoomType.audioBoard,
// //     _             => RoomType.video,
// //   };
// //
// //   void _onRequestCall(RequestCallJoinEvent e, Emitter<LiveRoomState> emit) {
// //     // Let server be the source of truth for call capacity.
// //     // We only block locally if we KNOW it's full from server state.
// //     // Server will respond with call.full if over limit.
// //     if (state.callParticipants.length >= 3) {
// //       emit(state.copyWith(callFeedback: 'full'));
// //       return;
// //     }
// //     _realtime.sendCallRequest(state.roomId, state.currentUserId);
// //     emit(state.copyWith(callRequestPending: true));
// //   }
// //
// //   void _onRespondCall(RespondCallRequestEvent e, Emitter<LiveRoomState> emit) {
// //     _realtime.respondCallRequest(state.roomId, e.userId, e.accepted);
// //     emit(state.copyWith(clearCallRequest: true));
// //   }
// //
// //   Future<void> _onLeaveCall(LeaveCallEvent e, Emitter<LiveRoomState> emit) async {
// //     _realtime.leaveCall(state.roomId);
// //     await _agora.setClientRole(false);
// //     await _agora.stopVideoPreview();
// //     emit(state.copyWith(isMeInCall: false));
// //   }
// //
// //   void _onKickFromCall(KickFromCallEvent e, Emitter<LiveRoomState> emit) =>
// //       _realtime.kickFromCall(state.roomId, e.userId);
// //
// //   Future<void> _onCallToggleCamera(CallToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
// //     final off = !state.isCameraOff;
// //     await _agora.muteLocalVideo(off);
// //     emit(state.copyWith(isCameraOff: off));
// //   }
// //
// //   Future<void> _onCallToggleMute(CallToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
// //     final muted = !state.isMuted;
// //     await _agora.muteLocalAudio(muted);
// //     emit(state.copyWith(isMuted: muted));
// //   }
// //
// //   void _onStartPk(StartPkSearchEvent e, Emitter<LiveRoomState> emit) {}
// //
// //   void _onStartRandomPk(StartRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(isRandomPkEnabled: true));
// //     _realtime.sendRandomPkToggle(state.roomId, true, state.roomType.name);
// //   }
// //
// //   void _onStopRandomPk(StopRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
// //     emit(state.copyWith(isRandomPkEnabled: false));
// //     _realtime.sendRandomPkToggle(state.roomId, false, state.roomType.name);
// //   }
// //
// //   void setMusicState(String? trackName, bool playing) {
// //     emit(state.copyWith(
// //       currentMusicTrack: trackName,
// //       isMusicPlaying:    playing,
// //       clearMusic:        trackName == null,
// //     ));
// //   }
// //
// //   void dismissPkInvite(Emitter<LiveRoomState>? emit) {}
// //
// //   Future<void> _onFollowHost(FollowHostEvent e, Emitter<LiveRoomState> emit) async {
// //     final wasFollowing = state.isFollowingHost;
// //     emit(state.copyWith(isFollowingHost: !wasFollowing));
// //     try {
// //       final hostId = state.hostUid?.toString() ?? '';
// //       if (hostId.isEmpty) return;
// //       if (wasFollowing) {
// //         await _roomApi.unfollowUser(hostId);
// //       } else {
// //         await _roomApi.followUser(hostId);
// //       }
// //     } catch (_) {
// //       emit(state.copyWith(isFollowingHost: wasFollowing));
// //     }
// //   }
// //
// //   // ── Feature 1: Mute all audio locally ──────────────────────────────────────
// //   // Uses Agora's local audio subscription — no WS, no server call
// //   Future<void> _onToggleLocalAudioMute(
// //     ToggleLocalAudioMuteEvent e,
// //     Emitter<LiveRoomState> emit,
// //   ) async {
// //     final mute = !state.isLocallyMuted;
// //     await _agora.muteAllRemoteAudio(mute);
// //     emit(state.copyWith(isLocallyMuted: mute));
// //   }
// //
// //   // ── Feature 2: Mute specific co-host (host only) ────────────────────────────
// //   // Global WS broadcast — affects the actual co-host's mic
// //   Future<void> _onMuteCoHost(
// //     MuteCoHostEvent e,
// //     Emitter<LiveRoomState> emit,
// //   ) async {
// //     _realtime.send({
// //       'type':    'seat.mute_request',
// //       'room_id': state.roomId,
// //       'user_id': e.userId,
// //       'mute':    e.mute,
// //     });
// //   }
// //
// //   // ── Feature 3: Toggle auto seat join ────────────────────────────────────────
// //   void _onToggleAutoJoin(
// //     ToggleAutoJoinEvent e,
// //     Emitter<LiveRoomState> emit,
// //   ) {
// //     final enabled = !state.autoJoinEnabled;
// //     emit(state.copyWith(autoJoinEnabled: enabled));
// //     _realtime.send({
// //       'type':       'room.auto_join',
// //       'room_id':    state.roomId,
// //       'enabled':    enabled,
// //     });
// //   }
// //
// //   // ── Feature 4: Increase seat count ──────────────────────────────────────────
// //   // Only increase is allowed — once set can't go down
// //   Future<void> _onIncreaseSeatCount(
// //     IncreaseSeatCountEvent e,
// //     Emitter<LiveRoomState> emit,
// //   ) async {
// //     final newCount = e.targetCount;
// //     // Only increase allowed, clamped to valid options
// //     if (newCount <= state.seatCount || newCount > 16) return;
// //
// //     // Expand seats list immediately for instant UI update (host side)
// //     final expanded = List<RoomSeat>.from(state.seats);
// //     for (int i = state.seatCount; i < newCount; i++) {
// //       expanded.add(RoomSeat.empty(i));
// //     }
// //     emit(state.copyWith(seatCount: newCount, seats: expanded));
// //
// //     // Broadcast to all in room via WS
// //     _realtime.send({
// //       'type':       'room.seat_count',
// //       'room_id':    state.roomId,
// //       'seat_count': newCount,
// //     });
// //   }
// //
// //   void _onAssignRoomAdmin(AssignRoomAdminEvent e, Emitter<LiveRoomState> emit) {
// //     _realtime.send({
// //       'type':    'room.assign_admin',
// //       'room_id': state.roomId,
// //       'user_id': e.userId,
// //       'grant':   e.grant,
// //     });
// //     // Update local state immediately
// //     if (e.grant) {
// //       emit(state.copyWith(roomAdminId: e.userId));
// //     } else if (state.roomAdminId == e.userId) {
// //       emit(state.copyWith(roomAdminId: ''));
// //     }
// //   }
// //
// //   Future<void> close() async {
// //     _heartbeatTimer?.cancel();
// //     _viewerCountTimer?.cancel();
// //     _eventSub?.cancel();
// //     // Full engine release only on bloc close (app exiting or user logout)
// //     // Normal room transitions use dispose() which only leaves the channel
// //     await _agora.release();
// //     return super.close();
// //   }
// // }
// //
//
//
// import 'dart:convert';
// import 'dart:async';
// import 'package:dexo_live/core/api/api_client.dart';
// import 'package:dexo_live/core/di/injection.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
//
// import '../../../core/api/gift_api.dart';
// import '../../../core/api/room_api.dart';
// import '../../../core/models/ban_info.dart';
// import '../../../core/models/chat_message.dart';
// import '../../../core/models/gift.dart';
// import '../../../core/models/gift_animation.dart';
// import '../../../core/models/pk_session.dart';
// import '../../../core/models/realtime_event.dart';
// import '../../../core/models/room_seat.dart';
// import 'package:dio/dio.dart';
// import '../../../core/services/agora_service.dart';
// import '../../../core/services/beauty_service.dart';
// import '../../../core/services/realtime_service.dart';
// import '../widgets/audio_seat_board.dart' show kSeatEmojis;
// import '../../party_video/party_video_api.dart';
//
// part 'live_room_event.dart';
// part 'live_room_state.dart';
//
// class LiveRoomBloc extends Bloc<LiveRoomEvent, LiveRoomState> {
//   final RealtimeService _realtime;
//   final RoomApi         _roomApi;
//   final GiftApi         _giftApi;
//   final AgoraService    _agora;
//
//   final BeautyService  _beauty    = BeautyService();
//   final PartyVideoApi  _videoApi  = PartyVideoApi(client: getIt<ApiClient>());
//
//   AgoraService    get agora    => _agora;
//   BeautyService   get beauty   => _beauty;
//   RealtimeService get realtime => _realtime;
//
//   StreamSubscription<RealtimeEvent>? _eventSub;
//   Map<String, dynamic>?               _pendingSeatData;
//   List<CallParticipant>                _pendingCallParticipants = [];
//   Timer? _heartbeatTimer;
//   Timer? _viewerCountTimer;
//   bool   _roomJoinSent  = false;
//   bool   _joinCancelled = false; // set true when LeaveRoomEvent fires mid-join
//   bool   _isHostInBackground = false;
//   void Function(Map<String, dynamic>)? onGlobalNotify; // true while host has minimised the app
//   String? _previousRoomId;
//   CancelToken _cancelToken = CancelToken(); // cancelled on leave to free connection pool      // room we were in before this join (for deferred WS leave)
//
//   LiveRoomBloc({
//     required RealtimeService realtime,
//     required RoomApi         roomApi,
//     required GiftApi         giftApi,
//     required AgoraService    agora,
//   })  : _realtime = realtime,
//         _roomApi  = roomApi,
//         _giftApi  = giftApi,
//         _agora    = agora,
//         super(const LiveRoomState()) {
//     on<JoinRoomEvent>(_onJoin);
//     on<LeaveRoomEvent>(_onLeave);
//     on<SetHostBackgroundEvent>((e, _) => _isHostInBackground = e.isInBackground);
//     on<VerifyRoomStillLiveEvent>(_onVerifyRoom);
//     on<AgoraJoinedEvent>(_onAgoraJoined);
//     on<AgoraRemoteUserJoinedEvent>(_onRemoteJoined);
//     on<AgoraRemoteUserLeftEvent>(_onRemoteLeft);
//     on<AgoraRemoteVideoMutedEvent>(_onRemoteVideoMuted);
//     on<RealtimeEventReceived>(_onRealtime);
//     on<SendChatEvent>(_onSendChat);
//     on<SendGiftEvent>(_onSendGift);
//     on<SeatTapEvent>(_onSeatTap);
//     on<SeatRequestApproveEvent>(_onSeatApprove);
//     on<GiftAnimationDoneEvent>(_onGiftDone);
//     on<KickFromRoomEvent>(_onKickFromRoom);
//     on<BanFromRoomEvent>(_onBanFromRoom);
//     on<LockSeatEvent>(_onLockSeat);
//     on<DeboardSeatEvent>(_onDeboardSeat);
//     on<ToggleMuteEvent>(_onToggleMute);
//     on<ToggleLocalAudioMuteEvent>(_onToggleLocalAudioMute);
//     on<MuteCoHostEvent>(_onMuteCoHost);
//     on<ToggleAutoJoinEvent>(_onToggleAutoJoin);
//     on<IncreaseSeatCountEvent>(_onIncreaseSeatCount);
//     on<AssignRoomAdminEvent>(_onAssignRoomAdmin);
//     on<OpenBeautyPanelEvent>((_,__) {});
//     on<RequestCallJoinEvent>(_onRequestCall);
//     on<RespondCallRequestEvent>(_onRespondCall);
//     on<LeaveCallEvent>(_onLeaveCall);
//     on<KickFromCallEvent>(_onKickFromCall);
//     on<CallToggleCameraEvent>(_onCallToggleCamera);
//     on<CallToggleMuteEvent>(_onCallToggleMute);
//     on<StartPkSearchEvent>(_onStartPk);
//     on<StartRandomPkSearchEvent>(_onStartRandomPk);
//     on<StopRandomPkSearchEvent>(_onStopRandomPk);
//     on<PkEngineReadyEvent>((_, emit) => emit(state.copyWith(pkEngineReady: true)));
//     on<DismissPkInviteEvent>((_, emit) => emit(state.copyWith(clearPkInvite: true)));
//     on<RespondPkInviteEvent>((e, emit) {
//       _realtime.respondPk(e.pkSessionId, e.accepted);
//       emit(state.copyWith(clearRandomPkInvite: true));
//     });
//     on<FollowHostEvent>(_onFollowHost);
//     on<ToggleCameraEvent>(_onToggleCamera);
//     on<SwitchCameraEvent>(_onSwitchCamera);
//     on<SendSeatEmojiEvent>(_onSendSeatEmoji);
//     on<SeatEmojiClearEvent>((e, emit) {
//       final updated = Map<int, String>.from(state.seatEmojis)..remove(e.seatIndex);
//       emit(state.copyWith(seatEmojis: updated));
//     });
//     on<ToggleChatVisibilityEvent>((_, emit) =>
//         emit(state.copyWith(chatVisible: !state.chatVisible)));
//     on<ToggleScreenShareEvent>(_onToggleScreenShare);
//     on<PlayPartyVideoEvent>(_onPlayVideo);
//     on<PausePartyVideoEvent>(_onPauseVideo);
//     on<ResumePartyVideoEvent>(_onResumeVideo);
//     on<SeekPartyVideoEvent>(_onSeekVideo);
//     on<StopPartyVideoEvent>(_onStopVideo);
//     on<VideoPositionUpdateEvent>((e, emit) =>
//         emit(state.copyWith(videoPosition: e.position)));
//     on<SetYoutubeUrlEvent>((e, emit) => emit(state.copyWith(partyVideoUrl: e.url)));
//     on<UpdateVideoBoxOffsetEvent>((e, emit) =>
//         emit(state.copyWith(videoBoxOffset: e.offset)));
//   }
//
//   // ── Join ──────────────────────────────────────────────────────────────────
//
//   Future<void> _onJoin(JoinRoomEvent e, Emitter<LiveRoomState> emit) async {
//     // Reset cancellation flag and create fresh cancel token for this join
//     _joinCancelled = false;
//     _cancelToken   = CancelToken();
//
//     emit(state.copyWith(
//       isLoading:           true,
//       roomId:              e.roomId,
//       isHost:              e.isHost,
//       // Apply password immediately so it shows as soon as room opens
//       roomPassword:        e.roomPassword,
//       isPasswordProtected: e.roomPassword != null,
//     ));
//
//     _eventSub?.cancel();
//     _roomJoinSent = false;
//     _eventSub = _realtime.events.listen((ev) {
//       add(RealtimeEventReceived(ev));
//       // NOTE: previously this re-sent `room.join` on every 'connected' event
//       // (including WS reconnects after a network blip), which made the
//       // server re-broadcast `user.joined` to everyone else each time —
//       // causing the "X joined" chat message to repeat. The join-on-connect
//       // flow below (after Agora joins) already sends the join exactly once
//       // and sets `_roomJoinSent`, so no resend is needed here on reconnect.
//     });
//
//     // Store previous room — WS leave/join happens AFTER Agora joins
//     // This prevents leaving the old WS room before the user is fully on the new one
//     _previousRoomId = state.roomId.isNotEmpty ? state.roomId : null;
//     // Do NOT send room.join yet — deferred until after Agora joins successfully
//
//     Future.microtask(() async {
//       try {
//         final viewers = await _roomApi.getRoomViewers(e.roomId);
//         if (!isClosed) {
//           add(RealtimeEventReceived(RealtimeEvent(
//             type: 'viewers.loaded',
//             data: {'viewers': viewers},
//           )));
//         }
//       } catch (_) {}
//     });
//
//     if (e.isHost) {
//       _roomApi.heartbeat(e.roomId);
//       _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
//         _roomApi.heartbeat(e.roomId);
//       });
//     }
//
//     _viewerCountTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
//       try {
//         final count = await _roomApi.getViewerCount(e.roomId);
//         if (!isClosed) emit(state.copyWith(viewerCount: count));
//       } catch (_) {}
//     });
//
//     try {
//       final roomData = await _roomApi.getRoom(e.roomId, cancelToken: _cancelToken);
//
//       // Check if user swiped away while we were fetching
//       if (_joinCancelled || isClosed) return;
//
//       // Use cached gifts if already loaded — gifts never change per session
//       final gifts = state.availableGifts.isNotEmpty
//           ? state.availableGifts
//           : await _giftApi.getGifts();
//
//       if (_joinCancelled || isClosed) return;
//       final roomJson    = roomData['room'] as Map<String, dynamic>;
//       final isProtected = roomJson['is_password_protected'] as bool? ?? false;
//       final roomPwd     = roomData['room_password'] as String?;
//       final type        = _parseType(roomJson['type'] as String? ?? 'video');
//       final seats    = List.generate(
//         roomJson['seat_count'] as int? ?? 16,
//         RoomSeat.empty,
//       );
//
//       final token   = e.agoraToken ?? roomData['agora_token'] as String?;
//       final channel = e.channelId  ?? roomJson['agora_channel_id'] as String?;
//       final uid     = int.tryParse(roomData['current_user_id'].toString()) ?? 0;
//       final hostUid = (roomJson['host'] as Map<String, dynamic>?)?['id'] as int?;
//
//       // Build initial seats: prefer room.state data (already applied to state.seats)
//       // over the empty seats from getRoom(). room.state always has occupant data;
//       // getRoom() only returns seat_count with empty seats.
//       List<RoomSeat> initialSeats;
//       if (state.seats.any((s) => s.userId != null)) {
//         // room.state already applied occupant data — keep it, just extend if needed
//         initialSeats = List<RoomSeat>.from(state.seats);
//         final neededCount = roomJson['seat_count'] as int? ?? 16;
//         while (initialSeats.length < neededCount) {
//           initialSeats.add(RoomSeat.empty(initialSeats.length));
//         }
//       } else if (_pendingSeatData != null) {
//         // room.state arrived but wasn't applied yet — apply now
//         initialSeats = _applySeatsData(seats, _pendingSeatData!);
//       } else {
//         // No seat data from room.state yet — start empty, room.state will fill it
//         initialSeats = seats;
//       }
//       _pendingSeatData = null;
//
//       // Prefer call participants already in state (from room.state) over pending list.
//       // This prevents video room participants from disappearing after getRoom() completes.
//       final initialCallParticipants = state.callParticipants.isNotEmpty
//           ? state.callParticipants        // room.state already applied — keep it
//           : _pendingCallParticipants.isNotEmpty
//           ? _pendingCallParticipants  // pending from room.state — apply now
//           : const <CallParticipant>[];
//       _pendingCallParticipants = [];
//
//       emit(state.copyWith(
//         isLoading:           false,
//         roomType:            type,
//         host:                roomJson['host'] as Map<String, dynamic>?,
//         channelId:           channel,
//         agoraToken:          token,
//         hostUid:             hostUid,
//         availableGifts:      gifts,
//         seats:               initialSeats,
//         currentUserId:       roomData['current_user_id'].toString(),
//         isFollowingHost:     roomData['is_following'] as bool? ?? false,
//         currentBgUrl: (roomData['current_bg_url'] as String?) ?? state.currentBgUrl,
//         currentUsername:     roomData['current_username']  as String? ?? '',
//         currentUserAvatar:   roomData['current_user_avatar'] as String?,
//         currentUserLevel:    roomData['current_user_level']    as int? ?? state.currentUserLevel,
//         userCoinBalance:     roomData['user_coin_balance']     as int? ?? 0,
//         hostDiamondBalance:  roomData['host_diamond_balance']  as int? ?? 0,
//         viewerCount:         state.viewerCount > 0
//             ? state.viewerCount
//             : (roomData['viewer_count'] as int? ?? 0),
//         callParticipants:    initialCallParticipants,
//         isPasswordProtected: isProtected,
//         roomPassword:        roomPwd,
//       ));
//
//       // FIX 3: Joiner sees their own join message locally.
//       // Server broadcasts user.joined to everyone EXCEPT the joining user,
//       // so the joiner never receives it — add it locally here.
//       if (!e.isHost) {
//         final selfJoin = ChatMessage.system(
//           userId:     roomData['current_user_id'].toString(),
//           username:   roomData['current_username'] as String? ?? '',
//           avatarUrl:  roomData['current_user_avatar'] as String?,
//           systemType: 'joined',
//         );
//         final chats = List<ChatMessage>.from(state.chatMessages)..add(selfJoin);
//         emit(state.copyWith(chatMessages: chats));
//       }
//
//       final isVideo = type == RoomType.video;
//       await _agora.initialize(isVideo: isVideo);
//
//       _agora.onJoinedChannel    = () => add(AgoraJoinedEvent());
//       _agora.onUserJoined       = (u) => add(AgoraRemoteUserJoinedEvent(u));
//       _agora.onUserOffline      = (u) => add(AgoraRemoteUserLeftEvent(u));
//       _agora.onRemoteVideoMuted = (uid, muted) => add(AgoraRemoteVideoMutedEvent(uid, muted));
//       _agora.onError            = (msg) {
//         debugPrint('[LiveRoomBloc] Agora error: $msg');
//         if (!isClosed) {
//           add(RealtimeEventReceived(RealtimeEvent(
//             type: 'agora.error',
//             data: {'message': msg},
//           )));
//         }
//       };
//       _agora.onUserSpeaking = (uid) {
//         // Check if host is speaking
//         if (uid == state.hostUid) {
//           emit(state.copyWith(isHostSpeaking: true));
//           Future.delayed(const Duration(milliseconds: 800), () {
//             if (!isClosed) emit(state.copyWith(isHostSpeaking: false));
//           });
//           return;
//         }
//         // Check seat participants
//         final seats = List<RoomSeat>.from(state.seats);
//         for (var i = 0; i < seats.length; i++) {
//           final seat = seats[i];
//           if (seat.agoraUid == null) continue;
//           if (seat.agoraUid == uid) {
//             if (seat.isMuted) return;
//             seats[i] = seat.copyWith(isSpeaking: true);
//             emit(state.copyWith(seats: seats));
//             Future.delayed(const Duration(milliseconds: 600), () {
//               if (!isClosed) {
//                 final resetSeats  = List<RoomSeat>.from(state.seats);
//                 final currentSeat = resetSeats[i];
//                 if (currentSeat.agoraUid == uid) {
//                   resetSeats[i] = currentSeat.copyWith(isSpeaking: false);
//                   emit(state.copyWith(seats: resetSeats));
//                 }
//               }
//             });
//             break;
//           }
//         }
//       };
//
//       if (token != null && channel != null) {
//         // Final cancellation check before Agora join
//         if (_joinCancelled || isClosed) return;
//         debugPrint('[LiveRoomBloc] 🔑 Token: ${token.length > 8 ? "${token.substring(0, 8)}…" : "***"}'); // never log full token
//         debugPrint('[LiveRoomBloc] 📡 Channel: $channel');
//         debugPrint('[LiveRoomBloc] 👤 UID: $uid  isHost: ${e.isHost}');
//         await _agora.joinChannel(
//           token:     token,
//           channelId: channel,
//           uid:       uid,
//           isHost:    e.isHost,
//         );
//
//         // ── Agora joined — NOW switch WS rooms ──────────────────────────────
//         // User is fully on the new stream. Leave old WS room and join new one.
//         if (!_joinCancelled && !isClosed) {
//           // Leave old room first
//           if (_previousRoomId != null && _previousRoomId != e.roomId) {
//             _realtime.leaveRoom(_previousRoomId!);
//             debugPrint('[LiveRoomBloc] WS left old room: $_previousRoomId');
//           }
//           _previousRoomId = null;
//
//           // Join new room
//           if (_realtime.isConnected) {
//             _realtime.joinRoom(e.roomId);
//             _roomJoinSent = true;
//             debugPrint('[LiveRoomBloc] WS joined new room: ${e.roomId}');
//           } else {
//             _realtime.events
//                 .where((ev) => ev.type == 'connected')
//                 .first
//                 .timeout(const Duration(seconds: 8),
//                 onTimeout: () => RealtimeEvent.error('WS timeout'))
//                 .then((_) {
//               if (!_joinCancelled && !isClosed) {
//                 _realtime.joinRoom(e.roomId);
//                 _roomJoinSent = true;
//               }
//             });
//           }
//         }
//       } else {
//         debugPrint('[LiveRoomBloc] ❌ Cannot join — token=${token == null ? "null" : "***"} channel=$channel');
//       }
//     } catch (err) {
//       // Ignore cancellation — user swiped away intentionally
//       if (err is DioException && err.type == DioExceptionType.cancel) return;
//
//       final msg = err.toString().toLowerCase();
//       if (msg.contains('ended') || msg.contains('404') ||
//           msg.contains('not found') || msg.contains('has ended')) {
//         emit(state.copyWith(isLoading: false, streamEnded: true));
//       } else {
//         emit(state.copyWith(isLoading: false));
//       }
//     }
//   }
//
//   // ── Leave ─────────────────────────────────────────────────────────────────
//
//   Future<void> _onLeave(LeaveRoomEvent e, Emitter<LiveRoomState> emit) async {
//     // Cancel any in-progress join immediately — frees Dio connection pool
//     _joinCancelled = true;
//     _cancelToken.cancel('room_left');
//
//     _heartbeatTimer?.cancel();
//     _heartbeatTimer = null;
//     _viewerCountTimer?.cancel();
//     _viewerCountTimer = null;
//
//     // Cancel event subscription IMMEDIATELY — critical for feed mode.
//     // The 200ms delay was causing old bloc to still receive WS events
//     // while the new room's bloc was already joining. This caused gifts/chat
//     // to route to the wrong room on the server.
//     _eventSub?.cancel();
//     _eventSub = null;
//
//     if (state.isHost) {
//       // Step 1: Broadcast stream.end to all audience FIRST — before disconnecting
//       // This ensures audience gets the signal before WS closes
//       if (_roomJoinSent) {
//         _realtime.sendStreamEnd(e.roomId);
//         await Future.delayed(const Duration(milliseconds: 300));
//       }
//
//       // Step 2: Call REST to mark room ended and get reward
//       try {
//         final result = await _roomApi.endRoom(e.roomId);
//         final reward = result['diamond_reward'] as int? ?? 0;
//         if (reward > 0) emit(state.copyWith(diamondReward: reward));
//       } catch (_) {}
//     }
//
//     // If user was in a call, send call.leave BEFORE room.leave
//     // so other participants' tiles disappear immediately
//     if (state.isMeInCall && _roomJoinSent) {
//       _realtime.leaveCall(e.roomId);
//       debugPrint('[LiveRoomBloc] call.leave sent before room.leave');
//       await Future.delayed(const Duration(milliseconds: 100));
//     }
//
//     // Send WS leave only if we successfully joined WS
//     if (_roomJoinSent) {
//       _realtime.leaveRoom(e.roomId);
//       debugPrint('[LiveRoomBloc] WS leave sent for \${e.roomId}');
//     }
//     _roomJoinSent  = false;
//     _previousRoomId = null;
//
//     await _agora.dispose();
//   }
//
//   // ── Verify room still live after background resume ────────────────────────
//
//   Future<void> _onVerifyRoom(VerifyRoomStillLiveEvent e, Emitter<LiveRoomState> emit) async {
//     try {
//       final room = await _roomApi.getRoom(e.roomId);
//       final status = room['status'] as String? ?? 'live';
//       if (status == 'ended') {
//         debugPrint('[LiveRoomBloc] Room confirmed ended by server — showing dialog');
//         emit(state.copyWith(streamEnded: true));
//       } else {
//         debugPrint('[LiveRoomBloc] Room still live after resume ✓');
//       }
//     } on DioException catch (err) {
//       // Only treat 404 (room not found) as stream ended
//       // Transient network errors (connection timeout, etc.) are NOT treated
//       // as stream ended — this was causing hosts to see "stream ended" after
//       // accepting call requests if the network hiccuped briefly
//       if (err.response?.statusCode == 404) {
//         debugPrint('[LiveRoomBloc] Room 404 — confirming stream ended');
//         emit(state.copyWith(streamEnded: true));
//       } else {
//         debugPrint('[LiveRoomBloc] Room verify failed transiently ($err) — ignoring, room still live');
//         // Do not set streamEnded — transient error, room is still live
//       }
//     } catch (err) {
//       // Unknown error — log and ignore, don't end stream
//       debugPrint('[LiveRoomBloc] Room verify unknown error ($err) — ignoring');
//     } finally {
//       _isHostInBackground = false;
//     }
//   }
//
//   // ── Agora callbacks ───────────────────────────────────────────────────────
//
//   void _onAgoraJoined(AgoraJoinedEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(agoraJoined: true));
//   }
//
//   void _onRemoteJoined(AgoraRemoteUserJoinedEvent e, Emitter<LiveRoomState> emit) {
//     // Screen share for audio board is now WebView-based (no Agora video track)
//     // So we don't set screenShareUid here anymore
//     if (state.roomType == RoomType.video) {
//       if (e.uid == state.hostUid) {
//         emit(state.copyWith(remoteHostUid: e.uid, remoteHostCameraOff: false));
//       }
//       // Note: camera state is updated via _onRemoteVideoMuted when Agora
//       // reports whether the remote user is publishing video or not.
//       // We do NOT set isCameraOff here — let Agora tell us the actual state.
//     } else {
//       final uids = List<int>.from(state.remoteAudioUids)..add(e.uid);
//       emit(state.copyWith(remoteAudioUids: uids));
//     }
//   }
//
//   void _onRemoteLeft(AgoraRemoteUserLeftEvent e, Emitter<LiveRoomState> emit) {
//     if (state.screenShareUid == e.uid) {
//       emit(state.copyWith(clearScreenShare: true));
//       return;
//     }
//     if (state.remoteHostUid == e.uid) {
//       emit(state.copyWith(remoteHostUid: null));
//     }
//     final uids = List<int>.from(state.remoteAudioUids)..remove(e.uid);
//     emit(state.copyWith(remoteAudioUids: uids));
//   }
//
//   void _onRemoteVideoMuted(AgoraRemoteVideoMutedEvent e, Emitter<LiveRoomState> emit) {
//     if (e.uid == state.remoteHostUid || e.uid == state.hostUid) {
//       emit(state.copyWith(remoteHostCameraOff: e.isMuted));
//       return;
//     }
//     // Update call participant camera state based on Agora's report
//     // This is the source of truth — fires for ALL remote users including
//     // those already publishing when a new viewer joins
//     final participants = state.callParticipants.map((p) {
//       if (p.uid == e.uid) return p.copyWith(isCameraOff: e.isMuted);
//       return p;
//     }).toList();
//     if (participants.toString() != state.callParticipants.toString()) {
//       emit(state.copyWith(callParticipants: participants));
//     }
//   }
//
//   Future<void> _onRealtime(RealtimeEventReceived e, Emitter<LiveRoomState> emit) async {
//     final ev = e.event;
//     // Global filter: drop any broadcast event that includes a room_id
//     // that doesn't match our current room (catches cross-room leakage during transitions)
//     final evRoomId = ev.data['room_id'] as String?;
//     if (evRoomId != null && state.roomId.isNotEmpty && evRoomId != state.roomId) {
//       debugPrint('[LiveRoomBloc] Dropped ${ev.type} from wrong room $evRoomId');
//       return;
//     }
//
//     switch (ev.type) {
//       case 'chat.message':
//       // room_id filter already applied above
//         final incoming = ChatMessage.fromJson(ev.data);
//         final existing = List<ChatMessage>.from(state.chatMessages);
//         existing.add(incoming);
//         if (existing.length > 200) existing.removeAt(0);
//         emit(state.copyWith(chatMessages: existing));
//
//       case 'balance.update':
//         final newCoins = ev.data['coin_balance'] as int?;
//         if (newCoins != null) emit(state.copyWith(userCoinBalance: newCoins));
//
//       case 'diamond.update':
//         final diamonds = ev.data['diamond_balance'] as int?;
//         if (diamonds != null) emit(state.copyWith(hostDiamondBalance: diamonds));
//
//       case 'gift.error':
//         emit(state.copyWith(
//           giftError: ev.data['message'] as String? ?? 'Not enough coins.',
//         ));
//         Future.delayed(const Duration(seconds: 3), () {
//           if (!isClosed) add(RealtimeEventReceived(
//               RealtimeEvent(type: '_clear_gift_error', data: {})));
//         });
//
//       case '_clear_gift_error':
//         emit(state.copyWith(clearGiftError: true));
//
//       case 'gift.animation':
//         final animation    = GiftAnimation.fromJson(ev.data);
//         final targetUserId = ev.data['target_user_id']?.toString();
//         final coins        = (ev.data['coins'] ?? 0) as int;
//         final seats        = List<RoomSeat>.from(state.seats);
//
//         if (targetUserId != null) {
//           for (var i = 0; i < seats.length; i++) {
//             if (seats[i].userId == targetUserId) {
//               seats[i] = seats[i].copyWith(giftCoins: seats[i].giftCoins + coins);
//               break;
//             }
//           }
//         }
//
//         // Resolve target name from seats first, fallback to host
//         final tid = ev.data['target_user_id']?.toString();
//         String targetName;
//         if (tid != null) {
//           final seat = state.seats.where((s) => s.userId == tid).firstOrNull;
//           targetName = (seat?.username?.isNotEmpty == true)
//               ? seat!.username!
//               : (state.host?['display_name'] as String? ??
//               state.host?['username']     as String? ?? 'Host');
//         } else {
//           targetName = state.host?['display_name'] as String? ??
//               state.host?['username']     as String? ?? 'Host';
//         }
//
//         final senderLvl = ((ev.data['sender_level'] as int?) ?? 0);
//         final giftMsg = ChatMessage.gift(
//           senderId:      animation.senderId,
//           senderName:    animation.senderName,
//           senderAvatar:  animation.senderAvatar.isNotEmpty
//               ? animation.senderAvatar : null,
//           giftName:      animation.giftName,
//           giftThumbnail: animation.giftThumbnail,
//           quantity:      animation.quantity,
//           targetName:    targetName,
//           senderLevel:   senderLvl > 0 ? senderLvl : 1,
//         );
//         final giftChats = List<ChatMessage>.from(state.chatMessages)..add(giftMsg);
//         if (giftChats.length > 200) giftChats.removeAt(0);
//         emit(state.copyWith(
//           activeGift:   animation,
//           seats:        seats,
//           chatMessages: giftChats,
//         ));
//         break;
//
//       case 'viewers.loaded':
//         final list = ev.data['viewers'] as List? ?? [];
//         emit(state.copyWith(
//           activeViewers: list
//               .map((v) => Map<String, dynamic>.from(v as Map))
//               .toList(),
//         ));
//
//       case 'user.joined':
//         final joinedUserId = ev.data['user_id']?.toString() ?? '';
//         // Skip own join event
//         if (joinedUserId == state.currentUserId) break;
//         // Skip host's join event — host is not a "viewer joining"
//         final hostId = state.host?['id']?.toString();
//         if (hostId != null && joinedUserId == hostId) break;
//
//         final joined = {
//           'user_id':  ev.data['user_id'],
//           'username': ev.data['username'] as String? ?? '',
//           'avatar':   ev.data['avatar']   as String? ?? '',
//           'level':    ev.data['level']    as int?    ?? 1,
//         };
//         final newViewers = List<Map<String, dynamic>>.from(state.activeViewers);
//         if (!newViewers.any((v) => v['user_id'] == joined['user_id'])) {
//           newViewers.add(joined);
//         }
//         final joinLevel = ((ev.data['level'] as int?) ?? 0);
//         final joinMsg = ChatMessage.system(
//           userId:     joinedUserId,
//           username:   ev.data['username'] as String? ?? '',
//           avatarUrl:  ev.data['avatar']   as String?,
//           systemType: 'joined',
//           userLevel:  joinLevel > 0 ? joinLevel : 1,
//         );
//         final joinChats = List<ChatMessage>.from(state.chatMessages)..add(joinMsg);
//         if (joinChats.length > 200) joinChats.removeAt(0);
//         final joinedVc = ev.data['viewer_count'] as int?;
//         emit(state.copyWith(
//           viewerCount:   joinedVc ?? (state.viewerCount + 1),
//           activeViewers: newViewers,
//           chatMessages:  joinChats,
//         ));
//
//       case 'user.left':
//         final leftId  = ev.data['user_id'];
//         final updated = state.activeViewers
//             .where((v) => v['user_id'] != leftId)
//             .toList();
//         final leftMsg = ChatMessage.system(
//           userId:     leftId.toString(),
//           username:   ev.data['username'] as String? ?? '',
//           systemType: 'left',
//         );
//         final leftChats = List<ChatMessage>.from(state.chatMessages)..add(leftMsg);
//         if (leftChats.length > 200) leftChats.removeAt(0);
//         final leftVc = ev.data['viewer_count'] as int?;
//         final vc     = leftVc ?? (state.viewerCount - 1);
//         emit(state.copyWith(
//           viewerCount:   vc < 0 ? 0 : vc,
//           activeViewers: updated,
//           chatMessages:  leftChats,
//         ));
//
//       case 'seat.request':
//         emit(state.copyWith(
//           pendingSeatRequest: SeatRequest(
//             userId:    ev.data['user_id'].toString(),
//             username:  ev.data['username'] as String? ?? '',
//             avatarUrl: ev.data['avatar']   as String?,
//             seatIndex: ev.data['seat_index'] as int? ?? 0,
//           ),
//         ));
//
//       case 'seat.error':
//         emit(state.copyWith(
//           giftError: ev.data['message'] as String? ?? 'Cannot request seat.',
//         ));
//         Future.delayed(const Duration(seconds: 3), () {
//           if (!isClosed) add(RealtimeEventReceived(
//               RealtimeEvent(type: '_clear_gift_error', data: {})));
//         });
//
//       case 'seat.lock_changed':
//         final lockIdx  = ev.data['seat_index'] as int? ?? -1;
//         final isLocked = ev.data['is_locked']  as bool? ?? false;
//         if (lockIdx >= 0 && lockIdx < state.seats.length) {
//           final seats = List<RoomSeat>.from(state.seats);
//           seats[lockIdx] = seats[lockIdx].copyWith(isLocked: isLocked);
//           emit(state.copyWith(seats: seats));
//         }
//
//       case 'seat.deboarded':
//         final dIdx = ev.data['seat_index'] as int? ?? -1;
//         if (dIdx >= 0) {
//           _agora.setClientRole(false);
//           final seats = List<RoomSeat>.from(state.seats);
//           if (dIdx < seats.length) seats[dIdx] = RoomSeat.empty(dIdx);
//           emit(state.copyWith(seats: seats, seatRequestPending: false));
//         }
//
//       case 'agora.demote':
//         await _agora.setClientRole(false);
//
//       case 'seat.assigned':
//         emit(state.copyWith(seatRequestPending: false));
//         _updateSeat(ev.data, emit);
//
//       case 'seat.vacated':
//         _clearSeat(ev.data, emit);
//
//       case 'seat.muted':
//         final index = ev.data['seat_index'] as int? ?? -1;
//         final muted = ev.data['is_muted']   as bool? ?? false;
//         if (index >= 0 && index < state.seats.length) {
//           final seats = List<RoomSeat>.from(state.seats);
//           seats[index] = seats[index].copyWith(isMuted: muted);
//           emit(state.copyWith(seats: seats));
//         }
//         break;
//
//       case 'seat.response':
//         emit(state.copyWith(seatRequestPending: false));
//         if (ev.data['accepted'] == true) _agora.setClientRole(true, publishCamera: false);
//
//       case 'pk.random_invite':
//       // TARGET host receives this — show the top-right PkInviteOverlay
//       // (same overlay used for regular PK invites)
//         if (state.isHost) {
//           emit(state.copyWith(
//             pendingPkInvite: Map<String, dynamic>.from(ev.data),
//           ));
//           // Auto-decline after 5 seconds if not acted on
//           final inviteId = (ev.data['pk_session_id'] as String?) ?? '';
//           Future.delayed(const Duration(seconds: 6), () {
//             if (!isClosed && state.pendingPkInvite != null) {
//               if (inviteId.isNotEmpty) _realtime.respondPk(inviteId, false);
//               emit(state.copyWith(clearPkInvite: true));
//             }
//           });
//         }
//
//       case 'pk.random_searching':
//       // CHALLENGER receives this — server found a target and is waiting
//       // Just update the PK panel search status (no popup needed)
//         debugPrint('[PK] Searching: target=${ev.data['target_name']}');
//
//       case 'pk.invite':
//         if (!state.isHost) {
//           emit(state.copyWith(
//             pendingPkInvite: Map<String, dynamic>.from(ev.data),
//           ));
//         }
//
//       case 'pk.running':
//       // Audience joining a room where PK is already running
//       // Build a PkSession from the running data and join the PK channel
//         final runningSession = PkSession.fromJson(ev.data);
//         emit(state.copyWith(
//           pkBlocked:   true,
//           pkSession:   runningSession,
//           pkChannelId: runningSession.pkChannelId,
//         ));
//
//         // Set opponent stream for split screen — no channel switching needed
//         // Left side: current room's host (already subscribed via main channel)
//         // Right side: opponent host via their channel
//         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
//         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
//         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
//         if (opponentChannelId.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: opponentChannelId,
//             pkOpponentToken:     opponentToken,
//             pkOpponentStreamUid: opponentUid,
//           ));
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: opponentChannelId,
//             token:     opponentToken,
//             uid:       0,
//           );
//         }
//         break;
//
//       case 'pk.full':
//         emit(state.copyWith(clearPkInvite: true));
//
//       case 'pk.join_channel':
//       // Host stays on own channel — second engine subscribes to opponent's channel
//         final opponentChannelId = ev.data['opponent_channel_id'] as String? ?? '';
//         final opponentToken     = ev.data['opponent_token']      as String? ?? '';
//         final opponentUid       = ev.data['opponent_uid']        as int?    ?? 0;
//         if (opponentChannelId.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: opponentChannelId,
//             pkOpponentToken:     opponentToken,
//             pkOpponentStreamUid: opponentUid,
//             pkOpponentUid:       opponentUid,
//           ));
//           // Join opponent's channel as audience — uid=0 means anonymous
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: opponentChannelId,
//             token:     opponentToken,
//             uid:       0,
//           );
//         }
//
//       case 'pk.started':
//         final pkSession = PkSession.fromJson(ev.data);
//         final pkCh      = ev.data['pk_channel_id'] as String?;
//         emit(state.copyWith(
//           pkSession:   pkSession,
//           pkChannelId: pkCh ?? state.pkChannelId,
//           pkBlocked:   true,
//         ));
//
//         // Set opponent stream info — no channel switching
//         final pkOpponentCh  = ev.data['opponent_channel_id'] as String? ?? '';
//         final pkOpponentTok = ev.data['opponent_token']      as String? ?? '';
//         final pkOpponentUid = ev.data['opponent_uid']        as int?    ?? 0;
//         if (pkOpponentCh.isNotEmpty) {
//           emit(state.copyWith(
//             pkOpponentChannelId: pkOpponentCh,
//             pkOpponentToken:     pkOpponentTok,
//             pkOpponentStreamUid: pkOpponentUid,
//           ));
//           _agora.onPkEngineReady = () {
//             if (!isClosed) add(PkEngineReadyEvent());
//           };
//           await _agora.startPkOpponentStream(
//             channelId: pkOpponentCh,
//             token:     pkOpponentTok,
//             uid:       0, // anonymous audience on opponent's channel
//           );
//         }
//
//       case 'pk.scores':
//         if (state.pkSession != null) {
//           final sc         = ev.data['scores']      as Map<String, dynamic>? ?? {};
//           final tg         = ev.data['top_gifters'] as Map<String, dynamic>? ?? {};
//           final pk         = state.pkSession!;
//           final giftersA   = (tg[pk.roomAId] as List? ?? [])
//               .whereType<Map<String, dynamic>>()
//               .map(PkGifter.fromJson).toList();
//           final giftersB   = (tg[pk.roomBId] as List? ?? [])
//               .whereType<Map<String, dynamic>>()
//               .map(PkGifter.fromJson).toList();
//           emit(state.copyWith(
//             pkSession: pk.copyWith(
//               scoreA:      (sc[pk.roomAId] as num?)?.toInt() ?? pk.scoreA,
//               scoreB:      (sc[pk.roomBId] as num?)?.toInt() ?? pk.scoreB,
//               topGiftersA: giftersA.isNotEmpty ? giftersA : null,
//               topGiftersB: giftersB.isNotEmpty ? giftersB : null,
//             ),
//           ));
//         }
//
//       case 'pk.ended':
//         if (state.pkSession != null) {
//           final winnerRoom = ev.data['winner_room_id'] as String?;
//           emit(state.copyWith(
//             pkSession: state.pkSession!.copyWith(
//                 winnerRoomId: winnerRoom, remainingSeconds: 0),
//           ));
//           Future.delayed(const Duration(seconds: 5), () {
//             if (!isClosed) add(RealtimeEventReceived(
//                 RealtimeEvent(type: 'pk.clear', data: {})));
//           });
//         } else {
//           emit(state.copyWith(clearPk: true));
//         }
//
//       case 'pk.clear':
//       // Stop second engine and clear opponent stream
//         _agora.stopPkOpponentStream();
//         emit(state.copyWith(clearPk: true, clearPkOpponent: true));
//         if (false && state.channelId != null && state.agoraToken != null) {
//           // dead code — kept for reference only
//           final channelId = state.channelId!;
//           final token     = state.agoraToken!;
//           final uid       = state.hostUid ?? int.tryParse(state.currentUserId) ?? 0;
//           final amIHost   = state.isHost;
//           Future.microtask(() async {
//             await _agora.leaveChannel();
//             await _agora.joinChannel(
//               token: token, channelId: channelId,
//               uid: uid, isHost: amIHost,
//             );
//           });
//         }
//         emit(state.copyWith(clearPk: true));
//
//       case 'call.request':
//         if (state.isHost) {
//           emit(state.copyWith(
//             pendingCallRequest: CallRequest(
//               userId:    ev.data['user_id'].toString(),
//               username:  ev.data['username'] as String? ?? '',
//               avatarUrl: ev.data['avatar']   as String?,
//             ),
//           ));
//         }
//
//       case 'call.joined':
//         final newParticipant = CallParticipant(
//           uid:         ev.data['agora_uid'] as int?   ?? 0,
//           userId:      ev.data['user_id'].toString(),
//           username:    ev.data['username'] as String? ?? '',
//           avatarUrl:   ev.data['avatar']    as String?,
//           frameUrl:    ev.data['frame_url']  as String?,
//           isCameraOff: true,
//         );
//         final participants = List<CallParticipant>.from(state.callParticipants);
//         if (!participants.any((p) => p.userId == newParticipant.userId)) {
//           participants.add(newParticipant);
//         }
//         emit(state.copyWith(callParticipants: participants));
//
//       case 'call.ws_dropped':
//       // Participant WS dropped but may still be on Agora — keep tile, mark visually
//         final droppedId = ev.data['user_id']?.toString() ?? '';
//         final droppedList = state.callParticipants.map((p) {
//           if (p.userId == droppedId) return p.copyWith(wsDropped: true);
//           return p;
//         }).toList();
//         emit(state.copyWith(callParticipants: droppedList));
//
//       case 'call.left':
//       case 'call.kicked':
//         final leftUserId   = ev.data['user_id'].toString();
//         final updatedParts = state.callParticipants
//             .where((p) => p.userId != leftUserId).toList();
//         final meShouldLeave = leftUserId == state.currentUserId;
//         // Emit updated participants FIRST so host's callParticipants count is immediately correct
//         emit(state.copyWith(
//           callParticipants: updatedParts,
//           isMeInCall: meShouldLeave ? false : state.isMeInCall,
//           // Reset feedback so host can accept new requests
//           clearCallRequest: meShouldLeave ? false : state.pendingCallRequest != null,
//         ));
//         if (meShouldLeave) {
//           Future.microtask(() async {
//             await _agora.setClientRole(false);
//             await _agora.stopVideoPreview();
//           });
//         }
//
//       case 'call.accepted':
//         emit(state.copyWith(
//             isMeInCall: true, callRequestPending: false, isCameraOff: true));
//         Future.microtask(() async {
//           // Become broadcaster with mic ON, camera OFF
//           // Camera is off by default — participant taps to turn on
//           await _agora.setClientRole(true, publishCamera: false);
//           // Explicitly mute local video so Agora knows camera is off
//           await _agora.muteLocalVideo(true);
//         });
//
//       case 'call.rejected':
//         emit(state.copyWith(callRequestPending: false, callFeedback: 'rejected'));
//
//       case 'call.full':
//         emit(state.copyWith(callRequestPending: false, callFeedback: 'full'));
//
//       case 'agora.error':
//         final errMsg = ev.data['message'] as String? ?? 'Stream connection failed';
//         debugPrint('[LiveRoomBloc] agora.error: $errMsg');
//     // Do NOT set streamEnded here. Agora errors are often transient
//     // (network blip, background suspend). Only the server's room.ended
//     // event should end the stream. Setting streamEnded on every Agora
//     // error caused the host's "Stream Ended" dialog to appear on minimize,
//     // leading to accidental endRoom() calls.
//
//       case 'seat.emoji':
//         final emojiSeatIdx   = ev.data['seat_index']  as int? ?? -1;
//         final emojiIdx       = ev.data['emoji_index'] as int? ?? -1;
//         if (emojiSeatIdx >= -1 && emojiIdx >= 0 && emojiIdx < kSeatEmojis.length) {
//           final emojiChar = kSeatEmojis[emojiIdx];
//           final updated   = Map<int, String>.from(state.seatEmojis);
//           updated[emojiSeatIdx] = emojiChar;
//           emit(state.copyWith(seatEmojis: updated));
//           Future.delayed(const Duration(milliseconds: 2500), () {
//             if (!isClosed) add(SeatEmojiClearEvent(emojiSeatIdx));
//           });
//         }
//
//       case 'video.play':
//         final playUrl = ev.data['video_url'] as String? ?? '';
//         final playPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
//         final playTs  = ev.data['timestamp'] as int? ?? 0;
//         // Compute adjusted position for network delay (~0.5s average)
//         final adjustedPos = playPos + (playTs > 0
//             ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - playTs).toDouble()
//             : 0);
//         emit(state.copyWith(
//           partyVideoUrl:      playUrl,
//           videoIsPlaying:     true,
//           videoPosition:      adjustedPos.clamp(0, double.infinity),
//           videoSyncTimestamp: playTs,
//           isScreenSharing:    true,
//         ));
//
//       case 'video.pause':
//         final pausePos = (ev.data['position'] as num?)?.toDouble() ?? state.videoPosition;
//         emit(state.copyWith(videoIsPlaying: false, videoPosition: pausePos));
//
//       case 'video.seek':
//         final seekPos = (ev.data['position'] as num?)?.toDouble() ?? 0;
//         emit(state.copyWith(videoPosition: seekPos));
//
//       case 'video.stop':
//         emit(state.copyWith(clearVideo: true));
//
//       case 'screen.share':
//         final sharing = ev.data['sharing'] as bool? ?? false;
//         final url     = ev.data['youtube_url'] as String?;
//         if (sharing && url != null && url.isNotEmpty) {
//           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: url));
//         } else {
//           emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
//         }
//
//       case 'level.up':
//         final newLvl   = ev.data['new_level'] as int? ?? 0;
//         final lvlUid   = ev.data['user_id']   as int? ?? 0;
//         // If it's the current user, update their level
//         if (lvlUid.toString() == state.currentUserId && newLvl > 0) {
//           emit(state.copyWith(currentUserLevel: newLvl));
//         }
//         // Show level-up celebration in chat overlay
//         emit(state.copyWith(levelUpEvent: LevelUpEvent(userId: lvlUid, level: newLvl)));
//         Future.delayed(const Duration(seconds: 4), () {
//           if (!isClosed) emit(state.copyWith(clearLevelUp: true));
//         });
//
//       case 'viewer.count':
//         final vc = ev.data['viewer_count'] as int?;
//         if (vc != null) emit(state.copyWith(viewerCount: vc));
//
//       case 'room.bg_change':
//         emit(state.copyWith(currentBgUrl: ev.data['bg_url'] as String?));
//
//       case 'global.notify':
//       // Fire to UI layer via callback — let screen handle overlay
//         onGlobalNotify?.call(ev.data);
//
//       case 'room.admin_off':
//       // Admin force-stopped the stream — show special message to everyone
//         emit(state.copyWith(
//           streamEnded:  true,
//           adminForcedOff: true,
//         ));
//
//       case 'seat.force_mute':
//       // Host forced our mic mute — apply locally via Agora
//         final forceMute = ev.data['mute'] as bool? ?? true;
//         if (ev.data['user_id'].toString() == state.currentUserId) {
//           await _agora.muteLocalAudio(forceMute);
//           emit(state.copyWith(isMuted: forceMute));
//         }
//
//       case 'seat.gifts.update':
//       // Update giftCoins directly on the seat model — simpler and reliable
//         final giftUserId = ev.data['user_id']?.toString() ?? '';
//         final giftTotal  = (ev.data['total_coins'] as num?)?.toInt() ?? 0;
//         final giftSeats  = List<RoomSeat>.from(state.seats);
//         final giftIdx    = giftSeats.indexWhere((s) => s.userId == giftUserId);
//         if (giftIdx >= 0) {
//           giftSeats[giftIdx] = giftSeats[giftIdx].copyWith(giftCoins: giftTotal);
//           emit(state.copyWith(seats: giftSeats));
//         }
//         // Also keep seatGiftTotals updated for AudioSeatBoard prop
//         final updatedGifts = Map<String, int>.from(state.seatGiftTotals);
//         updatedGifts[giftUserId] = giftTotal;
//         emit(state.copyWith(seatGiftTotals: updatedGifts));
//
//       case 'room.admin.changed':
//         final adminUid  = ev.data['user_id']?.toString() ?? '';
//         final isGranted = ev.data['is_admin'] as bool? ?? false;
//         emit(state.copyWith(roomAdminId: isGranted ? adminUid : ''));
//
//       case 'room.admin.status':
//       // Current user was granted/revoked admin
//         final granted = ev.data['is_admin'] as bool? ?? false;
//         if (granted) {
//           emit(state.copyWith(roomAdminId: state.currentUserId));
//           // Show notification
//         }
//
//       case 'room.auto_join':
//         emit(state.copyWith(autoJoinEnabled: ev.data['enabled'] as bool? ?? false));
//
//       case 'room.seat_count':
//         final newCount = ev.data['seat_count'] as int? ?? state.seatCount;
//         if (newCount > state.seatCount) {
//           final expanded = List<RoomSeat>.from(state.seats);
//           for (int i = state.seatCount; i < newCount; i++) {
//             expanded.add(RoomSeat.empty(i));
//           }
//           emit(state.copyWith(seatCount: newCount, seats: expanded));
//         }
//
//       case 'host.reconnecting':
//       // Host lost WS — show reconnecting indicator to audience
//         if (!state.isHost) {
//           emit(state.copyWith(hostReconnecting: true));
//         }
//
//       case 'host.reconnected':
//       // Host reconnected — clear reconnecting indicator
//         emit(state.copyWith(hostReconnecting: false));
//
//       case 'room.ended':
//       // Clear reconnecting state if stream truly ended
//         if (!state.isHost) emit(state.copyWith(hostReconnecting: false));
//         // If the host receives room.ended while they're in the background,
//         // it's almost certainly caused by the server closing the WS after the
//         // OS suspended the app. Suppress it — the host is reconnecting and
//         // the room should stay alive. Viewers (isHost == false) always see it.
//         if (state.isHost && _isHostInBackground) {
//           debugPrint('[LiveRoomBloc] room.ended suppressed — host is in background (transient WS drop)');
//           break;
//         }
//         emit(state.copyWith(streamEnded: true));
//
//       case 'mod.kicked':
//       case 'banned':
//         emit(state.copyWith(
//           isBanned: true,
//           banInfo:  BanInfo.fromJson(ev.data),
//         ));
//
//       case 'room.state':
//       // Ignore if this event is for a different room (happens during fast swipes)
//         final eventRoomId = ev.data['room_id'] as String?;
//         if (eventRoomId != null &&
//             state.roomId.isNotEmpty &&
//             eventRoomId != state.roomId) {
//           debugPrint('[LiveRoomBloc] Ignoring room.state for wrong room: $eventRoomId != ${state.roomId}');
//           break;
//         }
//         final vc      = ev.data['viewer_count'] as int?;
//         final rawChat = ev.data['recent_chat']  as List?;
//
//         // seats can arrive as Map (old WS format: {index: jsonString})
//         // OR as Map of parsed objects (new WS format: {index: {user_id:...}})
//         // Normalise to Map regardless
//         final seatsRaw = ev.data['seats'];
//         Map? rawSeats;
//         if (seatsRaw is Map) {
//           rawSeats = seatsRaw;
//         } else if (seatsRaw is List) {
//           // Convert list to index-keyed map
//           rawSeats = { for (var i = 0; i < seatsRaw.length; i++) '$i': seatsRaw[i] };
//         }
//
//         List<RoomSeat> updatedSeats = List<RoomSeat>.from(state.seats);
//
//         // Always apply seat data from room.state — late joiners must see all occupants.
//         // Previously this stored seats as 'pending' when state.seats was empty,
//         // which meant co-hosts/call participants were invisible to new joiners.
//         if (rawSeats != null && rawSeats.isNotEmpty) {
//           updatedSeats = _applySeatsData(updatedSeats, rawSeats);
//           _pendingSeatData = null; // clear any pending — room.state is authoritative
//         }
//
//         final history = (rawChat ?? [])
//             .whereType<Map<String, dynamic>>()
//             .map(ChatMessage.fromJson)
//             .toList();
//
//         final rawCallParticipants = ev.data['call_participants'] as List?;
//         List<CallParticipant> callParticipants = state.callParticipants;
//         if (rawCallParticipants != null && rawCallParticipants.isNotEmpty) {
//           callParticipants = rawCallParticipants
//               .whereType<Map<String, dynamic>>()
//               .map((p) => CallParticipant(
//             uid:         p['agora_uid'] as int? ??
//                 int.tryParse(p['user_id']?.toString() ?? '0') ?? 0,
//             userId:      p['user_id']?.toString() ?? '',
//             username:    p['username']  as String? ?? '',
//             avatarUrl:   p['avatar']    as String?,
//             frameUrl:    p['frame_url']  as String?,
//             isCameraOff: p['camera_off']      as bool? ?? true,
//             wsDropped:   p['ws_disconnected'] as bool? ?? false,
//           ))
//               .toList();
//
//           // If getRoom hasn't completed yet (state.currentUserId empty),
//           // cache for later so they aren't lost when getRoom emits
//           if (state.currentUserId.isEmpty) {
//             _pendingCallParticipants = callParticipants;
//           }
//         }
//
//         final bgUrl       = ev.data['current_bg_url'] as String?;
//         final screenShare = ev.data['screen_share'] as Map<String, dynamic>?;
//         final ssUrl = screenShare?['youtube_url'] as String?;
//         if (screenShare != null && screenShare['sharing'] == true
//             && ssUrl != null && ssUrl.isNotEmpty) {
//           emit(state.copyWith(isScreenSharing: true, partyVideoUrl: ssUrl));
//         }
//
//         // Late joiner video sync
//         final videoState = ev.data['video_state'] as Map<String, dynamic>?;
//         if (videoState != null && videoState['video_url'] != null) {
//           final vsUrl  = videoState['video_url'] as String;
//           final vsPos  = (videoState['position'] as num?)?.toDouble() ?? 0;
//           final vsTs   = videoState['timestamp'] as int? ?? 0;
//           final vsPlay = videoState['is_playing'] as bool? ?? false;
//           // Adjust for time elapsed since server recorded position
//           final elapsed   = vsTs > 0
//               ? (DateTime.now().millisecondsSinceEpoch ~/ 1000 - vsTs).toDouble()
//               : 0.0;
//           final syncedPos = vsPlay ? (vsPos + elapsed) : vsPos;
//           emit(state.copyWith(
//             partyVideoUrl:   vsUrl,
//             videoIsPlaying:  vsPlay,
//             videoPosition:   syncedPos.clamp(0, double.infinity),
//             isScreenSharing: true,
//           ));
//         }
//         // Apply seat_count from room.state (late joiners get current count)
//         final newSeatCount = (ev.data['seat_count'] as num?)?.toInt() ?? state.seatCount;
//         final newAutoJoin  = ev.data['auto_join'] as bool? ?? state.autoJoinEnabled;
//
//         // Expand seats list if seat count increased since we initialized
//         if (newSeatCount > updatedSeats.length) {
//           for (int i = updatedSeats.length; i < newSeatCount; i++) {
//             updatedSeats.add(RoomSeat.empty(i));
//           }
//         }
//
//         final hostFrameUrl   = ev.data['host_frame_url'] as String?;
//         final roomAdminId    = ev.data['room_admin_id']?.toString();
//         // seat_gift_totals: safely handle Map or List (PHP encodes empty array as [])
//         final _rawGifts = ev.data['seat_gift_totals'];
//         final seatGiftTotals = (_rawGifts is Map)
//             ? Map<String, int>.from(
//             _rawGifts.map((k, v) => MapEntry(k.toString(), (v as num).toInt())))
//             : <String, int>{};
//
//         // Apply seatGiftTotals to seat.giftCoins for late joiners
//         if (seatGiftTotals.isNotEmpty) {
//           updatedSeats = updatedSeats.map((seat) {
//             if (seat.userId == null) return seat;
//             final coins = seatGiftTotals[seat.userId!];
//             if (coins == null || coins == 0) return seat;
//             return seat.copyWith(giftCoins: coins);
//           }).toList();
//         }
//
//         emit(state.copyWith(
//           viewerCount:      vc ?? state.viewerCount,
//           seats:            updatedSeats,
//           seatCount:        newSeatCount,
//           autoJoinEnabled:  newAutoJoin,
//           chatMessages:     history.isNotEmpty ? history : state.chatMessages,
//           callParticipants: callParticipants,
//           currentBgUrl:     bgUrl ?? state.currentBgUrl,
//           hostFrameUrl:     hostFrameUrl ?? state.hostFrameUrl,
//           seatGiftTotals:   seatGiftTotals.isNotEmpty ? seatGiftTotals : state.seatGiftTotals,
//         ));
//     }
//   }
//
//   void showPkRunningMessage(BuildContext context) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('PK battle in progress. Please wait.')),
//     );
//   }
//
//   List<RoomSeat> _applySeatsData(List<RoomSeat> seats, Map rawSeats) {
//     final updated = List<RoomSeat>.from(seats);
//     for (final entry in rawSeats.entries) {
//       final seatIndex = int.tryParse(entry.key.toString());
//       if (seatIndex == null) continue;
//       // Extend list if room.state has more seats than current list
//       while (updated.length <= seatIndex) {
//         updated.add(RoomSeat.empty(updated.length));
//       }
//       final raw = entry.value;
//       Map<String, dynamic> seatData;
//       if (raw is String) {
//         try {
//           seatData = Map<String, dynamic>.from(json.decode(raw) as Map);
//         } catch (_) { continue; }
//       } else if (raw is Map) {
//         seatData = Map<String, dynamic>.from(raw);
//       } else {
//         continue;
//       }
//       final userId   = seatData['user_id']?.toString();
//       final agoraUid = seatData['agora_uid'] as int?
//           ?? int.tryParse(userId ?? '');
//       final frameUrl = seatData['frame_url'] as String?;
//       updated[seatIndex] = updated[seatIndex].copyWith(
//         userId:    userId,
//         username:  seatData['username']  as String?,
//         avatarUrl: seatData['avatar']    as String?,
//         frameUrl:  frameUrl,
//         isLocked:  seatData['is_locked'] as bool? ?? false,
//         agoraUid:  agoraUid,
//       );
//     }
//     return updated;
//   }
//
//   void _onKickFromRoom(KickFromRoomEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.kickFromRoom(state.roomId, e.userId);
//
//   void _onBanFromRoom(BanFromRoomEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.banFromRoom(state.roomId, e.userId);
//
//   void _onLockSeat(LockSeatEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.lockSeat(state.roomId, e.seatIndex, e.lock);
//
//   void _onDeboardSeat(DeboardSeatEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.deboardSeat(state.roomId, e.seatIndex);
//
//   void _onSendChat(SendChatEvent e, Emitter<LiveRoomState> emit) {
//     // Guard: only send if roomId matches current state (prevents wrong-room sends during swipe)
//     if (e.roomId != state.roomId) return;
//     _realtime.sendChat(e.roomId, e.message);
//     // Resolve the current user's frame for the local echo so it matches
//     // everywhere else in the room. The host is NEVER inside state.seats
//     // (host occupies the separate top slot, not one of the numbered
//     // seats), so we must check state.hostFrameUrl first — falling back
//     // to state.seats only for co-hosts sitting in a regular seat.
//     final myFrame = state.isHost
//         ? state.hostFrameUrl
//         : state.seats.where((s) => s.userId == state.currentUserId).firstOrNull?.frameUrl;
//     final echo = ChatMessage(
//       id:        'local_${DateTime.now().millisecondsSinceEpoch}',
//       userId:    state.currentUserId,
//       username:  state.currentUsername.isNotEmpty ? state.currentUsername : 'You',
//       avatarUrl: state.currentUserAvatar,
//       frameUrl:  myFrame,
//       text:      e.message,
//       userLevel: state.currentUserLevel,
//       createdAt: DateTime.now(),
//     );
//     final msgs = List<ChatMessage>.from(state.chatMessages)..add(echo);
//     if (msgs.length > 200) msgs.removeAt(0);
//     emit(state.copyWith(chatMessages: msgs));
//   }
//
//   void _onSendGift(SendGiftEvent e, Emitter<LiveRoomState> emit) {
//     // Guard: only send if roomId matches current state
//     if (e.roomId != state.roomId) return;
//     _realtime.sendGift(e.roomId, e.giftId, e.targetUserId, e.quantity);
//   }
//
//   void _onSeatTap(SeatTapEvent e, Emitter<LiveRoomState> emit) {
//     if (e.seatIndex >= state.seats.length) return;
//     final seat = state.seats[e.seatIndex];
//     if (seat.isLocked) return;
//     if (state.isHost) return;
//     if (seat.userId == state.currentUserId) {
//       _realtime.leaveSeat(state.roomId, e.seatIndex);
//       _agora.setClientRole(false);
//     } else if (seat.userId == null) {
//       if (state.seats.any((s) => s.userId == state.currentUserId)) return;
//       _realtime.requestSeat(state.roomId, e.seatIndex);
//       emit(state.copyWith(seatRequestPending: true));
//     }
//   }
//
//   void _onSeatApprove(SeatRequestApproveEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.respondSeat(state.roomId, e.userId, e.accepted, e.seatIndex);
//     emit(state.copyWith(clearSeatRequest: true));
//   }
//
//   void _onGiftDone(GiftAnimationDoneEvent e, Emitter<LiveRoomState> emit) =>
//       emit(state.copyWith(clearGift: true));
//
//   void _onSendSeatEmoji(SendSeatEmojiEvent e, Emitter<LiveRoomState> emit) {
//     // Find current user's seat index
//     int mySeatIndex = -1;
//     if (state.isHost) {
//       mySeatIndex = -1; // host uses seat index -1 (special host position)
//     } else {
//       for (var i = 0; i < state.seats.length; i++) {
//         if (state.seats[i].userId == state.currentUserId) {
//           mySeatIndex = i;
//           break;
//         }
//       }
//     }
//     if (mySeatIndex == -1 && !state.isHost) return; // not on a seat
//
//     // Show emoji locally immediately — server broadcasts index to others
//     if (e.emojiIndex >= 0 && e.emojiIndex < kSeatEmojis.length) {
//       final emojiChar = kSeatEmojis[e.emojiIndex];
//       final updated   = Map<int, String>.from(state.seatEmojis);
//       updated[mySeatIndex] = emojiChar;
//       emit(state.copyWith(seatEmojis: updated));
//       Future.delayed(const Duration(milliseconds: 2500), () {
//         if (!isClosed) add(SeatEmojiClearEvent(mySeatIndex));
//       });
//     }
//
//     _realtime.sendSeatEmoji(state.roomId, e.emojiIndex);
//   }
//
//   Future<void> _onPlayVideo(PlayPartyVideoEvent e, Emitter<LiveRoomState> emit) async {
//     try {
//       // Deduct play cost
//       final newBalance = await _videoApi.recordPlay(e.videoId);
//       emit(state.copyWith(userCoinBalance: newBalance));
//     } catch (_) {
//       // If deduction fails still try to play — server validates
//     }
//     emit(state.copyWith(
//       partyVideoUrl:   e.videoUrl,
//       videoIsPlaying:  true,
//       videoPosition:   0,
//       isScreenSharing: true,
//     ));
//     _realtime.sendVideoPlay(state.roomId, e.videoUrl, 0);
//   }
//
//   void _onPauseVideo(PausePartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoIsPlaying: false));
//     _realtime.sendVideoPause(state.roomId, state.videoPosition);
//   }
//
//   void _onResumeVideo(ResumePartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoIsPlaying: true));
//     _realtime.sendVideoPlay(state.roomId, state.partyVideoUrl ?? '', state.videoPosition);
//   }
//
//   void _onSeekVideo(SeekPartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(videoPosition: e.position));
//     _realtime.sendVideoSeek(state.roomId, e.position);
//   }
//
//   void _onStopVideo(StopPartyVideoEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(clearVideo: true));
//     _realtime.sendVideoStop(state.roomId);
//   }
//
//   Future<void> _onToggleScreenShare(ToggleScreenShareEvent e, Emitter<LiveRoomState> emit) async {
//     if (!state.isScreenSharing) {
//       // Just set state and broadcast URL — everyone loads WebView locally
//       emit(state.copyWith(isScreenSharing: true));
//       _realtime.sendScreenShare(state.roomId, true, state.partyVideoUrl);
//     } else {
//       emit(state.copyWith(isScreenSharing: false, partyVideoUrl: null));
//       _realtime.sendScreenShare(state.roomId, false, null);
//     }
//   }
//
//   Future<void> _onToggleMute(ToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
//     final muted = !state.isMuted;
//     await _agora.muteLocalAudio(muted);
//     emit(state.copyWith(isMuted: muted));
//   }
//
//   Future<void> _onToggleCamera(ToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
//     final off = !state.isCameraOff;
//     await _agora.muteLocalVideo(off);
//     emit(state.copyWith(isCameraOff: off));
//   }
//
//   Future<void> _onSwitchCamera(SwitchCameraEvent e, Emitter<LiveRoomState> emit) async =>
//       await _agora.switchCamera();
//
//   void _updateSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
//     final idx = data['seat_index'] as int?;
//     if (idx == null || idx >= state.seats.length) return;
//     final seats = List<RoomSeat>.from(state.seats);
//     final userId = data['user_id']?.toString();
//     // agora_uid can come as int or be derived from user_id
//     final agoraUid = data['agora_uid'] as int?
//         ?? int.tryParse(userId ?? '');
//     seats[idx] = seats[idx].copyWith(
//       userId:    userId,
//       username:  data['username']  as String?,
//       avatarUrl: data['avatar']    as String?,
//       frameUrl:  data['frame_url'] as String?,
//       agoraUid:  agoraUid,
//     );
//     emit(state.copyWith(seats: seats));
//   }
//
//   void _clearSeat(Map<String, dynamic> data, Emitter<LiveRoomState> emit) {
//     final idx = data['seat_index'] as int?;
//     if (idx == null || idx >= state.seats.length) return;
//     final seats = List<RoomSeat>.from(state.seats);
//     seats[idx] = RoomSeat.empty(idx);
//     emit(state.copyWith(seats: seats));
//   }
//
//   RoomType _parseType(String type) => switch (type) {
//     'audio'       => RoomType.audio,
//     'audio_board' => RoomType.audioBoard,
//     _             => RoomType.video,
//   };
//
//   void _onRequestCall(RequestCallJoinEvent e, Emitter<LiveRoomState> emit) {
//     // Let server be the source of truth for call capacity.
//     // We only block locally if we KNOW it's full from server state.
//     // Server will respond with call.full if over limit.
//     if (state.callParticipants.length >= 3) {
//       emit(state.copyWith(callFeedback: 'full'));
//       return;
//     }
//     _realtime.sendCallRequest(state.roomId, state.currentUserId);
//     emit(state.copyWith(callRequestPending: true));
//   }
//
//   void _onRespondCall(RespondCallRequestEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.respondCallRequest(state.roomId, e.userId, e.accepted);
//     emit(state.copyWith(clearCallRequest: true));
//   }
//
//   Future<void> _onLeaveCall(LeaveCallEvent e, Emitter<LiveRoomState> emit) async {
//     _realtime.leaveCall(state.roomId);
//     await _agora.setClientRole(false);
//     await _agora.stopVideoPreview();
//     emit(state.copyWith(isMeInCall: false));
//   }
//
//   void _onKickFromCall(KickFromCallEvent e, Emitter<LiveRoomState> emit) =>
//       _realtime.kickFromCall(state.roomId, e.userId);
//
//   Future<void> _onCallToggleCamera(CallToggleCameraEvent e, Emitter<LiveRoomState> emit) async {
//     final off = !state.isCameraOff;
//     await _agora.muteLocalVideo(off);
//     emit(state.copyWith(isCameraOff: off));
//   }
//
//   Future<void> _onCallToggleMute(CallToggleMuteEvent e, Emitter<LiveRoomState> emit) async {
//     final muted = !state.isMuted;
//     await _agora.muteLocalAudio(muted);
//     emit(state.copyWith(isMuted: muted));
//   }
//
//   void _onStartPk(StartPkSearchEvent e, Emitter<LiveRoomState> emit) {}
//
//   void _onStartRandomPk(StartRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(isRandomPkEnabled: true));
//     _realtime.sendRandomPkToggle(state.roomId, true, state.roomType.name);
//   }
//
//   void _onStopRandomPk(StopRandomPkSearchEvent e, Emitter<LiveRoomState> emit) {
//     emit(state.copyWith(isRandomPkEnabled: false));
//     _realtime.sendRandomPkToggle(state.roomId, false, state.roomType.name);
//   }
//
//   void setMusicState(String? trackName, bool playing) {
//     emit(state.copyWith(
//       currentMusicTrack: trackName,
//       isMusicPlaying:    playing,
//       clearMusic:        trackName == null,
//     ));
//   }
//
//   void dismissPkInvite(Emitter<LiveRoomState>? emit) {}
//
//   Future<void> _onFollowHost(FollowHostEvent e, Emitter<LiveRoomState> emit) async {
//     final wasFollowing = state.isFollowingHost;
//     emit(state.copyWith(isFollowingHost: !wasFollowing));
//     try {
//       final hostId = state.hostUid?.toString() ?? '';
//       if (hostId.isEmpty) return;
//       if (wasFollowing) {
//         await _roomApi.unfollowUser(hostId);
//       } else {
//         await _roomApi.followUser(hostId);
//       }
//     } catch (_) {
//       emit(state.copyWith(isFollowingHost: wasFollowing));
//     }
//   }
//
//   // ── Feature 1: Mute all audio locally ──────────────────────────────────────
//   // Uses Agora's local audio subscription — no WS, no server call
//   Future<void> _onToggleLocalAudioMute(
//       ToggleLocalAudioMuteEvent e,
//       Emitter<LiveRoomState> emit,
//       ) async {
//     final mute = !state.isLocallyMuted;
//     await _agora.muteAllRemoteAudio(mute);
//     emit(state.copyWith(isLocallyMuted: mute));
//   }
//
//   // ── Feature 2: Mute specific co-host (host only) ────────────────────────────
//   // Global WS broadcast — affects the actual co-host's mic
//   Future<void> _onMuteCoHost(
//       MuteCoHostEvent e,
//       Emitter<LiveRoomState> emit,
//       ) async {
//     _realtime.send({
//       'type':    'seat.mute_request',
//       'room_id': state.roomId,
//       'user_id': e.userId,
//       'mute':    e.mute,
//     });
//   }
//
//   // ── Feature 3: Toggle auto seat join ────────────────────────────────────────
//   void _onToggleAutoJoin(
//       ToggleAutoJoinEvent e,
//       Emitter<LiveRoomState> emit,
//       ) {
//     final enabled = !state.autoJoinEnabled;
//     emit(state.copyWith(autoJoinEnabled: enabled));
//     _realtime.send({
//       'type':       'room.auto_join',
//       'room_id':    state.roomId,
//       'enabled':    enabled,
//     });
//   }
//
//   // ── Feature 4: Increase seat count ──────────────────────────────────────────
//   // Only increase is allowed — once set can't go down
//   Future<void> _onIncreaseSeatCount(
//       IncreaseSeatCountEvent e,
//       Emitter<LiveRoomState> emit,
//       ) async {
//     final newCount = e.targetCount;
//     // Only increase allowed, clamped to valid options
//     if (newCount <= state.seatCount || newCount > 16) return;
//
//     // Expand seats list immediately for instant UI update (host side)
//     final expanded = List<RoomSeat>.from(state.seats);
//     for (int i = state.seatCount; i < newCount; i++) {
//       expanded.add(RoomSeat.empty(i));
//     }
//     emit(state.copyWith(seatCount: newCount, seats: expanded));
//
//     // Broadcast to all in room via WS
//     _realtime.send({
//       'type':       'room.seat_count',
//       'room_id':    state.roomId,
//       'seat_count': newCount,
//     });
//   }
//
//   void _onAssignRoomAdmin(AssignRoomAdminEvent e, Emitter<LiveRoomState> emit) {
//     _realtime.send({
//       'type':    'room.assign_admin',
//       'room_id': state.roomId,
//       'user_id': e.userId,
//       'grant':   e.grant,
//     });
//     // Update local state immediately
//     if (e.grant) {
//       emit(state.copyWith(roomAdminId: e.userId));
//     } else if (state.roomAdminId == e.userId) {
//       emit(state.copyWith(roomAdminId: ''));
//     }
//   }
//
//   Future<void> close() async {
//     _heartbeatTimer?.cancel();
//     _viewerCountTimer?.cancel();
//     _eventSub?.cancel();
//     // Full engine release only on bloc close (app exiting or user logout)
//     // Normal room transitions use dispose() which only leaves the channel
//     await _agora.release();
//     return super.close();
//   }
// }
/// reconnect_chat_fix: one of my chat messages waiting for chat.ack.
class _PendingChat {
  _PendingChat(this.text, this.createdAt) : sentAt = createdAt;
  final String   text;
  final DateTime createdAt;
  DateTime       sentAt;
  bool           resent      = false;
  bool           needsResend = false;
}

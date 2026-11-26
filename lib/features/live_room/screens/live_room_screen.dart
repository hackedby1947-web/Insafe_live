// import 'dart:async';
// import 'dart:math' as math;
//
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:dexo_live/core/api/api_client.dart';
// import 'package:share_plus/share_plus.dart';
// import 'dart:ui' as ui;
// import '../../party_video/party_video_picker.dart';
// import '../../party_video/party_video_player.dart';
// import 'package:webview_flutter/webview_flutter.dart';
// import 'package:flutter/material.dart';
import '../../../core/widgets/diamond_icon.dart';
// import '../../../core/widgets/framed_avatar.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:go_router/go_router.dart';
//
// import '../../../core/di/injection.dart';
// import '../../../core/api/auth_api.dart';
// import '../../../core/api/room_api.dart';
// import '../bloc/live_room_bloc.dart';
// import '../../../core/services/agora_service.dart';
// import '../widgets/audio_seat_board.dart' show AudioSeatBoard, kSeatEmojis;
// import '../widgets/games_sheet.dart';
// import '../../profile/widgets/short_profile_sheet.dart';
// import '../widgets/chat_overlay.dart';
// import '../widgets/gift_animation_layer.dart';
// import '../widgets/gift_panel.dart';
// import '../widgets/live_controls.dart';
// import '../widgets/voice_changer_sheet.dart';
// import '../widgets/global_notify_overlay.dart';
// import '../widgets/pk_battle_bar.dart';
// import '../widgets/pk_video_layer.dart';
// import '../widgets/pk_invite_overlay.dart';
// import '../widgets/pk_invite_dialog.dart';
// import '../widgets/seat_request_dialog.dart';
// import '../widgets/beauty_panel.dart';
// import '../widgets/music_panel.dart';
// import '../widgets/background_picker_panel.dart';
// import '../widgets/call_participants_overlay.dart';
// import '../widgets/video_layer.dart';
// import '../../../core/services/foreground_service.dart';
//
// class LiveRoomScreen extends StatefulWidget {
//   final String  roomId;
//   final bool    isHost;
//   final bool    feedMode; // true = opened from swipe feed
//   final String? preloadToken;
//   final String? preloadChannelId;
//   final String? hostThumbnailUrl; // shown during connecting screen
//   final String? roomPassword;     // plain password for private rooms
//
//   const LiveRoomScreen({
//     super.key,
//     required this.roomId,
//     required this.isHost,
//     this.feedMode = false,
//     this.preloadToken,
//     this.preloadChannelId,
//     this.hostThumbnailUrl,
//     this.roomPassword,
//   });
//
//   @override
//   State<LiveRoomScreen> createState() => _LiveRoomScreenState();
// }
//
// class _LiveRoomScreenState extends State<LiveRoomScreen>
//     with WidgetsBindingObserver {
//   late final LiveRoomBloc _bloc;
//
//   // @override
//   // void initState() {
//   //   super.initState();
//   //   SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
//   //   WidgetsBinding.instance.addObserver(this);
//   //
//   //   // Wire global notify callback ONCE here — not in builder
//   //   context.read<LiveRoomBloc>().onGlobalNotify = (data) {
//   //     GlobalNotifyQueue.instance.enqueue(GlobalNotifyData.fromJson(data));
//   //   };
//   //
//   //   // Join room — BLoC owns the AgoraService instance
//   //   context.read<LiveRoomBloc>().add(JoinRoomEvent(
//   //     widget.roomId,
//   //     widget.isHost,
//   //     agoraToken:    widget.preloadToken,
//   //     channelId:     widget.preloadChannelId,
//   //     roomPassword:  widget.roomPassword,
//   //   ));
//   //
//   //   // Attach global notify queue once — not on every rebuild
//   //   WidgetsBinding.instance.addPostFrameCallback((_) {
//   //     if (mounted) {
//   //       GlobalNotifyQueue.instance.attach(context);
//   //     }
//   //   });
//   //
//   //   // Keep app alive in background — prevents OS from killing WS/Agora
//   //   LiveForegroundService.start(
//   //     title: widget.isHost ? '🔴 You are live!' : '📺 Watching live',
//   //     body:  'Tap to return to the stream',
//   //   );
//   // }
//   @override
//   void initState() {
//     super.initState();
//     _bloc = context.read<LiveRoomBloc>();
//     WidgetsBinding.instance.addObserver(this);
//
//     _bloc.onGlobalNotify = (data) {
//       GlobalNotifyQueue.instance.enqueue(GlobalNotifyData.fromJson(data));
//     };
//
//     if (!widget.feedMode) {
//       // Normal (non-feed) screen owns these. In feed mode the feed screen
//       // sets them up once.
//       SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
//
//       _bloc.add(JoinRoomEvent(
//         widget.roomId,
//         widget.isHost,
//         agoraToken:    widget.preloadToken,
//         channelId:     widget.preloadChannelId,
//         roomPassword:  widget.roomPassword,
//       ));
//
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         if (mounted) GlobalNotifyQueue.instance.attach(context);
//       });
//
//       LiveForegroundService.start(
//         title: widget.isHost ? '🔴 You are live!' : '📺 Watching live',
//         body:  'Tap to return to the stream',
//       );
//     }
//   }
//   @override
//   void dispose() {
//     WidgetsBinding.instance.removeObserver(this);
//     _bloc.onGlobalNotify = null;
//
//     if (!widget.feedMode) {
//       SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
//       GlobalNotifyQueue.instance.detach();
//       LiveForegroundService.stop();
//       if (!_bloc.isClosed) _bloc.add(LeaveRoomEvent(widget.roomId));
//     }
//     // closeIdleConnections() REMOVED: it killed the HTTP connections the
//     // next room needs, causing slow joins and 300ms retries.
//     super.dispose();
//   }
//   // @override
//   // void dispose() {
//   //   WidgetsBinding.instance.removeObserver(this);
//   //   SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
//   //   GlobalNotifyQueue.instance.detach();
//   //   context.read<LiveRoomBloc>().onGlobalNotify = null;
//   //   LiveForegroundService.stop();
//   //   context.read<LiveRoomBloc>().add(LeaveRoomEvent(widget.roomId));
//   //   // Release idle HTTP connections so next screen gets fresh pool
//   //   getIt<ApiClient>().closeIdleConnections();
//   //   super.dispose();
//   // }
//
//   // class-এর ভেতরে নতুন field
//   bool _cameraAutoOffByPause = false;
//
//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     final bloc = context.read<LiveRoomBloc>();
//     if (state == AppLifecycleState.paused) {
//       if (bloc.state.isHost) {
//         bloc.add(SetHostBackgroundEvent(true));
//       }
//       if (!bloc.state.isCameraOff) {
//         bloc.add(ToggleCameraEvent());
//         _cameraAutoOffByPause = true;   // ← এই off টা auto (call/background এর কারণে)
//       }
//     } else if (state == AppLifecycleState.resumed) {
//       bloc.realtime.forceReconnect();
//       if (bloc.state.isHost) {
//         bloc.add(VerifyRoomStillLiveEvent(widget.roomId));
//       } else if (bloc.state.isMeInCall) {
//         Future.delayed(const Duration(milliseconds: 600), () {
//           if (!bloc.isClosed) {
//             bloc.agora.setClientRole(true, publishCamera: !bloc.state.isCameraOff);
//             if (!bloc.state.isMuted) {
//               bloc.agora.muteLocalAudio(false);
//             }
//           }
//         });
//       }
//       // auto off করা camera থাকলে এখন আবার ON করে দাও
//       if (_cameraAutoOffByPause && bloc.state.isCameraOff) {
//         bloc.add(ToggleCameraEvent());
//       }
//       _cameraAutoOffByPause = false;
//     } else if (state == AppLifecycleState.detached) {
//       if (bloc.state.isHost) {
//         bloc.add(LeaveRoomEvent(widget.roomId));
//       }
//     }
//   }
//   // @override
//   // void didChangeAppLifecycleState(AppLifecycleState state) {
//   //   final bloc = context.read<LiveRoomBloc>();
//   //   if (state == AppLifecycleState.paused) {
//   //     // Track that the host is in the background so room.ended events caused
//   //     // by the OS suspending the WS socket are suppressed in the bloc.
//   //     if (bloc.state.isHost) {
//   //       bloc.add(SetHostBackgroundEvent(true));
//   //     }
//   //     if (!bloc.state.isCameraOff) {
//   //       bloc.add(ToggleCameraEvent());
//   //     }
//   //   } else if (state == AppLifecycleState.resumed) {
//   //     // Reconnect WS first so room.join is sent to the server.
//   //     bloc.realtime.forceReconnect();
//   //     if (bloc.state.isHost) {
//   //       bloc.add(VerifyRoomStillLiveEvent(widget.roomId));
//   //     } else if (bloc.state.isMeInCall) {
//   //       // Call participant came back from background — restore broadcaster role
//   //       // so their mic/camera publishes again. Without this they go silent.
//   //       Future.delayed(const Duration(milliseconds: 600), () {
//   //         if (!bloc.isClosed) {
//   //           bloc.agora.setClientRole(true, publishCamera: !bloc.state.isCameraOff);
//   //           if (!bloc.state.isMuted) {
//   //             bloc.agora.muteLocalAudio(false);
//   //           }
//   //         }
//   //       });
//   //     }
//   //   } else if (state == AppLifecycleState.detached) {
//   //     // App is being killed — if host, end stream cleanly
//   //     if (bloc.state.isHost) {
//   //       bloc.add(LeaveRoomEvent(widget.roomId));
//   //     }
//   //   }
//   // }
//
//   @override
//   Widget build(BuildContext context) {
//     return PopScope(
//       canPop: false,
//       onPopInvoked: (didPop) {
//         if (!didPop) {
//           final state = context.read<LiveRoomBloc>().state;
//           _showLeaveDialog(context, state);
//         }
//       },
//       child: BlocConsumer<LiveRoomBloc, LiveRoomState>(
//         listenWhen: (p, c) =>
//         p.pendingSeatRequest != c.pendingSeatRequest ||
//             p.isBanned           != c.isBanned ||
//             p.callParticipants    != c.callParticipants ||
//             p.pendingCallRequest  != c.pendingCallRequest ||
//             p.callRequestPending  != c.callRequestPending ||
//             p.callFeedback        != c.callFeedback ||
//             p.giftError           != c.giftError ||
//             p.diamondReward       != c.diamondReward ||
//             p.streamEnded         != c.streamEnded ||
//             p.hostReconnecting    != c.hostReconnecting ||
//             p.pendingPkInvite     != c.pendingPkInvite ||
//             p.pkBlocked              != c.pkBlocked ||
//             p.levelUpEvent            != c.levelUpEvent,
//         listener: (ctx, state) {
//           //Pk block check
//           // if (state.pkBlocked) {
//
//           //     ScaffoldMessenger.of(ctx).showSnackBar(
//           //       const SnackBar(
//           //         content: Text("PK battle in progress. Please wait."),
//           //       ),
//           //     );
//
//           //     //context.go('/home');
//
//           //   }
//
//
//           // Seat request popup for host
//           // Level up celebration
//           if (state.levelUpEvent != null &&
//               state.levelUpEvent!.userId.toString() == context.read<LiveRoomBloc>().state.currentUserId) {
//             ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
//               content: Row(children: [
//                 const Text('🎉 ', style: TextStyle(fontSize: 20)),
//                 Text('Level Up! You are now Level ${state.levelUpEvent!.level}',
//                     style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
//               ]),
//               backgroundColor: const Color(0xFF9B59B6),
//               duration: const Duration(seconds: 3),
//               behavior: SnackBarBehavior.floating,
//             ));
//           }
//
//           final seatReq = state.pendingSeatRequest;
//           if (seatReq != null && (state.isHost || state.isRoomAdmin)) {
//             showDialog(
//               context:            ctx,
//               barrierDismissible: false,
//               barrierColor:       Colors.black54,
//               builder: (_) => BlocProvider.value(
//                 value: ctx.read<LiveRoomBloc>(),
//                 child: Center(
//                   child: SeatRequestDialog(request: seatReq),
//                 ),
//               ),
//             );
//           }
//           // Banned or kicked
//           if (state.isBanned && !state.isHost) {
//             final reason = state.banInfo?.reason ?? '';
//             final isEnded = reason == 'Stream has ended.';
//             if (isEnded) {
//               // Show stream ended dialog
//               showDialog(
//                 context: ctx,
//                 barrierDismissible: false,
//                 builder: (_) => AlertDialog(
//                   backgroundColor: const Color(0xFF1A0A2E),
//                   title: const Text('Stream Ended',
//                       style: TextStyle(color: Colors.white)),
//                   content: const Text('The host has ended the stream.',
//                       style: TextStyle(color: Colors.white60)),
//                   actions: [
//                     ElevatedButton(
//                       onPressed: () {
//                         Navigator.pop(ctx);
//                         context.go('/home');
//                       },
//                       child: const Text('Go Back'),
//                     ),
//                   ],
//                 ),
//               );
//             } else {
//               // Banned — show message then go home
//               showDialog(
//                 context: ctx,
//                 barrierDismissible: false,
//                 builder: (_) => AlertDialog(
//                   backgroundColor: const Color(0xFF1A0A2E),
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(16),
//                       side: const BorderSide(color: Color(0xFFE74C3C))),
//                   title: const Row(children: [
//                     Icon(Icons.block, color: Color(0xFFE74C3C), size: 20),
//                     SizedBox(width: 8),
//                     Text('Banned', style: TextStyle(color: Colors.white)),
//                   ]),
//                   content: Text(
//                     state.banInfo?.reason.isNotEmpty == true
//                         ? state.banInfo!.reason
//                         : 'You have been banned from this room.',
//                     style: const TextStyle(color: Colors.white60),
//                   ),
//                   actions: [
//                     ElevatedButton(
//                       style: ElevatedButton.styleFrom(
//                           backgroundColor: const Color(0xFFE74C3C)),
//                       onPressed: () {
//                         Navigator.pop(ctx);
//                         context.go('/home');
//                       },
//                       child: const Text('Go Back'),
//                     ),
//                   ],
//                 ),
//               );
//             }
//           }
//
//           // Call rejected / full feedback for viewer
//           // Stream ended — leave Agora immediately, go home, then show popup
//           if (state.streamEnded) {
//             final isAdminOff = state.adminForcedOff;
//             // 1. Dispatch leave so Agora leaveChannel() runs and WS leave is sent
//             context.read<LiveRoomBloc>().add(LeaveRoomEvent(widget.roomId));
//             // 2. Small delay for LeaveRoomEvent to process (dispose Agora, WS leave)
//             Future.delayed(const Duration(milliseconds: 400), () {
//               if (!context.mounted) return;
//               // 3. Navigate home
//               context.go('/home');
//               // 4. Show popup on home screen after navigation settles
//               Future.delayed(const Duration(milliseconds: 300), () {
//                 if (!context.mounted) return;
//                 showDialog(
//                   context: context,
//                   barrierDismissible: true,
//                   builder: (_) => AlertDialog(
//                     backgroundColor: const Color(0xFF1A0A2E),
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(16),
//                         side: BorderSide(
//                             color: isAdminOff
//                                 ? const Color(0xFFE74C3C)
//                                 : const Color(0xFF6C3483))),
//                     title: Row(children: [
//                       Text(isAdminOff ? '🚫 ' : '📺 ',
//                           style: const TextStyle(fontSize: 20)),
//                       Text(isAdminOff ? 'Stream Stopped' : 'Stream Ended',
//                           style: const TextStyle(color: Colors.white)),
//                     ]),
//                     content: Text(
//                       isAdminOff
//                           ? 'This stream has been stopped by an administrator.'
//                           : 'The host has ended the stream.',
//                       style: const TextStyle(color: Colors.white60),
//                     ),
//                     actions: [
//                       SizedBox(
//                         width: double.infinity,
//                         child: ElevatedButton(
//                           onPressed: () => Navigator.pop(context),
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: const Color(0xFF6C3483),
//                             foregroundColor: Colors.white,
//                             shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(10)),
//                           ),
//                           child: const Text('OK'),
//                         ),
//                       ),
//                     ],
//                   ),
//                 );
//               });
//             });
//           }
//
//           // Diamond reward for 40+ min stream
//           if (state.diamondReward > 0) {
//             showDialog(
//               context: ctx,
//               builder: (_) => AlertDialog(
//                 backgroundColor: const Color(0xFF1A0A2E),
//                 shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(20),
//                     side: const BorderSide(color: Color(0xFF6C3483))),
//                 content: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     const Text('🎉', style: TextStyle(fontSize: 48)),
//                     const SizedBox(height: 12),
//                     const Text('Stream Reward!',
//                         style: TextStyle(
//                             color: Colors.white,
//                             fontSize: 20,
//                             fontWeight: FontWeight.bold)),
//                     const SizedBox(height: 8),
//                     Text(
//                       'You streamed 40+ minutes and earned',
//                       style: const TextStyle(color: Colors.white60, fontSize: 13),
//                       textAlign: TextAlign.center,
//                     ),
//                     const SizedBox(height: 12),
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Text('💎 ', style: TextStyle(fontSize: 24)),
//                         Text(
//                           '+${state.diamondReward}',
//                           style: const TextStyle(
//                               color: Color(0xFF3498DB),
//                               fontSize: 32,
//                               fontWeight: FontWeight.bold),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 4),
//                     const Text('diamonds',
//                         style: TextStyle(color: Colors.white38, fontSize: 12)),
//                   ],
//                 ),
//                 actions: [
//                   SizedBox(
//                     width: double.infinity,
//                     child: ElevatedButton(
//                       onPressed: () => Navigator.pop(ctx),
//                       child: const Text('Awesome! 🙌'),
//                     ),
//                   ),
//                 ],
//               ),
//             );
//           }
//
//           // Gift insufficient balance error
//           if (state.giftError != null) {
//             ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
//               content: Row(children: [
//                 const Text('🪙 ', style: TextStyle(fontSize: 16)),
//                 Expanded(child: Text(state.giftError!,
//                     style: const TextStyle(color: Colors.white))),
//               ]),
//               backgroundColor: const Color(0xFFE74C3C),
//               duration:        const Duration(seconds: 3),
//               behavior:        SnackBarBehavior.floating,
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10)),
//             ));
//           }
//
//           if (state.callFeedback != null) {
//             final msg = state.callFeedback == 'rejected'
//                 ? 'Your call request was declined by the host'
//                 : 'The call is full — maximum 3 participants';
//             ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
//               content: Row(
//                 children: [
//                   Icon(
//                     state.callFeedback == 'rejected'
//                         ? Icons.cancel_outlined
//                         : Icons.group_off,
//                     color: Colors.white,
//                     size:  18,
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(msg,
//                         style: const TextStyle(
//                             color: Colors.white, fontSize: 13)),
//                   ),
//                 ],
//               ),
//               backgroundColor: const Color(0xFFE74C3C),
//               behavior:        SnackBarBehavior.floating,
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10)),
//               margin: const EdgeInsets.fromLTRB(12, 0, 12, 100),
//               duration: const Duration(seconds: 3),
//             ));
//             // Clear the feedback so it doesn't show again
//             ctx.read<LiveRoomBloc>().emit(
//                 ctx.read<LiveRoomBloc>().state
//                     .copyWith(clearCallFeedback: true));
//           }
//
//           // PK full feedback
//           if (state.callFeedback == null && state.pendingPkInvite == null) {
//             // pk.full handled via callFeedback
//           }
//
//           // Call request dialog for host
//           final callReq = state.pendingCallRequest;
//           if (callReq != null && state.isHost &&
//               state.roomType == RoomType.video) {
//             showDialog(
//               context:            ctx,
//               barrierDismissible: false,
//               barrierColor:       Colors.black54,
//               builder: (_) => BlocProvider.value(
//                 value: ctx.read<LiveRoomBloc>(),
//                 child: Center(
//                   child: _CallRequestDialog(request: callReq),
//                 ),
//               ),
//             );
//           }
//         },
//         builder: (ctx, state) {
//           return Scaffold(
//             backgroundColor: Colors.black,
//             // Keep beautiful avatar loading screen until Agora is fully joined
//             // This prevents showing half-loaded UI during scroll/connect
//             body: (state.isLoading || (!state.isHost && !state.agoraJoined))
//                 ? _ConnectingScreen(
//               avatarUrl: widget.hostThumbnailUrl
//                   ?? state.host?['avatar_url'] as String?,
//             )
//                 : _buildRoom(ctx, state),
//           );
//         },
//       ),
//     );
//   }
//
//   Widget _buildRoom(BuildContext ctx, LiveRoomState state) {
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         // ── Host reconnecting banner ──────────────────────────────────────
//         if (state.hostReconnecting && !state.isHost)
//           Positioned(
//             top: MediaQuery.of(ctx).padding.top + 8,
//             left: 0, right: 0,
//             child: Center(
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                 decoration: BoxDecoration(
//                   color: Colors.black87,
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: const Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     SizedBox(
//                       width: 14, height: 14,
//                       child: CircularProgressIndicator(
//                           strokeWidth: 2, color: Color(0xFFFFD700)),
//                     ),
//                     SizedBox(width: 8),
//                     Text('Host reconnecting...',
//                         style: TextStyle(color: Colors.white, fontSize: 12)),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//
//         // ── Video / Audio background ──────────────────────────────────────
//         if (state.roomType == RoomType.video && state.pkSession != null)
//         // PK split screen replaces normal video
//           Builder(builder: (ctx2) {
//             final pk       = state.pkSession!;
//             final inRoomA  = state.roomId == pk.roomAId;
//             final fallback = inRoomA ? pk.roomBAgoraUid : pk.roomAAgoraUid;
//             return PkVideoLayer(
//               key:               ValueKey('pk_${state.pkEngineReady}'),
//               session:           pk,
//               agora:             ctx.read<LiveRoomBloc>().agora,
//               channelId:         state.channelId ?? '',
//               opponentChannelId: state.pkOpponentChannelId,
//               opponentToken:     state.pkOpponentToken,
//               isHost:            state.isHost,
//               localUid:          int.tryParse(state.currentUserId) ?? 0,
//               opponentUid:       state.pkOpponentStreamUid
//                   ?? state.pkOpponentUid
//                   ?? fallback,
//             );
//           })
//         else if (state.roomType == RoomType.video)
//           VideoLayer(
//             agora:               ctx.read<LiveRoomBloc>().agora,
//             isHost:              state.isHost,
//             isCameraOff:         state.isCameraOff,
//             remoteHostCameraOff: state.remoteHostCameraOff,
//             agoraJoined:         state.agoraJoined,
//             remoteHostUid:       state.remoteHostUid,
//             channelId:           state.channelId,
//             // When co-host camera is off, show their own pic not host's
//             hostAvatarUrl:       state.isMeInCall && state.isCameraOff
//                 ? state.currentUserAvatar
//                 : state.host?['avatar_url'] as String?,
//             hostDisplayName:     state.isMeInCall && state.isCameraOff
//                 ? state.currentUsername
//                 : (state.host?['display_name'] as String?
//                 ?? state.host?['username']  as String?),
//           )
//         else
//           _AudioBg(
//             host:      state.host,
//             roomType:  state.roomType,
//             bgUrl:     state.currentBgUrl,
//           ),
//
//         // ── Cinematic gradient overlay (readability, non-interactive) ──────
//         const Positioned.fill(
//           child: IgnorePointer(
//             child: _CinematicOverlay(),
//           ),
//         ),
//
//         // ── PK battle bar (audio rooms only — video uses split screen) ─────
//         if (state.pkSession != null && state.roomType != RoomType.video)
//           Positioned(
//             top:   MediaQuery.of(ctx).padding.top + 56,
//             left:  0,
//             right: 0,
//             child: PkBattleBar(session: state.pkSession!),
//           ),
//
//         // ── Top bar ───────────────────────────────────────────────────────
//         Positioned(
//           top: 0, left: 0, right: 0,
//           child: _TopBar(
//             state:   state,
//             onClose: () => _showLeaveDialog(ctx, state),
//           ),
//         ),
//
//         // ── Seat request pending indicator (viewer side) ───────────────────
//         if (state.seatRequestPending)
//           Positioned(
//             top:  MediaQuery.of(ctx).padding.top + 64,
//             left: 0, right: 0,
//             child: Center(
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 16, vertical: 10),
//                 decoration: BoxDecoration(
//                   color:        Colors.black87,
//                   borderRadius: BorderRadius.circular(20),
//                   border:       Border.all(color: const Color(0xFF6C3483)),
//                 ),
//                 child: const Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     SizedBox(
//                       width: 14, height: 14,
//                       child: CircularProgressIndicator(
//                           strokeWidth: 2,
//                           color: Color(0xFFFFD700)),
//                     ),
//                     SizedBox(width: 10),
//                     Text('Waiting for host to accept…',
//                         style: TextStyle(
//                             color: Colors.white70, fontSize: 13)),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//
//         // ── Live timer (host only) — top LEFT ────────────────────────────────
//         if (state.isHost)
//           Positioned(
//             top:  MediaQuery.of(ctx).padding.top + 72,
//             left: 12,
//             child: const _LiveTimer(),
//           ),
//
//         // ── Room password pill — visible to everyone in room ─────────────────
//         if (state.isPasswordProtected && state.roomPassword != null)
//           Positioned(
//             top:   MediaQuery.of(ctx).padding.top + 72,
//             right: 12,
//             child: _PasswordPill(password: state.roomPassword!, roomTitle: state.host?['title'] as String? ?? ''),
//           ),
//
//
//         // ── Music mini-bar (host, when music playing) ─────────────────────────
//         if (state.isHost && state.currentMusicTrack != null)
//           Positioned(
//             bottom: MediaQuery.of(ctx).padding.bottom + 84,
//             left:   12,
//             right:  72,
//             child: _MusicMiniBar(
//               trackName: state.currentMusicTrack!,
//               isPlaying: state.isMusicPlaying,
//               onPause: () async {
//                 await ctx.read<LiveRoomBloc>().agora.pauseAudioMix();
//                 ctx.read<LiveRoomBloc>().setMusicState(
//                     state.currentMusicTrack, false);
//               },
//               onResume: () async {
//                 await ctx.read<LiveRoomBloc>().agora.resumeAudioMix();
//                 ctx.read<LiveRoomBloc>().setMusicState(
//                     state.currentMusicTrack, true);
//               },
//               onStop: () async {
//                 await ctx.read<LiveRoomBloc>().agora.stopAudioMix();
//                 ctx.read<LiveRoomBloc>().setMusicState(null, false);
//               },
//             ),
//           ),
//
//         // ── Audio party seat board ────────────────────────────────────────
//         if (state.roomType == RoomType.audioBoard)
//           Positioned(
//             top:   MediaQuery.of(ctx).padding.top + 94,
//             left:  0,
//             right: 0,
//             child: AudioSeatBoard(
//               seats:          state.seats,
//               currentUserId:  state.currentUserId,
//               isHost:         state.isHost,
//               host:           state.host,
//               isHostSpeaking: state.isHostSpeaking,
//               seatEmojis:     state.seatEmojis,
//               seatGiftTotals: state.seatGiftTotals,
//               roomAdminId:    state.roomAdminId,
//               onSeatTap: (i) =>
//                   ctx.read<LiveRoomBloc>().add(SeatTapEvent(i)),
//             ),
//           ),
//
//         // ── Call participants overlay (thumbnail boxes top-right) ─────────
//         // if (state.roomType == RoomType.video &&
//         //     state.callParticipants.isNotEmpty)
//         //   Positioned(
//         //     top:    MediaQuery.of(ctx).padding.top + 64,
//         //     right:  8,
//         //     bottom: 140, // leave room for controls at bottom
//         //     child: SingleChildScrollView(
//         //       child: Column(
//         //         mainAxisSize: MainAxisSize.min,
//         //         children: state.callParticipants
//         //             .where((p) => p.userId != (state.host?['id']?.toString() ?? ''))
//         //             .map((p) => Padding(
//         //           padding: const EdgeInsets.only(bottom: 8),
//         //           child: _ParticipantTile(
//         //             participant:   p,
//         //             agora:         ctx.read<LiveRoomBloc>().agora,
//         //             channelId:     state.channelId ?? '',
//         //             isHost:        state.isHost,
//         //             bloc:          ctx.read<LiveRoomBloc>(),
//         //             currentUserId: state.currentUserId,
//         //           ),
//         //         )).toList(),
//         //       ),
//         //     ),
//         //   ),
//
//         if (state.roomType == RoomType.video &&
//             state.callParticipants.isNotEmpty)
//           Positioned(
//             top:    MediaQuery.of(ctx).padding.top + 64,
//             right:  8,
//             bottom: 140,
//             child: LayoutBuilder(
//               builder: (context, c) {
//                 final hostId = state.host?['id']?.toString() ?? '';
//                 final others = state.callParticipants
//                     .where((p) => p.userId != hostId)
//                     .toList();
//                 if (others.isEmpty) return const SizedBox.shrink();
//                 const gap = 8.0;
//                 final h = ((c.maxHeight - gap * (others.length - 1)) /
//                     others.length)
//                     .clamp(60.0, 130.0);
//                 return SingleChildScrollView(
//                   child: Column(
//                     mainAxisSize: MainAxisSize.min,
//                     children: others
//                         .map((p) => Padding(
//                       padding: const EdgeInsets.only(bottom: gap),
//                       child: _ParticipantTile(
//                         height:        h,
//                         participant:   p,
//                         agora:         ctx.read<LiveRoomBloc>().agora,
//                         channelId:     state.channelId ?? '',
//                         isHost:        state.isHost,
//                         bloc:          ctx.read<LiveRoomBloc>(),
//                         currentUserId: state.currentUserId,
//                       ),
//                     ))
//                         .toList(),
//                   ),
//                 );
//               },
//             ),
//           ),
//
//         // ── PK invite overlay (floating, top-right) ──────────────────────
//         if (state.pendingPkInvite != null)
//           PkInviteOverlay(
//             pkSessionId:      state.pendingPkInvite!['pk_session_id'] as String? ?? '',
//             challengerName:   state.pendingPkInvite!['challenger_name'] as String? ?? '',
//             challengerAvatar: state.pendingPkInvite!['challenger_avatar'] as String?,
//             challengerRoomId: state.pendingPkInvite!['challenger_room_id'] as String? ?? '',
//             onDismiss: () => ctx.read<LiveRoomBloc>()
//                 .add(DismissPkInviteEvent()),
//           ),
//
//         // In-call controls (mute / camera / leave) now live in the bottom
//         // LiveControls bar — the old top _InCallBar was removed.
//
//         // ── Chat overlay (toggleable) ─────────────────────────────────────
//         if (state.chatVisible)
//           Positioned(
//             bottom: 100,
//             left:   12,
//             right:  100,
//             height: 200,
//             child:  ChatOverlay(messages: state.chatMessages),
//           ),
//
//         // ── Gift SVGA animation ───────────────────────────────────────────
//         if (state.activeGift != null)
//           GiftAnimationLayer(
//             gift:       state.activeGift!,
//             onComplete: () =>
//                 ctx.read<LiveRoomBloc>().add(GiftAnimationDoneEvent()),
//           ),
//
//         // ── Bottom controls ───────────────────────────────────────────────
//         Positioned(
//           bottom: 0, left: 0, right: 0,
//           child: LiveControls(
//             isHost:         state.isHost,
//             isMuted:        state.isMuted,
//             isCameraOff:    state.isCameraOff,
//             isVideoRoom:    state.roomType == RoomType.video,
//             onChat:         () => _openChat(ctx),
//             onGift: (state.pkSession == null || state.roomType == RoomType.audioBoard)
//                 ? () => _openGifts(ctx, state)
//                 : null,
//             onShare: () {
//               final roomId = state.roomId;
//               final title  = state.host?['display_name'] as String? ?? 'Insafe Live';
//               Share.share(
//                 '🔴 ${title} is live! Join the stream:\nhttps://insafapi.insafelive.com/live/${roomId}',
//                 subject: 'Watch $title on Insafe Live',
//               );
//             },
//             onToggleMute:   () =>
//                 ctx.read<LiveRoomBloc>().add(ToggleMuteEvent()),
//             onToggleCamera: () =>
//                 ctx.read<LiveRoomBloc>().add(ToggleCameraEvent()),
//             onSwitchCamera: () =>
//                 ctx.read<LiveRoomBloc>().add(SwitchCameraEvent()),
//             beautyEnabled:  ctx.read<LiveRoomBloc>().beauty.isEnabled,
//             onMusic: state.isHost
//                 ? () {
//               final agora = ctx.read<LiveRoomBloc>().agora;
//               showModalBottomSheet(
//                 context:            ctx,
//                 isScrollControlled: true,
//                 backgroundColor:    Colors.transparent,
//                 builder: (_) => BlocProvider.value(
//                   value: ctx.read<LiveRoomBloc>(),
//                   child: MusicPanel(
//                     isPlaying:        state.isMusicPlaying,
//                     currentTrackName: state.currentMusicTrack,
//                     onPlay: (path) async {
//                       await agora.startAudioMix(path);
//                       final name = path.split('/').last;
//                       ctx.read<LiveRoomBloc>().setMusicState(name, true);
//                     },
//                     onPause: () async {
//                       await agora.pauseAudioMix();
//                       ctx.read<LiveRoomBloc>().setMusicState(
//                           state.currentMusicTrack, false);
//                     },
//                     onResume: () async {
//                       await agora.resumeAudioMix();
//                       ctx.read<LiveRoomBloc>().setMusicState(
//                           state.currentMusicTrack, true);
//                     },
//                     onStop: () async {
//                       await agora.stopAudioMix();
//                       ctx.read<LiveRoomBloc>().setMusicState(null, false);
//                     },
//                   ),
//                 ),
//               );
//             }
//                 : null,
//             onScreenShare: (state.isHost && state.roomType == RoomType.audioBoard)
//                 ? () => PartyVideoPickerModal.show(ctx)
//                 : null,
//             isScreenSharing:  state.isScreenSharing,
//             iAmOnSeat: state.isHost ||
//                 state.seats.any((s) => s.userId == state.currentUserId),
//             isAudioBoard:    state.roomType == RoomType.audioBoard,
//             isLocallyMuted:  state.isLocallyMuted,
//             autoJoinEnabled: state.autoJoinEnabled,
//             seatCount:       state.seatCount,
//             onMuteAllAudio:  () => ctx.read<LiveRoomBloc>().add(ToggleLocalAudioMuteEvent()),
//             onMuteCoHost: state.isHost && state.roomType == RoomType.audioBoard
//                 ? () => _showMuteCoHostSheet(ctx, state)
//                 : null,
//             onAutoJoinToggle: state.isHost && state.roomType == RoomType.audioBoard
//                 ? () => ctx.read<LiveRoomBloc>().add(ToggleAutoJoinEvent())
//                 : null,
//             onIncreaseSeatCount: state.isHost && state.roomType == RoomType.audioBoard && state.seatCount < 16
//                 ? () => _showIncreaseSeatDialog(ctx, state)
//                 : null,
//             onEmoji: (state.roomType == RoomType.audioBoard &&
//                 (state.isHost ||
//                     state.seats.any((s) => s.userId == state.currentUserId)))
//                 ? () => _openEmojiPanel(ctx)
//                 : null,
//
//             onBackground: (state.isHost && (state.roomType == RoomType.audioBoard || state.roomType == RoomType.audio))
//                 ? () => showModalBottomSheet(
//               context:            ctx,
//               isScrollControlled: true,
//               backgroundColor:    Colors.transparent,
//               builder: (_) => BlocProvider.value(
//                 value: ctx.read<LiveRoomBloc>(),
//                 child: BackgroundPickerPanel(roomId: state.roomId),
//               ),
//             )
//                 : null,
//             // Show voice changer for anyone who can speak:
//             // host in any audio room, or seated participant in audio board,
//             // or call participant in video room
//             onVoiceChanger: (state.isHost ||
//                 state.isMeInCall ||
//                 state.seats.any((s) =>
//                 s.userId != null && s.userId == state.currentUserId))
//                 ? () => VoiceChangerSheet.show(
//                 ctx, ctx.read<LiveRoomBloc>().agora)
//                 : null,
//             onBeauty: ((state.isHost || state.isMeInCall) && state.roomType == RoomType.video)
//                 ? () => _openBeauty(ctx)
//                 : null,
//             onPk: (state.isHost &&
//                 state.callParticipants.isEmpty &&
//                 state.pkSession == null &&
//                 state.roomType != RoomType.audioBoard)
//                 ? () => _openPkDialog(ctx, state)
//                 : null,
//             onFollow: !state.isHost
//                 ? () => ctx.read<LiveRoomBloc>().add(FollowHostEvent())
//                 : null,
//             onToggleChat: () => ctx.read<LiveRoomBloc>().add(ToggleChatVisibilityEvent()),
//             chatVisible: state.chatVisible,
//             isFollowingHost: state.isFollowingHost,
//             onJoinCall: (state.roomType == RoomType.video &&
//                 !state.isHost && !state.isMeInCall &&
//                 !state.callRequestPending &&
//                 state.callParticipants.length < 3)
//                 ? () => _requestJoinCall(ctx)
//                 : null,
//             joinCallPending: state.callRequestPending,
//             onLeaveCall: state.isMeInCall
//                 ? () => ctx.read<LiveRoomBloc>().add(LeaveCallEvent())
//                 : null,
//             onGames: () => GamesSheet.show(
//               ctx,
//               userId: state.currentUserId,
//               roomId: state.roomId,
//             ),
//             onEnd: state.isHost ? () => _endStream(ctx) : null,
//           ),
//         ),
//
//         // ── Party video player — floats over everything ──────────────────────
//         if (state.roomType == RoomType.audioBoard &&
//             state.isScreenSharing &&
//             state.partyVideoUrl != null)
//           PartyVideoPlayer(
//             key:              ValueKey('pv_\${state.partyVideoUrl}'),
//             videoUrl:         state.partyVideoUrl!,
//             initialPosition:  state.videoPosition,
//             initiallyPlaying: state.videoIsPlaying,
//             isHost:           state.isHost,
//             offset:           state.videoBoxOffset,
//             onDrag:           (o) => ctx.read<LiveRoomBloc>()
//                 .add(UpdateVideoBoxOffsetEvent(o)),
//             onClose:          () {
//               if (state.isHost) {
//                 ctx.read<LiveRoomBloc>().add(StopPartyVideoEvent());
//               }
//             },
//           ),
//       ],
//     );
//   }
//
//   // ── Actions ───────────────────────────────────────────────────────────────
//
//   void _openEmojiPanel(BuildContext ctx) {
//     showModalBottomSheet(
//       context:         ctx,
//       backgroundColor: const Color(0xFF1A0A2E),
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => SafeArea(
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Column(mainAxisSize: MainAxisSize.min, children: [
//             Container(
//               width: 40, height: 4,
//               margin: const EdgeInsets.only(bottom: 16),
//               decoration: BoxDecoration(
//                   color: Colors.white24,
//                   borderRadius: BorderRadius.circular(2)),
//             ),
//             const Text('Send Emoji',
//                 style: TextStyle(color: Colors.white, fontSize: 15,
//                     fontWeight: FontWeight.bold)),
//             const SizedBox(height: 16),
//             Wrap(
//               spacing: 10, runSpacing: 10,
//               children: List.generate(kSeatEmojis.length, (idx) {
//                 return GestureDetector(
//                   onTap: () {
//                     ctx.read<LiveRoomBloc>().add(SendSeatEmojiEvent(idx));
//                     Navigator.pop(ctx);
//                   },
//                   child: Container(
//                     width: 52, height: 52,
//                     decoration: BoxDecoration(
//                       color: const Color(0xFF2D1B4E),
//                       borderRadius: BorderRadius.circular(12),
//                       border: Border.all(
//                           color: const Color(0xFF9B59B6).withOpacity(0.3)),
//                     ),
//                     child: Center(
//                       child: Text(kSeatEmojis[idx],
//                           style: const TextStyle(fontSize: 26)),
//                     ),
//                   ),
//                 );
//               }),
//             ),
//             const SizedBox(height: 8),
//           ]),
//         ),
//       ),
//     );
//   }
//
//   void _openPkDialog(BuildContext ctx, LiveRoomState state) {
//     showModalBottomSheet(
//       context:            ctx,
//       backgroundColor:    const Color(0xFF1A0A2E),
//       isScrollControlled: true,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (_) => BlocProvider.value(
//         value: ctx.read<LiveRoomBloc>(),
//         child: PkInviteDialog(roomId: state.roomId),
//       ),
//     );
//   }
//
//   void _requestJoinCall(BuildContext ctx) {
//     ctx.read<LiveRoomBloc>().add(RequestCallJoinEvent());
//     ScaffoldMessenger.of(ctx).showSnackBar(
//       SnackBar(
//         content: const Row(
//           children: [
//             Icon(Icons.video_call, color: Colors.white, size: 18),
//             SizedBox(width: 10),
//             Text(
//               'Request sent — waiting for host to accept',
//               style: TextStyle(color: Colors.white, fontSize: 13),
//             ),
//           ],
//         ),
//         backgroundColor: const Color(0xFF6C3483),
//         behavior:        SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(10)),
//         margin: const EdgeInsets.fromLTRB(12, 0, 12, 100),
//         duration: const Duration(seconds: 4),
//       ),
//     );
//   }
//
//   void _openBeauty(BuildContext ctx) {
//     final bloc = ctx.read<LiveRoomBloc>();
//     showModalBottomSheet(
//       context:         ctx,
//       backgroundColor: Colors.transparent,
//       isScrollControlled: true,
//       builder: (_) => BeautyPanel(
//         agora:  bloc.agora,
//         beauty: bloc.beauty,
//       ),
//     );
//   }
//
//   void _openChat(BuildContext ctx) {
//     showModalBottomSheet(
//       context:            ctx,
//       isScrollControlled: true,
//       backgroundColor:    Colors.transparent,
//       builder: (_) => _ChatInput(
//         onSend: (msg) =>
//             ctx.read<LiveRoomBloc>().add(SendChatEvent(widget.roomId, msg)),
//       ),
//     );
//   }
//
//   void _openGifts(BuildContext ctx, LiveRoomState state) {
//     try {
//       int toInt(dynamic v) =>
//           v is int ? v : (int.tryParse(v?.toString() ?? '') ?? 0);
//
//       final hostIdFromMap = toInt(state.host?['id']);
//       final hostId = hostIdFromMap != 0 ? hostIdFromMap : (state.hostUid ?? 0);
//       final isPk = state.pkSession != null;
//
//       int targetId;
//       if (state.roomType == RoomType.audioBoard) {
//         targetId = hostId;
//       } else if (state.isHost) {
//         targetId = state.remoteHostUid ?? 0;
//       } else {
//         targetId = hostId;
//       }
//
//       debugPrint('[Gift] tap: type=${state.roomType} isHost=${state.isHost} '
//           'inCall=${state.isMeInCall} hostMapId=${state.host?['id']} '
//           'hostUid=${state.hostUid} remoteHostUid=${state.remoteHostUid} '
//           'target=$targetId pk=$isPk gifts=${state.availableGifts.length}');
//
//       // Never fail silently — open the panel anyway so the user can see it.
//       showModalBottomSheet(
//         context:            ctx,
//         useRootNavigator:   true,
//         backgroundColor:    const Color(0xFF1A0A2E),
//         isScrollControlled: true,
//         shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//         ),
//         builder: (_) => BlocProvider.value(
//           value: ctx.read<LiveRoomBloc>(),
//           child: GiftPanel(
//             roomId:        widget.roomId,
//             hostUserId:    targetId,
//             pkSession:     isPk ? state.pkSession : null,
//             currentRoomId: widget.roomId,
//           ),
//         ),
//       );
//     } catch (e, st) {
//       debugPrint('[Gift] ERROR: $e\n$st');
//       ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
//         content: Text('Gift error: $e'),
//         duration: const Duration(seconds: 6),
//       ));
//     }
//   }
//
//   void _endStream(BuildContext ctx) {
//     showModalBottomSheet(
//       context: ctx,
//       backgroundColor: Colors.transparent,
//       isScrollControlled: true,
//       builder: (_) => Container(
//         padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
//         decoration: BoxDecoration(
//           // ডার্ক প্রিমিয়াম গ্লাস ব্যাকগ্রাউন্ড
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [
//               const Color(0xFF181824).withOpacity(0.95),
//               const Color(0xFF0D0D14).withOpacity(0.98),
//             ],
//           ),
//           borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
//           border: Border.all(
//             color: Colors.white.withOpacity(0.12),
//             width: 1,
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.5),
//               blurRadius: 20,
//               offset: const Offset(0, -5),
//             ),
//           ],
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             // টপ ড্র্যাগ হ্যান্ডেল
//             Container(
//               width: 40,
//               height: 4,
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(2),
//               ),
//             ),
//             const SizedBox(height: 24),
//
//             // স্টাইলিশ ওয়ার্নিং আইকন
//             Container(
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 color: const Color(0xFFFF2A54).withOpacity(0.12),
//                 border: Border.all(
//                   color: const Color(0xFFFF2A54).withOpacity(0.3),
//                   width: 1,
//                 ),
//               ),
//               child: const Icon(
//                 Icons.power_settings_new_rounded,
//                 color: Color(0xFFFF2A54),
//                 size: 32,
//               ),
//             ),
//             const SizedBox(height: 16),
//
//             // টাইটেল
//             ShaderMask(
//               blendMode: BlendMode.srcIn,
//               shaderCallback: (bounds) => const LinearGradient(
//                 colors: [Colors.white, Color(0xFFE0E0E0)],
//               ).createShader(bounds),
//               child: const Text(
//                 'End Broadcast?',
//                 style: TextStyle(
//                   fontSize: 18,
//                   fontWeight: FontWeight.w800,
//                   letterSpacing: 0.3,
//                 ),
//               ),
//             ),
//             const SizedBox(height: 8),
//
//             // সাব-টাইটেল
//             Text(
//               'Ending the stream will disconnect all viewers immediately.',
//               textAlign: TextAlign.center,
//               style: TextStyle(
//                 color: Colors.white.withOpacity(0.6),
//                 fontSize: 13,
//                 height: 1.4,
//               ),
//             ),
//             const SizedBox(height: 28),
//
//             // একশন বাটনসমূহ (ভার্টিক্যাল লেআউট)
//             Column(
//               children: [
//                 // 'End Stream' প্রধান বাটন
//                 SizedBox(
//                   width: double.infinity,
//                   height: 48,
//                   child: ElevatedButton(
//                     onPressed: () {
//                       Navigator.pop(ctx);
//                       ctx.read<LiveRoomBloc>().add(LeaveRoomEvent(widget.roomId));
//                       context.go('/home');
//                     },
//                     style: ElevatedButton.styleFrom(
//                       padding: EdgeInsets.zero,
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(24),
//                       ),
//                       elevation: 0,
//                     ),
//                     child: Ink(
//                       decoration: BoxDecoration(
//                         gradient: const LinearGradient(
//                           colors: [Color(0xFFFF2A54), Color(0xFFFF523B)],
//                         ),
//                         borderRadius: BorderRadius.circular(24),
//                         boxShadow: [
//                           BoxShadow(
//                             color: const Color(0xFFFF2A54).withOpacity(0.4),
//                             blurRadius: 10,
//                             offset: const Offset(0, 4),
//                           ),
//                         ],
//                       ),
//                       child: Container(
//                         alignment: Alignment.center,
//                         child: const Text(
//                           'End Stream Now',
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontSize: 14,
//                             fontWeight: FontWeight.w700,
//                             letterSpacing: 0.2,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 12),
//
//                 // 'Keep Streaming' বাটন
//                 SizedBox(
//                   width: double.infinity,
//                   height: 48,
//                   child: TextButton(
//                     onPressed: () => Navigator.pop(ctx),
//                     style: TextButton.styleFrom(
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(24),
//                         side: BorderSide(
//                           color: Colors.white.withOpacity(0.15),
//                           width: 1,
//                         ),
//                       ),
//                     ),
//                     child: Text(
//                       'Keep Streaming',
//                       style: TextStyle(
//                         color: Colors.white.withOpacity(0.85),
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   void _showRandomPkInviteDialog(BuildContext ctx, Map<String, dynamic> invite) {
//     final pkSessionId    = invite['pk_session_id']     as String? ?? '';
//     final challengerName = invite['challenger_name']   as String? ?? 'Unknown';
//     final challengerRoom = invite['challenger_room_id'] as String? ?? '';
//     final avatar         = invite['challenger_avatar'] as String? ?? '';
//
//     showDialog(
//       context:            ctx,
//       barrierDismissible: false,
//       builder: (_) {
//         int _secs = 10;
//         return StatefulBuilder(
//           builder: (ctx2, setState) {
//             // countdown
//             Future.delayed(const Duration(seconds: 1), () {
//               if (ctx2.mounted && _secs > 0) setState(() => _secs--);
//               if (_secs == 0 && ctx2.mounted) {
//                 Navigator.pop(ctx2);
//                 ctx.read<LiveRoomBloc>().add(StopRandomPkSearchEvent());
//               }
//             });
//             return AlertDialog(
//               backgroundColor: const Color(0xFF1A0A2E),
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(16)),
//               title: const Text('⚔️ PK Battle Invite',
//                   style: TextStyle(color: Colors.white, fontSize: 16)),
//               content: Column(mainAxisSize: MainAxisSize.min, children: [
//                 CircleAvatar(
//                   radius: 32,
//                   backgroundImage: avatar.isNotEmpty
//                       ? NetworkImage(avatar) : null,
//                   child: avatar.isEmpty
//                       ? const Icon(Icons.person, color: Colors.white)
//                       : null,
//                 ),
//                 const SizedBox(height: 12),
//                 Text(challengerName,
//                     style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold)),
//                 const SizedBox(height: 4),
//                 Text('wants to PK battle with you!',
//                     style: const TextStyle(
//                         color: Colors.white54, fontSize: 13)),
//                 const SizedBox(height: 16),
//                 // Countdown ring
//                 Container(
//                   width: 48, height: 48,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     border: Border.all(
//                       color: _secs <= 2
//                           ? const Color(0xFFE74C3C)
//                           : const Color(0xFF9B59B6),
//                       width: 3,
//                     ),
//                   ),
//                   child: Center(
//                     child: Text('$_secs',
//                         style: TextStyle(
//                           color: _secs <= 2
//                               ? const Color(0xFFE74C3C)
//                               : Colors.white,
//                           fontSize: 20,
//                           fontWeight: FontWeight.bold,
//                         )),
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 const Text('Auto-reject when timer ends',
//                     style: TextStyle(color: Colors.white24, fontSize: 10)),
//               ]),
//               actions: [
//                 TextButton(
//                   onPressed: () {
//                     Navigator.pop(ctx2);
//                     ctx.read<LiveRoomBloc>().add(RespondPkInviteEvent(
//                         pkSessionId: pkSessionId, accepted: false));
//                     ctx.read<LiveRoomBloc>().add(StopRandomPkSearchEvent());
//                   },
//                   child: const Text('Decline',
//                       style: TextStyle(color: Colors.white38)),
//                 ),
//                 ElevatedButton(
//                   onPressed: () {
//                     Navigator.pop(ctx2);
//                     // Respond via WS — reuse existing pk.response
//                     ctx.read<LiveRoomBloc>().add(RespondPkInviteEvent(
//                         pkSessionId: pkSessionId, accepted: true));
//                     ctx.read<LiveRoomBloc>().add(StopRandomPkSearchEvent());
//                   },
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFF9B59B6)),
//                   child: const Text('Accept ⚔️',
//                       style: TextStyle(color: Colors.white)),
//                 ),
//               ],
//             );
//           },
//         );
//       },
//     );
//   }
//
//   void _openYoutubeDialog(BuildContext ctx, LiveRoomState state) {
//     final ctrl = TextEditingController(text: state.partyVideoUrl ?? '');
//     showDialog(
//       context:            ctx,
//       barrierDismissible: true,
//       builder: (_) => AlertDialog(
//         backgroundColor: const Color(0xFF1A0A2E),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         title: Row(children: const [
//           Text('▶️ ', style: TextStyle(fontSize: 16)),
//           Text('Play Video for Everyone',
//               style: TextStyle(color: Colors.white, fontSize: 15)),
//         ]),
//         content: Column(mainAxisSize: MainAxisSize.min, children: [
//           TextField(
//             controller:  ctrl,
//             style: const TextStyle(color: Colors.white, fontSize: 13),
//             decoration: InputDecoration(
//               hintText:        'Paste YouTube URL...',
//               hintStyle:       const TextStyle(color: Colors.white38),
//               filled:          true,
//               fillColor:       const Color(0xFF2D1B4E),
//               border:          OutlineInputBorder(borderRadius: BorderRadius.circular(8),
//                   borderSide: BorderSide.none),
//               prefixIcon: const Icon(Icons.link, color: Colors.white38, size: 18),
//             ),
//           ),
//         ]),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx),
//             child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
//           ),
//           if (state.isScreenSharing)
//             TextButton(
//               onPressed: () {
//                 ctx.read<LiveRoomBloc>().add(ToggleScreenShareEvent());
//                 Navigator.pop(ctx);
//               },
//               child: const Text('Stop', style: TextStyle(color: Color(0xFFE74C3C))),
//             ),
//           ElevatedButton(
//             onPressed: () {
//               final url = ctrl.text.trim();
//               if (url.isEmpty) return;
//               ctx.read<LiveRoomBloc>().add(SetYoutubeUrlEvent(url));
//               if (!state.isScreenSharing) {
//                 ctx.read<LiveRoomBloc>().add(ToggleScreenShareEvent());
//               }
//               Navigator.pop(ctx);
//             },
//             style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9B59B6)),
//             child: Text(state.isScreenSharing ? 'Update' : 'Play',
//                 style: const TextStyle(color: Colors.white)),
//           ),
//         ],
//       ),
//     );
//   }
//
//   // ── Feature 2: Mute co-host sheet ───────────────────────────────────────────
//   void _showMuteCoHostSheet(BuildContext ctx, LiveRoomState state) {
//     final occupiedSeats = state.seats.where((s) =>
//     s.userId != null && s.userId != state.currentUserId).toList();
//
//     if (occupiedSeats.isEmpty) {
//       ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
//           content: Text('No co-hosts on seat right now.')));
//       return;
//     }
//
//     showModalBottomSheet(
//       context:         ctx,
//       backgroundColor: const Color(0xFF1A0A2E),
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => SafeArea(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Padding(
//               padding: EdgeInsets.all(16),
//               child: Text('Mute / Unmute Co-Host',
//                   style: TextStyle(color: Colors.white,
//                       fontSize: 16, fontWeight: FontWeight.bold)),
//             ),
//             ...occupiedSeats.map((seat) => ListTile(
//               leading: CircleAvatar(
//                 backgroundImage: seat.avatarUrl != null
//                     ? NetworkImage(seat.avatarUrl!) : null,
//                 child: seat.avatarUrl == null
//                     ? const Icon(Icons.person, color: Colors.white) : null,
//               ),
//               title: Text(seat.username ?? 'Unknown',
//                   style: const TextStyle(color: Colors.white)),
//               trailing: seat.isMuted
//                   ? ElevatedButton(
//                   onPressed: () {
//                     Navigator.pop(ctx);
//                     ctx.read<LiveRoomBloc>().add(MuteCoHostEvent(
//                         userId: seat.userId!, mute: false));
//                   },
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFF27AE60)),
//                   child: const Text('Unmute'))
//                   : ElevatedButton(
//                   onPressed: () {
//                     Navigator.pop(ctx);
//                     ctx.read<LiveRoomBloc>().add(MuteCoHostEvent(
//                         userId: seat.userId!, mute: true));
//                   },
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFFE74C3C)),
//                   child: const Text('Mute')),
//             )),
//             const SizedBox(height: 8),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // ── Feature 4: Increase seat count dialog ────────────────────────────────────
//   void _showIncreaseSeatDialog(BuildContext ctx, LiveRoomState state) {
//     final current = state.seatCount;
//     // Only fixed options: 2, 4, 8, 16 — only those greater than current
//     const allOptions = [2, 4, 8, 12];
//     final options = allOptions.where((o) => o > current).toList();
//
//     if (options.isEmpty) {
//       ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
//           content: Text('Maximum 12 seats reached.')));
//       return;
//     }
//
//     showModalBottomSheet(
//       context:         ctx,
//       backgroundColor: const Color(0xFF1A0A2E),
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => SafeArea(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Padding(
//               padding: const EdgeInsets.all(16),
//               child: Text('Increase Seats (current: $current)',
//                   style: const TextStyle(color: Colors.white,
//                       fontSize: 16, fontWeight: FontWeight.bold)),
//             ),
//             const Text('Seats can only be increased, not decreased.',
//                 style: TextStyle(color: Colors.white54, fontSize: 12)),
//             const SizedBox(height: 8),
//             ...options.map((count) => ListTile(
//               leading: const Icon(Icons.people_outline, color: Color(0xFF9B59B6)),
//               title: Text('$count seats',
//                   style: const TextStyle(color: Colors.white,
//                       fontWeight: FontWeight.w600)),
//               trailing: const Icon(Icons.arrow_forward_ios,
//                   color: Colors.white38, size: 14),
//               onTap: () {
//                 Navigator.pop(ctx);
//                 // Send single event with target count — not multiple +2 events
//                 ctx.read<LiveRoomBloc>().add(IncreaseSeatCountEvent(targetCount: count));
//               },
//             )),
//             const SizedBox(height: 8),
//           ],
//         ),
//       ),
//     );
//   }
//
//   void _showLeaveDialog(BuildContext ctx, LiveRoomState state) {
//     // Use widget.isHost — more reliable than state.isHost during back press
//     if (widget.isHost) {
//       _endStream(ctx);
//     } else {
//       ctx.read<LiveRoomBloc>().add(LeaveRoomEvent(widget.roomId));
//       context.go('/home');
//     }
//   }
// }
//
// // ── Sub-widgets ───────────────────────────────────────────────────────────────
//
// // ── Draggable Video Box ──────────────────────────────────────────────────────
//
// class _DraggableVideoBox extends StatelessWidget {
//   final Offset         offset;
//   final ValueChanged<Offset> onDrag;
//   final VoidCallback?  onClose;
//   final Widget         child;
//
//   const _DraggableVideoBox({
//     super.key,
//     required this.offset,
//     required this.onDrag,
//     required this.child,
//     this.onClose,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Positioned(
//       left: offset.dx,
//       top:  offset.dy,
//       child: GestureDetector(
//         onPanUpdate: (d) => onDrag(Offset(
//           (offset.dx + d.delta.dx).clamp(0, MediaQuery.of(context).size.width  - 200),
//           (offset.dy + d.delta.dy).clamp(0, MediaQuery.of(context).size.height - 150),
//         )),
//         child: Container(
//           width:  220,
//           height: 140,
//           decoration: BoxDecoration(
//             color:        Colors.black,
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: const Color(0xFF9B59B6), width: 1.5),
//             boxShadow: [
//               BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 12),
//             ],
//           ),
//           child: ClipRRect(
//             borderRadius: BorderRadius.circular(11),
//             child: Stack(
//               children: [
//                 child,
//                 // Drag handle bar
//                 Positioned(
//                   top: 0, left: 0, right: 0,
//                   child: Container(
//                     height: 24,
//                     color:  Colors.black.withOpacity(0.6),
//                     child: Row(children: [
//                       const SizedBox(width: 8),
//                       const Icon(Icons.drag_indicator, color: Colors.white38, size: 14),
//                       const Spacer(),
//                       if (onClose != null)
//                         GestureDetector(
//                           onTap: onClose,
//                           child: const Padding(
//                             padding: EdgeInsets.all(4),
//                             child: Icon(Icons.close, color: Colors.white70, size: 14),
//                           ),
//                         ),
//                       const SizedBox(width: 4),
//                     ]),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── YouTube WebView ───────────────────────────────────────────────────────────
//
// class _YoutubeWebView extends StatefulWidget {
//   final String url;
//   const _YoutubeWebView({required this.url});
//   @override
//   State<_YoutubeWebView> createState() => _YoutubeWebViewState();
// }
//
// class _YoutubeWebViewState extends State<_YoutubeWebView> {
//   late final WebViewController _ctrl;
//
//   String _toEmbedUrl(String raw) {
//     final uri = Uri.tryParse(raw.trim());
//     if (uri == null) return raw;
//     String? id;
//     if (uri.host.contains('youtu.be')) {
//       id = uri.pathSegments.firstOrNull;
//     } else if (uri.queryParameters.containsKey('v')) {
//       id = uri.queryParameters['v'];
//     }
//     if (id != null && id.isNotEmpty) {
//       // Use youtube-nocookie for better WebView compatibility
//       // origin param helps with embed restrictions
//       return 'https://www.youtube-nocookie.com/embed/$id'
//           '?autoplay=1&playsinline=1&controls=1&rel=0&modestbranding=1';
//     }
//     return raw;
//   }
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = WebViewController()
//       ..setJavaScriptMode(JavaScriptMode.unrestricted)
//       ..setUserAgent(
//         // Desktop user agent — YouTube embed works better with it
//         'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
//             'AppleWebKit/537.36 (KHTML, like Gecko) '
//             'Chrome/120.0.0.0 Safari/537.36',
//       )
//       ..setBackgroundColor(Colors.black)
//       ..loadRequest(Uri.parse(_toEmbedUrl(widget.url)));
//   }
//
//   @override
//   void didUpdateWidget(_YoutubeWebView oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (oldWidget.url != widget.url) {
//       _ctrl.loadRequest(Uri.parse(_toEmbedUrl(widget.url)));
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) => WebViewWidget(controller: _ctrl);
// }
//
// // ── Connecting Screen ────────────────────────────────────────────────────────
//
// class _ConnectingScreen extends StatefulWidget {
//   final String? avatarUrl;
//   const _ConnectingScreen({this.avatarUrl});
//
//   @override
//   State<_ConnectingScreen> createState() => _ConnectingScreenState();
// }
//
// class _ConnectingScreenState extends State<_ConnectingScreen>
//     with TickerProviderStateMixin {
//   late AnimationController _pulseCtrl;
//   late AnimationController _rotateCtrl;
//   late Animation<double>   _pulse1;
//   late Animation<double>   _pulse2;
//   late Animation<double>   _pulse3;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _pulseCtrl = AnimationController(
//       vsync:    this,
//       duration: const Duration(milliseconds: 2000),
//     )..repeat();
//
//     _rotateCtrl = AnimationController(
//       vsync:    this,
//       duration: const Duration(seconds: 8),
//     )..repeat();
//
//     // Staggered pulse rings
//     _pulse1 = Tween<double>(begin: 0.85, end: 1.4).animate(
//       CurvedAnimation(
//         parent: _pulseCtrl,
//         curve:  const Interval(0.0, 0.6, curve: Curves.easeOut),
//       ),
//     );
//     _pulse2 = Tween<double>(begin: 0.85, end: 1.6).animate(
//       CurvedAnimation(
//         parent: _pulseCtrl,
//         curve:  const Interval(0.15, 0.75, curve: Curves.easeOut),
//       ),
//     );
//     _pulse3 = Tween<double>(begin: 0.85, end: 1.9).animate(
//       CurvedAnimation(
//         parent: _pulseCtrl,
//         curve:  const Interval(0.3, 0.9, curve: Curves.easeOut),
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _pulseCtrl.dispose();
//     _rotateCtrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final size   = MediaQuery.of(context).size;
//     final avatar = widget.avatarUrl;
//
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         // ── Blurred background ──────────────────────────────────────────────
//         if (avatar != null)
//           Image.network(
//             avatar,
//             fit:         BoxFit.cover,
//             width:       size.width,
//             height:      size.height,
//             errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0F0A1A)),
//           )
//         else
//           Container(color: const Color(0xFF0F0A1A)),
//
//         // Dark overlay
//         Container(
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin:  Alignment.topCenter,
//               end:    Alignment.bottomCenter,
//               colors: [
//                 Colors.black.withOpacity(0.5),
//                 Colors.black.withOpacity(0.75),
//                 Colors.black.withOpacity(0.9),
//               ],
//             ),
//           ),
//         ),
//
//         // ── Blur effect ─────────────────────────────────────────────────────
//         if (avatar != null)
//           Positioned.fill(
//             child: BackdropFilter(
//               filter: ui.ImageFilter.blur(sigmaX: 25, sigmaY: 25),
//               child:  Container(color: Colors.black.withOpacity(0.3)),
//             ),
//           ),
//
//         // ── Pulsing rings + center avatar ───────────────────────────────────
//         Center(
//           child: AnimatedBuilder(
//             animation: _pulseCtrl,
//             builder:   (_, __) {
//               const baseSize = 110.0;
//               return SizedBox(
//                 width:  baseSize * 2.2,
//                 height: baseSize * 2.2,
//                 child:  Stack(
//                   alignment: Alignment.center,
//                   children: [
//                     // Outer ring 3
//                     _PulseRing(
//                       scale:   _pulse3.value,
//                       opacity: (1 - _pulse3.value / 1.9).clamp(0.0, 0.5),
//                       size:    baseSize,
//                       color:   const Color(0xFF7DE0E8),
//                     ),
//                     // Outer ring 2
//                     _PulseRing(
//                       scale:   _pulse2.value,
//                       opacity: (1 - _pulse2.value / 1.6).clamp(0.0, 0.6),
//                       size:    baseSize,
//                       color:   Colors.white,
//                     ),
//                     // Inner ring 1
//                     _PulseRing(
//                       scale:   _pulse1.value,
//                       opacity: (1 - _pulse1.value / 1.4).clamp(0.0, 0.7),
//                       size:    baseSize,
//                       color:   Colors.white,
//                     ),
//
//                     // ── Rotating gradient border ───────────────────────────
//                     AnimatedBuilder(
//                       animation: _rotateCtrl,
//                       builder:   (_, child) => Transform.rotate(
//                         angle: _rotateCtrl.value * 2 * 3.14159,
//                         child: child,
//                       ),
//                       child: Container(
//                         width:     baseSize + 8,
//                         height:    baseSize + 8,
//                         decoration: const BoxDecoration(
//                           shape:    BoxShape.circle,
//                           gradient: SweepGradient(
//                             colors: [
//                               Color(0xFF7DE0E8),
//                               Colors.white,
//                               Color(0xFF7DE0E8),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//
//                     // ── Center avatar ──────────────────────────────────────
//                     Container(
//                       width:      baseSize,
//                       height:     baseSize,
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         color: const Color(0xFF1A1A22),
//                         boxShadow: [
//                           BoxShadow(
//                             color:      const Color(0xFF7DE0E8).withOpacity(0.45),
//                             blurRadius: 24,
//                             spreadRadius: 4,
//                           ),
//                         ],
//                       ),
//                       child: ClipOval(
//                         child: avatar != null
//                             ? Image.network(
//                           avatar,
//                           fit:          BoxFit.cover,
//                           errorBuilder: (_, __, ___) =>
//                           const Icon(Icons.person,
//                               color: Colors.white54, size: 48),
//                         )
//                             : const Icon(Icons.person,
//                             color: Colors.white54, size: 48),
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             },
//           ),
//         ),
//
//         // ── Connecting label ────────────────────────────────────────────────
//         Positioned(
//           bottom: MediaQuery.of(context).size.height * 0.30,
//           left: 0, right: 0,
//           child: Column(
//             children: [
//               const Text(
//                 'Connecting to live room…',
//                 style: TextStyle(
//                   color:      Colors.white,
//                   fontSize:   14,
//                   fontWeight: FontWeight.w600,
//                   letterSpacing: 0.2,
//                 ),
//               ),
//               const SizedBox(height: 14),
//               SizedBox(
//                 width: 24, height: 24,
//                 child: CircularProgressIndicator(
//                   strokeWidth: 2.2,
//                   valueColor: AlwaysStoppedAnimation<Color>(
//                       const Color(0xFF7DE0E8).withOpacity(0.85)),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// class _PulseRing extends StatelessWidget {
//   final double scale;
//   final double opacity;
//   final double size;
//   final Color  color;
//
//   const _PulseRing({
//     required this.scale,
//     required this.opacity,
//     required this.size,
//     required this.color,
//   });
//
//   @override
//   Widget build(BuildContext context) => Transform.scale(
//     scale: scale,
//     child: Container(
//       width:  size,
//       height: size,
//       decoration: BoxDecoration(
//         shape:  BoxShape.circle,
//         border: Border.all(
//           color: color.withOpacity(opacity),
//           width: 2.5,
//         ),
//       ),
//     ),
//   );
// }
//
// class _AudioBg extends StatelessWidget {
//   final Map<String, dynamic>? host;
//   final RoomType              roomType;
//   final String?               bgUrl;
//   const _AudioBg({
//     required this.host,
//     required this.roomType,
//     this.bgUrl,
//   });
//
//   @override
//   Widget build(BuildContext context) => Stack(
//     fit: StackFit.expand,
//     children: [
//       if (bgUrl != null)
//         Container(
//           decoration: BoxDecoration(
//             image: DecorationImage(
//               image: CachedNetworkImageProvider(bgUrl!),
//               fit:   BoxFit.cover,
//             ),
//           ),
//         )
//       else
//         const _DefaultAudioBackground(),
//       if (roomType == RoomType.audio)
//         _AudioHostBanner(host: host),
//     ],
//   );
// }
//
// // ── Default Audio/Audio-Board Background ────────────────────────────────────
// // Shown whenever the host hasn't picked a custom background. Deep gradient +
// // soft glows + gently twinkling stars — no network image needed.
//
// class _DefaultAudioBackground extends StatefulWidget {
//   const _DefaultAudioBackground();
//
//   @override
//   State<_DefaultAudioBackground> createState() => _DefaultAudioBackgroundState();
// }
//
// class _DefaultAudioBackgroundState extends State<_DefaultAudioBackground>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _ctrl;
//   late final List<_Star> _stars;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync:    this,
//       duration: const Duration(seconds: 8),
//     )..repeat();
//     _stars = List.generate(50, (i) => _Star.random(i));
//   }
//
//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         // Base image — the temple/storm artwork, with a gradient fallback
//         // in case the asset hasn't been added to pubspec.yaml yet
//         Positioned.fill(
//           child: Image.asset(
//             'assets/images/default_room_bg.png',
//             fit: BoxFit.cover,
//             errorBuilder: (_, __, ___) => Container(
//               decoration: const BoxDecoration(
//                 gradient: LinearGradient(
//                   begin:  Alignment.topCenter,
//                   end:    Alignment.bottomCenter,
//                   colors: [
//                     Color(0xFF241454),
//                     Color(0xFF1B0F3A),
//                     Color(0xFF0A0715),
//                   ],
//                   stops: [0.0, 0.5, 1.0],
//                 ),
//               ),
//             ),
//           ),
//         ),
//
//         // Pulsing cyan glow — top center, echoes the artwork's lightning
//         Positioned(
//           top: -100, left: 0, right: 0,
//           child: AnimatedBuilder(
//             animation: _ctrl,
//             builder: (_, __) {
//               final pulse = 0.55 + 0.20 *
//                   (0.5 + 0.5 * math.sin(_ctrl.value * 2 * math.pi));
//               return Center(
//                 child: Container(
//                   width:  340,
//                   height: 340,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     gradient: RadialGradient(
//                       colors: [
//                         const Color(0xFF6EC6FF).withOpacity(pulse * 0.30),
//                         const Color(0xFF6EC6FF).withOpacity(0.0),
//                       ],
//                     ),
//                   ),
//                 ),
//               );
//             },
//           ),
//         ),
//
//         // Warm golden glow — lower right, for depth and contrast
//         Positioned(
//           bottom: -70, right: -50,
//           child: Container(
//             width:  260,
//             height: 260,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               gradient: RadialGradient(
//                 colors: [
//                   const Color(0xFFFFC978).withOpacity(0.14),
//                   const Color(0xFFFFC978).withOpacity(0.0),
//                 ],
//               ),
//             ),
//           ),
//         ),
//
//         // Cool teal glow — lower left, mirrors the golden glow
//         Positioned(
//           bottom: -60, left: -60,
//           child: Container(
//             width:  220,
//             height: 220,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               gradient: RadialGradient(
//                 colors: [
//                   const Color(0xFF6CE0FF).withOpacity(0.10),
//                   const Color(0xFF6CE0FF).withOpacity(0.0),
//                 ],
//               ),
//             ),
//           ),
//         ),
//
//         // Gently twinkling stars
//         AnimatedBuilder(
//           animation: _ctrl,
//           builder: (_, __) => CustomPaint(
//             painter: _StarfieldPainter(stars: _stars, t: _ctrl.value),
//             size: Size.infinite,
//           ),
//         ),
//
//         // Slow-drifting mist/clouds — subtle atmospheric movement
//         const _CloudLayer(),
//       ],
//     );
//   }
// }
//
// class _Star {
//   final double dx, dy, radius, phase, speed;
//   const _Star(this.dx, this.dy, this.radius, this.phase, this.speed);
//
//   factory _Star.random(int seed) {
//     final rnd = math.Random(seed * 97 + 13);
//     return _Star(
//       rnd.nextDouble(),
//       rnd.nextDouble() * 0.8, // keep most stars in the upper 4/5 of the screen
//       0.6 + rnd.nextDouble() * 1.6,
//       rnd.nextDouble() * 2 * math.pi,
//       0.5 + rnd.nextDouble() * 1.2,
//     );
//   }
// }
//
// class _StarfieldPainter extends CustomPainter {
//   final List<_Star> stars;
//   final double       t;
//   const _StarfieldPainter({required this.stars, required this.t});
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint();
//     for (final s in stars) {
//       final twinkle = 0.35 + 0.65 *
//           (0.5 + 0.5 * math.sin((t * 2 * math.pi * s.speed) + s.phase));
//       paint.color = Colors.white.withOpacity(twinkle.clamp(0.15, 1.0) * 0.85);
//       canvas.drawCircle(
//         Offset(s.dx * size.width, s.dy * size.height),
//         s.radius,
//         paint,
//       );
//     }
//   }
//
//   @override
//   bool shouldRepaint(covariant _StarfieldPainter old) => old.t != t;
// }
//
// // ── Drifting Cloud / Mist Layer ──────────────────────────────────────────────
// // A handful of soft, blurred puffs that slowly drift sideways and loop —
// // gives the background subtle atmospheric movement, like slow-moving night mist.
//
// class _CloudLayer extends StatefulWidget {
//   const _CloudLayer();
//
//   @override
//   State<_CloudLayer> createState() => _CloudLayerState();
// }
//
// class _CloudLayerState extends State<_CloudLayer>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _ctrl;
//   late final List<_CloudPuff> _puffs;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync:    this,
//       duration: const Duration(seconds: 40),
//     )..repeat();
//     _puffs = List.generate(6, (i) => _CloudPuff.random(i));
//   }
//
//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: _ctrl,
//       builder: (_, __) => CustomPaint(
//         painter: _CloudPainter(puffs: _puffs, t: _ctrl.value),
//         size:    Size.infinite,
//       ),
//     );
//   }
// }
//
// class _CloudPuff {
//   final double y, width, height, speed, startX, opacity;
//   const _CloudPuff(
//       this.y, this.width, this.height, this.speed, this.startX, this.opacity,
//       );
//
//   factory _CloudPuff.random(int seed) {
//     final rnd = math.Random(seed * 53 + 7);
//     return _CloudPuff(
//       0.04 + rnd.nextDouble() * 0.30, // stay mostly in the upper third — like sky mist
//       0.55 + rnd.nextDouble() * 0.55, // width, relative to screen width
//       0.09 + rnd.nextDouble() * 0.07, // height, relative to screen height
//       0.35 + rnd.nextDouble() * 0.7,  // drift speed multiplier
//       rnd.nextDouble(),               // random starting x position (0..1)
//       0.05 + rnd.nextDouble() * 0.06, // kept low so it stays subtle
//     );
//   }
// }
//
// class _CloudPainter extends CustomPainter {
//   final List<_CloudPuff> puffs;
//   final double           t;
//   const _CloudPainter({required this.puffs, required this.t});
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     for (final p in puffs) {
//       final cloudW = p.width * size.width;
//       final cloudH = p.height * size.height;
//
//       // Drift left → right, wrapping back around once fully off-screen.
//       final travel = size.width + cloudW;
//       final x = ((p.startX * travel) + t * p.speed * travel) % travel - cloudW / 2;
//       final y = p.y * size.height;
//
//       final paint = Paint()
//         ..color      = Colors.white.withOpacity(p.opacity)
//         ..maskFilter = MaskFilter.blur(BlurStyle.normal, cloudH * 0.6);
//
//       canvas.drawOval(
//         Rect.fromCenter(center: Offset(x, y), width: cloudW, height: cloudH),
//         paint,
//       );
//     }
//   }
//
//   @override
//   bool shouldRepaint(covariant _CloudPainter old) => old.t != t;
// }
//
// class _AudioHostBanner extends StatelessWidget {
//   final Map<String, dynamic>? host;
//   const _AudioHostBanner({required this.host});
//
//   @override
//   Widget build(BuildContext context) => Center(
//     child: Column(
//       mainAxisAlignment: MainAxisAlignment.center,
//       children: [
//         Container(
//           width:  100,
//           height: 100,
//           decoration: BoxDecoration(
//             shape:  BoxShape.circle,
//             color:  const Color(0xFF2D1B4E),
//             border: Border.all(
//                 color: const Color(0xFFFFD700), width: 3),
//             image: host?['avatar_url'] != null
//                 ? DecorationImage(
//               image: NetworkImage(host!['avatar_url'] as String),
//               fit:   BoxFit.cover,
//             )
//                 : null,
//           ),
//           child: host?['avatar_url'] == null
//               ? const Icon(Icons.mic,
//               color: Color(0xFFFFD700), size: 44)
//               : null,
//         ),
//         const SizedBox(height: 14),
//         Text(
//           host?['username'] as String? ?? 'Host',
//           style: const TextStyle(
//             color:      Colors.white,
//             fontSize:   18,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         const SizedBox(height: 4),
//         const Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.mic, color: Color(0xFF27AE60), size: 14),
//             SizedBox(width: 4),
//             Text('Audio Live',
//                 style: TextStyle(color: Colors.white54, fontSize: 12)),
//           ],
//         ),
//       ],
//     ),
//   );
// }
//
// String _fmtCount(int n) {
//   if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
//   if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
//   return '$n';
// }
//
// class _TopBar extends StatelessWidget {
//   final LiveRoomState state;
//   final VoidCallback  onClose;
//   const _TopBar({required this.state, required this.onClose});
//
//   // ── Top gifters modal ────────────────────────────────────────────────────────
//   void _showTopGifters(BuildContext context, String roomId) {
//     final hostId = state.host?['id']?.toString() ?? '';
//     if (hostId.isEmpty) return;
//
//     showModalBottomSheet(
//       context:            context,
//       backgroundColor:    const Color(0xFF13131A),
//       isScrollControlled: true,
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => _GiftersPanel(hostId: hostId),
//     );
//   }
//
//   String _fmtNum(int n) {
//     if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
//     if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
//     return '$n';
//   }
//
//   void _showViewers(BuildContext context, LiveRoomState state) {
//     showModalBottomSheet(
//       context:            context,
//       isScrollControlled: true,
//       backgroundColor:    Colors.transparent,
//       useSafeArea:        true,
//       builder: (_) => BlocProvider.value(
//         value: context.read<LiveRoomBloc>(),
//         child: _ViewersSheet(
//           currentUserId: state.currentUserId,
//           roomId:        state.roomId,
//           isHost:        state.isHost,
//         ),
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final title = state.host?['display_name'] as String?
//         ?? state.host?['username'] as String? ?? '';
//
//     return Padding(
//       padding: EdgeInsets.fromLTRB(
//           12, MediaQuery.of(context).padding.top + 8, 12, 0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Floating glass host capsule
//           Expanded(
//             child: GestureDetector(
//               onTap: () => _showViewers(context, state),
//               child: Container(
//                 padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
//                 decoration: BoxDecoration(
//                   color:        Colors.black.withOpacity(0.42),
//                   borderRadius: BorderRadius.circular(28),
//                   border: Border.all(color: Colors.white.withOpacity(0.10)),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Stack(
//                       clipBehavior: Clip.none,
//                       children: [
//                         FramedAvatar(
//                           avatarUrl: state.host?['avatar_url'] as String?,
//                           frameUrl:  state.host?['frame_url']  as String?
//                               ?? state.hostFrameUrl,
//                           size:      36,
//                         ),
//                         if (state.isPasswordProtected)
//                           Positioned(
//                             right: -2, bottom: -2,
//                             child: Container(
//                               padding: const EdgeInsets.all(2.5),
//                               decoration: const BoxDecoration(
//                                 color: Color(0xFF13131A),
//                                 shape: BoxShape.circle,
//                               ),
//                               child: const Icon(Icons.lock_rounded,
//                                   color: Color(0xFF7DE0E8), size: 10),
//                             ),
//                           ),
//                       ],
//                     ),
//                     const SizedBox(width: 9),
//                     Flexible(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           // Text(
//                           //   title,
//                           //   style: const TextStyle(
//                           //     color:      Colors.white,
//                           //     fontSize:   13,
//                           //     fontWeight: FontWeight.w700,
//                           //   ),
//                           //   overflow: TextOverflow.ellipsis,
//                           // ),
//                           ShaderMask(
//                             blendMode: BlendMode.srcIn,
//                             shaderCallback: (bounds) => const LinearGradient(
//                               begin: Alignment.topLeft,
//                               end: Alignment.bottomRight,
//                               colors: [
//                                 Colors.white,
//                                 Color(0xFFE0E0E0), // প্রিমিয়াম সিলভার শেড
//                               ],
//                             ).createShader(bounds),
//                             child: Text(
//                               title,
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.w800,
//                                 letterSpacing: 0.3,
//                                 shadows: [
//                                   Shadow(
//                                     color: Colors.black.withOpacity(0.6),
//                                     offset: const Offset(0, 1),
//                                     blurRadius: 4,
//                                   ),
//                                 ],
//                               ),
//                               overflow: TextOverflow.ellipsis,
//                               maxLines: 1,
//                             ),
//                           ),
//                           const SizedBox(height: 3),
//                           Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Container(
//                                 padding: const EdgeInsets.symmetric(
//                                     horizontal: 6, vertical: 1.5),
//                                 decoration: BoxDecoration(
//                                   color: const Color(0xFFFF4D5E),
//                                   borderRadius: BorderRadius.circular(4),
//                                 ),
//                                 child: const Text('LIVE',
//                                     style: TextStyle(
//                                       color:      Colors.white,
//                                       fontSize:   10,
//                                       fontWeight: FontWeight.w800,
//                                       letterSpacing: 0.4,
//                                     )),
//                               ),
//                               const SizedBox(width: 6),
//                               Icon(Icons.remove_red_eye_outlined,
//                                   color: Colors.white.withOpacity(0.5), size: 18),
//                               const SizedBox(width: 2),
//                               Text(
//                                 _fmtNum(state.viewerCount),
//                                 style: TextStyle(
//                                   color:    Colors.white.withOpacity(0.75),
//                                   fontSize: 10.5,
//                                   fontWeight: FontWeight.w600,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//
//           const SizedBox(width: 8),
//
//           // Diamond balance — tap to see top gifters
//           GestureDetector(
//             onTap: () => _showTopGifters(context, state.roomId),
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
//               decoration: BoxDecoration(
//                 color:        Colors.black.withOpacity(0.42),
//                 borderRadius: BorderRadius.circular(20),
//                 border: Border.all(color: Colors.white.withOpacity(0.10)),
//               ),
//               child: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   const Text('💎', style: TextStyle(fontSize: 16)),
//                   const SizedBox(width: 4),
//                   Text(
//                     _fmtCount(state.hostDiamondBalance),
//                     style: const TextStyle(
//                       color:      Color(0xFF7DE0E8),
//                       fontSize:   14,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//
//           const SizedBox(width: 8),
//
//           // Close
//           GestureDetector(
//             onTap: onClose,
//             child: Container(
//               width: 36,
//               height: 36,
//               alignment: Alignment.center,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 // আবছা ও স্মুথ ব্যাকগ্রাউন্ড গ্র্যাডিয়েন্ট
//                 gradient: LinearGradient(
//                   begin: Alignment.topLeft,
//                   end: Alignment.bottomRight,
//                   colors: [
//                     Colors.white.withOpacity(0.25),
//                     Colors.white.withOpacity(0.05),
//                   ],
//                 ),
//                 // সূক্ষ্ম শ্যাডো যা বাটনটিকে স্ক্রিন থেকে আলাদা করে দেখাবে
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.red.withOpacity(0.25),
//                     blurRadius: 8,
//                     offset: const Offset(0, 2),
//                   ),
//                 ],
//                 // গ্লাসি বর্ডার
//                 border: Border.all(
//                   color: Colors.white.withOpacity(0.25),
//                   width: 1.2,
//                 ),
//               ),
//               child: const Icon(
//                 Icons.close_rounded,
//                 color: Colors.white,
//                 size: 16,
//               ),
//             ),
//           )
//           // GestureDetector(
//           //   onTap: onClose,
//           //   child: Container(
//           //     width: 34, height: 34,
//           //     alignment: Alignment.center,
//           //     decoration: BoxDecoration(
//           //       color:  Colors.black.withOpacity(0.42),
//           //       shape:  BoxShape.circle,
//           //       border: Border.all(color: Colors.white.withOpacity(0.10)),
//           //     ),
//           //     child: const Icon(Icons.close_rounded,
//           //         color: Colors.white70, size: 17),
//           //   ),
//           // ),
//         ],
//       ),
//     );
//   }
// }
//
// class _CinematicOverlay extends StatelessWidget {
//   const _CinematicOverlay();
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Container(
//           height: 130,
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin:  Alignment.topCenter,
//               end:    Alignment.bottomCenter,
//               colors: [
//                 Colors.black.withOpacity(0.55),
//                 Colors.transparent,
//               ],
//             ),
//           ),
//         ),
//         const Spacer(),
//         Container(
//           height: 220,
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin:  Alignment.bottomCenter,
//               end:    Alignment.topCenter,
//               colors: [
//                 Colors.black.withOpacity(0.75),
//                 Colors.transparent,
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// class _Pill extends StatelessWidget {
//   final Widget child;
//   const _Pill({required this.child});
//   @override
//   Widget build(BuildContext context) => Container(
//     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//     decoration: BoxDecoration(
//       color:        Colors.black.withOpacity(0.42),
//       borderRadius: BorderRadius.circular(12),
//       border: Border.all(color: Colors.white.withOpacity(0.10)),
//     ),
//     child: child,
//   );
// }
//
// class _ChatInput extends StatefulWidget {
//   final ValueChanged<String> onSend;
//   const _ChatInput({required this.onSend});
//   @override
//   State<_ChatInput> createState() => _ChatInputState();
// }
//
// class _ChatInputState extends State<_ChatInput> {
//   final _ctrl = TextEditingController();
//   @override
//   void dispose() { _ctrl.dispose(); super.dispose(); }
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: EdgeInsets.only(
//           bottom: MediaQuery.of(context).viewInsets.bottom),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//         color:   const Color(0xFF1A0A2E),
//         child: Row(
//           children: [
//             Expanded(
//               child: TextField(
//                 controller: _ctrl,
//                 autofocus:  true,
//                 style:      const TextStyle(color: Colors.white),
//                 decoration: InputDecoration(
//                   hintText:  'Say something…',
//                   hintStyle: const TextStyle(color: Colors.white38),
//                   filled:    true,
//                   fillColor: Colors.white10,
//                   border:    OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(24),
//                     borderSide:   BorderSide.none,
//                   ),
//                   contentPadding: const EdgeInsets.symmetric(
//                       horizontal: 16, vertical: 10),
//                 ),
//               ),
//             ),
//             const SizedBox(width: 8),
//             GestureDetector(
//               onTap: () {
//                 if (_ctrl.text.trim().isNotEmpty) {
//                   widget.onSend(_ctrl.text.trim());
//                   Navigator.pop(context);
//                 }
//               },
//               child: Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: const BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: Color(0xFFFFD700),
//                 ),
//                 child: const Icon(Icons.send,
//                     color: Colors.black, size: 20),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ── Call participant thumbnail tile ──────────────────────────────────────────
//
// class _ParticipantTile extends StatelessWidget {
//   final CallParticipant participant;
//   final double          height;
//   final AgoraService    agora;
//   final String          channelId;
//   final bool            isHost;
//   final LiveRoomBloc    bloc;
//   final String          currentUserId;
//
//   const _ParticipantTile({
//     required this.participant,
//     this.height = 130,
//     required this.agora,
//     required this.channelId,
//     required this.isHost,
//     required this.bloc,
//     required this.currentUserId,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width:  90,
//       height: height,
//       decoration: BoxDecoration(
//         color:        const Color(0xFF1A0A2E),
//         borderRadius: BorderRadius.circular(10),
//         border:       Border.all(color: const Color(0xFFFFD700), width: 1.5),
//         boxShadow: [
//           BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 8),
//         ],
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(9),
//         child: Stack(
//           fit: StackFit.expand,
//           children: [
//             // Remote video or avatar fallback
//             if (!participant.isCameraOff && agora.isInitialized)
//             // Show local preview for self, remote view for others
//               participant.userId == currentUserId
//                   ? agora.localVideoView()
//                   : agora.remoteVideoView(participant.uid, channelId)
//             else
//               Container(
//                 color: const Color(0xFF2D1B4E),
//                 child: Center(
//                   child: CircleAvatar(
//                     radius: 22,
//                     backgroundImage: participant.avatarUrl != null
//                         ? NetworkImage(participant.avatarUrl!)
//                         : null,
//                     backgroundColor: const Color(0xFF6C3483),
//                     child: participant.avatarUrl == null
//                         ? Text(
//                       participant.username.isNotEmpty
//                           ? participant.username[0].toUpperCase()
//                           : '?',
//                       style: const TextStyle(
//                           color: Colors.white, fontSize: 16),
//                     )
//                         : null,
//                   ),
//                 ),
//               ),
//
//             // Camera off overlay
//             if (participant.isCameraOff)
//               Container(
//                 color: Colors.black54,
//                 child: const Center(
//                   child: Icon(Icons.videocam_off,
//                       color: Colors.white38, size: 18),
//                 ),
//               ),
//
//             // Name bar at bottom
//             Positioned(
//               bottom: 0, left: 0, right: 0,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 6, vertical: 4),
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     begin:  Alignment.topCenter,
//                     end:    Alignment.bottomCenter,
//                     colors: [
//                       Colors.transparent,
//                       Colors.black.withOpacity(0.8),
//                     ],
//                   ),
//                 ),
//                 child: Row(
//                   children: [
//                     Expanded(
//                       child: Text(
//                         participant.username,
//                         style: const TextStyle(
//                           color: Colors.white, fontSize: 9,
//                           fontWeight: FontWeight.bold,
//                         ),
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                     ),
//                     if (participant.isMuted)
//                       const Icon(Icons.mic_off,
//                           color: Color(0xFFE74C3C), size: 10),
//                   ],
//                 ),
//               ),
//             ),
//
//             // Host kick button
//             if (isHost)
//               Positioned(
//                 top: 4, right: 4,
//                 child: GestureDetector(
//                   onTap: () =>
//                       bloc.add(KickFromCallEvent(participant.userId)),
//                   child: Container(
//                     padding: const EdgeInsets.all(3),
//                     decoration: BoxDecoration(
//                       color:  Colors.black54,
//                       shape:  BoxShape.circle,
//                     ),
//                     child: const Icon(Icons.close,
//                         color: Colors.white70, size: 11),
//                   ),
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ── Call request dialog (shown to host) ──────────────────────────────────────
//
// class _CallRequestDialog extends StatelessWidget {
//   final CallRequest request;
//   const _CallRequestDialog({required this.request});
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin:  const EdgeInsets.symmetric(horizontal: 24),
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color:        const Color(0xFF1A0A2E),
//         borderRadius: BorderRadius.circular(20),
//         border:       Border.all(color: const Color(0xFF6C3483)),
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           const Text('📹 Call Join Request',
//               style: TextStyle(
//                 color:      Colors.white,
//                 fontSize:   16,
//                 fontWeight: FontWeight.bold,
//               )),
//           const SizedBox(height: 16),
//           CircleAvatar(
//             radius: 28,
//             backgroundImage: request.avatarUrl != null
//                 ? NetworkImage(request.avatarUrl!)
//                 : null,
//             backgroundColor: const Color(0xFF2D1B4E),
//             child: request.avatarUrl == null
//                 ? Text(
//               request.username.isNotEmpty
//                   ? request.username[0].toUpperCase()
//                   : '?',
//               style: const TextStyle(
//                   color: Colors.white, fontSize: 20),
//             )
//                 : null,
//           ),
//           const SizedBox(height: 10),
//           Text(request.username,
//               style: const TextStyle(
//                   color: Colors.white,
//                   fontSize: 15,
//                   fontWeight: FontWeight.bold)),
//           const SizedBox(height: 4),
//           const Text('wants to join your video call',
//               style: TextStyle(color: Colors.white54, fontSize: 13)),
//           const SizedBox(height: 20),
//           Row(
//             children: [
//               Expanded(
//                 child: OutlinedButton(
//                   onPressed: () {
//                     context.read<LiveRoomBloc>().add(
//                       RespondCallRequestEvent(
//                         userId:   request.userId,
//                         accepted: false,
//                       ),
//                     );
//                     Navigator.pop(context);
//                   },
//                   style: OutlinedButton.styleFrom(
//                     side:            const BorderSide(color: Colors.white24),
//                     foregroundColor: Colors.white54,
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(10)),
//                   ),
//                   child: const Text('Decline'),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: ElevatedButton(
//                   onPressed: () {
//                     context.read<LiveRoomBloc>().add(
//                       RespondCallRequestEvent(
//                         userId:   request.userId,
//                         accepted: true,
//                       ),
//                     );
//                     Navigator.pop(context);
//                   },
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFF27AE60),
//                       shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(10))),
//                   child: const Text('Accept'),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ── In-call control bar for co-broadcaster ────────────────────────────────────
//
// class _InCallBar extends StatelessWidget {
//   final bool         isMuted;
//   final bool         isCameraOff;
//   final LiveRoomBloc bloc;
//
//   const _InCallBar({
//     required this.isMuted,
//     required this.isCameraOff,
//     required this.bloc,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Center(
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//         decoration: BoxDecoration(
//           color:        Colors.black.withOpacity(0.7),
//           borderRadius: BorderRadius.circular(30),
//           border:       Border.all(color: const Color(0xFFFFD700)),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             _CallCtrlBtn(
//               icon:  isMuted ? Icons.mic_off : Icons.mic_none,
//               color: isMuted ? const Color(0xFFE74C3C) : Colors.white,
//               onTap: () => bloc.add(CallToggleMuteEvent()),
//             ),
//             const SizedBox(width: 12),
//             _CallCtrlBtn(
//               icon:  isCameraOff ? Icons.videocam_off : Icons.videocam_outlined,
//               color: isCameraOff ? const Color(0xFFE74C3C) : Colors.white,
//               onTap: () => bloc.add(CallToggleCameraEvent()),
//             ),
//             const SizedBox(width: 12),
//             _CallCtrlBtn(
//               icon:  Icons.call_end,
//               color: const Color(0xFFE74C3C),
//               label: 'Leave',
//               onTap: () => bloc.add(LeaveCallEvent()),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _CallCtrlBtn extends StatelessWidget {
//   final IconData     icon;
//   final Color        color;
//   final String?      label;
//   final VoidCallback onTap;
//   const _CallCtrlBtn({
//     required this.icon,
//     required this.color,
//     required this.onTap,
//     this.label,
//   });
//
//   @override
//   Widget build(BuildContext context) => GestureDetector(
//     onTap: onTap,
//     child: Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width:  40,
//           height: 40,
//           decoration: BoxDecoration(
//             color:  color.withOpacity(0.15),
//             shape:  BoxShape.circle,
//             border: Border.all(color: color.withOpacity(0.5)),
//           ),
//           child: Icon(icon, color: color, size: 20),
//         ),
//         if (label != null) ...[
//           const SizedBox(height: 2),
//           Text(label!,
//               style: TextStyle(color: color, fontSize: 9)),
//         ],
//       ],
//     ),
//   );
// }
//
// // ── Viewers Sheet ─────────────────────────────────────────────────────────────
//
// class _ViewersSheet extends StatefulWidget {
//   final String currentUserId;
//   final String roomId;
//   final bool   isHost;
//
//   const _ViewersSheet({
//     required this.currentUserId,
//     required this.roomId,
//     this.isHost = false,
//   });
//
//   @override
//   State<_ViewersSheet> createState() => _ViewersSheetState();
// }
//
// class _ViewersSheetState extends State<_ViewersSheet> {
//   final _roomApi = getIt<RoomApi>();
//
//   List<Map<String, dynamic>> _viewers    = [];
//   bool                       _loading    = true;
//   final Map<String, bool>    _followState  = {};
//   final Set<String>          _loadingUsers = {};
//
//   @override
//   void initState() {
//     super.initState();
//     _loadViewers();
//   }
//
//   Future<void> _loadViewers() async {
//     setState(() => _loading = true);
//     try {
//       final list = await _roomApi.getRoomViewers(widget.roomId);
//       setState(() {
//         _viewers = list;
//         for (final v in list) {
//           final id = v['user_id']?.toString() ?? v['id']?.toString() ?? '';
//           _followState[id] = v['is_following'] as bool? ?? false;
//         }
//         _loading = false;
//       });
//     } catch (_) {
//       setState(() => _loading = false);
//     }
//   }
//
//   Future<void> _toggleFollow(String userId, bool isFollowing) async {
//     setState(() {
//       _loadingUsers.add(userId);
//       _followState[userId] = !isFollowing;
//     });
//     try {
//       final api = getIt<AuthApi>();
//       if (isFollowing) {
//         await api.unfollowUser(userId);
//       } else {
//         await api.followUser(userId);
//       }
//     } catch (_) {
//       setState(() => _followState[userId] = isFollowing);
//     }
//     setState(() => _loadingUsers.remove(userId));
//   }
//
//   int _displayId(dynamic id) {
//     final n = int.tryParse(id.toString()) ?? 0;
//     return 845200 + n;
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       height: MediaQuery.of(context).size.height * 0.6,
//       decoration: const BoxDecoration(
//         color:        Color(0xFF1A0A2E),
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       child: Column(
//         children: [
//           // Handle
//           Container(
//             width:  40, height: 4,
//             margin: const EdgeInsets.symmetric(vertical: 12),
//             decoration: BoxDecoration(
//                 color: Colors.white24, borderRadius: BorderRadius.circular(2)),
//           ),
//
//           // Title
//           Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               const Icon(Icons.remove_red_eye_outlined,
//                   color: Color(0xFFFFD700), size: 16),
//               const SizedBox(width: 6),
//               Text(
//                 _loading ? 'Viewers' : '${_viewers.length} Watching',
//                 style: const TextStyle(
//                     color: Colors.white, fontSize: 16,
//                     fontWeight: FontWeight.bold),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           const Divider(color: Colors.white12),
//
//           // List
//           Expanded(
//             child: _viewers.isEmpty
//                 ? const Center(
//                 child: Text('No viewers yet',
//                     style: TextStyle(color: Colors.white38)))
//                 : ListView.separated(
//               padding:     const EdgeInsets.symmetric(
//                   horizontal: 12, vertical: 4),
//               itemCount:   _viewers.length,
//               separatorBuilder: (_, __) =>
//               const Divider(color: Colors.white10, height: 1),
//               itemBuilder: (_, i) {
//                 final v          = _viewers[i];
//                 final id         = v['user_id']?.toString() ??
//                     v['id']?.toString() ?? '';
//                 final username   = v['username']   as String? ?? '';
//                 final avatarUrl  = v['avatar']     as String? ??
//                     v['avatar_url'] as String?;
//                 final frameUrl   = v['frame_url']  as String?;
//                 final level      = v['level']      as int? ?? 1;
//                 final isMe       = id == widget.currentUserId;
//                 final isFollowing = _followState[id] ?? false;
//                 final isLoading   = _loadingUsers.contains(id);
//
//                 final fixedAvatar = avatarUrl != null &&
//                     avatarUrl.isNotEmpty
//                     ? (avatarUrl.startsWith('http')
//                     ? avatarUrl
//                     : 'https://$avatarUrl')
//                     : null;
//
//                 return ListTile(
//                   contentPadding: const EdgeInsets.symmetric(
//                       horizontal: 4, vertical: 2),
//                   onTap: () => ShortProfileSheet.show(context, id),
//                   leading: Stack(
//                     children: [
//                       FramedAvatar(
//                         avatarUrl: fixedAvatar,
//                         frameUrl:  frameUrl,
//                         size:      40,
//                       ),
//                       // Level badge
//                       Positioned(
//                         bottom: 0, right: 0,
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 3, vertical: 1),
//                           decoration: BoxDecoration(
//                             color:        const Color(0xFF6C3483),
//                             borderRadius: BorderRadius.circular(6),
//                           ),
//                           child: Text('$level',
//                               style: const TextStyle(
//                                   color: Colors.white,
//                                   fontSize: 8,
//                                   fontWeight: FontWeight.bold)),
//                         ),
//                       ),
//                     ],
//                   ),
//                   title: Text(
//                     username,
//                     style: const TextStyle(
//                         color: Colors.white, fontSize: 13,
//                         fontWeight: FontWeight.w600),
//                   ),
//                   subtitle: Text(
//                       'ID: ${_displayId(id)}',
//                       style: const TextStyle(
//                           color: Color(0xFF9B59B6), fontSize: 10)),
//                   trailing: isMe
//                       ? const Text('You',
//                       style: TextStyle(
//                           color: Colors.white38, fontSize: 11))
//                       : widget.isHost
//                       ? _HostViewerActions(
//                     userId:   id,
//                     username: username,
//                     bloc:     context.read<LiveRoomBloc>(),
//                   )
//                       : isLoading
//                       ? const SizedBox(
//                     width: 60, height: 28,
//                     child: Center(child: SizedBox(
//                       width: 16, height: 16,
//                       child: CircularProgressIndicator(
//                           strokeWidth: 2,
//                           color: Color(0xFFFFD700)),
//                     )),
//                   )
//                       : GestureDetector(
//                     onTap: () =>
//                         _toggleFollow(id, isFollowing),
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 12, vertical: 5),
//                       decoration: BoxDecoration(
//                         color: isFollowing
//                             ? Colors.white10
//                             : const Color(0xFF6C3483),
//                         borderRadius:
//                         BorderRadius.circular(14),
//                         border: isFollowing
//                             ? Border.all(
//                             color: Colors.white24)
//                             : null,
//                       ),
//                       child: Text(
//                         isFollowing ? 'Following' : 'Follow',
//                         style: TextStyle(
//                           color: isFollowing
//                               ? Colors.white54
//                               : Colors.white,
//                           fontSize:   11,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ── Gifters Panel ────────────────────────────────────────────────────────────────
//
// class _GiftersPanel extends StatefulWidget {
//   final String hostId;
//   const _GiftersPanel({required this.hostId});
//
//   @override
//   State<_GiftersPanel> createState() => _GiftersPanelState();
// }
//
// class _GiftersPanelState extends State<_GiftersPanel>
//     with SingleTickerProviderStateMixin {
//   late final TabController _tabs;
//
//   @override
//   void initState() {
//     super.initState();
//     _tabs = TabController(length: 2, vsync: this);
//   }
//
//   @override
//   void dispose() {
//     _tabs.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return DraggableScrollableSheet(
//       expand:           false,
//       initialChildSize: 0.55,
//       maxChildSize:     0.90,
//       builder: (_, ctrl) => Column(children: [
//         // Handle
//         Container(width: 36, height: 4, margin: const EdgeInsets.only(top: 12),
//             decoration: BoxDecoration(color: Colors.white24,
//                 borderRadius: BorderRadius.circular(2))),
//         const SizedBox(height: 10),
//         // Title
//         const Text('💎 Top Gifters',
//             style: TextStyle(color: Colors.white,
//                 fontSize: 16, fontWeight: FontWeight.bold)),
//         const SizedBox(height: 12),
//         // Tabs
//         Container(
//           margin: const EdgeInsets.symmetric(horizontal: 20),
//           decoration: BoxDecoration(
//             color:        const Color(0xFF0F0A1A),
//             borderRadius: BorderRadius.circular(10),
//           ),
//           child: TabBar(
//             controller:   _tabs,
//             indicator:    BoxDecoration(
//               color:        const Color(0xFF9B59B6),
//               borderRadius: BorderRadius.circular(10),
//             ),
//             labelColor:       Colors.white,
//             unselectedLabelColor: Colors.white38,
//             labelStyle:   const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
//             tabs: const [
//               Tab(text: 'This Month'),
//               Tab(text: 'This Week'),
//             ],
//           ),
//         ),
//         const SizedBox(height: 8),
//         // Tab views
//         Expanded(
//           child: TabBarView(
//             controller: _tabs,
//             children: [
//               _GiftersList(hostId: widget.hostId, period: 'monthly'),
//               _GiftersList(hostId: widget.hostId, period: 'weekly'),
//             ],
//           ),
//         ),
//       ]),
//     );
//   }
// }
//
// // ── Paginated gifter list ─────────────────────────────────────────────────────
//
// class _GiftersList extends StatefulWidget {
//   final String hostId;
//   final String period; // monthly | weekly
//   const _GiftersList({required this.hostId, required this.period});
//
//   @override
//   State<_GiftersList> createState() => _GiftersListState();
// }
//
// class _GiftersListState extends State<_GiftersList>
//     with AutomaticKeepAliveClientMixin {
//   final _items     = <Map<String, dynamic>>[];
//   final _scroll    = ScrollController();
//   int  _page       = 1;
//   bool _loading    = false;
//   bool _hasMore    = true;
//   bool _initDone   = false;
//
//   @override
//   bool get wantKeepAlive => true; // keep list alive when switching tabs
//
//   @override
//   void initState() {
//     super.initState();
//     _loadPage();
//     _scroll.addListener(() {
//       if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200
//           && !_loading && _hasMore) {
//         _loadPage();
//       }
//     });
//   }
//
//   @override
//   void dispose() {
//     _scroll.dispose();
//     super.dispose();
//   }
//
//   Future<void> _loadPage() async {
//     if (_loading) return;
//     setState(() => _loading = true);
//     try {
//       final response = await getIt<ApiClient>().get(
//         '/users/${widget.hostId}/gifters',
//         params: {'period': widget.period, 'page': _page},
//       );
//       if (!mounted) return;
//       final data     = (response as Map<String, dynamic>?)?['data'] as List? ?? [];
//       final hasMore  = (response)?['has_more'] as bool? ?? false;
//       setState(() {
//         _items.addAll(data.map((e) => Map<String, dynamic>.from(e as Map)));
//         _hasMore  = hasMore;
//         _page++;
//         _loading  = false;
//         _initDone = true;
//       });
//     } catch (e) {
//       if (mounted) setState(() { _loading = false; _initDone = true; });
//       debugPrint('[Gifters] Error: $e');
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     super.build(context);
//     if (!_initDone && _loading) {
//       return const Center(
//           child: CircularProgressIndicator(color: Color(0xFF9B59B6)));
//     }
//     if (_initDone && _items.isEmpty) {
//       return Center(
//         child: Column(mainAxisSize: MainAxisSize.min, children: [
//           const Text('💎', style: TextStyle(fontSize: 32)),
//           const SizedBox(height: 8),
//           Text('No gifts ${widget.period == 'monthly' ? 'this month' : 'this week'} yet.',
//               style: const TextStyle(color: Colors.white54, fontSize: 13)),
//         ]),
//       );
//     }
//
//     return ListView.builder(
//       controller: _scroll,
//       padding:    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//       itemCount:  _items.length + (_hasMore ? 1 : 0),
//       itemBuilder: (_, i) {
//         if (i == _items.length) {
//           // Load more indicator
//           return const Padding(
//             padding: EdgeInsets.symmetric(vertical: 16),
//             child: Center(
//               child: SizedBox(width: 24, height: 24,
//                   child: CircularProgressIndicator(
//                       strokeWidth: 2, color: Color(0xFF9B59B6))),
//             ),
//           );
//         }
//
//         final g          = _items[i];
//         final userId     = g['user_id']?.toString() ?? '';
//         final username   = g['username']   as String? ?? 'Unknown';
//         final avatarUrl  = g['avatar_url'] as String?;
//         final frameUrl   = g['frame_url']  as String?;
//         final level      = (g['level']     as num?)?.toInt() ?? 1;
//         final diamonds   = (g['total_diamonds'] as num?)?.toInt() ?? 0;
//         final rank       = i + 1;
//
//         return GestureDetector(
//           onTap: () {
//             Navigator.pop(context);
//             ShortProfileSheet.show(context, userId);
//           },
//           child: Container(
//             margin:  const EdgeInsets.symmetric(vertical: 4),
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//             decoration: BoxDecoration(
//               color:        rank <= 3
//                   ? const Color(0xFFFFD700).withOpacity(0.06)
//                   : const Color(0xFF1A0A2E),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(
//                 color: rank == 1 ? const Color(0xFFFFD700).withOpacity(0.5)
//                     : rank == 2 ? Colors.grey.withOpacity(0.4)
//                     : rank == 3 ? const Color(0xFFCD7F32).withOpacity(0.4)
//                     : Colors.white12,
//               ),
//             ),
//             child: Row(children: [
//               // Rank badge
//               SizedBox(
//                 width: 28,
//                 child: Text(
//                   rank <= 3 ? ['🥇','🥈','🥉'][rank - 1] : '#$rank',
//                   style: TextStyle(
//                     fontSize:   rank <= 3 ? 18 : 12,
//                     color:      Colors.white54,
//                     fontWeight: FontWeight.bold,
//                   ),
//                   textAlign: TextAlign.center,
//                 ),
//               ),
//               const SizedBox(width: 10),
//               // Avatar with frame
//               FramedAvatar(avatarUrl: avatarUrl, frameUrl: frameUrl, size: 40),
//               const SizedBox(width: 12),
//               // Name + level
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(username,
//                         style: const TextStyle(
//                             color: Colors.white,
//                             fontWeight: FontWeight.w600,
//                             fontSize: 13),
//                         overflow: TextOverflow.ellipsis),
//                     Text('Lv.$level',
//                         style: const TextStyle(
//                             color: Colors.white54, fontSize: 11)),
//                   ],
//                 ),
//               ),
//               // Diamond total
//               Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
//                 Text(_fmtDiamonds(diamonds),
//                     style: const TextStyle(
//                         color:      Color(0xFF3498DB),
//                         fontWeight: FontWeight.bold,
//                         fontSize:   14)),
//                 const Text('💎',
//                     style: TextStyle(fontSize: 10)),
//               ]),
//             ]),
//           ),
//         );
//       },
//     );
//   }
//
//   String _fmtDiamonds(int n) {
//     if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
//     if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
//     return '$n';
//   }
// }
//
// // ── Password Pill ────────────────────────────────────────────────────────────────
//
// class _PasswordPill extends StatelessWidget {
//   final String password;
//   final String roomTitle;
//   const _PasswordPill({required this.password, required this.roomTitle});
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: () => _showPasswordSheet(context),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//         decoration: BoxDecoration(
//           color:        Colors.black.withOpacity(0.42),
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(color: Colors.white.withOpacity(0.10)),
//         ),
//         child: const Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(Icons.lock_rounded, color: Color(0xFF7DE0E8), size: 12),
//             SizedBox(width: 5),
//             Text('Private Room',
//                 style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 11,
//                     fontWeight: FontWeight.w600)),
//           ],
//         ),
//       ),
//     );
//   }
//
//   void _showPasswordSheet(BuildContext context) {
//     showModalBottomSheet(
//       context:         context,
//       backgroundColor: const Color(0xFF13131A),
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
//       builder: (_) => Padding(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Row(
//               mainAxisSize: MainAxisSize.min,
//               children: const [
//                 Icon(Icons.lock_rounded, color: Color(0xFF7DE0E8), size: 18),
//                 SizedBox(width: 8),
//                 Text('Room Password',
//                     style: TextStyle(color: Colors.white,
//                         fontSize: 16, fontWeight: FontWeight.bold)),
//               ],
//             ),
//             const SizedBox(height: 16),
//             Container(
//               padding: const EdgeInsets.symmetric(vertical: 16),
//               width: double.infinity,
//               decoration: BoxDecoration(
//                 color:        Colors.white.withOpacity(0.04),
//                 borderRadius: BorderRadius.circular(12),
//                 border: Border.all(color: const Color(0xFF7DE0E8).withOpacity(0.35)),
//               ),
//               child: Text(
//                 password,
//                 textAlign: TextAlign.center,
//                 style: const TextStyle(
//                     color:       Color(0xFF7DE0E8),
//                     fontSize:    28,
//                     fontWeight:  FontWeight.w800,
//                     letterSpacing: 6),
//               ),
//             ),
//             const SizedBox(height: 16),
//             Row(children: [
//               Expanded(
//                 child: ElevatedButton.icon(
//                   onPressed: () {
//                     Clipboard.setData(ClipboardData(text: password));
//                     Navigator.pop(context);
//                     ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//                         content: Text('Password copied!'),
//                         duration: Duration(seconds: 2)));
//                   },
//                   icon:  const Icon(Icons.copy, size: 16),
//                   label: const Text('Copy'),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.white.withOpacity(0.08),
//                     foregroundColor: Colors.white,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: ElevatedButton.icon(
//                   onPressed: () {
//                     Navigator.pop(context);
//                     Share.share(
//                       'Join my live stream!\n\nRoom: $roomTitle\nPassword: $password',
//                     );
//                   },
//                   icon:  const Icon(Icons.share, size: 16),
//                   label: const Text('Share'),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: const Color(0xFF7DE0E8),
//                     foregroundColor: Colors.black,
//                   ),
//                 ),
//               ),
//             ]),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ── Live Timer ────────────────────────────────────────────────────────────────
//
// class _LiveTimer extends StatefulWidget {
//   const _LiveTimer();
//   @override
//   State<_LiveTimer> createState() => _LiveTimerState();
// }
//
// class _LiveTimerState extends State<_LiveTimer> {
//   late Timer  _timer;
//   int         _seconds         = 0;
//   bool        _rewardNotified  = false; // show milestone once only
//   bool        _showMilestone   = false;
//   Timer?      _milestoneTimer;
//
//   @override
//   void initState() {
//     super.initState();
//     _timer = Timer.periodic(const Duration(seconds: 1), (_) {
//       if (!mounted) return;
//       setState(() => _seconds++);
//
//       // 40-min milestone — only for video rooms, only once
//       if (!_rewardNotified && _seconds >= 2400) {
//         final bloc = context.read<LiveRoomBloc>();
//         if (bloc.state.isHost && bloc.state.roomType == RoomType.video) {
//           _rewardNotified = true;
//           setState(() => _showMilestone = true);
//           _milestoneTimer = Timer(const Duration(seconds: 5), () {
//             if (mounted) setState(() => _showMilestone = false);
//           });
//         }
//       }
//     });
//   }
//
//   @override
//   void dispose() {
//     _timer.cancel();
//     _milestoneTimer?.cancel();
//     super.dispose();
//   }
//
//   String get _formatted {
//     final h = _seconds ~/ 3600;
//     final m = (_seconds % 3600) ~/ 60;
//     final s = _seconds % 60;
//     if (h > 0) {
//       return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
//     }
//     return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Stack(
//       clipBehavior: Clip.none,
//       children: [
//         // ── Timer chip ────────────────────────────────────────────────────────
//         Container(
//           padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//           decoration: BoxDecoration(
//             color:        Colors.black54,
//             borderRadius: BorderRadius.circular(12),
//             border:       Border.all(color: Colors.white12),
//           ),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Container(
//                 width: 6, height: 6,
//                 decoration: const BoxDecoration(
//                     color: Color(0xFFE74C3C), shape: BoxShape.circle),
//               ),
//               const SizedBox(width: 5),
//               Text(_formatted,
//                   style: const TextStyle(
//                       color: Colors.white, fontSize: 11,
//                       fontWeight: FontWeight.bold)),
//             ],
//           ),
//         ),
//
//         // ── 40-min milestone notification ─────────────────────────────────────
//         if (_showMilestone)
//           Positioned(
//             bottom: -80,
//             left:   -16,
//             right:  -120,
//             child: _MilestoneToast(),
//           ),
//       ],
//     );
//   }
// }
//
// // ── Milestone Toast ───────────────────────────────────────────────────────────
//
// class _MilestoneToast extends StatefulWidget {
//   @override
//   State<_MilestoneToast> createState() => _MilestoneToastState();
// }
//
// class _MilestoneToastState extends State<_MilestoneToast>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//   late Animation<double>   _fade;
//   late Animation<Offset>   _slide;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl  = AnimationController(vsync: this,
//         duration: const Duration(milliseconds: 500));
//     _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
//     _slide = Tween<Offset>(
//         begin: const Offset(0, 0.3), end: Offset.zero)
//         .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
//     _ctrl.forward();
//
//     // Fade out before disappearing
//     Future.delayed(const Duration(seconds: 4), () {
//       if (mounted) _ctrl.reverse();
//     });
//   }
//
//   @override
//   void dispose() { _ctrl.dispose(); super.dispose(); }
//
//   @override
//   Widget build(BuildContext context) => FadeTransition(
//     opacity: _fade,
//     child: SlideTransition(
//       position: _slide,
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//         decoration: BoxDecoration(
//           gradient: const LinearGradient(
//             colors: [Color(0xFF6C3483), Color(0xFF9B59B6)],
//             begin: Alignment.centerLeft,
//             end:   Alignment.centerRight,
//           ),
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color:      const Color(0xFF9B59B6).withOpacity(0.4),
//               blurRadius: 16,
//               offset:     const Offset(0, 4),
//             ),
//           ],
//           border: Border.all(
//               color: Colors.white.withOpacity(0.2), width: 1),
//         ),
//         child: const Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text('✨', style: TextStyle(fontSize: 18)),
//             SizedBox(width: 8),
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Text('Yay! 40 Minutes Reached! 🎉',
//                     style: TextStyle(
//                         color: Colors.white,
//                         fontSize: 13,
//                         fontWeight: FontWeight.bold)),
//                 SizedBox(height: 2),
//                 Text('You can now collect your daily reward 💎',
//                     style: TextStyle(
//                         color: Colors.white70,
//                         fontSize: 11)),
//               ],
//             ),
//             SizedBox(width: 8),
//             Text('✨', style: TextStyle(fontSize: 18)),
//           ],
//         ),
//       ),
//     ),
//   );
// }
//
// // ── Music Mini Bar ────────────────────────────────────────────────────────────
//
// class _MusicMiniBar extends StatelessWidget {
//   final String       trackName;
//   final bool         isPlaying;
//   final VoidCallback onPause;
//   final VoidCallback onResume;
//   final VoidCallback onStop;
//
//   const _MusicMiniBar({
//     required this.trackName,
//     required this.isPlaying,
//     required this.onPause,
//     required this.onResume,
//     required this.onStop,
//   });
//
//   @override
//   Widget build(BuildContext context) => Container(
//     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
//     decoration: BoxDecoration(
//       color:        Colors.black.withOpacity(0.55),
//       borderRadius: BorderRadius.circular(18),
//       border: Border.all(color: Colors.white.withOpacity(0.10)),
//     ),
//     child: Row(
//       children: [
//         Container(
//           width: 26, height: 26,
//           alignment: Alignment.center,
//           decoration: BoxDecoration(
//             color: const Color(0xFF7DE0E8).withOpacity(0.16),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(
//             isPlaying ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
//             color: const Color(0xFF7DE0E8), size: 14,
//           ),
//         ),
//         const SizedBox(width: 9),
//         Expanded(
//           child: Text(trackName,
//               style: const TextStyle(
//                   color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
//               overflow: TextOverflow.ellipsis),
//         ),
//         GestureDetector(
//           onTap: isPlaying ? onPause : onResume,
//           child: Icon(
//               isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
//               color: Colors.white, size: 20),
//         ),
//         const SizedBox(width: 12),
//         GestureDetector(
//             onTap: onStop,
//             child: Icon(Icons.close_rounded,
//                 color: Colors.white.withOpacity(0.45), size: 18)),
//       ],
//     ),
//   );
// }
//
// // ── Host viewer actions ───────────────────────────────────────────────────────
//
// class _HostViewerActions extends StatelessWidget {
//   final String       userId;
//   final String       username;
//   final LiveRoomBloc bloc;
//   const _HostViewerActions({
//     required this.userId,
//     required this.username,
//     required this.bloc,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: () => _show(context),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//         decoration: BoxDecoration(
//           color:        Colors.white10,
//           borderRadius: BorderRadius.circular(14),
//           border:       Border.all(color: Colors.white12),
//         ),
//         child: const Icon(Icons.more_horiz, color: Colors.white54, size: 16),
//       ),
//     );
//   }
//
//   void _show(BuildContext context) {
//     showModalBottomSheet(
//       context:         context,
//       backgroundColor: const Color(0xFF1A0A2E),
//       shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
//       builder: (_) => SafeArea(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Container(
//               width: 40, height: 4,
//               margin: const EdgeInsets.symmetric(vertical: 10),
//               decoration: BoxDecoration(
//                   color: Colors.white24,
//                   borderRadius: BorderRadius.circular(2)),
//             ),
//             Padding(
//               padding: const EdgeInsets.only(bottom: 8),
//               child: Text(username,
//                   style: const TextStyle(
//                       color: Colors.white54, fontSize: 12)),
//             ),
//             ListTile(
//               leading: const Icon(Icons.close,
//                   color: Color(0xFFE74C3C), size: 22),
//               title:   const Text('Kick from room',
//                   style: TextStyle(
//                       color: Color(0xFFE74C3C), fontSize: 14)),
//               onTap: () {
//                 Navigator.pop(context);
//                 bloc.add(KickFromRoomEvent(userId));
//               },
//             ),
//             ListTile(
//               leading: Icon(Icons.block,
//                   color: Colors.red.shade900, size: 22),
//               title:   Text('Ban from room',
//                   style: TextStyle(
//                       color: Colors.red.shade900, fontSize: 14)),
//               onTap: () {
//                 Navigator.pop(context);
//                 bloc.add(BanFromRoomEvent(userId));
//               },
//             ),
//             const SizedBox(height: 8),
//           ],
//         ),
//       ),
//     );
//   }
// }
import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dexo_live/core/api/api_client.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:ui' as ui;
import '../../party_video/party_video_picker.dart';
import '../../party_video/party_video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/framed_avatar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/api/auth_api.dart';
import '../../../core/api/room_api.dart';
import '../bloc/live_room_bloc.dart';
import '../../../core/services/agora_service.dart';
import '../widgets/audio_seat_board.dart' show AudioSeatBoard, kSeatEmojis;
import '../widgets/animated_emoji.dart';
import '../widgets/floating_hearts.dart';
import '../widgets/games_sheet.dart';
import '../../profile/widgets/short_profile_sheet.dart';
import '../widgets/chat_overlay.dart';
import '../widgets/gift_animation_layer.dart';
import '../widgets/gift_panel.dart';
import '../widgets/live_controls.dart';
import '../widgets/voice_changer_sheet.dart';
import '../widgets/global_notify_overlay.dart';
import '../widgets/pk_battle_bar.dart';
import '../widgets/pk_video_layer.dart';
import '../widgets/pk_invite_overlay.dart';
import '../widgets/pk_invite_dialog.dart';
import '../widgets/seat_request_dialog.dart';
import '../widgets/beauty_panel.dart';
import '../widgets/background_picker_panel.dart';
import '../widgets/call_participants_overlay.dart';
import '../widgets/video_layer.dart';
import '../../../core/services/foreground_service.dart';
import 'dart:io' show Platform;
import '../../../core/constants/live_constants.dart';
import '../../../core/models/realtime_event.dart';
import '../../../core/services/live_link_handler.dart';
import '../widgets/room_moderation_sheets.dart'; // audio_board_v3
import '../music/music_sheet.dart';               // audio_board_v3

class LiveRoomScreen extends StatefulWidget {
  final String  roomId;
  final bool    isHost;
  final bool    feedMode; // true = opened from swipe feed
  final String? preloadToken;
  final String? preloadChannelId;
  final String? hostThumbnailUrl; // shown during connecting screen
  final String? roomPassword;     // plain password for private rooms

  const LiveRoomScreen({
    super.key,
    required this.roomId,
    required this.isHost,
    this.feedMode = false,
    this.preloadToken,
    this.preloadChannelId,
    this.hostThumbnailUrl,
    this.roomPassword,
  });

  @override
  State<LiveRoomScreen> createState() => _LiveRoomScreenState();
}

class _LiveRoomScreenState extends State<LiveRoomScreen>
    with WidgetsBindingObserver {
  late final LiveRoomBloc _bloc;

  // @override
  // void initState() {
  //   super.initState();
  //   SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  //   WidgetsBinding.instance.addObserver(this);
  //
  //   // Wire global notify callback ONCE here — not in builder
  //   context.read<LiveRoomBloc>().onGlobalNotify = (data) {
  //     GlobalNotifyQueue.instance.enqueue(GlobalNotifyData.fromJson(data));
  //   };
  //
  //   // Join room — BLoC owns the AgoraService instance
  //   context.read<LiveRoomBloc>().add(JoinRoomEvent(
  //     widget.roomId,
  //     widget.isHost,
  //     agoraToken:    widget.preloadToken,
  //     channelId:     widget.preloadChannelId,
  //     roomPassword:  widget.roomPassword,
  //   ));
  //
  //   // Attach global notify queue once — not on every rebuild
  //   WidgetsBinding.instance.addPostFrameCallback((_) {
  //     if (mounted) {
  //       GlobalNotifyQueue.instance.attach(context);
  //     }
  //   });
  //
  //   // Keep app alive in background — prevents OS from killing WS/Agora
  //   LiveForegroundService.start(
  //     title: widget.isHost ? '🔴 You are live!' : '📺 Watching live',
  //     body:  'Tap to return to the stream',
  //   );
  // }
  @override
  void initState() {
    super.initState();
    _bloc = context.read<LiveRoomBloc>();
    WidgetsBinding.instance.addObserver(this);
    // live_stability_v2: notification taps / share links know a live is open
    // (even with a chat screen on top) and whether I host it.
    LiveLinkHandler.instance.registerLiveScreen(widget.roomId, widget.isHost);

    _bloc.onGlobalNotify = (data) {
      GlobalNotifyQueue.instance.enqueue(GlobalNotifyData.fromJson(data));
    };

    if (!widget.feedMode) {
      // Normal (non-feed) screen owns these. In feed mode the feed screen
      // sets them up once.
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

      _bloc.add(JoinRoomEvent(
        widget.roomId,
        widget.isHost,
        agoraToken:    widget.preloadToken,
        channelId:     widget.preloadChannelId,
        roomPassword:  widget.roomPassword,
      ));

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) GlobalNotifyQueue.instance.attach(context);
      });

      LiveForegroundService.start(
        title: widget.isHost ? '🔴 You are live!' : '📺 Watching live',
        body:  'Tap to return to the stream',
      );
    }
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    LiveLinkHandler.instance.unregisterLiveScreen(widget.roomId); // live_stability_v2
    _bloc.onGlobalNotify = null;

    if (!widget.feedMode) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      GlobalNotifyQueue.instance.detach();
      LiveForegroundService.stop();
      if (!_bloc.isClosed) _bloc.add(LeaveRoomEvent(widget.roomId));
    }
    // closeIdleConnections() REMOVED: it killed the HTTP connections the
    // next room needs, causing slow joins and 300ms retries.
    super.dispose();
  }
  // @override
  // void dispose() {
  //   WidgetsBinding.instance.removeObserver(this);
  //   SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  //   GlobalNotifyQueue.instance.detach();
  //   context.read<LiveRoomBloc>().onGlobalNotify = null;
  //   LiveForegroundService.stop();
  //   context.read<LiveRoomBloc>().add(LeaveRoomEvent(widget.roomId));
  //   // Release idle HTTP connections so next screen gets fresh pool
  //   getIt<ApiClient>().closeIdleConnections();
  //   super.dispose();
  // }

  // class-এর ভেতরে নতুন field
  bool _cameraAutoOffByPause = false;
  // seat_call_fix_v1: the request whose dialog is already open
  CallRequest? _shownCallRequest;
  SeatRequest? _shownSeatRequest;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bloc = context.read<LiveRoomBloc>();
    // live_stability_v2: every lifecycle state is handled explicitly and
    // logged. inactive / hidden (notification shade, incoming-call banner,
    // app switcher) change nothing — the live keeps running.
    if (!bloc.isClosed) {
      bloc.add(RealtimeEventReceived(RealtimeEvent(
          type: '_app.lifecycle', data: {'state': state.name})));
    }
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.hidden) {
      return;
    }
    if (state == AppLifecycleState.paused) {
      if (bloc.state.isHost) {
        bloc.add(SetHostBackgroundEvent(true));
      }
      // live_stability_v2: Android keeps the camera running in the background
      // (the foreground service has the camera type), so the stream state is
      // kept as the user set it. If the OS takes the camera (a video call),
      // the recovery restores it on resume. iOS (not shipped) or
      // keepCameraInBackground=false → old behaviour: camera off now.
      if (!bloc.state.isCameraOff &&
          !(LiveConstants.keepCameraInBackground && Platform.isAndroid)) {
        bloc.add(ToggleCameraEvent());
        _cameraAutoOffByPause = true;   // ← এই off টা auto (call/background এর কারণে)
      }
    } else if (state == AppLifecycleState.resumed) {
      if (bloc.state.isHost) {
        bloc.add(SetHostBackgroundEvent(false)); // live_stability_v2
      }
      bloc.realtime.forceReconnect();
      if (bloc.state.isHost) {
        bloc.add(VerifyRoomStillLiveEvent(widget.roomId));
      } else if (bloc.state.isMeInCall) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!bloc.isClosed) {
            bloc.agora.setClientRole(true, publishCamera: !bloc.state.isCameraOff);
            if (!bloc.state.isMuted) {
              bloc.agora.muteLocalAudio(false);
            }
          }
        });
      }
      // auto off করা camera থাকলে এখন আবার ON করে দাও
      if (_cameraAutoOffByPause && bloc.state.isCameraOff) {
        bloc.add(ToggleCameraEvent());
      }
      _cameraAutoOffByPause = false;
    } else if (state == AppLifecycleState.detached) {
      // live_stability_v2: NOT endRoom any more (that ended the live for good,
      // reopen impossible). The screen is being destroyed by the system; the
      // server's grace logic decides. Stop what would keep a ghost live
      // running: the isolate heartbeat, the RTC publish and the service.
      if (bloc.state.isHost) {
        LiveForegroundService.clearHostHeartbeat();
        bloc.agora.leaveChannel();
        LiveForegroundService.stop();
      }
    }
  }
  // @override
  // void didChangeAppLifecycleState(AppLifecycleState state) {
  //   final bloc = context.read<LiveRoomBloc>();
  //   if (state == AppLifecycleState.paused) {
  //     // Track that the host is in the background so room.ended events caused
  //     // by the OS suspending the WS socket are suppressed in the bloc.
  //     if (bloc.state.isHost) {
  //       bloc.add(SetHostBackgroundEvent(true));
  //     }
  //     if (!bloc.state.isCameraOff) {
  //       bloc.add(ToggleCameraEvent());
  //     }
  //   } else if (state == AppLifecycleState.resumed) {
  //     // Reconnect WS first so room.join is sent to the server.
  //     bloc.realtime.forceReconnect();
  //     if (bloc.state.isHost) {
  //       bloc.add(VerifyRoomStillLiveEvent(widget.roomId));
  //     } else if (bloc.state.isMeInCall) {
  //       // Call participant came back from background — restore broadcaster role
  //       // so their mic/camera publishes again. Without this they go silent.
  //       Future.delayed(const Duration(milliseconds: 600), () {
  //         if (!bloc.isClosed) {
  //           bloc.agora.setClientRole(true, publishCamera: !bloc.state.isCameraOff);
  //           if (!bloc.state.isMuted) {
  //             bloc.agora.muteLocalAudio(false);
  //           }
  //         }
  //       });
  //     }
  //   } else if (state == AppLifecycleState.detached) {
  //     // App is being killed — if host, end stream cleanly
  //     if (bloc.state.isHost) {
  //       bloc.add(LeaveRoomEvent(widget.roomId));
  //     }
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    // Big system font made the top bar overflow ("RIGHT OVERFLOWED") and
    // labels huge — the live room layout is designed for 1.0x text.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.0,
      child: PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          final state = context.read<LiveRoomBloc>().state;
          _showLeaveDialog(context, state);
        }
      },
      child: BlocConsumer<LiveRoomBloc, LiveRoomState>(
        listenWhen: (p, c) =>
        p.pendingSeatRequest != c.pendingSeatRequest ||
            p.isBanned           != c.isBanned ||
            p.callParticipants    != c.callParticipants ||
            p.pendingCallRequest  != c.pendingCallRequest ||
            p.callRequestPending  != c.callRequestPending ||
            p.callFeedback        != c.callFeedback ||
            p.giftError           != c.giftError ||
            p.diamondReward       != c.diamondReward ||
            p.streamEnded         != c.streamEnded ||
            p.hostReconnecting    != c.hostReconnecting ||
            p.pendingPkInvite     != c.pendingPkInvite ||
            p.pkBlocked              != c.pkBlocked ||
            p.levelUpEvent            != c.levelUpEvent ||
            // audio_board_v3
            p.pendingSeatInvite       != c.pendingSeatInvite ||
            p.modMessage              != c.modMessage,
        listener: (ctx, state) {
          // audio_board_v3: "Join the seat?" (consent) and short info toasts
          final v3Invite = state.pendingSeatInvite;
          if (v3Invite != null) {
            showDialog(
              context: ctx,
              builder: (_) => BlocProvider.value(
                value: ctx.read<LiveRoomBloc>(),
                child: SeatInviteDialog(invite: v3Invite),
              ),
            );
          }
          final v3Msg = state.modMessage;
          if (v3Msg != null) {
            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
              content: Text(v3Msg, style: const TextStyle(color: Colors.white)),
              backgroundColor: const Color(0xFF6C3483),
              duration: const Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ));
          }
          //Pk block check
          // if (state.pkBlocked) {

          //     ScaffoldMessenger.of(ctx).showSnackBar(
          //       const SnackBar(
          //         content: Text("PK battle in progress. Please wait."),
          //       ),
          //     );

          //     //context.go('/home');

          //   }


          // Seat request popup for host
          // Level up celebration
          if (state.levelUpEvent != null &&
              state.levelUpEvent!.userId.toString() == context.read<LiveRoomBloc>().state.currentUserId) {
            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
              content: Row(children: [
                const Text('🎉 ', style: TextStyle(fontSize: 20)),
                Text('Level Up! You are now Level ${state.levelUpEvent!.level}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ]),
              backgroundColor: const Color(0xFF9B59B6),
              duration: const Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ));
          }

          final seatReq = state.pendingSeatRequest;
          // seat_call_fix_v1: one dialog per seat request (see call request)
          if (seatReq == null) _shownSeatRequest = null;
          if (seatReq != null && (state.isHost || state.isRoomAdmin) &&
              !identical(seatReq, _shownSeatRequest)) {
            _shownSeatRequest = seatReq;
            showDialog(
              context:            ctx,
              barrierDismissible: false,
              barrierColor:       Colors.black54,
              builder: (_) => BlocProvider.value(
                value: ctx.read<LiveRoomBloc>(),
                child: Center(
                  child: SeatRequestDialog(request: seatReq),
                ),
              ),
            );
          }
          // Banned or kicked
          if (state.isBanned && !state.isHost) {
            final reason = state.banInfo?.reason ?? '';
            final isEnded = reason == 'Stream has ended.';
            if (isEnded) {
              // Show stream ended dialog
              showDialog(
                context: ctx,
                barrierDismissible: false,
                builder: (_) => AlertDialog(
                  backgroundColor: const Color(0xFF1A0A2E),
                  title: const Text('Stream Ended',
                      style: TextStyle(color: Colors.white)),
                  content: const Text('The host has ended the stream.',
                      style: TextStyle(color: Colors.white60)),
                  actions: [
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.go('/home');
                      },
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              );
            } else {
              // Banned — show message then go home
              showDialog(
                context: ctx,
                barrierDismissible: false,
                builder: (_) => AlertDialog(
                  backgroundColor: const Color(0xFF1A0A2E),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xFFE74C3C))),
                  title: Row(children: [
                    const Icon(Icons.block, color: Color(0xFFE74C3C), size: 20),
                    const SizedBox(width: 8),
                    // audio_board_v3: a kick is not a ban
                    Text(reason.contains('removed') ? 'Removed' : 'Banned',
                        style: const TextStyle(color: Colors.white)),
                  ]),
                  content: Text(
                    state.banInfo?.reason.isNotEmpty == true
                        ? state.banInfo!.reason
                        : 'You have been banned from this room.',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  actions: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE74C3C)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.go('/home');
                      },
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              );
            }
          }

          // Call rejected / full feedback for viewer
          // Stream ended — leave Agora immediately, go home, then show popup
          if (state.streamEnded) {
            final isAdminOff = state.adminForcedOff;
            // 1. Dispatch leave so Agora leaveChannel() runs and WS leave is sent
            context.read<LiveRoomBloc>().add(LeaveRoomEvent(widget.roomId));
            // 2. Small delay for LeaveRoomEvent to process (dispose Agora, WS leave)
            Future.delayed(const Duration(milliseconds: 400), () {
              if (!context.mounted) return;
              // 3. Navigate home
              context.go('/home');
              // 4. Show popup on home screen after navigation settles
              Future.delayed(const Duration(milliseconds: 300), () {
                if (!context.mounted) return;
                showDialog(
                  context: context,
                  barrierDismissible: true,
                  builder: (_) => AlertDialog(
                    backgroundColor: const Color(0xFF1A0A2E),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                            color: isAdminOff
                                ? const Color(0xFFE74C3C)
                                : const Color(0xFF6C3483))),
                    title: Row(children: [
                      Text(isAdminOff ? '🚫 ' : '📺 ',
                          style: const TextStyle(fontSize: 20)),
                      Text(isAdminOff ? 'Stream Stopped' : 'Stream Ended',
                          style: const TextStyle(color: Colors.white)),
                    ]),
                    content: Text(
                      isAdminOff
                          ? 'This stream has been stopped by an administrator.'
                          : 'The host has ended the stream.',
                      style: const TextStyle(color: Colors.white60),
                    ),
                    actions: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6C3483),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('OK'),
                        ),
                      ),
                    ],
                  ),
                );
              });
            });
          }

          // Diamond reward for 40+ min stream
          if (state.diamondReward > 0) {
            showDialog(
              context: ctx,
              builder: (_) => AlertDialog(
                backgroundColor: const Color(0xFF1A0A2E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: Color(0xFF6C3483))),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🎉', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 12),
                    const Text('Stream Reward!',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(
                      'You streamed 40+ minutes and earned',
                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const DiamondIcon(size: 32),
                        const SizedBox(width: 6),
                        Text(
                          '+${state.diamondReward}',
                          style: const TextStyle(
                              color: Color(0xFF3498DB),
                              fontSize: 32,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text('diamonds',
                        style: TextStyle(color: Colors.white38, fontSize: 12)),
                  ],
                ),
                actions: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Awesome! 🙌'),
                    ),
                  ),
                ],
              ),
            );
          }

          // Gift insufficient balance error
          if (state.giftError != null) {
            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
              content: Row(children: [
                const Text('🪙 ', style: TextStyle(fontSize: 16)),
                Expanded(child: Text(state.giftError!,
                    style: const TextStyle(color: Colors.white))),
              ]),
              backgroundColor: const Color(0xFFE74C3C),
              duration:        const Duration(seconds: 3),
              behavior:        SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ));
          }

          if (state.callFeedback != null) {
            final msg = state.callFeedback == 'rejected'
                ? 'Your call request was declined by the host'
                : 'The call is full — maximum 3 participants';
            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
              content: Row(
                children: [
                  Icon(
                    state.callFeedback == 'rejected'
                        ? Icons.cancel_outlined
                        : Icons.group_off,
                    color: Colors.white,
                    size:  18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(msg,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 13)),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFFE74C3C),
              behavior:        SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 100),
              duration: const Duration(seconds: 3),
            ));
            // Clear the feedback so it doesn't show again
            ctx.read<LiveRoomBloc>().emit(
                ctx.read<LiveRoomBloc>().state
                    .copyWith(clearCallFeedback: true));
          }

          // PK full feedback
          if (state.callFeedback == null && state.pendingPkInvite == null) {
            // pk.full handled via callFeedback
          }

          // Call request dialog for host
          // seat_call_fix_v1: ONE dialog per request. The listener runs on
          // many state changes; while a request was pending it opened a new
          // copy each time, and an "Accept" on a leftover copy put the user
          // in the call after the host had declined.
          final callReq = state.pendingCallRequest;
          if (callReq == null) _shownCallRequest = null;
          if (callReq != null && state.isHost &&
              state.roomType == RoomType.video &&
              !identical(callReq, _shownCallRequest)) {
            _shownCallRequest = callReq;
            showDialog(
              context:            ctx,
              barrierDismissible: false,
              barrierColor:       Colors.black54,
              builder: (_) => BlocProvider.value(
                value: ctx.read<LiveRoomBloc>(),
                child: Center(
                  child: _CallRequestDialog(request: callReq),
                ),
              ),
            );
          }
        },
        builder: (ctx, state) {
          return Scaffold(
            backgroundColor: Colors.black,
            // Keep beautiful avatar loading screen until Agora is fully joined
            // This prevents showing half-loaded UI during scroll/connect
            // SPEED: audio rooms open as soon as the room info is loaded (seats,
            // chat, gifts usable right away); the voice connects in the background.
            // Video rooms still wait for the stream so no black screen shows.
            body: (state.isLoading ||
                    (!state.isHost && state.joinFailed) ||
                    (!state.isHost && !state.agoraJoined && state.roomType == RoomType.video))
                ? _ConnectingScreen(
              avatarUrl: widget.hostThumbnailUrl
                  ?? state.host?['avatar_url'] as String?,
              onRetry: (!state.isHost && state.joinFailed)
                  ? () => ctx.read<LiveRoomBloc>().add(RetryJoinEvent())
                  : null,
            )
                : _buildRoom(ctx, state),
          );
        },
      ),
      ),
    );
  }

  // live_stability: the room + a small non-blocking banner on top while MY
  // socket is reconnecting, or (host) while a server-closed live is being
  // recovered. Same look as the "Host reconnecting..." banner.
  Widget _buildRoom(BuildContext ctx, LiveRoomState state) {
    // live_stability_v2: viewer "waiting for host" / "host away" / "host
    // reconnecting" (the old host-reconnecting banner sits under the video),
    // and "Reconnecting..." for my own RTC connection too.
    final String? health = state.liveRecovering
        ? 'Your live was disconnected. Reconnecting...'
        : state.waitingForHost && !state.isHost
            ? 'Host connection lost. Waiting for the host...'
            : state.wsReconnecting || state.rtcReconnecting
                ? 'Reconnecting...'
                : state.hostReconnecting && !state.isHost
                    ? 'Reconnecting host...'
                    : state.hostAway && !state.isHost
                        ? 'Host will be back soon'
                        : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildRoomBody(ctx, state),
        if (health != null)
          Positioned(
            top: MediaQuery.of(ctx).padding.top + 52,
            left: 16, right: 16,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 14, height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Color(0xFFFFD700)),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(health,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRoomBody(BuildContext ctx, LiveRoomState state) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Host reconnecting banner ──────────────────────────────────────
        if (state.hostReconnecting && !state.isHost)
          Positioned(
            top: MediaQuery.of(ctx).padding.top + 8,
            left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14, height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFFFFD700)),
                    ),
                    SizedBox(width: 8),
                    Text('Host reconnecting...',
                        style: TextStyle(color: Colors.white, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),

        // ── Video / Audio background ──────────────────────────────────────
        if (state.roomType == RoomType.video && state.pkSession != null)
        // PK split screen replaces normal video
          Builder(builder: (ctx2) {
            final pk       = state.pkSession!;
            final inRoomA  = state.roomId == pk.roomAId;
            final fallback = inRoomA ? pk.roomBAgoraUid : pk.roomAAgoraUid;
            return PkVideoLayer(
              key:               ValueKey('pk_${state.pkEngineReady}'),
              session:           pk,
              agora:             ctx.read<LiveRoomBloc>().agora,
              channelId:         state.channelId ?? '',
              opponentChannelId: state.pkOpponentChannelId,
              opponentToken:     state.pkOpponentToken,
              isHost:            state.isHost,
              localUid:          int.tryParse(state.currentUserId) ?? 0,
              opponentUid:       state.pkOpponentStreamUid
                  ?? state.pkOpponentUid
                  ?? fallback,
            );
          })
        else if (state.roomType == RoomType.video)
          VideoLayer(
            agora:               ctx.read<LiveRoomBloc>().agora,
            isHost:              state.isHost,
            isCameraOff:         state.isCameraOff,
            remoteHostCameraOff: state.remoteHostCameraOff,
            agoraJoined:         state.agoraJoined,
            remoteHostUid:       state.remoteHostUid,
            channelId:           state.channelId,
            // When co-host camera is off, show their own pic not host's
            hostAvatarUrl:       state.isMeInCall && state.isCameraOff
                ? state.currentUserAvatar
                : state.host?['avatar_url'] as String?,
            hostDisplayName:     state.isMeInCall && state.isCameraOff
                ? state.currentUsername
                : (state.host?['display_name'] as String?
                ?? state.host?['username']  as String?),
          )
        else
          _AudioBg(
            host:      state.host,
            roomType:  state.roomType,
            bgUrl:     state.currentBgUrl,
          ),

        // ── Cinematic gradient overlay (readability, non-interactive) ──────
        const Positioned.fill(
          child: IgnorePointer(
            child: _CinematicOverlay(),
          ),
        ),

        // ── PK battle bar (audio rooms only — video uses split screen) ─────
        if (state.pkSession != null && state.roomType != RoomType.video)
          Positioned(
            top:   MediaQuery.of(ctx).padding.top + 56,
            left:  0,
            right: 0,
            child: PkBattleBar(session: state.pkSession!),
          ),

        // ── Top bar ───────────────────────────────────────────────────────
        Positioned(
          top: 0, left: 0, right: 0,
          child: _TopBar(
            state:   state,
            onClose: () => _showLeaveDialog(ctx, state),
            onFollow: !state.isHost
                ? () => ctx.read<LiveRoomBloc>().add(FollowHostEvent())
                : null,
          ),
        ),

        // ── Seat request pending indicator (viewer side) ───────────────────
        if (state.seatRequestPending)
          Positioned(
            top:  MediaQuery.of(ctx).padding.top + 64,
            left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color:        Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                  border:       Border.all(color: const Color(0xFF6C3483)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14, height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFFFD700)),
                    ),
                    SizedBox(width: 10),
                    Text('Waiting for host to accept…',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        // board_join_fix: Cancel for the waiting seat request (same look)
        if (state.seatRequestPending)
          Positioned(
            top:  MediaQuery.of(ctx).padding.top + 106,
            left: 0, right: 0,
            child: Center(
              child: TextButton(
                onPressed: () => ctx.read<LiveRoomBloc>().add(CancelSeatRequestEvent()),
                child: const Text('Cancel',
                    style: TextStyle(color: Color(0xFFFFD700), fontSize: 13)),
              ),
            ),
          ),

        // ── Live timer (host only) — top LEFT  (video rooms: inside the top bar)
        if (state.isHost && state.roomType != RoomType.video)
          Positioned(
            top:  MediaQuery.of(ctx).padding.top + 72,
            left: 12,
            // Server start time → correct after background / screen off / rebuild.
            child: _LiveTimer(startedAt: state.roomStartedAt),
          ),

        // ── Room password pill — visible to everyone in room ─────────────────
        if (state.isPasswordProtected && state.roomPassword != null)
          Positioned(
            top:   MediaQuery.of(ctx).padding.top +
                (state.roomType == RoomType.video ? 168 : 72),
            right: 12,
            child: _PasswordPill(password: state.roomPassword!, roomTitle: state.host?['title'] as String? ?? ''),
          ),

        // NOTE: Music mini-bar has been moved BELOW the LiveControls block
        // (see "Music mini-bar" further down) so it sits on top of the
        // Share/More floating buttons and its X/Pause buttons are tappable.

        // ── Audio party seat board ────────────────────────────────────────
        if (state.roomType == RoomType.audioBoard)
          Positioned(
            top:   MediaQuery.of(ctx).padding.top + 94,
            left:  0,
            right: 0,
            child: AudioSeatBoard(
              seats:          state.seats,
              currentUserId:  state.currentUserId,
              isHost:         state.isHost,
              host:           state.host,
              isHostSpeaking: state.isHostSpeaking,
              seatEmojis:     state.seatEmojis,
              seatGiftTotals: state.seatGiftTotals,
              roomAdminId:    state.roomAdminId,
              // audio_board_v3
              adminIds:       state.roomAdminIds,
              serverMuted:    state.serverMuted,
              canModerate:    state.canModerate,
              onUserTap: (userId, name) => RoomUserSheet.show(
                  ctx, ctx.read<LiveRoomBloc>(), userId: userId, username: name),
              onSeatTap: (i) =>
                  ctx.read<LiveRoomBloc>().add(SeatTapEvent(i)),
            ),
          ),

        // ── audio_board_v3: seat requests chip (host / admins) ────────────
        if (state.roomType == RoomType.audioBoard &&
            state.canModerate && state.seatRequests.isNotEmpty)
          Positioned(
            top:   MediaQuery.of(ctx).padding.top + 94,
            right: 12,
            child: _V3Chip(
              icon:  Icons.front_hand_rounded,
              label: 'Requests ${state.seatRequests.length}',
              color: const Color(0xFFFF9F43),
              onTap: () => SeatRequestsSheet.show(ctx, ctx.read<LiveRoomBloc>()),
            ),
          ),

        // ── audio_board_v3: "music playing" for everybody ──────────────────
        if (state.roomType == RoomType.audioBoard &&
            state.musicInfo != null && state.musicInfo!['playing'] == true &&
            state.currentMusicTrack == null)
          Positioned(
            top:  MediaQuery.of(ctx).padding.top + 94,
            left: 12,
            child: _V3Chip(
              icon:  Icons.music_note_rounded,
              label: (state.musicInfo!['title'] as String?)?.isNotEmpty == true
                  ? state.musicInfo!['title'] as String
                  : 'Music playing',
              color: const Color(0xFF9B59B6),
            ),
          ),

        // ── Call participants overlay (thumbnail boxes top-right) ─────────
        // if (state.roomType == RoomType.video &&
        //     state.callParticipants.isNotEmpty)
        //   Positioned(
        //     top:    MediaQuery.of(ctx).padding.top + 64,
        //     right:  8,
        //     bottom: 140, // leave room for controls at bottom
        //     child: SingleChildScrollView(
        //       child: Column(
        //         mainAxisSize: MainAxisSize.min,
        //         children: state.callParticipants
        //             .where((p) => p.userId != (state.host?['id']?.toString() ?? ''))
        //             .map((p) => Padding(
        //           padding: const EdgeInsets.only(bottom: 8),
        //           child: _ParticipantTile(
        //             participant:   p,
        //             agora:         ctx.read<LiveRoomBloc>().agora,
        //             channelId:     state.channelId ?? '',
        //             isHost:        state.isHost,
        //             bloc:          ctx.read<LiveRoomBloc>(),
        //             currentUserId: state.currentUserId,
        //           ),
        //         )).toList(),
        //       ),
        //     ),
        //   ),

        if (state.roomType == RoomType.video &&
            state.callParticipants.isNotEmpty)
          Positioned(
            top:    MediaQuery.of(ctx).padding.top + 168,
            right:  8,
            bottom: 140,
            child: LayoutBuilder(
              builder: (context, c) {
                final hostId = state.host?['id']?.toString() ?? '';
                final others = state.callParticipants
                    .where((p) => p.userId != hostId)
                    .toList();
                if (others.isEmpty) return const SizedBox.shrink();
                const gap = 8.0;
                final h = ((c.maxHeight - gap * (others.length - 1)) /
                    others.length)
                    .clamp(60.0, 130.0);
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: others
                        .map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: _ParticipantTile(
                        height:        h,
                        participant:   p,
                        agora:         ctx.read<LiveRoomBloc>().agora,
                        channelId:     state.channelId ?? '',
                        isHost:        state.isHost,
                        bloc:          ctx.read<LiveRoomBloc>(),
                        currentUserId: state.currentUserId,
                      ),
                    ))
                        .toList(),
                  ),
                );
              },
            ),
          ),

        // ── PK invite overlay (floating, top-right) ──────────────────────
        if (state.pendingPkInvite != null)
          PkInviteOverlay(
            pkSessionId:      state.pendingPkInvite!['pk_session_id'] as String? ?? '',
            challengerName:   state.pendingPkInvite!['challenger_name'] as String? ?? '',
            challengerAvatar: state.pendingPkInvite!['challenger_avatar'] as String?,
            challengerRoomId: state.pendingPkInvite!['challenger_room_id'] as String? ?? '',
            onDismiss: () => ctx.read<LiveRoomBloc>()
                .add(DismissPkInviteEvent()),
          ),

        // In-call controls (mute / camera / leave) now live in the bottom
        // LiveControls bar — the old top _InCallBar was removed.

        // ── Floating hearts (decorative, video rooms) ─────────────────────
        if (state.roomType == RoomType.video && state.pkSession == null)
          const Positioned(
            right: 0, bottom: 110, width: 90, height: 330,
            child: FloatingHearts(),
          ),

        // ── Chat overlay (toggleable) ─────────────────────────────────────
        if (state.chatVisible)
          Positioned(
            bottom: 100,
            left:   12,
            right:  100,
            height: 200,
            child:  ChatOverlay(messages: state.chatMessages),
          ),

        // ── Gift SVGA animation ───────────────────────────────────────────
        if (state.activeGift != null)
          GiftAnimationLayer(
            gift:       state.activeGift!,
            onComplete: () =>
                ctx.read<LiveRoomBloc>().add(GiftAnimationDoneEvent()),
          ),

        // ── Bottom controls ───────────────────────────────────────────────
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: LiveControls(
            isHost:         state.isHost,
            isMuted:        state.isMuted,
            isCameraOff:    state.isCameraOff,
            isVideoRoom:    state.roomType == RoomType.video,
            onChat:         () => _openChat(ctx),
            onGift: (state.pkSession == null || state.roomType == RoomType.audioBoard)
                ? () => _openGifts(ctx, state)
                : null,
            onShare: () {
              final roomId = state.roomId;
              final title  = state.host?['display_name'] as String? ?? 'Insafe Live';
              Share.share(
                '🔴 ${title} is live! Join the stream:\nhttps://insafapi.insafelive.com/live/${roomId}',
                subject: 'Watch $title on Insafe Live',
              );
            },
            onToggleMute:   () =>
                ctx.read<LiveRoomBloc>().add(ToggleMuteEvent()),
            onToggleCamera: () =>
                ctx.read<LiveRoomBloc>().add(ToggleCameraEvent()),
            onSwitchCamera: () =>
                ctx.read<LiveRoomBloc>().add(SwitchCameraEvent()),
            beautyEnabled:  ctx.read<LiveRoomBloc>().beauty.isEnabled,
            // audio_board_v3: the new music player (playlist, repeat,
            // progress, music + mic volume) for the host and for admins who
            // sit on a seat (they publish audio). Old MusicPanel kept unused.
            onMusic: (state.isHost ||
                    (state.isRoomAdmin &&
                        state.seats.any((s) => s.userId == state.currentUserId)))
                ? () => MusicSheet.show(ctx, ctx.read<LiveRoomBloc>().music)
                : null,
            onBannedList: (state.canModerate && state.roomType == RoomType.audioBoard)
                ? () => BannedListSheet.show(ctx, ctx.read<LiveRoomBloc>())
                : null,
            onScreenShare: (state.isHost && state.roomType == RoomType.audioBoard)
                ? () => PartyVideoPickerModal.show(ctx)
                : null,
            isScreenSharing:  state.isScreenSharing,
            iAmOnSeat: state.isHost ||
                state.seats.any((s) => s.userId == state.currentUserId),
            canTalk: state.isHost ||
                state.isMeInCall ||
                state.seats.any((s) => s.userId == state.currentUserId),
            isAudioBoard:    state.roomType == RoomType.audioBoard,
            isLocallyMuted:  state.isLocallyMuted,
            autoJoinEnabled: state.autoJoinEnabled,
            seatCount:       state.seatCount,
            onMuteAllAudio:  () => ctx.read<LiveRoomBloc>().add(ToggleLocalAudioMuteEvent()),
            onMuteCoHost: state.isHost && state.roomType == RoomType.audioBoard
                ? () => _showMuteCoHostSheet(ctx, state)
                : null,
            // audio_board_v3: a real switch with its meaning (host only)
            onAutoJoinToggle: state.isHost && state.roomType == RoomType.audioBoard
                ? () => AutoJoinSheet.show(ctx, ctx.read<LiveRoomBloc>())
                : null,
            onIncreaseSeatCount: state.isHost && state.roomType == RoomType.audioBoard && state.seatCount < 16
                ? () => _showIncreaseSeatDialog(ctx, state)
                : null,
            onEmoji: (state.roomType == RoomType.audioBoard &&
                (state.isHost ||
                    state.seats.any((s) => s.userId == state.currentUserId)))
                ? () => _openEmojiPanel(ctx)
                : null,

            onBackground: (state.isHost && (state.roomType == RoomType.audioBoard || state.roomType == RoomType.audio))
                ? () => showModalBottomSheet(
              context:            ctx,
              isScrollControlled: true,
              backgroundColor:    Colors.transparent,
              builder: (_) => BlocProvider.value(
                value: ctx.read<LiveRoomBloc>(),
                child: BackgroundPickerPanel(roomId: state.roomId),
              ),
            )
                : null,
            // Show voice changer for anyone who can speak:
            // host in any audio room, or seated participant in audio board,
            // or call participant in video room
            onVoiceChanger: (state.isHost ||
                state.isMeInCall ||
                state.seats.any((s) =>
                s.userId != null && s.userId == state.currentUserId))
                ? () => VoiceChangerSheet.show(
                ctx, ctx.read<LiveRoomBloc>().agora)
                : null,
            onBeauty: ((state.isHost || state.isMeInCall) && state.roomType == RoomType.video)
                ? () => _openBeauty(ctx)
                : null,
            onPk: (state.isHost &&
                state.callParticipants.isEmpty &&
                state.pkSession == null &&
                state.roomType != RoomType.audioBoard)
                ? () => _openPkDialog(ctx, state)
                : null,
            onFollow: !state.isHost
                ? () => ctx.read<LiveRoomBloc>().add(FollowHostEvent())
                : null,
            onToggleChat: () => ctx.read<LiveRoomBloc>().add(ToggleChatVisibilityEvent()),
            chatVisible: state.chatVisible,
            isFollowingHost: state.isFollowingHost,
            onJoinCall: (state.roomType == RoomType.video &&
                !state.isHost && !state.isMeInCall &&
                !state.callRequestPending &&
                state.callParticipants.length < 3)
                ? () => _requestJoinCall(ctx)
                : null,
            joinCallPending: state.callRequestPending,
            joinCallSending: state.callRequestSending, // reconnect_chat_fix
            // seat_call_fix_v1: tapping "Pending…" cancels my request
            onCancelJoinCall: state.callRequestPending
                ? () => ctx.read<LiveRoomBloc>().add(CancelCallRequestEvent())
                : null,
            onLeaveCall: state.isMeInCall
                ? () => ctx.read<LiveRoomBloc>().add(LeaveCallEvent())
                : null,
            onGames: () => GamesSheet.show(
              ctx,
              userId: state.currentUserId,
              roomId: state.roomId,
            ),
            onEnd: state.isHost ? () => _endStream(ctx) : null,
          ),
        ),

        // ── Music mini-bar (host, when music playing) ─────────────────────────
        // Placed AFTER LiveControls so it is drawn on top of the Share / More
        // floating buttons and receives taps (Pause / Resume / X-Stop).
        // audio_board_v3: shown on the phone that plays (host or seated
        // admin); the buttons go through the music player so its playlist,
        // repeat and "music playing" state stay right.
        if (state.currentMusicTrack != null && ctx.read<LiveRoomBloc>().hasMusic)
          Positioned(
            bottom: MediaQuery.of(ctx).padding.bottom + 84, // above Share button
            left:   12,
            right:  12,
            child: _MusicMiniBar(
              trackName: state.currentMusicTrack!,
              isPlaying: state.isMusicPlaying,
              onPause:  () => ctx.read<LiveRoomBloc>().music.togglePause(),
              onResume: () => ctx.read<LiveRoomBloc>().music.togglePause(),
              onStop:   () => ctx.read<LiveRoomBloc>().music.stop(),
            ),
          ),

        // ── Party video player — floats over everything ──────────────────────
        if (state.roomType == RoomType.audioBoard &&
            state.isScreenSharing &&
            state.partyVideoUrl != null)
          PartyVideoPlayer(
            key:              ValueKey('pv_\${state.partyVideoUrl}'),
            videoUrl:         state.partyVideoUrl!,
            initialPosition:  state.videoPosition,
            initiallyPlaying: state.videoIsPlaying,
            isHost:           state.isHost,
            offset:           state.videoBoxOffset,
            onDrag:           (o) => ctx.read<LiveRoomBloc>()
                .add(UpdateVideoBoxOffsetEvent(o)),
            onClose:          () {
              if (state.isHost) {
                ctx.read<LiveRoomBloc>().add(StopPartyVideoEvent());
              }
            },
          ),
      ],
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void _openEmojiPanel(BuildContext ctx) {
    AnimatedEmoji.precacheAll();
    showModalBottomSheet(
      context:         ctx,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end:   Alignment.bottomCenter,
            colors: [Color(0xFF241245), Color(0xFF140A26)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                    color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const Text('Send Emoji',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.4),
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: kSeatEmojis.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:   6,
                    mainAxisSpacing:  8,
                    crossAxisSpacing: 8,
                  ),
                  itemBuilder: (_, idx) => GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      ctx.read<LiveRoomBloc>().add(SendSeatEmojiEvent(idx));
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF9B59B6).withOpacity(0.25)),
                      ),
                      // animated preview (loops)
                      child: Center(child: AnimatedEmoji(kSeatEmojis[idx], size: 38)),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _openPkDialog(BuildContext ctx, LiveRoomState state) {
    showModalBottomSheet(
      context:            ctx,
      backgroundColor:    const Color(0xFF1A0A2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BlocProvider.value(
        value: ctx.read<LiveRoomBloc>(),
        child: PkInviteDialog(roomId: state.roomId),
      ),
    );
  }

  void _requestJoinCall(BuildContext ctx) {
    ctx.read<LiveRoomBloc>().add(RequestCallJoinEvent());
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.video_call, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text(
              'Request sent — waiting for host to accept',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF6C3483),
        behavior:        SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 100),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _openBeauty(BuildContext ctx) {
    final bloc = ctx.read<LiveRoomBloc>();
    showModalBottomSheet(
      context:         ctx,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => BeautyPanel(
        agora:  bloc.agora,
        beauty: bloc.beauty,
      ),
    );
  }

  void _openChat(BuildContext ctx) {
    showModalBottomSheet(
      context:            ctx,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => _ChatInput(
        onSend: (msg) =>
            ctx.read<LiveRoomBloc>().add(SendChatEvent(widget.roomId, msg)),
      ),
    );
  }

  void _openGifts(BuildContext ctx, LiveRoomState state) {
    try {
      int toInt(dynamic v) =>
          v is int ? v : (int.tryParse(v?.toString() ?? '') ?? 0);

      final hostIdFromMap = toInt(state.host?['id']);
      final hostId = hostIdFromMap != 0 ? hostIdFromMap : (state.hostUid ?? 0);
      final isPk = state.pkSession != null;

      int targetId;
      if (state.roomType == RoomType.audioBoard) {
        targetId = hostId;
      } else if (state.isHost) {
        targetId = state.remoteHostUid ?? 0;
      } else {
        targetId = hostId;
      }

      debugPrint('[Gift] tap: type=${state.roomType} isHost=${state.isHost} '
          'inCall=${state.isMeInCall} hostMapId=${state.host?['id']} '
          'hostUid=${state.hostUid} remoteHostUid=${state.remoteHostUid} '
          'target=$targetId pk=$isPk gifts=${state.availableGifts.length}');

      // Never fail silently — open the panel anyway so the user can see it.
      showModalBottomSheet(
        context:            ctx,
        useRootNavigator:   true,
        backgroundColor:    const Color(0xFF1A0A2E),
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => BlocProvider.value(
          value: ctx.read<LiveRoomBloc>(),
          child: GiftPanel(
            roomId:        widget.roomId,
            hostUserId:    targetId,
            pkSession:     isPk ? state.pkSession : null,
            currentRoomId: widget.roomId,
          ),
        ),
      );
    } catch (e, st) {
      debugPrint('[Gift] ERROR: $e\n$st');
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
        content: Text('Gift error: $e'),
        duration: const Duration(seconds: 6),
      ));
    }
  }

  void _endStream(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          // ডার্ক প্রিমিয়াম গ্লাস ব্যাকগ্রাউন্ড
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF181824).withOpacity(0.95),
              const Color(0xFF0D0D14).withOpacity(0.98),
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(
            color: Colors.white.withOpacity(0.12),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // টপ ড্র্যাগ হ্যান্ডেল
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            // স্টাইলিশ ওয়ার্নিং আইকন
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFF2A54).withOpacity(0.12),
                border: Border.all(
                  color: const Color(0xFFFF2A54).withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.power_settings_new_rounded,
                color: Color(0xFFFF2A54),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),

            // টাইটেল
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Colors.white, Color(0xFFE0E0E0)],
              ).createShader(bounds),
              child: const Text(
                'End Broadcast?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // সাব-টাইটেল
            Text(
              'Ending the stream will disconnect all viewers immediately.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),

            // একশন বাটনসমূহ (ভার্টিক্যাল লেআউট)
            Column(
              children: [
                // 'End Stream' প্রধান বাটন
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ctx.read<LiveRoomBloc>().add(LeaveRoomEvent(widget.roomId));
                      context.go('/home');
                    },
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF2A54), Color(0xFFFF523B)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF2A54).withOpacity(0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        child: const Text(
                          'End Stream Now',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 'Keep Streaming' বাটন
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: TextButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(
                          color: Colors.white.withOpacity(0.15),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Text(
                      'Keep Streaming',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showRandomPkInviteDialog(BuildContext ctx, Map<String, dynamic> invite) {
    final pkSessionId    = invite['pk_session_id']     as String? ?? '';
    final challengerName = invite['challenger_name']   as String? ?? 'Unknown';
    final challengerRoom = invite['challenger_room_id'] as String? ?? '';
    final avatar         = invite['challenger_avatar'] as String? ?? '';

    showDialog(
      context:            ctx,
      barrierDismissible: false,
      builder: (_) {
        int _secs = 10;
        return StatefulBuilder(
          builder: (ctx2, setState) {
            // countdown
            Future.delayed(const Duration(seconds: 1), () {
              if (ctx2.mounted && _secs > 0) setState(() => _secs--);
              if (_secs == 0 && ctx2.mounted) {
                Navigator.pop(ctx2);
                ctx.read<LiveRoomBloc>().add(StopRandomPkSearchEvent());
              }
            });
            return AlertDialog(
              backgroundColor: const Color(0xFF1A0A2E),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('⚔️ PK Battle Invite',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(
                  radius: 32,
                  backgroundImage: avatar.isNotEmpty
                      ? NetworkImage(avatar) : null,
                  child: avatar.isEmpty
                      ? const Icon(Icons.person, color: Colors.white)
                      : null,
                ),
                const SizedBox(height: 12),
                Text(challengerName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('wants to PK battle with you!',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13)),
                const SizedBox(height: 16),
                // Countdown ring
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _secs <= 2
                          ? const Color(0xFFE74C3C)
                          : const Color(0xFF9B59B6),
                      width: 3,
                    ),
                  ),
                  child: Center(
                    child: Text('$_secs',
                        style: TextStyle(
                          color: _secs <= 2
                              ? const Color(0xFFE74C3C)
                              : Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        )),
                  ),
                ),
                const SizedBox(height: 4),
                const Text('Auto-reject when timer ends',
                    style: TextStyle(color: Colors.white24, fontSize: 10)),
              ]),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx2);
                    ctx.read<LiveRoomBloc>().add(RespondPkInviteEvent(
                        pkSessionId: pkSessionId, accepted: false));
                    ctx.read<LiveRoomBloc>().add(StopRandomPkSearchEvent());
                  },
                  child: const Text('Decline',
                      style: TextStyle(color: Colors.white38)),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx2);
                    // Respond via WS — reuse existing pk.response
                    ctx.read<LiveRoomBloc>().add(RespondPkInviteEvent(
                        pkSessionId: pkSessionId, accepted: true));
                    ctx.read<LiveRoomBloc>().add(StopRandomPkSearchEvent());
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF9B59B6)),
                  child: const Text('Accept ⚔️',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openYoutubeDialog(BuildContext ctx, LiveRoomState state) {
    final ctrl = TextEditingController(text: state.partyVideoUrl ?? '');
    showDialog(
      context:            ctx,
      barrierDismissible: true,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: const [
          Text('▶️ ', style: TextStyle(fontSize: 16)),
          Text('Play Video for Everyone',
              style: TextStyle(color: Colors.white, fontSize: 15)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller:  ctrl,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText:        'Paste YouTube URL...',
              hintStyle:       const TextStyle(color: Colors.white38),
              filled:          true,
              fillColor:       const Color(0xFF2D1B4E),
              border:          OutlineInputBorder(borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none),
              prefixIcon: const Icon(Icons.link, color: Colors.white38, size: 18),
            ),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
          ),
          if (state.isScreenSharing)
            TextButton(
              onPressed: () {
                ctx.read<LiveRoomBloc>().add(ToggleScreenShareEvent());
                Navigator.pop(ctx);
              },
              child: const Text('Stop', style: TextStyle(color: Color(0xFFE74C3C))),
            ),
          ElevatedButton(
            onPressed: () {
              final url = ctrl.text.trim();
              if (url.isEmpty) return;
              ctx.read<LiveRoomBloc>().add(SetYoutubeUrlEvent(url));
              if (!state.isScreenSharing) {
                ctx.read<LiveRoomBloc>().add(ToggleScreenShareEvent());
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9B59B6)),
            child: Text(state.isScreenSharing ? 'Update' : 'Play',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── Feature 2: Mute co-host sheet ───────────────────────────────────────────
  void _showMuteCoHostSheet(BuildContext ctx, LiveRoomState state) {
    final occupiedSeats = state.seats.where((s) =>
    s.userId != null && s.userId != state.currentUserId).toList();

    if (occupiedSeats.isEmpty) {
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
          content: Text('No co-hosts on seat right now.')));
      return;
    }

    showModalBottomSheet(
      context:         ctx,
      backgroundColor: const Color(0xFF1A0A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Mute / Unmute Co-Host',
                  style: TextStyle(color: Colors.white,
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            ...occupiedSeats.map((seat) => ListTile(
              leading: CircleAvatar(
                backgroundImage: seat.avatarUrl != null
                    ? NetworkImage(seat.avatarUrl!) : null,
                child: seat.avatarUrl == null
                    ? const Icon(Icons.person, color: Colors.white) : null,
              ),
              title: Text(seat.username ?? 'Unknown',
                  style: const TextStyle(color: Colors.white)),
              trailing: seat.isMuted
                  ? ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ctx.read<LiveRoomBloc>().add(MuteCoHostEvent(
                        userId: seat.userId!, mute: false));
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF27AE60)),
                  child: const Text('Unmute'))
                  : ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ctx.read<LiveRoomBloc>().add(MuteCoHostEvent(
                        userId: seat.userId!, mute: true));
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE74C3C)),
                  child: const Text('Mute')),
            )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Feature 4: Increase seat count dialog ────────────────────────────────────
  void _showIncreaseSeatDialog(BuildContext ctx, LiveRoomState state) {
    final current = state.seatCount;
    // Only fixed options: 2, 4, 8, 16 — only those greater than current
    const allOptions = [2, 4, 8, 12, 16];
    final options = allOptions.where((o) => o > current).toList();

    if (options.isEmpty) {
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
          content: Text('Maximum 16 seats reached.')));
      return;
    }

    showModalBottomSheet(
      context:         ctx,
      backgroundColor: const Color(0xFF1A0A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Increase Seats (current: $current)',
                  style: const TextStyle(color: Colors.white,
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const Text('Seats can only be increased, not decreased.',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 8),
            ...options.map((count) => ListTile(
              leading: const Icon(Icons.people_outline, color: Color(0xFF9B59B6)),
              title: Text('$count seats',
                  style: const TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w600)),
              trailing: const Icon(Icons.arrow_forward_ios,
                  color: Colors.white38, size: 14),
              onTap: () {
                Navigator.pop(ctx);
                // Send single event with target count — not multiple +2 events
                ctx.read<LiveRoomBloc>().add(IncreaseSeatCountEvent(targetCount: count));
              },
            )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showLeaveDialog(BuildContext ctx, LiveRoomState state) {
    // Use widget.isHost — more reliable than state.isHost during back press
    if (widget.isHost) {
      _endStream(ctx);
    } else {
      ctx.read<LiveRoomBloc>().add(LeaveRoomEvent(widget.roomId));
      context.go('/home');
    }
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

// ── Draggable Video Box ──────────────────────────────────────────────────────

class _DraggableVideoBox extends StatelessWidget {
  final Offset         offset;
  final ValueChanged<Offset> onDrag;
  final VoidCallback?  onClose;
  final Widget         child;

  const _DraggableVideoBox({
    super.key,
    required this.offset,
    required this.onDrag,
    required this.child,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: offset.dx,
      top:  offset.dy,
      child: GestureDetector(
        onPanUpdate: (d) => onDrag(Offset(
          (offset.dx + d.delta.dx).clamp(0, MediaQuery.of(context).size.width  - 200),
          (offset.dy + d.delta.dy).clamp(0, MediaQuery.of(context).size.height - 150),
        )),
        child: Container(
          width:  220,
          height: 140,
          decoration: BoxDecoration(
            color:        Colors.black,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF9B59B6), width: 1.5),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 12),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
              children: [
                child,
                // Drag handle bar
                Positioned(
                  top: 0, left: 0, right: 0,
                  child: Container(
                    height: 24,
                    color:  Colors.black.withOpacity(0.6),
                    child: Row(children: [
                      const SizedBox(width: 8),
                      const Icon(Icons.drag_indicator, color: Colors.white38, size: 14),
                      const Spacer(),
                      if (onClose != null)
                        GestureDetector(
                          onTap: onClose,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close, color: Colors.white70, size: 14),
                          ),
                        ),
                      const SizedBox(width: 4),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── YouTube WebView ───────────────────────────────────────────────────────────

class _YoutubeWebView extends StatefulWidget {
  final String url;
  const _YoutubeWebView({required this.url});
  @override
  State<_YoutubeWebView> createState() => _YoutubeWebViewState();
}

class _YoutubeWebViewState extends State<_YoutubeWebView> {
  late final WebViewController _ctrl;

  String _toEmbedUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return raw;
    String? id;
    if (uri.host.contains('youtu.be')) {
      id = uri.pathSegments.firstOrNull;
    } else if (uri.queryParameters.containsKey('v')) {
      id = uri.queryParameters['v'];
    }
    if (id != null && id.isNotEmpty) {
      // Use youtube-nocookie for better WebView compatibility
      // origin param helps with embed restrictions
      return 'https://www.youtube-nocookie.com/embed/$id'
          '?autoplay=1&playsinline=1&controls=1&rel=0&modestbranding=1';
    }
    return raw;
  }

  @override
  void initState() {
    super.initState();
    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        // Desktop user agent — YouTube embed works better with it
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
            'AppleWebKit/537.36 (KHTML, like Gecko) '
            'Chrome/120.0.0.0 Safari/537.36',
      )
      ..setBackgroundColor(Colors.black)
      ..loadRequest(Uri.parse(_toEmbedUrl(widget.url)));
  }

  @override
  void didUpdateWidget(_YoutubeWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _ctrl.loadRequest(Uri.parse(_toEmbedUrl(widget.url)));
    }
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _ctrl);
}

// ── Connecting Screen ────────────────────────────────────────────────────────

class _ConnectingScreen extends StatefulWidget {
  final String? avatarUrl;
  /// Non-null when the join failed: shows a message + Retry button in place
  /// of the spinner.
  final VoidCallback? onRetry;
  const _ConnectingScreen({this.avatarUrl, this.onRetry});

  @override
  State<_ConnectingScreen> createState() => _ConnectingScreenState();
}

class _ConnectingScreenState extends State<_ConnectingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _rotateCtrl;
  late Animation<double>   _pulse1;
  late Animation<double>   _pulse2;
  late Animation<double>   _pulse3;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _rotateCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(seconds: 8),
    )..repeat();

    // Staggered pulse rings
    _pulse1 = Tween<double>(begin: 0.85, end: 1.4).animate(
      CurvedAnimation(
        parent: _pulseCtrl,
        curve:  const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    _pulse2 = Tween<double>(begin: 0.85, end: 1.6).animate(
      CurvedAnimation(
        parent: _pulseCtrl,
        curve:  const Interval(0.15, 0.75, curve: Curves.easeOut),
      ),
    );
    _pulse3 = Tween<double>(begin: 0.85, end: 1.9).animate(
      CurvedAnimation(
        parent: _pulseCtrl,
        curve:  const Interval(0.3, 0.9, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _rotateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size   = MediaQuery.of(context).size;
    final avatar = widget.avatarUrl;

    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Blurred background ──────────────────────────────────────────────
        if (avatar != null)
          Image.network(
            avatar,
            fit:         BoxFit.cover,
            width:       size.width,
            height:      size.height,
            errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0F0A1A)),
          )
        else
          Container(color: const Color(0xFF0F0A1A)),

        // Dark overlay
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin:  Alignment.topCenter,
              end:    Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.5),
                Colors.black.withOpacity(0.75),
                Colors.black.withOpacity(0.9),
              ],
            ),
          ),
        ),

        // ── Blur effect ─────────────────────────────────────────────────────
        if (avatar != null)
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 25, sigmaY: 25),
              child:  Container(color: Colors.black.withOpacity(0.3)),
            ),
          ),

        // ── Pulsing rings + center avatar ───────────────────────────────────
        Center(
          child: AnimatedBuilder(
            animation: _pulseCtrl,
            builder:   (_, __) {
              const baseSize = 110.0;
              return SizedBox(
                width:  baseSize * 2.2,
                height: baseSize * 2.2,
                child:  Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer ring 3
                    _PulseRing(
                      scale:   _pulse3.value,
                      opacity: (1 - _pulse3.value / 1.9).clamp(0.0, 0.5),
                      size:    baseSize,
                      color:   const Color(0xFF7DE0E8),
                    ),
                    // Outer ring 2
                    _PulseRing(
                      scale:   _pulse2.value,
                      opacity: (1 - _pulse2.value / 1.6).clamp(0.0, 0.6),
                      size:    baseSize,
                      color:   Colors.white,
                    ),
                    // Inner ring 1
                    _PulseRing(
                      scale:   _pulse1.value,
                      opacity: (1 - _pulse1.value / 1.4).clamp(0.0, 0.7),
                      size:    baseSize,
                      color:   Colors.white,
                    ),

                    // ── Rotating gradient border ───────────────────────────
                    AnimatedBuilder(
                      animation: _rotateCtrl,
                      builder:   (_, child) => Transform.rotate(
                        angle: _rotateCtrl.value * 2 * 3.14159,
                        child: child,
                      ),
                      child: Container(
                        width:     baseSize + 8,
                        height:    baseSize + 8,
                        decoration: const BoxDecoration(
                          shape:    BoxShape.circle,
                          gradient: SweepGradient(
                            colors: [
                              Color(0xFF7DE0E8),
                              Colors.white,
                              Color(0xFF7DE0E8),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ── Center avatar ──────────────────────────────────────
                    Container(
                      width:      baseSize,
                      height:     baseSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF1A1A22),
                        boxShadow: [
                          BoxShadow(
                            color:      const Color(0xFF7DE0E8).withOpacity(0.45),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: avatar != null
                            ? Image.network(
                          avatar,
                          fit:          BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                          const Icon(Icons.person,
                              color: Colors.white54, size: 48),
                        )
                            : const Icon(Icons.person,
                            color: Colors.white54, size: 48),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        // ── Connecting label ────────────────────────────────────────────────
        Positioned(
          bottom: MediaQuery.of(context).size.height * 0.30,
          left: 0, right: 0,
          child: Column(
            children: [
              Text(
                widget.onRetry == null
                    ? 'Connecting to live room…'
                    : "Couldn't connect to the live room",
                style: const TextStyle(
                  color:      Colors.white,
                  fontSize:   14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 14),
              if (widget.onRetry == null)
                SizedBox(
                  width: 24, height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                        const Color(0xFF7DE0E8).withOpacity(0.85)),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: widget.onRetry,
                  icon:  const Icon(Icons.refresh, size: 18),
                  label: const Text('Retry'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF7DE0E8),
                    side: const BorderSide(color: Color(0xFF7DE0E8)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PulseRing extends StatelessWidget {
  final double scale;
  final double opacity;
  final double size;
  final Color  color;

  const _PulseRing({
    required this.scale,
    required this.opacity,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Transform.scale(
    scale: scale,
    child: Container(
      width:  size,
      height: size,
      decoration: BoxDecoration(
        shape:  BoxShape.circle,
        border: Border.all(
          color: color.withOpacity(opacity),
          width: 2.5,
        ),
      ),
    ),
  );
}

class _AudioBg extends StatelessWidget {
  final Map<String, dynamic>? host;
  final RoomType              roomType;
  final String?               bgUrl;
  const _AudioBg({
    required this.host,
    required this.roomType,
    this.bgUrl,
  });

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (bgUrl != null)
        Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: CachedNetworkImageProvider(bgUrl!),
              fit:   BoxFit.cover,
            ),
          ),
        )
      else
        const _DefaultAudioBackground(),
      if (roomType == RoomType.audio)
        _AudioHostBanner(host: host),
    ],
  );
}

// ── Default Audio/Audio-Board Background ────────────────────────────────────
// Shown whenever the host hasn't picked a custom background. Deep gradient +
// soft glows + gently twinkling stars — no network image needed.

class _DefaultAudioBackground extends StatefulWidget {
  const _DefaultAudioBackground();

  @override
  State<_DefaultAudioBackground> createState() => _DefaultAudioBackgroundState();
}

class _DefaultAudioBackgroundState extends State<_DefaultAudioBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_Star> _stars;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync:    this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _stars = List.generate(50, (i) => _Star.random(i));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Base image — the temple/storm artwork, with a gradient fallback
        // in case the asset hasn't been added to pubspec.yaml yet
        Positioned.fill(
          child: Image.asset(
            'assets/images/default_room_bg.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin:  Alignment.topCenter,
                  end:    Alignment.bottomCenter,
                  colors: [
                    Color(0xFF241454),
                    Color(0xFF1B0F3A),
                    Color(0xFF0A0715),
                  ],
                  stops: [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
        ),

        // Pulsing cyan glow — top center, echoes the artwork's lightning
        Positioned(
          top: -100, left: 0, right: 0,
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) {
              final pulse = 0.55 + 0.20 *
                  (0.5 + 0.5 * math.sin(_ctrl.value * 2 * math.pi));
              return Center(
                child: Container(
                  width:  340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF6EC6FF).withOpacity(pulse * 0.30),
                        const Color(0xFF6EC6FF).withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Warm golden glow — lower right, for depth and contrast
        Positioned(
          bottom: -70, right: -50,
          child: Container(
            width:  260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFFFC978).withOpacity(0.14),
                  const Color(0xFFFFC978).withOpacity(0.0),
                ],
              ),
            ),
          ),
        ),

        // Cool teal glow — lower left, mirrors the golden glow
        Positioned(
          bottom: -60, left: -60,
          child: Container(
            width:  220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF6CE0FF).withOpacity(0.10),
                  const Color(0xFF6CE0FF).withOpacity(0.0),
                ],
              ),
            ),
          ),
        ),

        // Gently twinkling stars
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => CustomPaint(
            painter: _StarfieldPainter(stars: _stars, t: _ctrl.value),
            size: Size.infinite,
          ),
        ),

        // Slow-drifting mist/clouds — subtle atmospheric movement
        const _CloudLayer(),
      ],
    );
  }
}

class _Star {
  final double dx, dy, radius, phase, speed;
  const _Star(this.dx, this.dy, this.radius, this.phase, this.speed);

  factory _Star.random(int seed) {
    final rnd = math.Random(seed * 97 + 13);
    return _Star(
      rnd.nextDouble(),
      rnd.nextDouble() * 0.8, // keep most stars in the upper 4/5 of the screen
      0.6 + rnd.nextDouble() * 1.6,
      rnd.nextDouble() * 2 * math.pi,
      0.5 + rnd.nextDouble() * 1.2,
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  final List<_Star> stars;
  final double       t;
  const _StarfieldPainter({required this.stars, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final s in stars) {
      final twinkle = 0.35 + 0.65 *
          (0.5 + 0.5 * math.sin((t * 2 * math.pi * s.speed) + s.phase));
      paint.color = Colors.white.withOpacity(twinkle.clamp(0.15, 1.0) * 0.85);
      canvas.drawCircle(
        Offset(s.dx * size.width, s.dy * size.height),
        s.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter old) => old.t != t;
}

// ── Drifting Cloud / Mist Layer ──────────────────────────────────────────────
// A handful of soft, blurred puffs that slowly drift sideways and loop —
// gives the background subtle atmospheric movement, like slow-moving night mist.

class _CloudLayer extends StatefulWidget {
  const _CloudLayer();

  @override
  State<_CloudLayer> createState() => _CloudLayerState();
}

class _CloudLayerState extends State<_CloudLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_CloudPuff> _puffs;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync:    this,
      duration: const Duration(seconds: 40),
    )..repeat();
    _puffs = List.generate(6, (i) => _CloudPuff.random(i));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => CustomPaint(
        painter: _CloudPainter(puffs: _puffs, t: _ctrl.value),
        size:    Size.infinite,
      ),
    );
  }
}

class _CloudPuff {
  final double y, width, height, speed, startX, opacity;
  const _CloudPuff(
      this.y, this.width, this.height, this.speed, this.startX, this.opacity,
      );

  factory _CloudPuff.random(int seed) {
    final rnd = math.Random(seed * 53 + 7);
    return _CloudPuff(
      0.04 + rnd.nextDouble() * 0.30, // stay mostly in the upper third — like sky mist
      0.55 + rnd.nextDouble() * 0.55, // width, relative to screen width
      0.09 + rnd.nextDouble() * 0.07, // height, relative to screen height
      0.35 + rnd.nextDouble() * 0.7,  // drift speed multiplier
      rnd.nextDouble(),               // random starting x position (0..1)
      0.05 + rnd.nextDouble() * 0.06, // kept low so it stays subtle
    );
  }
}

class _CloudPainter extends CustomPainter {
  final List<_CloudPuff> puffs;
  final double           t;
  const _CloudPainter({required this.puffs, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in puffs) {
      final cloudW = p.width * size.width;
      final cloudH = p.height * size.height;

      // Drift left → right, wrapping back around once fully off-screen.
      final travel = size.width + cloudW;
      final x = ((p.startX * travel) + t * p.speed * travel) % travel - cloudW / 2;
      final y = p.y * size.height;

      final paint = Paint()
        ..color      = Colors.white.withOpacity(p.opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cloudH * 0.6);

      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: cloudW, height: cloudH),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CloudPainter old) => old.t != t;
}

class _AudioHostBanner extends StatelessWidget {
  final Map<String, dynamic>? host;
  const _AudioHostBanner({required this.host});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width:  100,
          height: 100,
          decoration: BoxDecoration(
            shape:  BoxShape.circle,
            color:  const Color(0xFF2D1B4E),
            border: Border.all(
                color: const Color(0xFFFFD700), width: 3),
            image: host?['avatar_url'] != null
                ? DecorationImage(
              image: NetworkImage(host!['avatar_url'] as String),
              fit:   BoxFit.cover,
            )
                : null,
          ),
          child: host?['avatar_url'] == null
              ? const Icon(Icons.mic,
              color: Color(0xFFFFD700), size: 44)
              : null,
        ),
        const SizedBox(height: 14),
        Text(
          host?['username'] as String? ?? 'Host',
          style: const TextStyle(
            color:      Colors.white,
            fontSize:   18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mic, color: Color(0xFF27AE60), size: 14),
            SizedBox(width: 4),
            Text('Audio Live',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ],
    ),
  );
}

String _fmtCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}

class _TopBar extends StatelessWidget {
  final LiveRoomState state;
  final VoidCallback  onClose;
  final VoidCallback? onFollow;   // same FollowHostEvent as before (null for host)
  const _TopBar({required this.state, required this.onClose, this.onFollow});

  // ── Top gifters modal ────────────────────────────────────────────────────────
  void _showTopGifters(BuildContext context, String roomId) {
    final hostId = state.host?['id']?.toString() ?? '';
    if (hostId.isEmpty) return;

    showModalBottomSheet(
      context:            context,
      backgroundColor:    const Color(0xFF13131A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _GiftersPanel(hostId: hostId),
    );
  }

  String _fmtNum(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  void _showViewers(BuildContext context, LiveRoomState state) {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      useSafeArea:        true,
      builder: (_) => BlocProvider.value(
        value: context.read<LiveRoomBloc>(),
        child: _ViewersSheet(
          currentUserId: state.currentUserId,
          roomId:        state.roomId,
          isHost:        state.isHost,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isVideo  = state.roomType == RoomType.video;
    final top      = MediaQuery.of(context).padding.top;
    final title    = state.host?['display_name'] as String?
        ?? state.host?['username'] as String? ?? '';
    final verified = state.host?['is_verified'] == true;
    final showFollow = onFollow != null && !state.isFollowingHost;

    return Padding(
      padding: EdgeInsets.fromLTRB(10, top + 6, 10, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Row 1: host pill + Follow | viewers + count + close ────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween, // X always at the far right
            children: [
              Flexible(
                child: GestureDetector(
                  onTap: () => _showViewers(context, state),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(3, 3, 4, 3),
                    decoration: BoxDecoration(
                      color:        Colors.black.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Stack(clipBehavior: Clip.none, children: [
                        FramedAvatar(
                          avatarUrl: state.host?['avatar_url'] as String?,
                          frameUrl:  state.host?['frame_url']  as String? ?? state.hostFrameUrl,
                          size:      40,
                        ),
                        if (state.isPasswordProtected)
                          Positioned(
                            right: -2, bottom: -2,
                            child: Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: const BoxDecoration(
                                  color: Color(0xFF13131A), shape: BoxShape.circle),
                              child: const Icon(Icons.lock_rounded, color: Color(0xFF7DE0E8), size: 10),
                            ),
                          ),
                      ]),
                      const SizedBox(width: 6),
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 40, maxWidth: 110),
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              Flexible(
                                child: Text(title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white, fontSize: 13.5,
                                      fontWeight: FontWeight.w800, height: 1.15,
                                    )),
                              ),
                              if (verified) ...[
                                const SizedBox(width: 3),
                                const Icon(Icons.verified_rounded, color: Color(0xFF2F9BFF), size: 15),
                              ],
                            ]),
                            const SizedBox(height: 2),
                            // Diamonds received — tap shows top gifters
                            GestureDetector(
                              onTap: () => _showTopGifters(context, state.roomId),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                // 19 dp: column (name + amount) stays < 40 dp avatar,
                                // so the pill height is unchanged.
                                const DiamondIcon(size: 19),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(_fmtCount(state.hostDiamondBalance),
                                      maxLines: 1,
                                      overflow: TextOverflow.clip,
                                      softWrap: false,
                                      style: const TextStyle(
                                        color: Colors.white, fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      )),
                                ),
                              ]),
                            ),
                          ],
                        ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (showFollow)
                        GestureDetector(
                          onTap: onFollow,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: const LinearGradient(
                                  colors: [Color(0xFFFF4D8D), Color(0xFFFF2D78)]),
                              boxShadow: [
                                BoxShadow(color: const Color(0xFFFF2D78).withOpacity(0.45), blurRadius: 8),
                              ],
                            ),
                            child: const Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.add_rounded, color: Colors.white, size: 15),
                              SizedBox(width: 1),
                              Text('Follow',
                                  style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
                            ]),
                          ),
                        )
                      else
                        const SizedBox(width: 6),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              Row(mainAxisSize: MainAxisSize.min, children: [
              // Two overlapping viewer avatars (latest joiners, with their frame)
              if (state.activeViewers.isNotEmpty)
                GestureDetector(
                  onTap: () => _showViewers(context, state),
                  child: Builder(builder: (_) {
                    // only viewers — the host's own picture is never shown here
                    final hostId = state.host?['id']?.toString();
                    final recent = state.activeViewers
                        .where((v) => v['user_id']?.toString() != hostId)
                        .toList()
                        .reversed
                        .take(2)
                        .toList();
                    if (recent.isEmpty) return const SizedBox.shrink();
                    return SizedBox(
                      width: recent.length > 1 ? 54 : 34,
                      height: 34,
                      child: Stack(clipBehavior: Clip.none, children: [
                        for (var i = recent.length - 1; i >= 0; i--)
                          Positioned(
                            left: i * 20.0,
                            child: FramedAvatar(
                              avatarUrl: recent[i]['avatar_url'] as String? ?? recent[i]['avatar'] as String?,
                              frameUrl:  (recent[i]['frame_url'] as String?)?.isNotEmpty == true
                                  ? recent[i]['frame_url'] as String?
                                  : null,
                              size: 34,
                            ),
                          ),
                      ]),
                    );
                  }),
                ),
              const SizedBox(width: 6),

              // Viewer count
              GestureDetector(
                onTap: () => _showViewers(context, state),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.remove_red_eye_outlined, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(_fmtNum(state.viewerCount),
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
              const SizedBox(width: 4),

              // Close
              GestureDetector(
                onTap: onClose,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, color: Colors.white, size: 26),
                ),
              ),
              ]),
            ],
          ),

          // Video rooms: ranking row + LIVE/timer row (audio rooms keep the
          // compact bar because the seat board sits right below it).
          if (isVideo) ...[
            const SizedBox(height: 6),
            // ── Row 2: Top 1 · Hourly Ranking | Explore ───────────────────────
            Row(children: [
              _GlassChip(
                icon: const Text('👍', style: TextStyle(fontSize: 13)),
                label: 'Top 1',
                onTap: () => _showTopGifters(context, state.roomId),
              ),
              const SizedBox(width: 8),
              _GlassChip(
                icon: const Icon(Icons.star_rounded, color: Color(0xFFFFC83D), size: 17),
                label: 'Hourly Ranking',
                onTap: () => context.push('/leaderboard'),
              ),
              const Spacer(),
              if (!state.isHost)
                _GlassChip(
                  icon: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFB57BFF), size: 16),
                  label: 'Explore',
                  trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 16),
                  onTap: () => context.push('/discover'),
                ),
            ]),
            const SizedBox(height: 6),
            // ── Row 3: LIVE + timer | championship card ───────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // LIVE badge + live time: ONLY the host (the one who opened the live)
                if (state.isHost)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: const LinearGradient(colors: [Color(0xFFFF3D7F), Color(0xFFFF2D55)]),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.circle, color: Colors.white, size: 7),
                    SizedBox(width: 5),
                    Text('LIVE',
                        style: TextStyle(color: Colors.white, fontSize: 15,
                            fontWeight: FontWeight.w900, letterSpacing: 0.3)),
                  ]),
                ),
                // Live time — host only (viewers don't see it). Computed from
                // the server's started_at (was: a counter from screen open that
                // lost time in background and reset on rebuild).
                if (state.isHost) ...[
                  const SizedBox(width: 6),
                  _LiveTimer(startedAt: state.roomStartedAt, compact: true),
                ],
                const Spacer(),
                _ChampionshipCard(onTap: () => context.push('/leaderboard')),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ── Top-bar helpers ─────────────────────────────────────────────────────────

class _GlassChip extends StatelessWidget {
  final Widget icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  const _GlassChip({required this.icon, required this.label, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.42),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            icon,
            const SizedBox(width: 5),
            Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
            if (trailing != null) trailing!,
          ]),
        ),
      );
}

class _ChampionshipCard extends StatelessWidget {
  final VoidCallback onTap;
  const _ChampionshipCard({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 150,
          padding: const EdgeInsets.fromLTRB(9, 6, 4, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF3A1C9E), Color(0xFF7B3FF2), Color(0xFFB84DFF)],
            ),
            border: Border.all(color: const Color(0xFFC9A6FF).withOpacity(0.7)),
          ),
          child: const Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Live Star\nChampionship',
                      style: TextStyle(color: Colors.white, fontSize: 12,
                          fontWeight: FontWeight.w800, height: 1.15)),
                  SizedBox(height: 2),
                  Text('Join Now >',
                      style: TextStyle(color: Color(0xFF7FD3FF), fontSize: 10.5, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Text('🏆', style: TextStyle(fontSize: 30)),
          ]),
        ),
      );
}


class _CinematicOverlay extends StatelessWidget {
  const _CinematicOverlay();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 130,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin:  Alignment.topCenter,
              end:    Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.55),
                Colors.transparent,
              ],
            ),
          ),
        ),
        const Spacer(),
        Container(
          height: 220,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin:  Alignment.bottomCenter,
              end:    Alignment.topCenter,
              colors: [
                Colors.black.withOpacity(0.75),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final Widget child;
  const _Pill({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color:        Colors.black.withOpacity(0.42),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white.withOpacity(0.10)),
    ),
    child: child,
  );
}

class _ChatInput extends StatefulWidget {
  final ValueChanged<String> onSend;
  const _ChatInput({required this.onSend});
  @override
  State<_ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<_ChatInput> {
  final _ctrl = TextEditingController();
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        color:   const Color(0xFF1A0A2E),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                autofocus:  true,
                style:      const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText:  'Say something…',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled:    true,
                  fillColor: Colors.white10,
                  border:    OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide:   BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                if (_ctrl.text.trim().isNotEmpty) {
                  widget.onSend(_ctrl.text.trim());
                  Navigator.pop(context);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFFFD700),
                ),
                child: const Icon(Icons.send,
                    color: Colors.black, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Call participant thumbnail tile ──────────────────────────────────────────

class _ParticipantTile extends StatelessWidget {
  final CallParticipant participant;
  final double          height;
  final AgoraService    agora;
  final String          channelId;
  final bool            isHost;
  final LiveRoomBloc    bloc;
  final String          currentUserId;

  const _ParticipantTile({
    required this.participant,
    this.height = 130,
    required this.agora,
    required this.channelId,
    required this.isHost,
    required this.bloc,
    required this.currentUserId,
  });

  /// My own tile follows my local camera toggle (Agora never reports my own
  /// stream back to me); everyone else follows the participant list.
  bool get _cameraOff => participant.userId == currentUserId
      ? bloc.state.isCameraOff
      : participant.isCameraOff;

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  90,
      height: height,
      decoration: BoxDecoration(
        color:        const Color(0xFF1A0A2E),
        borderRadius: BorderRadius.circular(10),
        border:       Border.all(color: const Color(0xFFFFD700), width: 1.5),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 8),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Remote video or avatar fallback
            if (!_cameraOff && agora.isInitialized)
            // Show local preview for self, remote view for others
              participant.userId == currentUserId
                  ? agora.localVideoView()
                  : agora.remoteVideoView(participant.uid, channelId)
            else
              Container(
                color: const Color(0xFF2D1B4E),
                child: Center(
                  child: CircleAvatar(
                    radius: 22,
                    backgroundImage: participant.avatarUrl != null
                        ? NetworkImage(participant.avatarUrl!)
                        : null,
                    backgroundColor: const Color(0xFF6C3483),
                    child: participant.avatarUrl == null
                        ? Text(
                      participant.username.isNotEmpty
                          ? participant.username[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 16),
                    )
                        : null,
                  ),
                ),
              ),

            // Camera off overlay
            if (_cameraOff)
              Container(
                color: Colors.black54,
                child: const Center(
                  child: Icon(Icons.videocam_off,
                      color: Colors.white38, size: 18),
                ),
              ),

            // Name bar at bottom
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin:  Alignment.topCenter,
                    end:    Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.8),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        participant.username,
                        style: const TextStyle(
                          color: Colors.white, fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (participant.isMuted)
                      const Icon(Icons.mic_off,
                          color: Color(0xFFE74C3C), size: 10),
                  ],
                ),
              ),
            ),

            // Host kick button
            if (isHost)
              Positioned(
                top: 4, right: 4,
                child: GestureDetector(
                  onTap: () =>
                      bloc.add(KickFromCallEvent(participant.userId)),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color:  Colors.black54,
                      shape:  BoxShape.circle,
                    ),
                    child: const Icon(Icons.close,
                        color: Colors.white70, size: 11),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Call request dialog (shown to host) ──────────────────────────────────────

class _CallRequestDialog extends StatelessWidget {
  final CallRequest request;
  const _CallRequestDialog({required this.request});

  @override
  Widget build(BuildContext context) {
    // seat_call_fix_v1: the request was cancelled by the user, expired, or
    // the user left → this dialog closes (no accept on a dead request).
    return BlocListener<LiveRoomBloc, LiveRoomState>(
      listenWhen: (p, c) => p.callRequestIds != c.callRequestIds,
      listener: (ctx, s) {
        if (!s.callRequestIds.contains(request.userId) &&
            (ModalRoute.of(ctx)?.isCurrent ?? false)) {
          Navigator.of(ctx).pop();
        }
      },
      child: _buildDialog(context),
    );
  }

  Widget _buildDialog(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        const Color(0xFF1A0A2E),
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: const Color(0xFF6C3483)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('📹 Call Join Request',
              style: TextStyle(
                color:      Colors.white,
                fontSize:   16,
                fontWeight: FontWeight.bold,
              )),
          const SizedBox(height: 16),
          CircleAvatar(
            radius: 28,
            backgroundImage: request.avatarUrl != null
                ? NetworkImage(request.avatarUrl!)
                : null,
            backgroundColor: const Color(0xFF2D1B4E),
            child: request.avatarUrl == null
                ? Text(
              request.username.isNotEmpty
                  ? request.username[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                  color: Colors.white, fontSize: 20),
            )
                : null,
          ),
          const SizedBox(height: 10),
          Text(request.username,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('wants to join your video call',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    context.read<LiveRoomBloc>().add(
                      RespondCallRequestEvent(
                        userId:   request.userId,
                        accepted: false,
                      ),
                    );
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    side:            const BorderSide(color: Colors.white24),
                    foregroundColor: Colors.white54,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    context.read<LiveRoomBloc>().add(
                      RespondCallRequestEvent(
                        userId:   request.userId,
                        accepted: true,
                      ),
                    );
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF27AE60),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10))),
                  child: const Text('Accept'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── In-call control bar for co-broadcaster ────────────────────────────────────

class _InCallBar extends StatelessWidget {
  final bool         isMuted;
  final bool         isCameraOff;
  final LiveRoomBloc bloc;

  const _InCallBar({
    required this.isMuted,
    required this.isCameraOff,
    required this.bloc,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color:        Colors.black.withOpacity(0.7),
          borderRadius: BorderRadius.circular(30),
          border:       Border.all(color: const Color(0xFFFFD700)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CallCtrlBtn(
              icon:  isMuted ? Icons.mic_off : Icons.mic_none,
              color: isMuted ? const Color(0xFFE74C3C) : Colors.white,
              onTap: () => bloc.add(CallToggleMuteEvent()),
            ),
            const SizedBox(width: 12),
            _CallCtrlBtn(
              icon:  isCameraOff ? Icons.videocam_off : Icons.videocam_outlined,
              color: isCameraOff ? const Color(0xFFE74C3C) : Colors.white,
              onTap: () => bloc.add(CallToggleCameraEvent()),
            ),
            const SizedBox(width: 12),
            _CallCtrlBtn(
              icon:  Icons.call_end,
              color: const Color(0xFFE74C3C),
              label: 'Leave',
              onTap: () => bloc.add(LeaveCallEvent()),
            ),
          ],
        ),
      ),
    );
  }
}

class _CallCtrlBtn extends StatelessWidget {
  final IconData     icon;
  final Color        color;
  final String?      label;
  final VoidCallback onTap;
  const _CallCtrlBtn({
    required this.icon,
    required this.color,
    required this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width:  40,
          height: 40,
          decoration: BoxDecoration(
            color:  color.withOpacity(0.15),
            shape:  BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.5)),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        if (label != null) ...[
          const SizedBox(height: 2),
          Text(label!,
              style: TextStyle(color: color, fontSize: 9)),
        ],
      ],
    ),
  );
}

// ── Viewers Sheet ─────────────────────────────────────────────────────────────

class _ViewersSheet extends StatefulWidget {
  final String currentUserId;
  final String roomId;
  final bool   isHost;

  const _ViewersSheet({
    required this.currentUserId,
    required this.roomId,
    this.isHost = false,
  });

  @override
  State<_ViewersSheet> createState() => _ViewersSheetState();
}

class _ViewersSheetState extends State<_ViewersSheet> {
  final _roomApi = getIt<RoomApi>();

  List<Map<String, dynamic>> _viewers    = [];
  bool                       _loading    = true;
  final Map<String, bool>    _followState  = {};
  final Set<String>          _loadingUsers = {};

  @override
  void initState() {
    super.initState();
    _loadViewers();
  }

  Future<void> _loadViewers() async {
    setState(() => _loading = true);
    try {
      final list = await _roomApi.getRoomViewers(widget.roomId);
      if (mounted) setState(() {
        _viewers = list;
        for (final v in list) {
          final id = v['user_id']?.toString() ?? v['id']?.toString() ?? '';
          _followState[id] = v['is_following'] as bool? ?? false;
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFollow(String userId, bool isFollowing) async {
    setState(() {
      _loadingUsers.add(userId);
      _followState[userId] = !isFollowing;
    });
    try {
      final api = getIt<AuthApi>();
      if (isFollowing) {
        await api.unfollowUser(userId);
      } else {
        await api.followUser(userId);
      }
    } catch (_) {
      if (mounted) setState(() => _followState[userId] = isFollowing);
    }
    if (mounted) setState(() => _loadingUsers.remove(userId));
  }

  int _displayId(dynamic id) {
    final n = int.tryParse(id.toString()) ?? 0;
    return 845200 + n;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: const BoxDecoration(
        color:        Color(0xFF1A0A2E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            width:  40, height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),

          // Title
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.remove_red_eye_outlined,
                  color: Color(0xFFFFD700), size: 16),
              const SizedBox(width: 6),
              Text(
                _loading ? 'Viewers' : '${_viewers.length} Watching',
                style: const TextStyle(
                    color: Colors.white, fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(color: Colors.white12),

          // List
          Expanded(
            child: _viewers.isEmpty
                ? const Center(
                child: Text('No viewers yet',
                    style: TextStyle(color: Colors.white38)))
                : ListView.separated(
              padding:     const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 4),
              itemCount:   _viewers.length,
              separatorBuilder: (_, __) =>
              const Divider(color: Colors.white10, height: 1),
              itemBuilder: (_, i) {
                final v          = _viewers[i];
                final id         = v['user_id']?.toString() ??
                    v['id']?.toString() ?? '';
                final username   = v['username']   as String? ?? '';
                final avatarUrl  = v['avatar']     as String? ??
                    v['avatar_url'] as String?;
                final frameUrl   = v['frame_url']  as String?;
                final level      = v['level']      as int? ?? 1;
                final isMe       = id == widget.currentUserId;
                final isFollowing = _followState[id] ?? false;
                final isLoading   = _loadingUsers.contains(id);

                final fixedAvatar = avatarUrl != null &&
                    avatarUrl.isNotEmpty
                    ? (avatarUrl.startsWith('http')
                    ? avatarUrl
                    : 'https://$avatarUrl')
                    : null;

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4, vertical: 2),
                  onTap: () => ShortProfileSheet.show(context, id),
                  leading: Stack(
                    children: [
                      FramedAvatar(
                        avatarUrl: fixedAvatar,
                        frameUrl:  frameUrl,
                        size:      40,
                      ),
                      // Level badge
                      Positioned(
                        bottom: 0, right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 3, vertical: 1),
                          decoration: BoxDecoration(
                            color:        const Color(0xFF6C3483),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('$level',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  title: Text(
                    username,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                      'ID: ${_displayId(id)}',
                      style: const TextStyle(
                          color: Color(0xFF9B59B6), fontSize: 10)),
                  trailing: isMe
                      ? const Text('You',
                      style: TextStyle(
                          color: Colors.white38, fontSize: 11))
                      : (widget.isHost || context.read<LiveRoomBloc>().state.canModerate) // audio_board_v3: admins too
                      ? _HostViewerActions(
                    userId:   id,
                    username: username,
                    bloc:     context.read<LiveRoomBloc>(),
                  )
                      : isLoading
                      ? const SizedBox(
                    width: 60, height: 28,
                    child: Center(child: SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFFFD700)),
                    )),
                  )
                      : GestureDetector(
                    onTap: () =>
                        _toggleFollow(id, isFollowing),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: isFollowing
                            ? Colors.white10
                            : const Color(0xFF6C3483),
                        borderRadius:
                        BorderRadius.circular(14),
                        border: isFollowing
                            ? Border.all(
                            color: Colors.white24)
                            : null,
                      ),
                      child: Text(
                        isFollowing ? 'Following' : 'Follow',
                        style: TextStyle(
                          color: isFollowing
                              ? Colors.white54
                              : Colors.white,
                          fontSize:   11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Gifters Panel ────────────────────────────────────────────────────────────────

class _GiftersPanel extends StatefulWidget {
  final String hostId;
  const _GiftersPanel({required this.hostId});

  @override
  State<_GiftersPanel> createState() => _GiftersPanelState();
}

class _GiftersPanelState extends State<_GiftersPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand:           false,
      initialChildSize: 0.55,
      maxChildSize:     0.90,
      builder: (_, ctrl) => Column(children: [
        // Handle
        Container(width: 36, height: 4, margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(color: Colors.white24,
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 10),
        // Title
        const Text('💎 Top Gifters',
            style: TextStyle(color: Colors.white,
                fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        // Tabs
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color:        const Color(0xFF0F0A1A),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TabBar(
            controller:   _tabs,
            indicator:    BoxDecoration(
              color:        const Color(0xFF9B59B6),
              borderRadius: BorderRadius.circular(10),
            ),
            labelColor:       Colors.white,
            unselectedLabelColor: Colors.white38,
            labelStyle:   const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: const [
              Tab(text: 'This Month'),
              Tab(text: 'This Week'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Tab views
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _GiftersList(hostId: widget.hostId, period: 'monthly'),
              _GiftersList(hostId: widget.hostId, period: 'weekly'),
            ],
          ),
        ),
      ]),
    );
  }
}

// ── Paginated gifter list ─────────────────────────────────────────────────────

class _GiftersList extends StatefulWidget {
  final String hostId;
  final String period; // monthly | weekly
  const _GiftersList({required this.hostId, required this.period});

  @override
  State<_GiftersList> createState() => _GiftersListState();
}

class _GiftersListState extends State<_GiftersList>
    with AutomaticKeepAliveClientMixin {
  final _items     = <Map<String, dynamic>>[];
  final _scroll    = ScrollController();
  int  _page       = 1;
  bool _loading    = false;
  bool _hasMore    = true;
  bool _initDone   = false;

  @override
  bool get wantKeepAlive => true; // keep list alive when switching tabs

  @override
  void initState() {
    super.initState();
    _loadPage();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200
          && !_loading && _hasMore) {
        _loadPage();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadPage() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final response = await getIt<ApiClient>().get(
        '/users/${widget.hostId}/gifters',
        params: {'period': widget.period, 'page': _page},
      );
      if (!mounted) return;
      final data     = (response as Map<String, dynamic>?)?['data'] as List? ?? [];
      final hasMore  = (response)?['has_more'] as bool? ?? false;
      setState(() {
        _items.addAll(data.map((e) => Map<String, dynamic>.from(e as Map)));
        _hasMore  = hasMore;
        _page++;
        _loading  = false;
        _initDone = true;
      });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _initDone = true; });
      debugPrint('[Gifters] Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!_initDone && _loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF9B59B6)));
    }
    if (_initDone && _items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('💎', style: TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Text('No gifts ${widget.period == 'monthly' ? 'this month' : 'this week'} yet.',
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
        ]),
      );
    }

    return ListView.builder(
      controller: _scroll,
      padding:    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      itemCount:  _items.length + (_hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == _items.length) {
          // Load more indicator
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(width: 24, height: 24,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFF9B59B6))),
            ),
          );
        }

        final g          = _items[i];
        final userId     = g['user_id']?.toString() ?? '';
        final username   = g['username']   as String? ?? 'Unknown';
        final avatarUrl  = g['avatar_url'] as String?;
        final frameUrl   = g['frame_url']  as String?;
        final level      = (g['level']     as num?)?.toInt() ?? 1;
        final diamonds   = (g['total_diamonds'] as num?)?.toInt() ?? 0;
        final rank       = i + 1;

        return GestureDetector(
          onTap: () {
            // FIX: this context belongs to the sheet we are closing — showing
            // the profile with it failed silently ("profile doesn't open").
            final parent = Navigator.of(context).context;
            Navigator.pop(context);
            if (userId.isNotEmpty) ShortProfileSheet.show(parent, userId);
          },
          child: Container(
            margin:  const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color:        rank <= 3
                  ? const Color(0xFFFFD700).withOpacity(0.06)
                  : const Color(0xFF1A0A2E),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: rank == 1 ? const Color(0xFFFFD700).withOpacity(0.5)
                    : rank == 2 ? Colors.grey.withOpacity(0.4)
                    : rank == 3 ? const Color(0xFFCD7F32).withOpacity(0.4)
                    : Colors.white12,
              ),
            ),
            child: Row(children: [
              // Rank badge
              SizedBox(
                width: 28,
                child: Text(
                  rank <= 3 ? ['🥇','🥈','🥉'][rank - 1] : '#$rank',
                  style: TextStyle(
                    fontSize:   rank <= 3 ? 18 : 12,
                    color:      Colors.white54,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 10),
              // Avatar with frame
              FramedAvatar(avatarUrl: avatarUrl, frameUrl: frameUrl, size: 40),
              const SizedBox(width: 12),
              // Name + level
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(username,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13),
                        overflow: TextOverflow.ellipsis),
                    Text('Lv.$level',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
              // Diamond total
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(_fmtDiamonds(diamonds),
                    style: const TextStyle(
                        color:      Color(0xFF3498DB),
                        fontWeight: FontWeight.bold,
                        fontSize:   14)),
                const DiamondIcon(size: 14),
              ]),
            ]),
          ),
        );
      },
    );
  }

  String _fmtDiamonds(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

// ── Password Pill ────────────────────────────────────────────────────────────────

class _PasswordPill extends StatelessWidget {
  final String password;
  final String roomTitle;
  const _PasswordPill({required this.password, required this.roomTitle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPasswordSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color:        Colors.black.withOpacity(0.42),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.10)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_rounded, color: Color(0xFF7DE0E8), size: 12),
            SizedBox(width: 5),
            Text('Private Room',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  void _showPasswordSheet(BuildContext context) {
    showModalBottomSheet(
      context:         context,
      backgroundColor: const Color(0xFF13131A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.lock_rounded, color: Color(0xFF7DE0E8), size: 18),
                SizedBox(width: 8),
                Text('Room Password',
                    style: TextStyle(color: Colors.white,
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              width: double.infinity,
              decoration: BoxDecoration(
                color:        Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF7DE0E8).withOpacity(0.35)),
              ),
              child: Text(
                password,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color:       Color(0xFF7DE0E8),
                    fontSize:    28,
                    fontWeight:  FontWeight.w800,
                    letterSpacing: 6),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: password));
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Password copied!'),
                        duration: Duration(seconds: 2)));
                  },
                  icon:  const Icon(Icons.copy, size: 16),
                  label: const Text('Copy'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.08),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Share.share(
                      'Join my live stream!\n\nRoom: $roomTitle\nPassword: $password',
                    );
                  },
                  icon:  const Icon(Icons.share, size: 16),
                  label: const Text('Share'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7DE0E8),
                    foregroundColor: Colors.black,
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// ── Live Timer ────────────────────────────────────────────────────────────────

class _LiveTimer extends StatefulWidget {
  /// When the live started (server time). null → counts from screen open.
  final DateTime? startedAt;
  /// Compact dark pill with HH:MM:SS (video top bar).
  final bool compact;
  const _LiveTimer({this.startedAt, this.compact = false});
  @override
  State<_LiveTimer> createState() => _LiveTimerState();
}

class _LiveTimerState extends State<_LiveTimer> with WidgetsBindingObserver {
  late Timer  _timer;
  int         _seconds         = 0;
  bool        _rewardNotified  = false; // show milestone once only
  bool        _showMilestone   = false;
  Timer?      _milestoneTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _seconds = _elapsed();
    // Rebuilt after 40 min (e.g. layout change) → don't show the milestone again.
    if (widget.startedAt != null && _seconds >= 2400) _rewardNotified = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _seconds = widget.startedAt != null ? _elapsed() : _seconds + 1);

      // 40-min milestone — only for video rooms, only once
      if (!_rewardNotified && _seconds >= 2400) {
        final bloc = context.read<LiveRoomBloc>();
        if (bloc.state.isHost && bloc.state.roomType == RoomType.video) {
          _rewardNotified = true;
          setState(() => _showMilestone = true);
          _milestoneTimer = Timer(const Duration(seconds: 5), () {
            if (mounted) setState(() => _showMilestone = false);
          });
        }
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.cancel();
    _milestoneTimer?.cancel();
    super.dispose();
  }

  /// Back from background / screen off: show the real time right away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && widget.startedAt != null) {
      setState(() => _seconds = _elapsed());
    }
  }

  int _elapsed() {
    final st = widget.startedAt;
    if (st == null) return _seconds;
    final d = DateTime.now().difference(st).inSeconds;
    return d < 0 ? 0 : d;
  }

  String get _formatted {
    final h = _seconds ~/ 3600;
    final m = (_seconds % 3600) ~/ 60;
    final s = _seconds % 60;
    if (h > 0 || widget.compact) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // ── Timer chip ────────────────────────────────────────────────────────
        if (widget.compact)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.45),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(_formatted,
                style: const TextStyle(
                  color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700,
                  fontFeatures: [ui.FontFeature.tabularFigures()],
                )),
          )
        else
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color:        Colors.black54,
            borderRadius: BorderRadius.circular(12),
            border:       Border.all(color: Colors.white12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6, height: 6,
                decoration: const BoxDecoration(
                    color: Color(0xFFE74C3C), shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(_formatted,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),

        // ── 40-min milestone notification ─────────────────────────────────────
        if (_showMilestone)
          Positioned(
            bottom: -80,
            left:   -16,
            right:  -120,
            child: _MilestoneToast(),
          ),
      ],
    );
  }
}

// ── Milestone Toast ───────────────────────────────────────────────────────────

class _MilestoneToast extends StatefulWidget {
  @override
  State<_MilestoneToast> createState() => _MilestoneToastState();
}

class _MilestoneToastState extends State<_MilestoneToast>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _fade;
  late Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 500));
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
        begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();

    // Fade out before disappearing
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) _ctrl.reverse();
    });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: SlideTransition(
      position: _slide,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6C3483), Color(0xFF9B59B6)],
            begin: Alignment.centerLeft,
            end:   Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color:      const Color(0xFF9B59B6).withOpacity(0.4),
              blurRadius: 16,
              offset:     const Offset(0, 4),
            ),
          ],
          border: Border.all(
              color: Colors.white.withOpacity(0.2), width: 1),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('✨', style: TextStyle(fontSize: 18)),
            SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Yay! 40 Minutes Reached! 🎉',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold)),
                SizedBox(height: 2),
                Text('You can now collect your daily reward 💎',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11)),
              ],
            ),
            SizedBox(width: 8),
            Text('✨', style: TextStyle(fontSize: 18)),
          ],
        ),
      ),
    ),
  );
}

// ── Music Mini Bar ────────────────────────────────────────────────────────────

class _MusicMiniBar extends StatelessWidget {
  final String       trackName;
  final bool         isPlaying;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onStop;

  const _MusicMiniBar({
    required this.trackName,
    required this.isPlaying,
    required this.onPause,
    required this.onResume,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(left: 12, right: 4, top: 4, bottom: 4),
    decoration: BoxDecoration(
      color:        Colors.black.withOpacity(0.65),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withOpacity(0.12)),
    ),
    child: Row(
      children: [
        Container(
          width: 28, height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF7DE0E8).withOpacity(0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isPlaying ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
            color: const Color(0xFF7DE0E8), size: 15,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            trackName,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // Pause / Resume
        IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          padding: EdgeInsets.zero,
          tooltip: isPlaying ? 'Pause' : 'Resume',
          onPressed: isPlaying ? onPause : onResume,
          icon: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white, size: 26,
          ),
        ),
        // Stop / Cancel
        IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          padding: EdgeInsets.zero,
          tooltip: 'Stop',
          onPressed: onStop,
          icon: Icon(
            Icons.close_rounded,
            color: Colors.white.withOpacity(0.8), size: 24,
          ),
        ),
      ],
    ),
  );
}

// ── Host viewer actions ───────────────────────────────────────────────────────

class _HostViewerActions extends StatelessWidget {
  final String       userId;
  final String       username;
  final LiveRoomBloc bloc;
  const _HostViewerActions({
    required this.userId,
    required this.username,
    required this.bloc,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _show(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color:        Colors.white10,
          borderRadius: BorderRadius.circular(14),
          border:       Border.all(color: Colors.white12),
        ),
        child: const Icon(Icons.more_horiz, color: Colors.white54, size: 16),
      ),
    );
  }

  // audio_board_v3: the role-aware user sheet (invite to seat, mute, remove,
  // kick and ban with confirmation, make/remove admin for the host).
  void _show(BuildContext context) {
    RoomUserSheet.show(context, bloc, userId: userId, username: username);
  }
}


// ── audio_board_v3: small status / action chip (dark purple style) ──────────
class _V3Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const _V3Chip({required this.icon, required this.label, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 170),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.8)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(label,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 11)),
          ),
        ]),
      ),
    );
  }
}

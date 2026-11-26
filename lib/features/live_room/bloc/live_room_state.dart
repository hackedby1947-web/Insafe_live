part of 'live_room_bloc.dart';
class LevelUpEvent {
  final int userId;
  final int level;
  const LevelUpEvent({required this.userId, required this.level});
}

//import 'package:flutter/material.dart';


enum RoomType { video, audio, audioBoard }

/// Represents a viewer who has joined the video call
class CallParticipant {
  final int     uid;       // Agora UID
  final String  userId;
  final String  username;
  final String? avatarUrl;
  final String? frameUrl;
  final bool    isMuted;
  final bool    isCameraOff;
  final bool    wsDropped;     // WS disconnected but may still be on Agora

  const CallParticipant({
    required this.uid,
    required this.userId,
    required this.username,
    this.avatarUrl,
    this.frameUrl,
    this.isMuted      = false,
    this.isCameraOff  = false,
    this.wsDropped    = false,
  });

  CallParticipant copyWith({bool? isMuted, bool? isCameraOff, bool? wsDropped}) =>
      CallParticipant(
        uid:         uid,
        userId:      userId,
        username:    username,
        avatarUrl:   avatarUrl,
        frameUrl:    frameUrl,
        isMuted:     isMuted     ?? this.isMuted,
        isCameraOff: isCameraOff ?? this.isCameraOff,
        wsDropped:   wsDropped   ?? this.wsDropped,
      );

  // Value equality: changes (e.g. camera on/off) are detected and emitted.
  // Before, two participant lists always compared equal by toString()
  // ("Instance of 'CallParticipant'"), so camera updates were dropped.
  @override
  bool operator ==(Object other) =>
      other is CallParticipant &&
      other.uid         == uid &&
      other.userId      == userId &&
      other.username    == username &&
      other.avatarUrl   == avatarUrl &&
      other.frameUrl    == frameUrl &&
      other.isMuted     == isMuted &&
      other.isCameraOff == isCameraOff &&
      other.wsDropped   == wsDropped;

  @override
  int get hashCode => Object.hash(
      uid, userId, username, avatarUrl, frameUrl, isMuted, isCameraOff, wsDropped);

  @override
  String toString() =>
      'CallParticipant(uid: $uid, userId: $userId, cameraOff: $isCameraOff, '
      'muted: $isMuted, wsDropped: $wsDropped)';
}

/// Pending call request from a viewer
class CallRequest {
  final String  userId;
  final String  username;
  final String? avatarUrl;
  const CallRequest({required this.userId, required this.username, this.avatarUrl});
}

class SeatRequest {
  final String userId;
  final String username;
  final String? avatarUrl;
  final int seatIndex;
  final DateTime expiresAt; // audio_board_v3: requests expire (server: 60 s)
  SeatRequest({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.seatIndex,
    DateTime? expiresAt,
  }) : expiresAt = expiresAt ?? DateTime.now().add(const Duration(seconds: 60));
}

class LiveRoomState {
  final String       roomId;
  final bool         isHost;
  final RoomType     roomType;
  final bool         isLoading;
  final bool         isMuted;
  final bool         isCameraOff;
  final bool         remoteHostCameraOff;
  final bool         isSpeakerOn;
  final bool         agoraJoined;
  /// Viewer could not connect to the stream (timeout / no token / error).
  final bool         joinFailed;
  final int?         remoteHostUid;
  final List<int>    remoteAudioUids;
  final List<ChatMessage>   chatMessages;
  final List<RoomSeat>      seats;
  final List<Gift>          availableGifts;
  final GiftAnimation?      activeGift;
  final PkSession?          pkSession;
  final SeatRequest?        pendingSeatRequest;
  final Map<String, dynamic>? host;
  final int          viewerCount;
  final List<Map<String, dynamic>> activeViewers;
  final String?      channelId;
  final String?      agoraToken;
  final int?         hostUid;
  final int           currentUserLevel;
  final LevelUpEvent? levelUpEvent;
  final bool          pkEngineReady;     // second Agora engine ready for PK
  final bool          adminForcedOff;    // admin stopped the stream
  final bool          isHostSpeaking;
  final bool         isScreenSharing;
  final int?         screenShareUid;
  final String?      partyVideoUrl;
  final double       videoPosition;
  final bool         videoIsPlaying;
  final int?         videoSyncTimestamp;
  final Offset       videoBoxOffset;
  final bool         chatVisible;
  final Map<int, String> seatEmojis;
  final bool         isBanned;
  final BanInfo?     banInfo;
  final int          userCoinBalance;
  final int          hostDiamondBalance;
  final String       currentUserId;
  final String       currentUsername;
  final String?      currentUserAvatar;
  final String?      currentUserFrame;    // my own profile frame (chat echo)
  final bool         beautyEnabled;
  final bool         callRequestPending;
  /// reconnect_chat_fix: request sent, server ack (call.request_ack) not yet here.
  final bool         callRequestSending;
  final String?      pkChannelId;
  final int?         pkOpponentUid;
  final String?      pkOpponentChannelId;
  final String?      pkOpponentToken;
  final int?         pkOpponentStreamUid;
  final String?      callFeedback;
  final String?      giftError;
  final bool         isFollowingHost;
  final DateTime?    roomStartedAt;     // when the live started (top-bar timer)
  final Map<String, dynamic>? pendingPkInvite;
  final List<CallParticipant> callParticipants;
  final bool                  isMeInCall;
  final bool                  seatRequestPending;
  final String?                currentBgUrl;
  final String?                currentMusicTrack;
  final bool                   isMusicPlaying;
  final CallRequest?          pendingCallRequest;
  final bool pkBlocked;
  final bool isRandomPkEnabled;
  final Map<String, dynamic>? pendingRandomPkInvite;
  final int  diamondReward;
  final bool streamEnded;
  final bool   hostReconnecting;    // host lost WS, grace period active
  final bool   wsReconnecting;      // live_stability: MY socket is down, reconnecting
  final bool   liveRecovering;      // live_stability: host — server closed the room, trying to recover
  final bool   hostAway;            // live_stability_v2: viewer — host app is in the background
  final bool   waitingForHost;      // live_stability_v2: viewer — server closed the room, waiting for reopen
  final bool   rtcReconnecting;     // live_stability_v2: MY Agora connection is being recovered
  // audio_board_v3 ──────────────────────────────────────────────────────────
  final Set<String>          roomAdminIds;     // all admins of this live
  final Map<String, String>  serverMuted;      // user id → 'host' | 'admin' (mute by host/admin)
  final List<SeatRequest>    seatRequests;     // pending (host / admins only)
  final Map<String, dynamic>? pendingSeatInvite; // "Join the seat?" for me
  final List<Map<String, dynamic>>? bannedUsers; // last banned list answer
  final String?              modMessage;       // short info toast
  final Map<String, dynamic>? musicInfo;       // {user_id, title, playing}
  final Set<String>          callRequestIds;   // seat_call_fix_v1: host — video call requests still open
  final String? hostFrameUrl;        // host's SVGA frame — visible to late joiners
  final String? roomAdminId;           // user_id of assigned room admin (null if none)
  final bool    isPasswordProtected;   // private room
  final String? roomPassword;          // plain password (returned after creation / from show)
  final bool isLocallyMuted;      // feature 1: local audio mute
  final bool autoJoinEnabled;     // feature 3: auto seat join
  final int              seatCount;           // feature 4: current seat count
  final Map<String, int> seatGiftTotals;     // per-user gift totals this room session

  // True when current user is the assigned room admin
  bool get isRoomAdmin => (roomAdminId == currentUserId ||
          roomAdminIds.contains(currentUserId)) && !isHost; // audio_board_v3: many admins
  /// audio_board_v3: host or admin (the server still checks every action).
  bool get canModerate => isHost || isRoomAdmin;
  /// audio_board_v3: a user's role in this room.
  bool isAdminUser(String? userId) =>
      userId != null && (roomAdminIds.contains(userId) || roomAdminId == userId);
  /// audio_board_v3: I am muted by the host / an admin.
  bool get amServerMuted => serverMuted.containsKey(currentUserId);

  const LiveRoomState({
    this.roomId             = '',
    this.isHost             = false,
    this.roomType           = RoomType.video,
    this.isLoading          = false,
    this.isMuted            = false,
    this.isCameraOff        = false,
    this.remoteHostCameraOff = false,
    this.isSpeakerOn        = true,
    this.agoraJoined        = false,
    this.joinFailed         = false,
    this.remoteHostUid,
    this.remoteAudioUids    = const [],
    this.chatMessages       = const [],
    this.seats              = const [],
    this.availableGifts     = const [],
    this.activeGift,
    this.pkSession,
    this.pendingSeatRequest,
    this.host,
    this.viewerCount        = 0,
    this.activeViewers      = const [],
    this.channelId,
    this.agoraToken,
    this.hostUid,
    this.currentUserLevel  = 1,
    this.levelUpEvent,
    this.pkEngineReady     = false,
    this.adminForcedOff    = false,
    this.isHostSpeaking    = false,
    this.isScreenSharing   = false,
    this.screenShareUid,
    this.partyVideoUrl,
    this.videoPosition     = 0,
    this.videoIsPlaying    = false,
    this.videoSyncTimestamp,
    this.videoBoxOffset    = const Offset(16, 100),
    this.chatVisible      = true,
    this.seatEmojis       = const {},
    this.isBanned           = false,
    this.banInfo,
    this.userCoinBalance    = 0,
    this.hostDiamondBalance = 0,
    this.currentUserId      = '',
    this.currentUsername    = '',
    this.currentUserAvatar,
    this.currentUserFrame,
    this.beautyEnabled         = false,
    this.callRequestPending    = false,
    this.callRequestSending    = false,
    this.pkChannelId,
    this.pkOpponentChannelId,
    this.pkOpponentToken,
    this.pkOpponentStreamUid,
    this.pkOpponentUid,
    this.callFeedback,
    this.giftError,
    this.isFollowingHost    = false,
    this.roomStartedAt,
    this.pendingPkInvite,
    this.callParticipants      = const [],
    this.isMeInCall            = false,
    this.seatRequestPending    = false,
    this.currentBgUrl,
    this.currentMusicTrack,
    this.isMusicPlaying = false,
    this.pendingCallRequest,
    this.pkBlocked = false,
    this.isRandomPkEnabled        = false,
    this.pendingRandomPkInvite,
    this.diamondReward = 0,
    this.streamEnded         = false,
    this.hostReconnecting    = false,
    this.wsReconnecting      = false,
    this.liveRecovering      = false,
    this.hostAway            = false,
    this.waitingForHost      = false,
    this.rtcReconnecting     = false,
    this.roomAdminIds        = const {},
    this.serverMuted         = const {},
    this.seatRequests        = const [],
    this.pendingSeatInvite,
    this.bannedUsers,
    this.modMessage,
    this.musicInfo,
    this.callRequestIds      = const {},
    this.hostFrameUrl,
    this.roomAdminId,
    this.isPasswordProtected = false,
    this.roomPassword,
    this.isLocallyMuted      = false,
    this.autoJoinEnabled     = false,
    this.seatCount           = 8,
    this.seatGiftTotals      = const {},
  });

  LiveRoomState copyWith({
    String?       roomId,
    bool?         isHost,
    RoomType?     roomType,
    bool?         isLoading,
    bool?         isMuted,
    bool?         isCameraOff,
    bool?         remoteHostCameraOff,
    bool?         isSpeakerOn,
    bool?         agoraJoined,
    bool?         joinFailed,
    int?          remoteHostUid,
    List<int>?    remoteAudioUids,
    List<ChatMessage>?    chatMessages,
    List<RoomSeat>?       seats,
    List<Gift>?           availableGifts,
    GiftAnimation?        activeGift,
    bool                  clearGift  = false,
    PkSession?            pkSession,
    bool                  clearPk    = false,
    SeatRequest?          pendingSeatRequest,
    bool                  clearSeatRequest = false,
    Map<String, dynamic>? host,
    int?          viewerCount,
    List<Map<String, dynamic>>? activeViewers,
    String?       channelId,
    String?       agoraToken,
    int?          hostUid,
    int?          currentUserLevel,
    LevelUpEvent? levelUpEvent,
    bool          clearLevelUp    = false,
    bool?         pkEngineReady,
    bool?         adminForcedOff,
    bool?         isHostSpeaking,
    bool?         isScreenSharing,
    int?          screenShareUid,
    String?       partyVideoUrl,
    double?       videoPosition,
    bool?         videoIsPlaying,
    int?          videoSyncTimestamp,
    Offset?       videoBoxOffset,
    bool          clearScreenShare = false,
    bool          clearVideo = false,
    bool?         chatVisible,
    Map<int, String>? seatEmojis,
    bool?         isBanned,
    BanInfo?      banInfo,
    int?          userCoinBalance,
    int?          hostDiamondBalance,
    String?       currentUserId,
    String?       currentUsername,
    String?       currentUserAvatar,
    String?       currentUserFrame,
    bool?         beautyEnabled,
    bool?         callRequestPending,
    bool?         callRequestSending,
    String?       pkChannelId,
    String?       pkOpponentChannelId,
    String?       pkOpponentToken,
    int?          pkOpponentStreamUid,
    bool          clearPkOpponent = false,
    bool          clearPkInvite   = false,
    int?          pkOpponentUid,
    String?       callFeedback,
    bool          clearGiftError = false,
    String?       giftError,
    bool          clearCallFeedback = false,
    bool?         isFollowingHost,
    DateTime?     roomStartedAt,
    Map<String, dynamic>? pendingPkInvite,
    bool?         isRandomPkEnabled,
    Map<String, dynamic>? pendingRandomPkInvite,
    bool          clearRandomPkInvite = false,
    List<CallParticipant>? callParticipants,
    bool?                  isMeInCall,
    bool?                  seatRequestPending,
    String?                currentBgUrl,
    String?                currentMusicTrack,
    bool?                  isMusicPlaying,
    bool                   clearMusic = false,
    CallRequest?           pendingCallRequest,
    bool                   clearCallRequest = false,
    bool?                  pkBlocked,
    int?                   diamondReward,
    bool?                  streamEnded,
    bool?                  hostReconnecting,
    bool?                  wsReconnecting,
    bool?                  liveRecovering,
    bool?                  hostAway,
    bool?                  waitingForHost,
    bool?                  rtcReconnecting,
    Set<String>?           roomAdminIds,
    Map<String, String>?   serverMuted,
    List<SeatRequest>?     seatRequests,
    Map<String, dynamic>?  pendingSeatInvite,
    bool                   clearSeatInvite = false,
    List<Map<String, dynamic>>? bannedUsers,
    String?                modMessage,
    bool                   clearModMessage = false,
    Map<String, dynamic>?  musicInfo,
    bool                   clearMusicInfo = false,
    Set<String>?           callRequestIds,
    String?                hostFrameUrl,
    String?                roomAdminId,
    bool?                  isPasswordProtected,
    String?                roomPassword,
    bool?                  isLocallyMuted,
    bool?                  autoJoinEnabled,
    int?                   seatCount,
    Map<String, int>?      seatGiftTotals,
  }) =>
      LiveRoomState(
        roomId:             roomId             ?? this.roomId,
        pkBlocked:             pkBlocked             ?? this.pkBlocked,
        isRandomPkEnabled:     isRandomPkEnabled     ?? this.isRandomPkEnabled,
        pendingRandomPkInvite: clearRandomPkInvite ? null
                               : (pendingRandomPkInvite ?? this.pendingRandomPkInvite),
        diamondReward:      diamondReward      ?? this.diamondReward,
        streamEnded:        streamEnded        ?? this.streamEnded,
        hostReconnecting:   hostReconnecting   ?? this.hostReconnecting,
        wsReconnecting:     wsReconnecting     ?? this.wsReconnecting,
        liveRecovering:     liveRecovering     ?? this.liveRecovering,
        hostAway:           hostAway           ?? this.hostAway,
        waitingForHost:     waitingForHost     ?? this.waitingForHost,
        rtcReconnecting:    rtcReconnecting    ?? this.rtcReconnecting,
        roomAdminIds:       roomAdminIds       ?? this.roomAdminIds,
        serverMuted:        serverMuted        ?? this.serverMuted,
        seatRequests:       seatRequests       ?? this.seatRequests,
        pendingSeatInvite:  clearSeatInvite ? null : (pendingSeatInvite ?? this.pendingSeatInvite),
        bannedUsers:        bannedUsers        ?? this.bannedUsers,
        modMessage:         clearModMessage ? null : (modMessage ?? this.modMessage),
        musicInfo:          clearMusicInfo ? null : (musicInfo ?? this.musicInfo),
        callRequestIds:     callRequestIds     ?? this.callRequestIds,
        hostFrameUrl:       hostFrameUrl       ?? this.hostFrameUrl,
        roomAdminId:        roomAdminId        ?? this.roomAdminId,
        isPasswordProtected: isPasswordProtected ?? this.isPasswordProtected,
        roomPassword:       roomPassword       ?? this.roomPassword,
        isLocallyMuted:     isLocallyMuted     ?? this.isLocallyMuted,
        autoJoinEnabled:    autoJoinEnabled    ?? this.autoJoinEnabled,
        seatCount:          seatCount          ?? this.seatCount,
        seatGiftTotals:     seatGiftTotals     ?? this.seatGiftTotals,
        isHost:             isHost             ?? this.isHost,
        roomType:           roomType           ?? this.roomType,
        isLoading:          isLoading          ?? this.isLoading,
        isMuted:            isMuted            ?? this.isMuted,
        isCameraOff:        isCameraOff        ?? this.isCameraOff,
        remoteHostCameraOff: remoteHostCameraOff ?? this.remoteHostCameraOff,
        isSpeakerOn:        isSpeakerOn        ?? this.isSpeakerOn,
        agoraJoined:        agoraJoined        ?? this.agoraJoined,
        joinFailed:         joinFailed         ?? this.joinFailed,
        remoteHostUid:      remoteHostUid      ?? this.remoteHostUid,
        remoteAudioUids:    remoteAudioUids    ?? this.remoteAudioUids,
        chatMessages:       chatMessages       ?? this.chatMessages,
        seats:              seats              ?? this.seats,
        availableGifts:     availableGifts     ?? this.availableGifts,
        activeGift:         clearGift   ? null : (activeGift   ?? this.activeGift),
        pkSession:          clearPk     ? null : (pkSession    ?? this.pkSession),
        pendingSeatRequest: clearSeatRequest ? null
            : (pendingSeatRequest ?? this.pendingSeatRequest),
        host:               host               ?? this.host,
        viewerCount:        viewerCount        ?? this.viewerCount,
        activeViewers:      activeViewers      ?? this.activeViewers,
        channelId:          channelId          ?? this.channelId,
        agoraToken:         agoraToken         ?? this.agoraToken,
        hostUid:            hostUid            ?? this.hostUid,
        currentUserLevel:    currentUserLevel   ?? this.currentUserLevel,
        levelUpEvent:        clearLevelUp ? null : (levelUpEvent ?? this.levelUpEvent),
        pkEngineReady:       pkEngineReady      ?? this.pkEngineReady,
        adminForcedOff:      adminForcedOff     ?? this.adminForcedOff,
        isHostSpeaking:      isHostSpeaking     ?? this.isHostSpeaking,
        isScreenSharing:     clearVideo ? false : (isScreenSharing ?? this.isScreenSharing),
        screenShareUid:      clearScreenShare ? null : (screenShareUid ?? this.screenShareUid),
        partyVideoUrl:       clearVideo ? null  : (partyVideoUrl ?? this.partyVideoUrl),
        videoPosition:       clearVideo ? 0     : (videoPosition ?? this.videoPosition),
        videoIsPlaying:      clearVideo ? false : (videoIsPlaying ?? this.videoIsPlaying),
        videoSyncTimestamp:  clearVideo ? null  : (videoSyncTimestamp ?? this.videoSyncTimestamp),
        videoBoxOffset:      videoBoxOffset     ?? this.videoBoxOffset,
        chatVisible:        chatVisible        ?? this.chatVisible,
        seatEmojis:         seatEmojis         ?? this.seatEmojis,
        isBanned:           isBanned           ?? this.isBanned,
        banInfo:            banInfo            ?? this.banInfo,
        userCoinBalance:        userCoinBalance        ?? this.userCoinBalance,
        hostDiamondBalance:     hostDiamondBalance     ?? this.hostDiamondBalance,
        currentUserId:      currentUserId      ?? this.currentUserId,
        currentUsername:    currentUsername    ?? this.currentUsername,
        currentUserAvatar:  currentUserAvatar  ?? this.currentUserAvatar,
        currentUserFrame:   currentUserFrame   ?? this.currentUserFrame,
        beautyEnabled:        beautyEnabled        ?? this.beautyEnabled,
        callRequestPending:   callRequestPending   ?? this.callRequestPending,
        callRequestSending:   callRequestSending   ?? this.callRequestSending,
        pkChannelId:           pkChannelId           ?? this.pkChannelId,
        pendingPkInvite:       clearPkInvite   ? null : (pendingPkInvite   ?? this.pendingPkInvite),
        pkOpponentChannelId:   clearPkOpponent ? null : (pkOpponentChannelId ?? this.pkOpponentChannelId),
        pkOpponentToken:       clearPkOpponent ? null : (pkOpponentToken     ?? this.pkOpponentToken),
        pkOpponentStreamUid:   clearPkOpponent ? null : (pkOpponentStreamUid ?? this.pkOpponentStreamUid),
        pkOpponentUid:        pkOpponentUid        ?? this.pkOpponentUid,
        callFeedback:         clearCallFeedback ? null : (callFeedback ?? this.callFeedback),
        giftError:            clearGiftError    ? null : (giftError    ?? this.giftError),
        isFollowingHost:      isFollowingHost      ?? this.isFollowingHost,
        roomStartedAt:        roomStartedAt        ?? this.roomStartedAt,
        callParticipants:   callParticipants   ?? this.callParticipants,
        isMeInCall:         isMeInCall         ?? this.isMeInCall,
        seatRequestPending: seatRequestPending ?? this.seatRequestPending,
        currentBgUrl:       currentBgUrl       ?? this.currentBgUrl,
        currentMusicTrack:  clearMusic ? null : (currentMusicTrack ?? this.currentMusicTrack),
        isMusicPlaying:     isMusicPlaying     ?? this.isMusicPlaying,
        pendingCallRequest: clearCallRequest ? null
            : (pendingCallRequest ?? this.pendingCallRequest),
      );
}
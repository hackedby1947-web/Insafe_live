part of 'go_live_bloc.dart';

enum GoLiveStatus { idle, uploading, creating, success, error }

class GoLiveState {
  final String       title;
  final String       type;
  final String       category;
  final File?        thumbnailFile;
  final String?      thumbnailUrl;
  final GoLiveStatus status;
  final String?      errorMessage;
  final String?      createdRoomId;
  final String?      agoraToken;
  final String?      channelId;
  final String?      roomPasswordFromServer; // password returned after creation
  final int          seatCount;
  final bool         isPrivate;    // private room with password
  final String       roomPassword; // plain text password set by host

  const GoLiveState({
    this.title        = '',
    this.type         = 'video',
    this.category     = 'entertainment',
    this.thumbnailFile,
    this.thumbnailUrl,
    this.status       = GoLiveStatus.idle,
    this.errorMessage,
    this.createdRoomId,
    this.agoraToken,
    this.channelId,
    this.roomPasswordFromServer,
    this.seatCount    = 8,
    this.isPrivate    = false,
    this.roomPassword = '',
  });

  bool get canStart => title.trim().isNotEmpty && status == GoLiveStatus.idle
      && (!isPrivate || roomPassword.trim().length >= 4);

  GoLiveState copyWith({
    String?       title,
    String?       type,
    String?       category,
    File?         thumbnailFile,
    String?       thumbnailUrl,
    GoLiveStatus? status,
    String?       errorMessage,
    String?       createdRoomId,
    String?       agoraToken,
    String?       channelId,
    String?       roomPasswordFromServer,
    int?          seatCount,
    bool?         isPrivate,
    String?       roomPassword,
  }) =>
      GoLiveState(
        title:         title         ?? this.title,
        type:          type          ?? this.type,
        category:      category      ?? this.category,
        thumbnailFile: thumbnailFile ?? this.thumbnailFile,
        thumbnailUrl:  thumbnailUrl  ?? this.thumbnailUrl,
        status:        status        ?? this.status,
        errorMessage:  errorMessage  ?? this.errorMessage,
        createdRoomId: createdRoomId ?? this.createdRoomId,
        agoraToken:    agoraToken    ?? this.agoraToken,
        channelId:     channelId     ?? this.channelId,
        roomPasswordFromServer: roomPasswordFromServer ?? this.roomPasswordFromServer,
        seatCount:     seatCount     ?? this.seatCount,
        isPrivate:     isPrivate     ?? this.isPrivate,
        roomPassword:  roomPassword  ?? this.roomPassword,
      );
}
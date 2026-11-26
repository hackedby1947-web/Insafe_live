class ChatMessage {
  final String    id;
  final String    userId;
  final String    username;
  final String?   avatarUrl;
  final String?   frameUrl;
  final String    text;
  final int       userLevel;
  final DateTime  createdAt;
  final bool      isSystem;     // true for join/leave/gift notifications
  final String?   systemType;   // 'joined' | 'left' | 'gift'
  final Map<String, dynamic>? meta; // extra data for gift notifications
  /// reconnect_chat_fix: my own message — null = sent (or old server),
  /// 'pending' = waiting for chat.ack, 'failed' = not confirmed.
  final String?   sendStatus;

  const ChatMessage({
    required this.id,
    required this.userId,
    required this.username,
    this.avatarUrl,
    this.frameUrl,
    required this.text,
    required this.userLevel,
    required this.createdAt,
    this.isSystem   = false,
    this.systemType,
    this.meta,
    this.sendStatus,
  });

  /// reconnect_chat_fix: same message with another send status.
  ChatMessage withSendStatus(String? status) => ChatMessage(
        id: id, userId: userId, username: username, avatarUrl: avatarUrl,
        frameUrl: frameUrl, text: text, userLevel: userLevel, createdAt: createdAt,
        isSystem: isSystem, systemType: systemType, meta: meta, sendStatus: status,
      );

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id:        j['id']?.toString() ??
                   DateTime.now().millisecondsSinceEpoch.toString(),
        userId:    j['user_id'].toString(),
        username:  j['username'] as String? ?? '',
        avatarUrl: j['avatar'] as String?,
        frameUrl:  j['frame_url'] as String?,
        text:      j['message'] as String? ?? '',
        userLevel: ((j['level'] as int?) ?? 0) > 0 ? (j['level'] as int) : 1,
        createdAt: j['ts'] != null
            ? DateTime.fromMillisecondsSinceEpoch((j['ts'] as int) * 1000)
            : DateTime.now(),
      );

  // Factory for join/leave system messages
  factory ChatMessage.system({
    required String userId,
    required String username,
    String? avatarUrl,
    String? frameUrl,
    required String systemType, // 'joined' | 'left'
    int userLevel = 1,
  }) =>
      ChatMessage(
        id:         'sys_${DateTime.now().millisecondsSinceEpoch}',
        userId:     userId,
        username:   username,
        avatarUrl:  avatarUrl,
        frameUrl:   frameUrl,
        text:       systemType == 'joined' ? 'joined the room' : 'left the room',
        userLevel:  userLevel > 0 ? userLevel : 1,
        createdAt:  DateTime.now(),
        isSystem:   true,
        systemType: systemType,
      );

  // Factory for gift notification
  factory ChatMessage.gift({
    required String senderId,
    required String senderName,
    String? senderAvatar,
    String? senderFrame,
    required String giftName,
    required String giftThumbnail,
    required int    quantity,
    required String targetName,
    int senderLevel = 1,
  }) =>
      ChatMessage(
        id:         'gift_${DateTime.now().millisecondsSinceEpoch}',
        userId:     senderId,
        username:   senderName,
        avatarUrl:  senderAvatar,
        frameUrl:   senderFrame,
        text:       'sent $giftName',
        userLevel:  senderLevel > 0 ? senderLevel : 1,
        createdAt:  DateTime.now(),
        isSystem:   true,
        systemType: 'gift',
        meta: {
          'gift_name':      giftName,
          'gift_thumbnail': giftThumbnail,
          'quantity':       quantity,
          'target_name':    targetName,
        },
      );
}
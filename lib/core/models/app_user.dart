import 'package:flutter/cupertino.dart';

String? _fixUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  if (url.startsWith('http://') || url.startsWith('https://')) return url;
  return 'https://$url';
}

class AppUser {
  final int     id;
  final String  username;
  final String? displayName;
  final String? avatarUrl;
  final String? coverUrl;       // profile cover/banner photo
  final String? frameUrl;
  final String? bio;
  final int     level;
  final bool    isVerified;
  final int     coinBalance;
  final int     diamondBalance;
  final int     followerCount;
  final int     followingCount;
  final String  role;
  final String? countryCode;
  final bool    isFollowing;    // populated when viewing another user's profile
  final int     audioLiveDays;
  final int     videoLiveDays;
  final int     totalLiveMinutes;
  final int     totalLiveHours;
  final bool isAgencyOwner;                      // field


  const AppUser({
    required this.id,
    required this.username,
    this.displayName,
    this.avatarUrl,
    this.coverUrl,
    this.frameUrl,
    this.bio,
    required this.level,
    required this.isVerified,
    required this.coinBalance,
    required this.diamondBalance,
    required this.followerCount,
    required this.followingCount,
    required this.role,
    this.countryCode,
    this.isFollowing = false,
    this.audioLiveDays    = 0,
    this.videoLiveDays    = 0,
    this.totalLiveMinutes = 0,
    this.totalLiveHours   = 0,
    this.isAgencyOwner = false,                    // constructor

  });

  factory AppUser.fromJson(Map<String, dynamic> j) {


    return   AppUser(

          id: (j['id'] as num).toInt(),
          username: j['username'] as String,
          displayName: j['display_name'] as String?,
          avatarUrl: _fixUrl(j['avatar_url'] as String?),
          coverUrl: _fixUrl(j['cover_url'] as String?),
          frameUrl: j['frame_url'] as String?,
          bio: j['bio'] as String?,
          level: (j['level'] as num?)?.toInt() ?? 1,
          isVerified: j['is_verified'] as bool? ?? false,
          coinBalance: (j['coin_balance'] as num?)?.toInt() ?? 0,
          diamondBalance: (j['diamond_balance'] as num?)?.toInt() ?? 0,
          followerCount: (j['follower_count'] as num?)?.toInt() ??
              (j['followers_count'] as num?)?.toInt() ?? 0,
          followingCount: (j['following_count'] as num?)?.toInt() ??
              (j['following_count'] as num?)?.toInt() ?? 0,
          role: j['role'] as String? ?? 'user',
          countryCode: j['country_code'] as String?,
          isFollowing: j['is_following'] as bool? ?? false,
          audioLiveDays: (j['audio_live_days'] as num?)?.toInt() ?? 0,
          videoLiveDays: (j['video_live_days'] as num?)?.toInt() ?? 0,
          totalLiveMinutes: (j['total_live_minutes'] as num?)?.toInt() ?? 0,
          totalLiveHours: (j['total_live_hours'] as num?)?.toInt() ?? 0,
          isAgencyOwner: j['is_agency_owner'] as bool? ?? false, // fromJson

        );
  }

  AppUser copyWith({
    String? avatarUrl,
    String? coverUrl,
    String? bio,
    String? displayName,
    int?    coinBalance,
    int?    diamondBalance,
    int?    audioLiveDays,
    int?    videoLiveDays,
    int?    totalLiveMinutes,
    int?    totalLiveHours,
    int?    followerCount,
    int?    followingCount,
    bool?   isFollowing,

  }) =>
      AppUser(
        id:             id,
        username:       username,
        displayName:    displayName    ?? this.displayName,
        avatarUrl:      avatarUrl      ?? this.avatarUrl,
        coverUrl:       coverUrl       ?? this.coverUrl,
        frameUrl:       frameUrl,
        bio:            bio            ?? this.bio,
        level:          level,
        isVerified:     isVerified,
        coinBalance:    coinBalance    ?? this.coinBalance,
        diamondBalance:   diamondBalance   ?? this.diamondBalance,
        audioLiveDays:    audioLiveDays    ?? this.audioLiveDays,
        videoLiveDays:    videoLiveDays    ?? this.videoLiveDays,
        totalLiveMinutes:  totalLiveMinutes  ?? this.totalLiveMinutes,
        totalLiveHours:    totalLiveHours    ?? this.totalLiveHours,
        followerCount:  followerCount  ?? this.followerCount,
        followingCount: followingCount ?? this.followingCount,
        role:           role,
        countryCode:    countryCode,
        isFollowing:    isFollowing    ?? this.isFollowing,
        isAgencyOwner:  isAgencyOwner,
      );
}

import 'dart:io';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dexo_live/core/api/auth_api.dart';
import 'package:dexo_live/core/di/injection.dart';
import 'package:dexo_live/core/models/app_user.dart';
import 'package:dexo_live/features/profile/widgets/followers_sheet.dart';
import 'package:dexo_live/features/reels/api/reel_api.dart';
import 'package:dexo_live/features/reels/bloc/reel_bloc.dart';
import 'package:dexo_live/features/reels/screens/profile_reels_screen.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/diamond_icon.dart';
import '../../../core/widgets/interstitial_ad_manager.dart';
import '../../../features/level/screens/level_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
//import 'package:king_live/core/api/auth_api.dart';
//import 'package:king_live/core/di/injection.dart';
//import 'package:king_live/core/models/app_user.dart';
//import 'package:king_live/features/profile/widgets/followers_sheet.dart';
//import 'package:king_live/features/reels/screens/profile_reels_screen.dart';
//import 'package:king_live/features/reels/bloc/reel_bloc.dart';
//import 'package:king_live/features/reels/api/reel_api.dart';

import '../bloc/profile_bloc.dart';
import '../widgets/redesign/creator_hub_section.dart';
import '../widgets/redesign/daily_rewards_banner.dart';
import '../widgets/redesign/profile_header.dart';
import '../widgets/redesign/profile_level_card.dart';
import '../widgets/redesign/profile_stats_card.dart';
import '../widgets/redesign/profile_theme.dart';
import '../widgets/redesign/profile_tiles.dart';
import '../widgets/redesign/quick_actions_section.dart';
import '../widgets/redesign/withdraw_level_row.dart';
import '../../live_room/widgets/chat_overlay.dart' show getLevelStyle;
import '../../auth/bloc/auth_bloc.dart';

class ProfileScreen extends StatefulWidget {
  final String userId;
  const ProfileScreen({super.key, required this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(LoadProfileEvent(widget.userId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listenWhen: (p, c) => p.error != c.error && c.error != null,
      listener: (ctx, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
            content:         Text(state.error!),
            backgroundColor: const Color(0xFFE74C3C),
          ));
        }
      },
      builder: (ctx, state) {
        if (state.status == ProfileStatus.loading ||
            state.user == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF07050D),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFF59E0B)),
            ),
          );
        }

        final user = state.user!;
        // Existing actions, unchanged — only their placement/look is new.
        final router = GoRouter.of(context);
        void adThen(String path) => InterstitialAdManager.showAd(
              onAdDismissed: () => router.push(path),
            );

        final hubItems = <ProfileTileItem>[
          ProfileTileItem(
            asset:    ProfileAssets.hubRecharge,
            icon:     Icons.redeem_rounded,
            title:    'Recharge',
            subtitle: 'Get Coins',
            colors:   const [Color(0xFFF43F5E), Color(0xFF6B0F2E)],
            onTap:    () => context.push('/wallet'),
          ),
          ProfileTileItem(
            asset:    ProfileAssets.hubSelfEarning,
            icon:     Icons.emoji_events_rounded,
            title:    'Self Earning',
            subtitle: 'Watch Ads',
            colors:   const [Color(0xFF22C55E), Color(0xFF064E2B)],
            onTap:    () => adThen('/self-earning'),
          ),
          ProfileTileItem(
            asset:    ProfileAssets.hubShop,
            icon:     Icons.storefront_rounded,
            title:    'My Shop',
            subtitle: 'Buy Items',
            colors:   const [Color(0xFF3B82F6), Color(0xFF0B2566)],
            onTap:    () => context.push('/shop'),
          ),
          ProfileTileItem(
            asset:    ProfileAssets.hubAnalytics,
            icon:     Icons.bar_chart_rounded,
            title:    'Analytics',
            subtitle: 'View Stats',
            colors:   const [Color(0xFFA855F7), Color(0xFF3B1470)],
            // Same "My Stats" sheet as the settings menu.
            onTap: () => showModalBottomSheet(
              context:            ctx,
              useRootNavigator:   true,
              isScrollControlled: true,
              backgroundColor:    Colors.transparent,
              builder: (_) => _StatsSheet(user: user),
            ),
          ),
        ];

        final quickItems = <ProfileTileItem>[
          ProfileTileItem(
            asset:    ProfileAssets.qRecharge,
            icon:     Icons.account_balance_wallet_rounded,
            title:    'Recharge',
            subtitle: 'Coins',
            colors:   const [Color(0xFF9333EA), Color(0xFF4C1D95)],
            onTap:    () => context.push('/wallet'),
          ),
          ProfileTileItem(
            asset:    ProfileAssets.qDailyBonus,
            icon:     Icons.card_giftcard_rounded,
            title:    'Daily Bonus',
            subtitle: 'Get Free Coins',
            colors:   const [Color(0xFF2563EB), Color(0xFF1E3A8A)],
            onTap:    () => adThen('/daily-reward'),
          ),
          const ProfileTileItem(
            asset:    ProfileAssets.qSupport,
            icon:     Icons.headset_mic_rounded,
            title:    'Support',
            subtitle: 'Help Center',
            colors:   [Color(0xFF16A34A), Color(0xFF14532D)],
            // TODO(support): not wired yet — to be connected later.
            onTap:    null,
          ),
          if (user.isAgencyOwner == true)
            ProfileTileItem(
              asset:    ProfileAssets.qAgency,
              icon:     Icons.groups_rounded,
              title:    'Agency',
              subtitle: 'Manage Agency',
              colors:   const [Color(0xFFF97316), Color(0xFF9A3412)],
              onTap: () => launchUrl(
                Uri.parse('https://insafapi.insafelive.com/agency-portal'),
                mode: LaunchMode.externalApplication,
              ),
            ),
        ];

        // Existing actions that are not on the new main grid → "More".
        final moreItems = <ProfileTileItem>[
          ProfileTileItem(
            asset:    'profile_ic_my_live.png',
            icon:     Icons.live_tv_rounded,
            title:    'My Live',
            subtitle: 'Your live sessions',
            colors:   const [Color(0xFFEC4899), Color(0xFF6B1040)],
            onTap:    () => adThen('/my-lives'),
          ),
          ProfileTileItem(
            asset:    'profile_ic_my_activity.png',
            icon:     Icons.star_rounded,
            title:    'My Activity',
            subtitle: 'History & records',
            colors:   const [Color(0xFFE74C3C), Color(0xFF6B1A12)],
            onTap:    () => adThen('/transactions'),
          ),
        ];

        return Scaffold(
          backgroundColor: ProfileColors.bg,
          body: RefreshIndicator(
            color:           const Color(0xFFF59E0B),
            backgroundColor: const Color(0xFF17102B),
            onRefresh: () async =>
                ctx.read<ProfileBloc>().add(LoadProfileEvent(widget.userId)),
            // Very dark navy/black page with a purple radial glow at the top.
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -1.1),
                  radius: 1.3,
                  colors: [Color(0xFF2A0F57), Color(0xFF0D0620), ProfileColors.bg],
                  stops:  [0.0, 0.45, 1.0],
                ),
              ),
              // Fit-to-screen: pick one size factor from the free height
              // (screen minus status bar and nav bar) so every section fits
              // without scrolling. ~40 dp of the page does not scale
              // (borders, fixed gaps); the rest is ~675 dp at scale 1.
              // The ListView stays as a fallback (very small screens, large
              // system font, long bio) and for pull-to-refresh.
              child: LayoutBuilder(
                builder: (lbCtx, box) {
                  final insets = MediaQuery.paddingOf(lbCtx);
                  final avail  = box.maxHeight - insets.top - insets.bottom;
                  // An uploaded cover shows ~24 dp more photo (see header).
                  final hasCoverPhoto = (user.coverUrl ?? '').isNotEmpty;
                  final design = 675 + (hasCoverPhoto ? 24 : 0);
                  final s      = ((avail - 40) / design).clamp(0.80, 1.12);
                  final gap    = SizedBox(height: 8 * s);
                  return ProfileScale(
                    scale: s,
                    child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(bottom: insets.bottom + 8 * s),
                children: [
                  ProfileHeader(
                    name:            user.displayName ?? user.username,
                    idText:          '${user.id + 845200}',
                    isVerified:      user.isVerified,
                    avatarUrl:       user.avatarUrl,
                    frameUrl:        user.frameUrl,
                    coverUrl:        user.coverUrl,
                    bio:             user.bio,
                    isMe:            state.isMe,
                    uploadingAvatar: state.uploadingField == 'avatar',
                    uploadingCover:  state.uploadingField == 'cover',
                    onBack:          () => context.pop(),
                    onCopyId:        () => _copyId(user),
                    onEditProfile: state.isMe
                        ? () => _showEditSheet(ctx, user.bio ?? '')
                        : null,
                    onEditName: state.isMe
                        ? () => _editDisplayName(
                              ctx, user.displayName ?? user.username)
                        : null,
                    onAvatarTap: state.isMe
                        ? () => _pickImage(ctx, 'avatar')
                        : null,
                    onCoverTap: state.isMe
                        ? () => _pickImage(ctx, 'cover')
                        : null,
                    settingsMenu: state.isMe ? _settingsMenu(ctx, user, s) : null,
                  ),

                  if (!state.isMe)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _ActionButtons(
                          isFollowing: state.isFollowing,
                          onFollow: () => ctx.read<ProfileBloc>().add(
                            ToggleFollowEvent(
                              targetUserId: user.id,
                              isFollowing:  state.isFollowing,
                            ),
                          ),
                        ),
                      ),
                    ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: ProfileStatsCard(
                      followers: _fmt(user.followerCount),
                      following: _fmt(user.followingCount),
                      coins:     state.isMe ? _fmt(user.coinBalance)    : null,
                      diamonds:  state.isMe ? _fmt(user.diamondBalance) : null,
                      onFollowers: () => showModalBottomSheet(
                        context:            ctx,
                        useRootNavigator:   true,
                        isScrollControlled: true,
                        backgroundColor:    Colors.transparent,
                        builder: (_) => FollowersSheet(
                          userId:      user.id.toString(),
                          isFollowers: true,
                        ),
                      ),
                      onFollowing: () => showModalBottomSheet(
                        context:            ctx,
                        useRootNavigator:   true,
                        isScrollControlled: true,
                        backgroundColor:    Colors.transparent,
                        builder: (_) => FollowersSheet(
                          userId:      user.id.toString(),
                          isFollowers: false,
                        ),
                      ),
                      onWallet: () => context.push('/wallet'),
                    ),
                  ),

                  if (state.isMe) ...[
                    gap,
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: ProfileLevelCard(
                        level:       user.level,
                        onViewLevel: () => adThen('/my-level'),
                      ),
                    ),
                    gap,
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: CreatorHubSection(
                        items:     hubItems,
                        // Same sheet + same items as Quick Actions "More".
                        onViewAll: () => showProfileMoreSheet(ctx, moreItems),
                      ),
                    ),
                    gap,
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: WithdrawLevelRow(
                        diamonds: user.diamondBalance,
                        level:    user.level,
                        onWithdraw: () => InterstitialAdManager.showAd(
                          onAdDismissed: () {
                            if (context.mounted) context.push('/withdraw');
                          },
                        ),
                        onMyLevel: () => adThen('/my-level'),
                      ),
                    ),
                    gap,
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: QuickActionsSection(
                        items:  quickItems,
                        onMore: () => showProfileMoreSheet(ctx, moreItems),
                      ),
                    ),
                    gap,
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: DailyRewardsBanner(
                        onClaim: () => adThen('/daily-reward'),
                      ),
                    ),
                  ],
                ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  /// Copies the public ID — same behavior as before.
  Future<void> _copyId(AppUser user) async {
    final id = '${user.id + 845200}';
    await Clipboard.setData(
      ClipboardData(text: id),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFFFFD166),
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              'ID $id copied',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        backgroundColor: const Color(0xFF211633),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: const Color(0xFFFFD166).withValues(alpha: 0.20),
          ),
        ),
      ),
    );
  }

  /// The existing settings menu (My Stats, My Reels, Banned Users, Privacy,
  /// Terms, Delete Account, Logout) — items and handlers unchanged; only the
  /// button face is the new gear.
  Widget _settingsMenu(BuildContext ctx, AppUser user, [double scale = 1]) {
    return PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            icon: GlassCircle(
                                icon: Icons.settings_rounded, size: 40 * scale),
                            color: const Color(0xFF17102B),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(
                                    color: Color(0xFF2B1F45))),
                            onSelected: (val) {
                              if (val == 'bans') {
                                showModalBottomSheet(
                                  context:            ctx,
                                  useRootNavigator:   true,
                                  isScrollControlled: true,
                                  backgroundColor:    Colors.transparent,
                                  builder: (_) => const _BannedUsersSheet(),
                                );
                              } else if (val == 'stats') {
                                showModalBottomSheet(
                                  context:            ctx,
                                  useRootNavigator:   true,
                                  isScrollControlled: true,
                                  backgroundColor:    Colors.transparent,
                                  builder: (_) => _StatsSheet(user: user),
                                );
                              }
                              else if (val == 'reels') {
                                Navigator.push(
                                  ctx,
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider(
                                      create: (_) => ReelBloc(
                                          api: ReelApi(client: getIt())),
                                      child: const ProfileReelsScreen(
                                          isMyProfile: true),
                                    ),
                                  ),
                                );
                              }
                              else if (val == 'privacy') {
                                launchUrl(Uri.parse('https://insafapi.insafelive.com/privacy-policy'));
                              } else if (val == 'terms') {
                                launchUrl(Uri.parse('https://insafapi.insafelive.com/terms-conditions'));
                              } else if (val == 'delete_account') {
                                launchUrl(Uri.parse('https://insafapi.insafelive.com/delete-account'));
                              } else if (val == 'logout') {
                                showDialog(
                                  context: ctx,
                                  builder: (_) => AlertDialog(
                                    backgroundColor: const Color(0xFF17102B),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        side: const BorderSide(
                                            color: Color(0xFF2B1F45))),
                                    title: const Text('Logout?',
                                        style: TextStyle(color: Colors.white)),
                                    content: const Text(
                                        'Are you sure you want to logout?',
                                        style: TextStyle(color: Colors.white60)),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('Cancel',
                                            style: TextStyle(color: Colors.white54)),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFE74C3C)),
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          ctx.read<AuthBloc>().add(LogoutEvent());
                                        },
                                        child: const Text('Logout'),
                                      ),
                                    ],
                                  ),
                                );
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'stats',
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF59E0B).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.bar_chart_rounded,
                                          color: Color(0xFFF59E0B), size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'My Stats',
                                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'reels',
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEC4899).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.video_library_outlined,
                                          color: Color(0xFFEC4899), size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'My Reels',
                                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'bans',
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.block,
                                          color: Colors.orange, size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Banned Users',
                                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              const PopupMenuDivider(height: 12),
                              PopupMenuItem(
                                value: 'privacy',
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF6366F1).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.privacy_tip_outlined,
                                          color: Color(0xFF818CF8), size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Privacy Policy',
                                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'terms',
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0EA5E9).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.description_outlined,
                                          color: Color(0xFF38BDF8), size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Terms & Conditions',
                                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              const PopupMenuDivider(height: 12),
                              PopupMenuItem(
                                value: 'delete_account',
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE74C3C).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.delete_forever,
                                          color: Color(0xFFE74C3C), size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Delete Account',
                                      style: TextStyle(color: Color(0xFFE74C3C), fontSize: 13, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'logout',
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE74C3C).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.logout,
                                          color: Color(0xFFE74C3C), size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Logout',
                                      style: TextStyle(color: Color(0xFFE74C3C), fontSize: 13, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],

    );
  }

  void _editDisplayName(BuildContext ctx, String current) {
    final ctrl = TextEditingController(text: current);
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF17102B),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF2B1F45))),
        title: const Text('Edit Display Name',
            style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          autofocus:  true,
          maxLength:  30,
          style:      const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText:     'Your display name',
            hintStyle:    TextStyle(color: Colors.white38),
            counterStyle: TextStyle(color: Colors.white24),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF7C3AED))),
            focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFF59E0B))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                ctx.read<ProfileBloc>()
                    .add(UpdateDisplayNameEvent(name));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(BuildContext ctx, String field) async {
    final source = await _showSourcePicker(ctx);
    if (source == null) return;

    final xf = await _picker.pickImage(
      source:    source,
      maxWidth:  field == 'cover' ? 1920 : 800,
      maxHeight: field == 'cover' ? 1080 : 800,
    );
    if (xf == null) return;

    final cropped = await ImageCropper().cropImage(
      sourcePath:   xf.path,
      aspectRatio:  field == 'cover'
          ? const CropAspectRatio(ratioX: 16, ratioY: 9)
          : const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle:              field == 'cover' ? 'Crop Cover' : 'Crop Avatar',
          toolbarColor:              const Color(0xFF17102B),
          toolbarWidgetColor:        Colors.white,
          backgroundColor:           const Color(0xFF07050D),
          activeControlsWidgetColor: const Color(0xFFF59E0B),
          lockAspectRatio:           true,
          hideBottomControls:        false,
          showCropGrid:              true,
          initAspectRatio: field == 'cover'
              ? CropAspectRatioPreset.ratio16x9
              : CropAspectRatioPreset.square,
        ),
        IOSUiSettings(
          title:                  field == 'cover' ? 'Crop Cover' : 'Crop Avatar',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          aspectRatioPickerButtonHidden: true,
          rotateClockwiseButtonHidden: false,
          hidesNavigationBar: false,
        ),
      ],
    );
    if (cropped == null) return;

    if (!ctx.mounted) return;
    if (field == 'avatar') {
      ctx.read<ProfileBloc>().add(UploadAvatarEvent(File(cropped.path)));
    } else {
      ctx.read<ProfileBloc>().add(UploadCoverEvent(File(cropped.path)));
    }
  }

  Future<ImageSource?> _showSourcePicker(BuildContext ctx) {
    return showModalBottomSheet<ImageSource>(
      context:          ctx,
      useRootNavigator: true,
      backgroundColor:  const Color(0xFF17102B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width:  40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color:        Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: Colors.white70),
              title: const Text('Choose from Gallery',
                  style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined,
                  color: Colors.white70),
              title: const Text('Take a Photo',
                  style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditSheet(BuildContext ctx, String currentBio) async {
    // Capture BLoC before opening the sheet.
    final bloc = ctx.read<ProfileBloc>();

    final ctrl = TextEditingController(text: currentBio);

    String? savedBio;

    try {
      await showModalBottomSheet<void>(
        context: ctx,
        useRootNavigator: true,
        backgroundColor: const Color(0xFF17102B),
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        builder: (sheetCtx) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Edit Bio',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: ctrl,
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                    maxLines: 4,
                    maxLength: 300,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      hintText: 'Tell the world about yourself…',
                      hintStyle: TextStyle(
                        color: Colors.white38,
                      ),
                      counterStyle: TextStyle(
                        color: Colors.white38,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final bio = ctrl.text.trim();

                        // Store only.
                        // DON'T update BLoC while the sheet is closing.
                        savedBio = bio;

                        // Close the keyboard first.
                        FocusScope.of(sheetCtx).unfocus();

                        // Then close the bottom sheet.
                        Navigator.of(sheetCtx).pop();
                      },
                      child: const Text('Save'),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      );

      // IMPORTANT:
      // The BottomSheet is completely closed now.
      // Only after that do we update BLoC.
      if (savedBio != null) {
        bloc.add(UpdateBioEvent(savedBio!));
      }
    } finally {
      // Dispose only after the BottomSheet has finished closing.
      ctrl.dispose();
    }
  }
  String _fmt(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

class _ActionButtons extends StatelessWidget {
  final bool         isFollowing;
  final VoidCallback onFollow;

  const _ActionButtons({required this.isFollowing, required this.onFollow});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onFollow,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            decoration: BoxDecoration(
              gradient: isFollowing
                  ? null
                  : const LinearGradient(
                colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
              ),
              color: isFollowing ? Colors.white.withOpacity(0.06) : null,
              border: Border.all(
                color: isFollowing
                    ? const Color(0xFF7C3AED)
                    : Colors.transparent,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: isFollowing
                  ? null
                  : [
                BoxShadow(
                  color:      const Color(0xFFEC4899).withOpacity(0.40),
                  blurRadius: 12,
                  offset:     const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isFollowing ? Icons.check_rounded : Icons.person_add_alt_1_rounded,
                  color: Colors.white,
                  size: 15,
                ),
                const SizedBox(width: 5),
                Text(
                  isFollowing ? 'Following' : 'Follow',
                  style: TextStyle(
                    color:      isFollowing ? Colors.white70 : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize:   13,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color:        Colors.white.withOpacity(0.05),
            border:       Border.all(color: const Color(0xFF7C3AED)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chat_bubble_outline_rounded,
                  color: Colors.white70, size: 14),
              SizedBox(width: 5),
              Text('Message',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Level badge ──────────────────────────────────────────────────────────────

class _LevelBadge extends StatelessWidget {
  final int level;
  final VoidCallback? onTap;
  const _LevelBadge({required this.level, this.onTap});

  @override
  Widget build(BuildContext context) {
    final style = getLevelStyle(level);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 7, 10, 7),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin:  Alignment.topLeft,
            end:    Alignment.bottomRight,
            colors: [
              style.badgeBg,
              Color.lerp(style.badgeBg, Colors.black, 0.25)!,
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.15), width: 0.6),
          boxShadow: [
            BoxShadow(
              color:      style.badgeBg.withOpacity(0.45),
              blurRadius: 10,
              spreadRadius: 0,
              offset:     const Offset(0, 2),
            ),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (style.emoji != null)
            Text(style.emoji!, style: const TextStyle(fontSize: 13))
          else
            const Icon(Icons.eco_rounded, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            'Level $level',
            style: TextStyle(
              color:      style.badgeText,
              fontSize:   13,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded,
                color: style.badgeText.withOpacity(0.8), size: 18),
          ],
        ]),
      ),
    );
  }
}

// ── Stat card ─────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String     label;
  final String     value;
  final IconData   icon;
  final Color      color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end:   Alignment.bottomRight,
            colors: [
              color.withOpacity(0.15),
              color.withOpacity(0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color:  color.withOpacity(0.15),
              shape:  BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: TextStyle(
              color:      color,
              fontSize:   18,
              fontWeight: FontWeight.bold,
            )),
            Text(label, style: const TextStyle(
              color:    Colors.white38,
              fontSize: 11,
            )),
          ]),
        ]),
      ),
    ),
  );
}

// ── Quick action buttons ─────────────────────────────────────────────────────

class _StatsSheet extends StatelessWidget {
  final AppUser user;
  const _StatsSheet({required this.user});

  String _fmtTime(int hours, int minutes) {
    final totalMins = minutes % 60;
    if (hours == 0) return '${totalMins}m';
    return '${hours}h ${totalMins}m';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [const Color(0xFF1D1338), const Color(0xFF17102B)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
          const Row(
            children: [
              Icon(Icons.bar_chart, color: Color(0xFFF59E0B), size: 22),
              SizedBox(width: 8),
              Text('Live Stats',
                  style: TextStyle(
                      color: Colors.white, fontSize: 18,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _StatItem(
                icon: '🎵', label: 'Audio Days',
                value: '${user.audioLiveDays}', unit: 'days',
                color: const Color(0xFFEC4899),
              ),
              const SizedBox(width: 12),
              _StatItem(
                icon: '🎥', label: 'Video Days',
                value: '${user.videoLiveDays}', unit: 'days',
                color: const Color(0xFF3498DB),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatItem(
                icon: '⏱', label: 'Total Live Time',
                value: _fmtTime(user.totalLiveHours, user.totalLiveMinutes),
                unit: '', color: const Color(0xFFE74C3C),
              ),
              const SizedBox(width: 12),
              _StatItem(
                icon: '👥', label: 'Followers',
                value: '${user.followerCount}', unit: 'people',
                color: const Color(0xFF27AE60),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatItem(
                icon: '🪙', label: 'Coins',
                value: '${user.coinBalance}', unit: '',
                color: const Color(0xFFF59E0B),
              ),
              const SizedBox(width: 12),
              _StatItem(
                icon: '💎', label: 'Diamonds',
                value: '${user.diamondBalance}', unit: '',
                color: const Color(0xFF3498DB),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            '🏅 A day is counted once you complete 40 mins in a single live session',
            style: TextStyle(color: Colors.white24, fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final String unit;
  final Color  color;

  const _StatItem({
    required this.icon, required this.label, required this.value,
    required this.unit, required this.color,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon == '💎')
            // App diamond image; the hidden emoji keeps the exact same line
            // height as the Coins card, so both cards stay equal height.
            Stack(alignment: Alignment.centerLeft, children: [
              Opacity(opacity: 0,
                  child: Text(icon, style: const TextStyle(fontSize: 24))),
              const DiamondIcon(size: 24),
            ])
          else
            Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 22,
                  fontWeight: FontWeight.w400)),
          if (unit.isNotEmpty)
            Text(unit,
                style: TextStyle(
                    color: color.withOpacity(0.7), fontSize: 11)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  color: Colors.white54, fontSize: 11)),
        ],
      ),
    ),
  );
}

// ── Banned Users Sheet ────────────────────────────────────────────────────────

class _BannedUsersSheet extends StatefulWidget {
  const _BannedUsersSheet();

  @override
  State<_BannedUsersSheet> createState() => _BannedUsersSheetState();
}

class _BannedUsersSheetState extends State<_BannedUsersSheet> {
  final _api   = getIt<AuthApi>();
  List<dynamic> _bans    = [];
  bool          _loading = true;
  final Set<int> _unbanning = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final bans = await _api.getMyBannedUsers();
      if (mounted) setState(() { _bans = bans; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _unban(int userId) async {
    setState(() => _unbanning.add(userId));
    try {
      await _api.unbanUser(userId.toString());
      if (mounted) setState(() => _bans.removeWhere((b) => b['user_id'] == userId));
    } catch (_) {}
    if (mounted) setState(() => _unbanning.remove(userId));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.65,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [const Color(0xFF1D1338), const Color(0xFF17102B)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2)),
          ),
          const Text('Banned Users',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Divider(color: Colors.white12),
          Expanded(child: _loading
              ? const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFFF59E0B)))
              : _bans.isEmpty
              ? const Center(
              child: Text('No banned users',
                  style: TextStyle(
                      color: Colors.white38, fontSize: 14)))
              : ListView.separated(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 4),
            itemCount:   _bans.length,
            separatorBuilder: (_, __) =>
            const Divider(color: Colors.white10, height: 1),
            itemBuilder: (_, i) {
              final b         = _bans[i] as Map<String, dynamic>;
              final userId    = b['user_id'] as int;
              final username  = b['username']     as String? ?? '';
              final dispName  = b['display_name'] as String?;
              final avatarUrl = b['avatar_url']   as String?;
              final level     = b['level']        as int? ?? 1;
              final roomId    = b['room_id']      as String?;
              final isUnbanning = _unbanning.contains(userId);

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 4, vertical: 2),
                leading: CircleAvatar(
                  radius:          22,
                  backgroundColor: const Color(0xFF2B1F45),
                  backgroundImage: avatarUrl != null
                      ? CachedNetworkImageProvider(avatarUrl)
                      : null,
                  child: avatarUrl == null
                      ? Text(
                      username.isNotEmpty
                          ? username[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          color: Colors.white))
                      : null,
                ),
                title: Text(
                  dispName ?? username,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13),
                ),
                subtitle: Text(
                  roomId != null
                      ? 'Room ban'
                      : 'Banned',
                  style: const TextStyle(
                      color: Colors.white38, fontSize: 11),
                ),
                trailing: isUnbanning
                    ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFF59E0B)))
                    : GestureDetector(
                  onTap: () => _unban(userId),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius:
                      BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white24),
                    ),
                    child: const Text('Unban',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12)),
                  ),
                ),
              );
            },
          )),
        ],
      ),
    );
  }
}


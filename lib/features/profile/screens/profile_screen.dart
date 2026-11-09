import 'dart:io';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/widgets/framed_avatar.dart';
import 'package:dexo_live/core/api/auth_api.dart';
import 'package:dexo_live/core/di/injection.dart';
import 'package:dexo_live/core/models/app_user.dart';
import 'package:dexo_live/features/profile/widgets/followers_sheet.dart';
import 'package:dexo_live/features/reels/api/reel_api.dart';
import 'package:dexo_live/features/reels/bloc/reel_bloc.dart';
import 'package:dexo_live/features/reels/screens/profile_reels_screen.dart';
import 'package:flutter/material.dart';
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
        return Scaffold(
          backgroundColor: const Color(0xFF07050D),
          body: RefreshIndicator(
            color:           const Color(0xFFF59E0B),
            backgroundColor: const Color(0xFF17102B),
            onRefresh: () async =>
                ctx.read<ProfileBloc>().add(LoadProfileEvent(widget.userId)),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin:  Alignment.topCenter,
                        end:    Alignment.bottomCenter,
                        colors: [
                          Color(0xFF190C33),
                          Color(0xFF07050D),
                          Color(0xFF07050D),
                        ],
                        stops: [0.0, 0.35, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 260, right: -60,
                  child: IgnorePointer(
                    child: Container(
                      width: 220, height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF7C3AED).withOpacity(0.14),
                            const Color(0xFF7C3AED).withOpacity(0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      expandedHeight: 200,
                      pinned:         true,
                      backgroundColor: const Color(0xFF07050D),
                      leading: IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color:  Colors.black.withOpacity(0.45),
                            shape:  BoxShape.circle,
                            border: Border.all(color: Colors.white.withOpacity(0.18)),
                            boxShadow: [
                              BoxShadow(
                                color:      Colors.black.withOpacity(0.3),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white, size: 16),
                        ),
                        onPressed: () => context.pop(),
                      ),
                      actions: [
                        if (state.isMe)
                          IconButton(
                            icon: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color:  Colors.black.withOpacity(0.4),
                                shape:  BoxShape.circle,
                                border: Border.all(color: Colors.white24),
                              ),
                              child: const Icon(Icons.edit_outlined,
                                  color: Colors.white, size: 18),
                            ),
                            onPressed: () => _showEditSheet(ctx, user.bio ?? ''),
                          ),
                        if (state.isMe)
                          PopupMenuButton<String>(
                            icon: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color:  Colors.black.withOpacity(0.4),
                                shape:  BoxShape.circle,
                                border: Border.all(color: Colors.white24),
                              ),
                              child: const Icon(Icons.tune_rounded,
                                  color: Colors.white, size: 20),
                            ),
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
                            // itemBuilder: (_) => [
                            //   const PopupMenuItem(
                            //     value: 'stats',
                            //     child: Row(children: [
                            //       Icon(Icons.bar_chart,
                            //           color: Color(0xFFF59E0B), size: 18),
                            //       SizedBox(width: 10),
                            //       Text('My Stats',
                            //           style: TextStyle(color: Colors.white)),
                            //     ]),
                            //   ),
                            //   const PopupMenuItem(
                            //     value: 'reels',
                            //     child: Row(children: [
                            //       Icon(Icons.video_library_outlined,
                            //           color: Color(0xFFEC4899), size: 18),
                            //       SizedBox(width: 10),
                            //       Text('My Reels',
                            //           style: TextStyle(color: Colors.white)),
                            //     ]),
                            //   ),
                            //   const PopupMenuItem(
                            //     value: 'bans',
                            //     child: Row(children: [
                            //       Icon(Icons.block,
                            //           color: Colors.orange, size: 18),
                            //       SizedBox(width: 10),
                            //       Text('Banned Users',
                            //           style: TextStyle(color: Colors.white)),
                            //     ]),
                            //   ),
                            //   const PopupMenuItem(
                            //     value: 'privacy',
                            //     child: Row(children: [
                            //       Icon(Icons.privacy_tip_outlined,
                            //           color: Color(0xFFEC4899), size: 18),
                            //       SizedBox(width: 10),
                            //       Text('Privacy Policy',
                            //           style: TextStyle(color: Colors.white)),
                            //     ]),
                            //   ),
                            //   const PopupMenuItem(
                            //     value: 'terms',
                            //     child: Row(children: [
                            //       Icon(Icons.description_outlined,
                            //           color: Color(0xFFEC4899), size: 18),
                            //       SizedBox(width: 10),
                            //       Text('Terms & Conditions',
                            //           style: TextStyle(color: Colors.white)),
                            //     ]),
                            //   ),
                            //   const PopupMenuItem(
                            //     value: 'delete_account',
                            //     child: Row(children: [
                            //       Icon(Icons.delete_forever,
                            //           color: Color(0xFFE74C3C), size: 18),
                            //       SizedBox(width: 10),
                            //       Text('Delete Account',
                            //           style: TextStyle(color: Color(0xFFE74C3C))),
                            //     ]),
                            //   ),
                            //   const PopupMenuItem(
                            //     value: 'logout',
                            //     child: Row(children: [
                            //       Icon(Icons.logout,
                            //           color: Color(0xFFE74C3C), size: 18),
                            //       SizedBox(width: 10),
                            //       Text('Logout',
                            //           style: TextStyle(color: Color(0xFFE74C3C))),
                            //     ]),
                            //   ),
                            //
                            // ],
                          ),
                      ],
                      flexibleSpace: FlexibleSpaceBar(
                        background: Stack(
                          children: [

                            Positioned(
                              top: 0, left: 0, right: 0, bottom: 0,
                              child: _CoverPhoto(
                                coverUrl:    user.coverUrl,
                                isMe:        state.isMe,
                                isUploading: state.uploadingField == 'cover',
                                onTap: state.isMe
                                    ? () => _pickImage(ctx, 'cover')
                                    : null,
                              ),
                            ),
                            Positioned(
                              bottom: 0, left: 16,
                              child: _AvatarWidget(
                                avatarUrl:   user.avatarUrl,
                                frameUrl:    user.frameUrl,
                                isMe:        state.isMe,
                                isUploading: state.uploadingField == 'avatar',
                                onTap: state.isMe
                                    ? () => _pickImage(ctx, 'avatar')
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          if (!state.isMe)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
                          const SizedBox(height: 12),

                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // display name design
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    // ═════════════════════════════════════════════
                                    // ✦ ULTRA PREMIUM DISPLAY NAME
                                    // ═════════════════════════════════════════════
                                    Flexible(
                                      child: ShaderMask(
                                        blendMode: BlendMode.srcIn,
                                        shaderCallback: (bounds) {
                                          return const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFFFFFFFF),
                                              Color(0xFFFDFDFD),
                                              Color(0xFFE7E9EC),
                                              Color(0xFFB9BEC5),
                                            ],
                                            stops: [
                                              0.0,
                                              0.28,
                                              0.65,
                                              1.0,
                                            ],
                                          ).createShader(bounds);
                                        },
                                        child: Text(
                                          user.displayName ?? user.username,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 21,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.45,
                                            height: 1.0,
                                            shadows: [
                                              Shadow(
                                                color: Color(0x70000000),
                                                blurRadius: 5,
                                                offset: Offset(0, 2),
                                              ),
                                              Shadow(
                                                color: Color(0x28FFFFFF),
                                                blurRadius: 10,
                                                offset: Offset(0, 0),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),

                                    // ═════════════════════════════════════════════
                                    // ✦ VERIFIED — MINIMAL LUXURY BADGE
                                    // ═════════════════════════════════════════════
                                    if (user.isVerified) ...[
                                      const SizedBox(width: 6),

                                      Container(
                                        width: 19,
                                        height: 19,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,

                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              const Color(0xFFFFD95A).withOpacity(0.22),
                                              const Color(0xFFFFB300).withOpacity(0.08),
                                            ],
                                          ),

                                          border: Border.all(
                                            color: const Color(0xFFFFD54F).withOpacity(0.38),
                                            width: 0.65,
                                          ),

                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFFFFC107).withOpacity(0.18),
                                              blurRadius: 8,
                                              spreadRadius: 0.2,
                                            ),
                                          ],
                                        ),

                                        child: const Icon(
                                          Icons.verified_rounded,
                                          color: Color(0xFFFFCA28),
                                          size: 13.5,
                                        ),
                                      ),
                                    ],

                                    // ═════════════════════════════════════════════
                                    // ✦ EDIT — PREMIUM GLASS CONTROL
                                    // ═════════════════════════════════════════════
                                    if (state.isMe) ...[
                                      const SizedBox(width: 7),

                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => _editDisplayName(
                                          ctx,
                                          user.displayName ?? user.username,
                                        ),
                                        child: Container(
                                          width: 25,
                                          height: 25,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,

                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                Colors.white.withOpacity(0.14),
                                                Colors.white.withOpacity(0.055),
                                                Colors.black.withOpacity(0.10),
                                              ],
                                            ),

                                            border: Border.all(
                                              color: Colors.white.withOpacity(0.18),
                                              width: 0.65,
                                            ),

                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.50),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                              BoxShadow(
                                                color: Colors.white.withOpacity(0.035),
                                                blurRadius: 4,
                                                offset: const Offset(0, -1),
                                              ),
                                            ],
                                          ),

                                          child: const Icon(
                                            Icons.edit_rounded,
                                            color: Color(0xFFF1F3F5),
                                            size: 11.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),

                                // Row(
                                //   children: [
                                //     Flexible(
                                //       child: Text(
                                //         user.displayName ?? user.username,
                                //         style: const TextStyle(
                                //           color:      Colors.white,
                                //           fontSize:   21,
                                //           fontWeight: FontWeight.w800,
                                //           letterSpacing: 0.1,
                                //           height: 1.1,
                                //         ),
                                //         overflow: TextOverflow.ellipsis,
                                //       ),
                                //     ),
                                //     if (user.isVerified) ...[
                                //       const SizedBox(width: 6),
                                //       const Icon(Icons.verified,
                                //           color: Color(0xFFF59E0B), size: 18),
                                //     ],
                                //     if (state.isMe) ...[
                                //       const SizedBox(width: 6),
                                //       GestureDetector(
                                //         onTap: () => _editDisplayName(ctx, user.displayName ?? user.username),
                                //         child: Container(
                                //           padding: const EdgeInsets.all(4),
                                //           decoration: BoxDecoration(
                                //             color:  Colors.black.withOpacity(0.45),
                                //             shape:  BoxShape.circle,
                                //             border: Border.all(color: Colors.white24),
                                //           ),
                                //           child: const Icon(Icons.edit,
                                //               color: Colors.white, size: 12),
                                //         ),
                                //       ),
                                //     ],
                                //   ],
                                // ),
                                const SizedBox(height: 6),
                                // Container(
                                //   padding: const EdgeInsets.symmetric(
                                //       horizontal: 8, vertical: 3),
                                //   decoration: BoxDecoration(
                                //     color: Colors.white.withOpacity(0.06),
                                //     borderRadius: BorderRadius.circular(8),
                                //   ),
                                //   child: Text('ID: ${user.id + 100000}',
                                //       style: const TextStyle(
                                //           color: Colors.white54,
                                //           fontSize: 12,
                                //           fontWeight: FontWeight.w500,
                                //           letterSpacing: 0.3)),
                                // ),
                                GestureDetector(
                                  onTap: () async {
                                    final id = '${user.id + 845200}';
                                    await Clipboard.setData(
                                      ClipboardData(text: id),
                                    );

                                    if (!context.mounted) return;


                                    if (context.mounted) {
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
                                              color: const Color(0xFFFFD166).withOpacity(0.20),
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          const Color(0xFFFFD700).withOpacity(0.13),
                                          const Color(0xFFFFA500).withOpacity(0.05),
                                          Colors.white.withOpacity(0.035),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFFFD166).withOpacity(0.22),
                                        width: 0.8,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFFFB000).withOpacity(0.08),
                                          blurRadius: 14,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // ID icon
                                        Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,

                                            // Premium dark glass
                                            color: const Color(0xFF151515),

                                            // Metallic border
                                            border: Border.all(
                                              color: const Color(0xFFFFFFFF).withOpacity(0.28),
                                              width: 0.8,
                                            ),

                                            // Deep 3D shadow
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.75),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                              BoxShadow(
                                                color: Colors.white.withOpacity(0.06),
                                                blurRadius: 2,
                                                offset: const Offset(0, -1),
                                              ),
                                            ],
                                          ),

                                          child: const Icon(
                                            Icons.fingerprint_rounded,
                                            color: Color(0xFFF8F8F8),
                                            size: 14,
                                          ),
                                        ),

                                        const SizedBox(width: 7),

                                        // ID text
                                        Text(
                                          'ID: ${user.id + 845200}',
                                          style: const TextStyle(
                                            color: Color(0xFFFFE7A3),
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.45,
                                          ),
                                        ),

                                        const SizedBox(width: 7),

                                        // Copy icon
                                        Icon(
                                          Icons.copy_rounded,
                                          color: Colors.white.withOpacity(0.45),
                                          size: 14,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // BIO
                                // if (user.bio != null && user.bio!.isNotEmpty) ...[
                                //   const SizedBox(height: 10),
                                //   Text(
                                //     user.bio!,
                                //     style: const TextStyle(
                                //         color: Colors.white70,
                                //         fontSize: 13,
                                //         height: 1.35),
                                //     maxLines: 3,
                                //     overflow: TextOverflow.ellipsis,
                                //   ),
                                // ],
                                if ((user.bio ?? '').trim().isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    user.bio!.trim(),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: _StatsCard(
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
                          const SizedBox(height: 16),

                          if (state.isMe)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: _UpgradeLevelBanner(
                                level: user.level,
                                onTap: () {
                                  final router = GoRouter.of(context); // ad-er age capture kore rakhun
                                  InterstitialAdManager.showAd(
                                    onAdDismissed: () => router.push('/level'),
                                  );
                                },
                              ),
                            ),
                          if (state.isMe) const SizedBox(height: 22),

                          // ── Quick action buttons ─────────────────────────
                          if (state.isMe)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: _QuickActions(user: user),
                            ),
                          const SizedBox(height: 60),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
  // -------Edit BIO
  // void _showEditSheet(BuildContext ctx, String currentBio) {
  //   // Capture the bloc reference up-front so we never need to call
  //   // ctx.read() again later (ctx may belong to a widget that gets
  //   // rebuilt/removed by the time the user taps Save).
  //   final bloc = ctx.read<ProfileBloc>();
  //   final ctrl = TextEditingController(text: currentBio);
  //   showModalBottomSheet(
  //     context:            ctx,
  //     useRootNavigator:   true,
  //     backgroundColor:    const Color(0xFF17102B),
  //     isScrollControlled: true,
  //     shape: const RoundedRectangleBorder(
  //       borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  //     ),
  //     builder: (sheetCtx) => Padding(
  //       padding: EdgeInsets.only(
  //         bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
  //         left:   20,
  //         right:  20,
  //         top:    20,
  //       ),
  //       child: SingleChildScrollView(
  //         child: Column(
  //           mainAxisSize: MainAxisSize.min,
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             const Text(
  //               'Edit Bio',
  //               style: TextStyle(
  //                 color:      Colors.white,
  //                 fontSize:   18,
  //                 fontWeight: FontWeight.bold,
  //               ),
  //             ),
  //             const SizedBox(height: 16),
  //             TextField(
  //               controller: ctrl,
  //               style:      const TextStyle(color: Colors.white),
  //               maxLines:   4,
  //               maxLength:  300,
  //               decoration: const InputDecoration(
  //                 hintText:    'Tell the world about yourself…',
  //                 counterStyle: TextStyle(color: Colors.white38),
  //               ),
  //             ),
  //             const SizedBox(height: 14),
  //             SizedBox(
  //               width: double.infinity,
  //               child: ElevatedButton(
  //                 onPressed: () {
  //                   final newBio = ctrl.text.trim();
  //                   bloc.add(UpdateBioEvent(newBio));
  //                   Navigator.pop(sheetCtx);
  //                 },
  //                 child: const Text('Save'),
  //               ),
  //             ),
  //             const SizedBox(height: 24),
  //           ],
  //         ),
  //       ),
  //     ),
  //   ).whenComplete(() => ctrl.dispose());
  // }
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

class _CoverPhoto extends StatelessWidget {
  final String?      coverUrl;
  final bool         isMe;
  final bool         isUploading;
  final VoidCallback? onTap;

  const _CoverPhoto({
    required this.coverUrl,
    required this.isMe,
    required this.isUploading,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          coverUrl != null && coverUrl!.isNotEmpty
              ? CachedNetworkImage(
            imageUrl:   coverUrl!,
            fit:        BoxFit.cover,
            errorWidget: (_, __, ___) => _GradientBg(),
          )
              : _GradientBg(),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin:  Alignment.topCenter,
                  end:    Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.20),
                    Colors.transparent,
                    Colors.transparent,
                    const Color(0xFF07050D).withOpacity(0.55),
                    const Color(0xFF07050D),
                  ],
                  stops: const [0.0, 0.25, 0.55, 0.85, 1.0],
                ),
              ),
            ),
          ),
          if (isMe && !isUploading)
            Positioned(
              bottom: 12, right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color:        Colors.black54,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.camera_alt, color: Colors.white70, size: 14),
                    SizedBox(width: 4),
                    Text('Change Cover',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
            ),
          if (isUploading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFFF59E0B)),
                    SizedBox(height: 8),
                    Text('Uploading…',
                        style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GradientBg extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin:  Alignment.topLeft,
            end:    Alignment.bottomRight,
            colors: [
              Color(0xFF3A1F5C),
              Color(0xFF2B1F45),
              Color(0xFF0D0818),
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
      ),
      Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.6, -0.8),
            radius: 1.1,
            colors: [
              const Color(0xFFF59E0B).withOpacity(0.10),
              Colors.transparent,
            ],
          ),
        ),
      ),
    ],
  );
}

class _AvatarWidget extends StatelessWidget {
  final String?      avatarUrl;
  final String?      frameUrl;
  final bool         isMe;
  final bool         isUploading;
  final VoidCallback? onTap;

  const _AvatarWidget({
    required this.avatarUrl,
    required this.frameUrl,
    required this.isMe,
    required this.isUploading,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Soft dual-tone glow behind the avatar for a premium, lit-from-within feel
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF8B5CF6).withOpacity(0.20),
                  const Color(0xFF8B5CF6).withOpacity(0.0),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color:      const Color(0xFFF59E0B).withOpacity(0.22),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color:      Colors.black.withOpacity(0.35),
                  blurRadius: 10,
                  offset:     const Offset(0, 4),
                ),
              ],
            ),
          ),
          // Gradient ring + avatar with SVGA frame, properly centered
          Container(
            width: 92, height: 92,
            padding: const EdgeInsets.all(2.5),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [
                  Color(0xFF8B5CF6),
                  Color(0xFFEC4899),
                  Color(0xFF3498DB),
                  Color(0xFF8B5CF6),
                ],
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF07050D),
              ),
              child: isUploading
                  ? Stack(alignment: Alignment.center, children: [
                CircleAvatar(radius: 44, backgroundColor: const Color(0xFF2B1F45)),
                const CircularProgressIndicator(color: Color(0xFFF59E0B), strokeWidth: 2),
              ])
                  : FramedAvatar(
                avatarUrl: avatarUrl,
                frameUrl:  frameUrl,
                size:      82,
              ),
            ),
          ),
          if (isMe && !isUploading)
            Positioned(
              bottom: (frameUrl != null && frameUrl!.isNotEmpty) ? 8 : 0,
              right:  (frameUrl != null && frameUrl!.isNotEmpty) ? 8 : 0,
              child: Container(
                width: 26, height: 26,
                decoration: BoxDecoration(
                  color:  const Color(0xFFF59E0B),
                  shape:  BoxShape.circle,
                  border: Border.all(color: const Color(0xFF07050D), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color:      const Color(0xFFF59E0B).withOpacity(0.5),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: const Icon(Icons.camera_alt, color: Colors.black, size: 14),
              ),
            ),
          Positioned(
            top: 4, right: 4,
            child: Container(
              width: 12, height: 12,
              decoration: BoxDecoration(
                color:  const Color(0xFF27AE60),
                shape:  BoxShape.circle,
                border: Border.all(color: const Color(0xFF07050D), width: 2),
                boxShadow: [
                  BoxShadow(
                    color:      const Color(0xFF27AE60).withOpacity(0.6),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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

class _QuickActions extends StatelessWidget {
  final dynamic user;
  const _QuickActions({required this.user});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);   // ← নতুন

    final items = [
      _QItem(Icons.account_balance_wallet_rounded, 'Recharge', 'Coins & Diamonds',
          const Color(0xFF8B5CF6), () => context.push('/wallet')),
      _QItem(Icons.monetization_on_rounded, 'Self Earning', 'Watch ads, earn coins',
          const Color(0xFF10B981),
              () => InterstitialAdManager.showAd(
            onAdDismissed: () => router.push('/self-earning'),
          )),
      _QItem(Icons.storefront_rounded,    'My Shop',      'Buy items & frames',
          const Color(0xFF3498DB), () => context.push('/shop')),
      _QItem(Icons.live_tv_rounded,        'My Live',      'Your live sessions',
          const Color(0xFFEC4899), () => InterstitialAdManager.showAd(
    onAdDismissed: () => router.push('/my-lives'),
    )),
      _QItem(Icons.card_giftcard_rounded, 'Daily Reward', 'Claim your rewards',
          const Color(0xFFF59E0B),     () => InterstitialAdManager.showAd(
            onAdDismissed: () => router.push('/daily-reward'),
          )),

      _QItem(Icons.bar_chart_rounded,     'My Level',     'Check your progress',
          const Color(0xFF27AE60), () => InterstitialAdManager.showAd(
    onAdDismissed: () => router.push('/level'),
    )),


      _QItem(Icons.star_rounded,          'My Activity',  'History & records',
          const Color(0xFFE74C3C),  () => InterstitialAdManager.showAd(
    onAdDismissed: () => router.push('/transactions'),
    )),
    //   _QItem(Icons.monetization_on_rounded, 'Self Earning', 'Watch ads, earn coins',
    //       const Color(0xFF10B981), () => context.push('/self-earning')),
      if (user.isAgencyOwner == true)

        _QItem(Icons.business_center_rounded, 'Agency', 'Manage your agency',
            const Color(0xFF06B6D4),
                () => launchUrl(
              Uri.parse('https://insafapi.insafelive.com/agency-portal'),
              mode: LaunchMode.externalApplication,
            )),



    ];


    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      Row(
        children: [
          // ✨ Premium Icon
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFD700),
                  Color(0xFFFFA500),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFB000).withOpacity(0.22),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xFF24120A),
              size: 18,
            ),
          ),

          const SizedBox(width: 9),

          // Quick Actions Text
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                Colors.white,
                Color(0xFFFFE7A0),
                Color(0xFFFFC247),
              ],
            ).createShader(bounds),
            blendMode: BlendMode.srcIn,
            child: const Text(
              'Creator Hub',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.1,
              ),
            ),
          ),

          const Spacer(),

          // View All
          GestureDetector(
            onTap: () => context.push('/shop'),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.055),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View All',
                    style: TextStyle(
                      color: Color(0xFFB8AFC8),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFB8AFC8),
                    size: 17,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      _WithdrawBanner(diamonds: user.diamondBalance),
      // const SizedBox(height: 1),

      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.92,
        children: items.map((it) => _ActionBtn(item: it)).toList(),
      ),
    ]);
  }
}

// ── Withdraw banner ──────────────────────────────────────────────────────────

class _WithdrawBanner extends StatelessWidget {
  /// 1 diamond = 0.008 BDT  →  1,00,000 diamond = 800 BDT
  static const double kRate = 0.008;
  static const int    kMin  = 300000;

  final int diamonds;
  const _WithdrawBanner({required this.diamonds});

  String _fmt(int n) {
    if (n >= 3000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  String _taka(int d) {
    final v = d * kRate;
    return v >= 1000
        ? '৳${v.toStringAsFixed(0)}'
        : '৳${v.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final bool ready    = diamonds >= kMin;
    final int  progress = ready ? kMin : diamonds;
    final double pct    = (progress / kMin).clamp(0.0, 1.0);

    return GestureDetector(
      // onTap: () => context.push('/withdraw'),
      onTap: () => InterstitialAdManager.showAd(
        onAdDismissed: () {
          if (context.mounted) context.push('/withdraw');
        },
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin:  Alignment.topLeft,
            end:    Alignment.bottomRight,
            colors: [Color(0xFF0F3D2E), Color(0xFF14532D), Color(0xFF1A1033)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF34D399).withOpacity(0.35)),
          boxShadow: [
            BoxShadow(
              color:      const Color(0xFF10B981).withOpacity(0.18),
              blurRadius: 14,
              offset:     const Offset(0, 4),
            ),
          ],
        ),
        child: Column(children: [
          Row(children: [
            Container(
              width: 38, height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin:  Alignment.topLeft,
                  end:    Alignment.bottomRight,
                  colors: [Color(0xFF34D399), Color(0xFF059669)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color:      const Color(0xFF34D399).withOpacity(0.45),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(
                Icons.account_balance_rounded,
                color: Colors.white, size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Text('Withdraw', style: TextStyle(
                      color:      Colors.white,
                      fontSize:   14.5,
                      fontWeight: FontWeight.w900,
                    )),
                    const SizedBox(width: 6),
                    if (ready)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF34D399).withOpacity(0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('READY', style: TextStyle(
                          color:         Color(0xFF6EE7B7),
                          fontSize:      8.5,
                          fontWeight:    FontWeight.w900,
                          letterSpacing: 0.6,
                        )),
                      ),
                  ]),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.diamond_rounded,
                        color: Color(0xFF60A5FA), size: 12),
                    const SizedBox(width: 4),
                    Text(_fmt(diamonds), style: const TextStyle(
                      color:      Color(0xFF60A5FA),
                      fontSize:   11.5,
                      fontWeight: FontWeight.w700,
                    )),
                    const Text('  ≈  ', style: TextStyle(
                        color: Colors.white24, fontSize: 11)),
                    Text(_taka(diamonds), style: const TextStyle(
                      color:      Color(0xFFFFC247),
                      fontSize:   11.5,
                      fontWeight: FontWeight.w800,
                    )),
                  ]),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: ready
                    ? const Color(0xFF10B981)
                    : Colors.white.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withOpacity(ready ? 0.0 : 0.09),
                ),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(ready ? 'Cash Out' : 'Details', style: TextStyle(
                  color:      ready ? Colors.white : const Color(0xFFB8AFC8),
                  fontSize:   11.5,
                  fontWeight: FontWeight.w800,
                )),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right_rounded,
                    color: ready ? Colors.white : const Color(0xFFB8AFC8),
                    size: 16),
              ]),
            ),
          ]),

          if (!ready) ...[
            const SizedBox(height: 11),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value:           pct,
                minHeight:       5,
                backgroundColor: Colors.white.withOpacity(0.07),
                valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF34D399)),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Minimum ${_fmt(kMin)} diamonds • need '
                    '${_fmt(kMin - diamonds)} more',
                style: TextStyle(
                  color:    Colors.white.withOpacity(0.45),
                  fontSize: 9.5,
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _QItem {
  final IconData     icon;
  final String       title;
  final String       subtitle;
  final Color        color;
  final VoidCallback onTap;
  const _QItem(this.icon, this.title, this.subtitle, this.color, this.onTap);
}

class _ActionBtn extends StatelessWidget {
  final _QItem item;
  const _ActionBtn({required this.item});

  @override
  Widget build(BuildContext context) {
    final deep = Color.lerp(item.color, const Color(0xFF0A0612), 0.55)!;
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin:  Alignment.topLeft,
            end:    Alignment.bottomRight,
            colors: [
              deep.withOpacity(0.95),
              deep.withOpacity(0.65),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: item.color.withOpacity(0.45)),
          boxShadow: [
            BoxShadow(
              color:      item.color.withOpacity(0.18),
              blurRadius: 8,
              offset:     const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width:  34, height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: item.color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color:      item.color.withOpacity(0.5),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Icon(item.icon, color: Colors.white, size: 17),
            ),
            const SizedBox(height: 7),
            Text(item.title,
              style: const TextStyle(
                color:      Colors.white,
                fontSize:   11.5,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 1),
            Text(item.subtitle,
              style: TextStyle(
                color:    Colors.white.withOpacity(0.55),
                fontSize: 9,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final String       followers;
  final String       following;
  final String?      coins;
  final String?      diamonds;
  final VoidCallback onFollowers;
  final VoidCallback onFollowing;
  final VoidCallback onWallet;

  const _StatsCard({
    required this.followers,
    required this.following,
    required this.coins,
    required this.diamonds,
    required this.onFollowers,
    required this.onFollowing,
    required this.onWallet,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          _StatCell(
            icon:  Icons.people_alt_rounded,
            value: followers,
            label: 'Followers',
            onTap: onFollowers,
          ),
          _StatCell(
            icon:  Icons.person_add_alt_1_rounded,
            value: following,
            label: 'Following',
            onTap: onFollowing,
          ),
          if (coins != null)
            _StatCell(
              icon:      Icons.monetization_on_rounded,
              value:     coins!,
              label:     'Coins',
              color:     const Color(0xFFF59E0B),
              highlight: true,
              onTap:     onWallet,
            ),
          if (diamonds != null)
            _StatCell(
              icon:      Icons.diamond_rounded,
              value:     diamonds!,
              label:     'Diamonds',
              color:     const Color(0xFF3498DB),
              highlight: true,
              onTap:     onWallet,
            ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final IconData      icon;
  final String        value;
  final String        label;
  final Color?        color;
  final bool          highlight;
  final VoidCallback? onTap;

  const _StatCell({
    required this.icon,
    required this.value,
    required this.label,
    this.color,
    this.highlight = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Colors.white70;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: highlight ? tint.withOpacity(0.14) : null,
              borderRadius: BorderRadius.circular(12),
              border: highlight
                  ? Border.all(color: tint.withOpacity(0.30))
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: highlight ? tint : Colors.white38, size: 16),
                const SizedBox(height: 5),
                Text(value,
                    style: TextStyle(
                        color: highlight ? tint : Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(label,
                    style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Upgrade level banner ─────────────────────────────────────────────────────

class _UpgradeLevelBanner extends StatelessWidget {
  final int          level;
  final VoidCallback onTap;
  const _UpgradeLevelBanner({required this.level, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin:  Alignment.topLeft,
            end:    Alignment.bottomRight,
            colors: [Color(0xFF6D28D9), Color(0xFFEC4899)],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color:      const Color(0xFFEC4899).withOpacity(0.30),
              blurRadius: 16,
              offset:     const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width:  46, height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$level',
                style: const TextStyle(
                  color:      Colors.white,
                  fontSize:   20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Upgrade Your Level',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800)),
                  SizedBox(height: 2),
                  Text('Complete missions and get more rewards!',
                      style: TextStyle(
                          color: Colors.white70, fontSize: 11.5)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.20),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('View Level',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                  Icon(Icons.chevron_right_rounded,
                      color: Colors.white, size: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stats Sheet ───────────────────────────────────────────────────────────────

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

// import 'dart:io';
// import 'package:flutter/services.dart';
// import 'package:cached_network_image/cached_network_image.dart';
// import '../../../core/widgets/framed_avatar.dart';
// import 'package:dexo_live/core/api/auth_api.dart';
// import 'package:dexo_live/core/di/injection.dart';
// import 'package:dexo_live/core/models/app_user.dart';
// import 'package:dexo_live/features/profile/widgets/followers_sheet.dart';
// import 'package:dexo_live/features/reels/api/reel_api.dart';
// import 'package:dexo_live/features/reels/bloc/reel_bloc.dart';
// import 'package:dexo_live/features/reels/screens/profile_reels_screen.dart';
// import 'package:flutter/material.dart';
// import '../../../features/level/screens/level_screen.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:go_router/go_router.dart';
// import 'package:image_cropper/image_cropper.dart';
// import 'package:image_picker/image_picker.dart';
// //import 'package:king_live/core/api/auth_api.dart';
// //import 'package:king_live/core/di/injection.dart';
// //import 'package:king_live/core/models/app_user.dart';
// //import 'package:king_live/features/profile/widgets/followers_sheet.dart';
// //import 'package:king_live/features/reels/screens/profile_reels_screen.dart';
// //import 'package:king_live/features/reels/bloc/reel_bloc.dart';
// //import 'package:king_live/features/reels/api/reel_api.dart';
//
// import '../bloc/profile_bloc.dart';
// import '../../live_room/widgets/chat_overlay.dart' show getLevelStyle;
// import '../../auth/bloc/auth_bloc.dart';
//
// class ProfileScreen extends StatefulWidget {
//   final String userId;
//   const ProfileScreen({super.key, required this.userId});
//
//   @override
//   State<ProfileScreen> createState() => _ProfileScreenState();
// }
//
// class _ProfileScreenState extends State<ProfileScreen> {
//   final _picker = ImagePicker();
//
//   @override
//   void initState() {
//     super.initState();
//     context.read<ProfileBloc>().add(LoadProfileEvent(widget.userId));
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return BlocConsumer<ProfileBloc, ProfileState>(
//       listenWhen: (p, c) => p.error != c.error && c.error != null,
//       listener: (ctx, state) {
//         if (state.error != null) {
//           ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
//             content:         Text(state.error!),
//             backgroundColor: const Color(0xFFE74C3C),
//           ));
//         }
//       },
//       builder: (ctx, state) {
//         if (state.status == ProfileStatus.loading ||
//             state.user == null) {
//           return const Scaffold(
//             backgroundColor: Color(0xFF07050D),
//             body: Center(
//               child: CircularProgressIndicator(color: Color(0xFFF59E0B)),
//             ),
//           );
//         }
//
//         final user = state.user!;
//         return Scaffold(
//           backgroundColor: const Color(0xFF07050D),
//           body: RefreshIndicator(
//             color:           const Color(0xFFF59E0B),
//             backgroundColor: const Color(0xFF17102B),
//             onRefresh: () async =>
//                 ctx.read<ProfileBloc>().add(LoadProfileEvent(widget.userId)),
//             child: Stack(
//               children: [
//                 const Positioned.fill(
//                   child: DecoratedBox(
//                     decoration: BoxDecoration(
//                       gradient: LinearGradient(
//                         begin:  Alignment.topCenter,
//                         end:    Alignment.bottomCenter,
//                         colors: [
//                           Color(0xFF190C33),
//                           Color(0xFF07050D),
//                           Color(0xFF07050D),
//                         ],
//                         stops: [0.0, 0.35, 1.0],
//                       ),
//                     ),
//                   ),
//                 ),
//                 Positioned(
//                   top: 260, right: -60,
//                   child: IgnorePointer(
//                     child: Container(
//                       width: 220, height: 220,
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         gradient: RadialGradient(
//                           colors: [
//                             const Color(0xFF7C3AED).withOpacity(0.14),
//                             const Color(0xFF7C3AED).withOpacity(0.0),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 CustomScrollView(
//               slivers: [
//                 SliverAppBar(
//                   expandedHeight: 200,
//                   pinned:         true,
//                   backgroundColor: const Color(0xFF07050D),
//                   leading: IconButton(
//                     icon: Container(
//                       padding: const EdgeInsets.all(6),
//                       decoration: BoxDecoration(
//                         color:  Colors.black.withOpacity(0.45),
//                         shape:  BoxShape.circle,
//                         border: Border.all(color: Colors.white.withOpacity(0.18)),
//                         boxShadow: [
//                           BoxShadow(
//                             color:      Colors.black.withOpacity(0.3),
//                             blurRadius: 8,
//                           ),
//                         ],
//                       ),
//                       child: const Icon(Icons.arrow_back_ios_new_rounded,
//                           color: Colors.white, size: 16),
//                     ),
//                     onPressed: () => context.pop(),
//                   ),
//                   actions: [
//                     if (state.isMe)
//                       IconButton(
//                         icon: Container(
//                           padding: const EdgeInsets.all(6),
//                           decoration: BoxDecoration(
//                             color:  Colors.black.withOpacity(0.4),
//                             shape:  BoxShape.circle,
//                             border: Border.all(color: Colors.white24),
//                           ),
//                           child: const Icon(Icons.edit_outlined,
//                               color: Colors.white, size: 18),
//                         ),
//                         onPressed: () => _showEditSheet(ctx, user.bio ?? ''),
//                       ),
//                     if (state.isMe)
//                       PopupMenuButton<String>(
//                         icon: Container(
//                           padding: const EdgeInsets.all(6),
//                           decoration: BoxDecoration(
//                             color:  Colors.black.withOpacity(0.4),
//                             shape:  BoxShape.circle,
//                             border: Border.all(color: Colors.white24),
//                           ),
//                           child: const Icon(Icons.tune_rounded,
//                               color: Colors.white, size: 20),
//                         ),
//                         color: const Color(0xFF17102B),
//                         shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             side: const BorderSide(
//                                 color: Color(0xFF2B1F45))),
//                         onSelected: (val) {
//                           if (val == 'bans') {
//                             showModalBottomSheet(
//                               context:            ctx,
//                               useRootNavigator:   true,
//                               isScrollControlled: true,
//                               backgroundColor:    Colors.transparent,
//                               builder: (_) => const _BannedUsersSheet(),
//                             );
//                           } else if (val == 'stats') {
//                             showModalBottomSheet(
//                               context:            ctx,
//                               useRootNavigator:   true,
//                               isScrollControlled: true,
//                               backgroundColor:    Colors.transparent,
//                               builder: (_) => _StatsSheet(user: user),
//                             );
//                           }
//                           else if (val == 'reels') {
//                             Navigator.push(
//                               ctx,
//                               MaterialPageRoute(
//                                 builder: (_) => BlocProvider(
//                                   create: (_) => ReelBloc(
//                                       api: ReelApi(client: getIt())),
//                                   child: const ProfileReelsScreen(
//                                       isMyProfile: true),
//                                 ),
//                               ),
//                             );
//                           }
//                            else if (val == 'privacy') {
//                             launchUrl(Uri.parse('https://insafapi.insafelive.com/privacy-policy'));
//                           } else if (val == 'terms') {
//                             launchUrl(Uri.parse('https://insafapi.insafelive.com/terms-conditions'));
//                           } else if (val == 'delete_account') {
//                             launchUrl(Uri.parse('https://insafapi.insafelive.com/delete-account'));
//                           } else if (val == 'logout') {
//                             showDialog(
//                               context: ctx,
//                               builder: (_) => AlertDialog(
//                                 backgroundColor: const Color(0xFF17102B),
//                                 shape: RoundedRectangleBorder(
//                                     borderRadius: BorderRadius.circular(16),
//                                     side: const BorderSide(
//                                         color: Color(0xFF2B1F45))),
//                                 title: const Text('Logout?',
//                                     style: TextStyle(color: Colors.white)),
//                                 content: const Text(
//                                     'Are you sure you want to logout?',
//                                     style: TextStyle(color: Colors.white60)),
//                                 actions: [
//                                   TextButton(
//                                     onPressed: () => Navigator.pop(ctx),
//                                     child: const Text('Cancel',
//                                         style: TextStyle(color: Colors.white54)),
//                                   ),
//                                   ElevatedButton(
//                                     style: ElevatedButton.styleFrom(
//                                         backgroundColor: const Color(0xFFE74C3C)),
//                                     onPressed: () {
//                                       Navigator.pop(ctx);
//                                       ctx.read<AuthBloc>().add(LogoutEvent());
//                                     },
//                                     child: const Text('Logout'),
//                                   ),
//                                 ],
//                               ),
//                             );
//                           }
//                         },
//                           itemBuilder: (_) => [
//                             PopupMenuItem(
//                               value: 'stats',
//                               child: Row(
//                                 children: [
//                                   Container(
//                                     padding: const EdgeInsets.all(6),
//                                     decoration: BoxDecoration(
//                                       color: const Color(0xFFF59E0B).withOpacity(0.15),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: const Icon(Icons.bar_chart_rounded,
//                                         color: Color(0xFFF59E0B), size: 18),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   const Text(
//                                     'My Stats',
//                                     style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             PopupMenuItem(
//                               value: 'reels',
//                               child: Row(
//                                 children: [
//                                   Container(
//                                     padding: const EdgeInsets.all(6),
//                                     decoration: BoxDecoration(
//                                       color: const Color(0xFFEC4899).withOpacity(0.15),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: const Icon(Icons.video_library_outlined,
//                                         color: Color(0xFFEC4899), size: 18),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   const Text(
//                                     'My Reels',
//                                     style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             PopupMenuItem(
//                               value: 'bans',
//                               child: Row(
//                                 children: [
//                                   Container(
//                                     padding: const EdgeInsets.all(6),
//                                     decoration: BoxDecoration(
//                                       color: Colors.orange.withOpacity(0.15),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: const Icon(Icons.block,
//                                         color: Colors.orange, size: 18),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   const Text(
//                                     'Banned Users',
//                                     style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const PopupMenuDivider(height: 12),
//                             PopupMenuItem(
//                               value: 'privacy',
//                               child: Row(
//                                 children: [
//                                   Container(
//                                     padding: const EdgeInsets.all(6),
//                                     decoration: BoxDecoration(
//                                       color: const Color(0xFF6366F1).withOpacity(0.15),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: const Icon(Icons.privacy_tip_outlined,
//                                         color: Color(0xFF818CF8), size: 18),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   const Text(
//                                     'Privacy Policy',
//                                     style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             PopupMenuItem(
//                               value: 'terms',
//                               child: Row(
//                                 children: [
//                                   Container(
//                                     padding: const EdgeInsets.all(6),
//                                     decoration: BoxDecoration(
//                                       color: const Color(0xFF0EA5E9).withOpacity(0.15),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: const Icon(Icons.description_outlined,
//                                         color: Color(0xFF38BDF8), size: 18),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   const Text(
//                                     'Terms & Conditions',
//                                     style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const PopupMenuDivider(height: 12),
//                             PopupMenuItem(
//                               value: 'delete_account',
//                               child: Row(
//                                 children: [
//                                   Container(
//                                     padding: const EdgeInsets.all(6),
//                                     decoration: BoxDecoration(
//                                       color: const Color(0xFFE74C3C).withOpacity(0.15),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: const Icon(Icons.delete_forever,
//                                         color: Color(0xFFE74C3C), size: 18),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   const Text(
//                                     'Delete Account',
//                                     style: TextStyle(color: Color(0xFFE74C3C), fontSize: 13, fontWeight: FontWeight.w600),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             PopupMenuItem(
//                               value: 'logout',
//                               child: Row(
//                                 children: [
//                                   Container(
//                                     padding: const EdgeInsets.all(6),
//                                     decoration: BoxDecoration(
//                                       color: const Color(0xFFE74C3C).withOpacity(0.15),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: const Icon(Icons.logout,
//                                         color: Color(0xFFE74C3C), size: 18),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   const Text(
//                                     'Logout',
//                                     style: TextStyle(color: Color(0xFFE74C3C), fontSize: 13, fontWeight: FontWeight.w600),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         // itemBuilder: (_) => [
//                         //   const PopupMenuItem(
//                         //     value: 'stats',
//                         //     child: Row(children: [
//                         //       Icon(Icons.bar_chart,
//                         //           color: Color(0xFFF59E0B), size: 18),
//                         //       SizedBox(width: 10),
//                         //       Text('My Stats',
//                         //           style: TextStyle(color: Colors.white)),
//                         //     ]),
//                         //   ),
//                         //   const PopupMenuItem(
//                         //     value: 'reels',
//                         //     child: Row(children: [
//                         //       Icon(Icons.video_library_outlined,
//                         //           color: Color(0xFFEC4899), size: 18),
//                         //       SizedBox(width: 10),
//                         //       Text('My Reels',
//                         //           style: TextStyle(color: Colors.white)),
//                         //     ]),
//                         //   ),
//                         //   const PopupMenuItem(
//                         //     value: 'bans',
//                         //     child: Row(children: [
//                         //       Icon(Icons.block,
//                         //           color: Colors.orange, size: 18),
//                         //       SizedBox(width: 10),
//                         //       Text('Banned Users',
//                         //           style: TextStyle(color: Colors.white)),
//                         //     ]),
//                         //   ),
//                         //   const PopupMenuItem(
//                         //     value: 'privacy',
//                         //     child: Row(children: [
//                         //       Icon(Icons.privacy_tip_outlined,
//                         //           color: Color(0xFFEC4899), size: 18),
//                         //       SizedBox(width: 10),
//                         //       Text('Privacy Policy',
//                         //           style: TextStyle(color: Colors.white)),
//                         //     ]),
//                         //   ),
//                         //   const PopupMenuItem(
//                         //     value: 'terms',
//                         //     child: Row(children: [
//                         //       Icon(Icons.description_outlined,
//                         //           color: Color(0xFFEC4899), size: 18),
//                         //       SizedBox(width: 10),
//                         //       Text('Terms & Conditions',
//                         //           style: TextStyle(color: Colors.white)),
//                         //     ]),
//                         //   ),
//                         //   const PopupMenuItem(
//                         //     value: 'delete_account',
//                         //     child: Row(children: [
//                         //       Icon(Icons.delete_forever,
//                         //           color: Color(0xFFE74C3C), size: 18),
//                         //       SizedBox(width: 10),
//                         //       Text('Delete Account',
//                         //           style: TextStyle(color: Color(0xFFE74C3C))),
//                         //     ]),
//                         //   ),
//                         //   const PopupMenuItem(
//                         //     value: 'logout',
//                         //     child: Row(children: [
//                         //       Icon(Icons.logout,
//                         //           color: Color(0xFFE74C3C), size: 18),
//                         //       SizedBox(width: 10),
//                         //       Text('Logout',
//                         //           style: TextStyle(color: Color(0xFFE74C3C))),
//                         //     ]),
//                         //   ),
//                         //
//                         // ],
//                       ),
//                   ],
//                   flexibleSpace: FlexibleSpaceBar(
//                     background: Stack(
//                       children: [
//
//                         Positioned(
//                           top: 0, left: 0, right: 0, bottom: 0,
//                           child: _CoverPhoto(
//                             coverUrl:    user.coverUrl,
//                             isMe:        state.isMe,
//                             isUploading: state.uploadingField == 'cover',
//                             onTap: state.isMe
//                                 ? () => _pickImage(ctx, 'cover')
//                                 : null,
//                           ),
//                         ),
//                         Positioned(
//                           bottom: 0, left: 16,
//                           child: _AvatarWidget(
//                             avatarUrl:   user.avatarUrl,
//                             frameUrl:    user.frameUrl,
//                             isMe:        state.isMe,
//                             isUploading: state.uploadingField == 'avatar',
//                             onTap: state.isMe
//                                 ? () => _pickImage(ctx, 'avatar')
//                                 : null,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//
//                 SliverToBoxAdapter(
//                   child: Column(
//                     children: [
//                       if (!state.isMe)
//                         Padding(
//                           padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
//                           child: Align(
//                             alignment: Alignment.centerRight,
//                             child: _ActionButtons(
//                               isFollowing: state.isFollowing,
//                               onFollow: () => ctx.read<ProfileBloc>().add(
//                                 ToggleFollowEvent(
//                                   targetUserId: user.id,
//                                   isFollowing:  state.isFollowing,
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       const SizedBox(height: 12),
//
//                       Padding(
//                         padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             // display name design
//                             Row(
//                               crossAxisAlignment: CrossAxisAlignment.center,
//                               children: [
//                                 // ═════════════════════════════════════════════
//                                 // ✦ ULTRA PREMIUM DISPLAY NAME
//                                 // ═════════════════════════════════════════════
//                                 Flexible(
//                                   child: ShaderMask(
//                                     blendMode: BlendMode.srcIn,
//                                     shaderCallback: (bounds) {
//                                       return const LinearGradient(
//                                         begin: Alignment.topCenter,
//                                         end: Alignment.bottomCenter,
//                                         colors: [
//                                           Color(0xFFFFFFFF),
//                                           Color(0xFFFDFDFD),
//                                           Color(0xFFE7E9EC),
//                                           Color(0xFFB9BEC5),
//                                         ],
//                                         stops: [
//                                           0.0,
//                                           0.28,
//                                           0.65,
//                                           1.0,
//                                         ],
//                                       ).createShader(bounds);
//                                     },
//                                     child: Text(
//                                       user.displayName ?? user.username,
//                                       maxLines: 1,
//                                       overflow: TextOverflow.ellipsis,
//                                       style: const TextStyle(
//                                         color: Colors.white,
//                                         fontSize: 21,
//                                         fontWeight: FontWeight.w800,
//                                         letterSpacing: -0.45,
//                                         height: 1.0,
//                                         shadows: [
//                                           Shadow(
//                                             color: Color(0x70000000),
//                                             blurRadius: 5,
//                                             offset: Offset(0, 2),
//                                           ),
//                                           Shadow(
//                                             color: Color(0x28FFFFFF),
//                                             blurRadius: 10,
//                                             offset: Offset(0, 0),
//                                           ),
//                                         ],
//                                       ),
//                                     ),
//                                   ),
//                                 ),
//
//                                 // ═════════════════════════════════════════════
//                                 // ✦ VERIFIED — MINIMAL LUXURY BADGE
//                                 // ═════════════════════════════════════════════
//                                 if (user.isVerified) ...[
//                                   const SizedBox(width: 6),
//
//                                   Container(
//                                     width: 19,
//                                     height: 19,
//                                     decoration: BoxDecoration(
//                                       shape: BoxShape.circle,
//
//                                       gradient: LinearGradient(
//                                         begin: Alignment.topLeft,
//                                         end: Alignment.bottomRight,
//                                         colors: [
//                                           const Color(0xFFFFD95A).withOpacity(0.22),
//                                           const Color(0xFFFFB300).withOpacity(0.08),
//                                         ],
//                                       ),
//
//                                       border: Border.all(
//                                         color: const Color(0xFFFFD54F).withOpacity(0.38),
//                                         width: 0.65,
//                                       ),
//
//                                       boxShadow: [
//                                         BoxShadow(
//                                           color: const Color(0xFFFFC107).withOpacity(0.18),
//                                           blurRadius: 8,
//                                           spreadRadius: 0.2,
//                                         ),
//                                       ],
//                                     ),
//
//                                     child: const Icon(
//                                       Icons.verified_rounded,
//                                       color: Color(0xFFFFCA28),
//                                       size: 13.5,
//                                     ),
//                                   ),
//                                 ],
//
//                                 // ═════════════════════════════════════════════
//                                 // ✦ EDIT — PREMIUM GLASS CONTROL
//                                 // ═════════════════════════════════════════════
//                                 if (state.isMe) ...[
//                                   const SizedBox(width: 7),
//
//                                   GestureDetector(
//                                     behavior: HitTestBehavior.opaque,
//                                     onTap: () => _editDisplayName(
//                                       ctx,
//                                       user.displayName ?? user.username,
//                                     ),
//                                     child: Container(
//                                       width: 25,
//                                       height: 25,
//                                       decoration: BoxDecoration(
//                                         shape: BoxShape.circle,
//
//                                         gradient: LinearGradient(
//                                           begin: Alignment.topLeft,
//                                           end: Alignment.bottomRight,
//                                           colors: [
//                                             Colors.white.withOpacity(0.14),
//                                             Colors.white.withOpacity(0.055),
//                                             Colors.black.withOpacity(0.10),
//                                           ],
//                                         ),
//
//                                         border: Border.all(
//                                           color: Colors.white.withOpacity(0.18),
//                                           width: 0.65,
//                                         ),
//
//                                         boxShadow: [
//                                           BoxShadow(
//                                             color: Colors.black.withOpacity(0.50),
//                                             blurRadius: 8,
//                                             offset: const Offset(0, 2),
//                                           ),
//                                           BoxShadow(
//                                             color: Colors.white.withOpacity(0.035),
//                                             blurRadius: 4,
//                                             offset: const Offset(0, -1),
//                                           ),
//                                         ],
//                                       ),
//
//                                       child: const Icon(
//                                         Icons.edit_rounded,
//                                         color: Color(0xFFF1F3F5),
//                                         size: 11.5,
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ],
//                             ),
//
//                             // Row(
//                             //   children: [
//                             //     Flexible(
//                             //       child: Text(
//                             //         user.displayName ?? user.username,
//                             //         style: const TextStyle(
//                             //           color:      Colors.white,
//                             //           fontSize:   21,
//                             //           fontWeight: FontWeight.w800,
//                             //           letterSpacing: 0.1,
//                             //           height: 1.1,
//                             //         ),
//                             //         overflow: TextOverflow.ellipsis,
//                             //       ),
//                             //     ),
//                             //     if (user.isVerified) ...[
//                             //       const SizedBox(width: 6),
//                             //       const Icon(Icons.verified,
//                             //           color: Color(0xFFF59E0B), size: 18),
//                             //     ],
//                             //     if (state.isMe) ...[
//                             //       const SizedBox(width: 6),
//                             //       GestureDetector(
//                             //         onTap: () => _editDisplayName(ctx, user.displayName ?? user.username),
//                             //         child: Container(
//                             //           padding: const EdgeInsets.all(4),
//                             //           decoration: BoxDecoration(
//                             //             color:  Colors.black.withOpacity(0.45),
//                             //             shape:  BoxShape.circle,
//                             //             border: Border.all(color: Colors.white24),
//                             //           ),
//                             //           child: const Icon(Icons.edit,
//                             //               color: Colors.white, size: 12),
//                             //         ),
//                             //       ),
//                             //     ],
//                             //   ],
//                             // ),
//                             const SizedBox(height: 6),
//                             // Container(
//                             //   padding: const EdgeInsets.symmetric(
//                             //       horizontal: 8, vertical: 3),
//                             //   decoration: BoxDecoration(
//                             //     color: Colors.white.withOpacity(0.06),
//                             //     borderRadius: BorderRadius.circular(8),
//                             //   ),
//                             //   child: Text('ID: ${user.id + 100000}',
//                             //       style: const TextStyle(
//                             //           color: Colors.white54,
//                             //           fontSize: 12,
//                             //           fontWeight: FontWeight.w500,
//                             //           letterSpacing: 0.3)),
//                             // ),
//                             GestureDetector(
//                               onTap: () async {
//                                 final id = '${user.id + 845200}';
//                                 await Clipboard.setData(
//                                   ClipboardData(text: id),
//                                 );
//
//                                 if (!context.mounted) return;
//
//
//                                 if (context.mounted) {
//                                   ScaffoldMessenger.of(context).hideCurrentSnackBar();
//                                   ScaffoldMessenger.of(context).showSnackBar(
//                                     SnackBar(
//                                       content: Row(
//                                         mainAxisSize: MainAxisSize.min,
//                                         children: [
//                                           const Icon(
//                                             Icons.check_circle_rounded,
//                                             color: Color(0xFFFFD166),
//                                             size: 18,
//                                           ),
//                                           const SizedBox(width: 8),
//                                           Text(
//                                             'ID $id copied',
//                                             style: const TextStyle(
//                                               color: Colors.white,
//                                               fontWeight: FontWeight.w600,
//                                               fontSize: 13,
//                                             ),
//                                           ),
//                                         ],
//                                       ),
//                                       behavior: SnackBarBehavior.floating,
//                                       duration: const Duration(seconds: 2),
//                                       margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
//                                       backgroundColor: const Color(0xFF211633),
//                                       shape: RoundedRectangleBorder(
//                                         borderRadius: BorderRadius.circular(14),
//                                         side: BorderSide(
//                                           color: const Color(0xFFFFD166).withOpacity(0.20),
//                                         ),
//                                       ),
//                                     ),
//                                   );
//                                 }
//                               },
//                               child: Container(
//                                 padding: const EdgeInsets.symmetric(
//                                   horizontal: 12,
//                                   vertical: 7,
//                                 ),
//                                 decoration: BoxDecoration(
//                                   gradient: LinearGradient(
//                                     begin: Alignment.topLeft,
//                                     end: Alignment.bottomRight,
//                                     colors: [
//                                       const Color(0xFFFFD700).withOpacity(0.13),
//                                       const Color(0xFFFFA500).withOpacity(0.05),
//                                       Colors.white.withOpacity(0.035),
//                                     ],
//                                   ),
//                                   borderRadius: BorderRadius.circular(12),
//                                   border: Border.all(
//                                     color: const Color(0xFFFFD166).withOpacity(0.22),
//                                     width: 0.8,
//                                   ),
//                                   boxShadow: [
//                                     BoxShadow(
//                                       color: const Color(0xFFFFB000).withOpacity(0.08),
//                                       blurRadius: 14,
//                                       spreadRadius: 1,
//                                     ),
//                                   ],
//                                 ),
//                                 child: Row(
//                                   mainAxisSize: MainAxisSize.min,
//                                   children: [
//                                     // ID icon
//                                     Container(
//                                       width: 22,
//                                       height: 22,
//                                       decoration: BoxDecoration(
//                                         shape: BoxShape.circle,
//
//                                         // Premium dark glass
//                                         color: const Color(0xFF151515),
//
//                                         // Metallic border
//                                         border: Border.all(
//                                           color: const Color(0xFFFFFFFF).withOpacity(0.28),
//                                           width: 0.8,
//                                         ),
//
//                                         // Deep 3D shadow
//                                         boxShadow: [
//                                           BoxShadow(
//                                             color: Colors.black.withOpacity(0.75),
//                                             blurRadius: 6,
//                                             offset: const Offset(0, 2),
//                                           ),
//                                           BoxShadow(
//                                             color: Colors.white.withOpacity(0.06),
//                                             blurRadius: 2,
//                                             offset: const Offset(0, -1),
//                                           ),
//                                         ],
//                                       ),
//
//                                       child: const Icon(
//                                         Icons.fingerprint_rounded,
//                                         color: Color(0xFFF8F8F8),
//                                         size: 14,
//                                       ),
//                                     ),
//
//                                     const SizedBox(width: 7),
//
//                                     // ID text
//                                     Text(
//                                       'ID: ${user.id + 845200}',
//                                       style: const TextStyle(
//                                         color: Color(0xFFFFE7A3),
//                                         fontSize: 11.5,
//                                         fontWeight: FontWeight.w800,
//                                         letterSpacing: 0.45,
//                                       ),
//                                     ),
//
//                                     const SizedBox(width: 7),
//
//                                     // Copy icon
//                                     Icon(
//                                       Icons.copy_rounded,
//                                       color: Colors.white.withOpacity(0.45),
//                                       size: 14,
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                             ),
//                             // BIO
//                             // if (user.bio != null && user.bio!.isNotEmpty) ...[
//                             //   const SizedBox(height: 10),
//                             //   Text(
//                             //     user.bio!,
//                             //     style: const TextStyle(
//                             //         color: Colors.white70,
//                             //         fontSize: 13,
//                             //         height: 1.35),
//                             //     maxLines: 3,
//                             //     overflow: TextOverflow.ellipsis,
//                             //   ),
//                             // ],
//                             if ((user.bio ?? '').trim().isNotEmpty) ...[
//                               const SizedBox(height: 10),
//                               Text(
//                                 user.bio!.trim(),
//                                 maxLines: 3,
//                                 overflow: TextOverflow.ellipsis,
//                                 style: const TextStyle(
//                                   color: Colors.white70,
//                                   fontSize: 13,
//                                   height: 1.35,
//                                 ),
//                               ),
//                             ],
//                           ],
//                         ),
//                       ),
//                       const SizedBox(height: 16),
//
//                       Padding(
//                         padding: const EdgeInsets.symmetric(horizontal: 16),
//                         child: _StatsCard(
//                           followers: _fmt(user.followerCount),
//                           following: _fmt(user.followingCount),
//                           coins:     state.isMe ? _fmt(user.coinBalance)    : null,
//                           diamonds:  state.isMe ? _fmt(user.diamondBalance) : null,
//                           onFollowers: () => showModalBottomSheet(
//                             context:            ctx,
//                             useRootNavigator:   true,
//                             isScrollControlled: true,
//                             backgroundColor:    Colors.transparent,
//                             builder: (_) => FollowersSheet(
//                               userId:      user.id.toString(),
//                               isFollowers: true,
//                             ),
//                           ),
//                           onFollowing: () => showModalBottomSheet(
//                             context:            ctx,
//                             useRootNavigator:   true,
//                             isScrollControlled: true,
//                             backgroundColor:    Colors.transparent,
//                             builder: (_) => FollowersSheet(
//                               userId:      user.id.toString(),
//                               isFollowers: false,
//                             ),
//                           ),
//                           onWallet: () => context.push('/wallet'),
//                         ),
//                       ),
//                       const SizedBox(height: 16),
//
//                       if (state.isMe)
//                         Padding(
//                           padding: const EdgeInsets.symmetric(horizontal: 16),
//                           child: _UpgradeLevelBanner(
//                             level: user.level,
//                             onTap: () => context.push('/level'),
//                           ),
//                         ),
//                       if (state.isMe) const SizedBox(height: 22),
//
//                       // ── Quick action buttons ─────────────────────────
//                       if (state.isMe)
//                         Padding(
//                           padding: const EdgeInsets.symmetric(horizontal: 16),
//                           child: _QuickActions(user: user),
//                         ),
//                       const SizedBox(height: 60),
//                     ],
//                   ),
//                 ),
//               ],
//               ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }
//
//   void _editDisplayName(BuildContext ctx, String current) {
//     final ctrl = TextEditingController(text: current);
//     showDialog(
//       context: ctx,
//       builder: (_) => AlertDialog(
//         backgroundColor: const Color(0xFF17102B),
//         shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(16),
//             side: const BorderSide(color: Color(0xFF2B1F45))),
//         title: const Text('Edit Display Name',
//             style: TextStyle(color: Colors.white)),
//         content: TextField(
//           controller: ctrl,
//           autofocus:  true,
//           maxLength:  30,
//           style:      const TextStyle(color: Colors.white),
//           decoration: const InputDecoration(
//             hintText:     'Your display name',
//             hintStyle:    TextStyle(color: Colors.white38),
//             counterStyle: TextStyle(color: Colors.white24),
//             enabledBorder: UnderlineInputBorder(
//                 borderSide: BorderSide(color: Color(0xFF7C3AED))),
//             focusedBorder: UnderlineInputBorder(
//                 borderSide: BorderSide(color: Color(0xFFF59E0B))),
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx),
//             child: const Text('Cancel',
//                 style: TextStyle(color: Colors.white54)),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               final name = ctrl.text.trim();
//               if (name.isNotEmpty) {
//                 ctx.read<ProfileBloc>()
//                     .add(UpdateDisplayNameEvent(name));
//               }
//               Navigator.pop(ctx);
//             },
//             child: const Text('Save'),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Future<void> _pickImage(BuildContext ctx, String field) async {
//     final source = await _showSourcePicker(ctx);
//     if (source == null) return;
//
//     final xf = await _picker.pickImage(
//       source:    source,
//       maxWidth:  field == 'cover' ? 1920 : 800,
//       maxHeight: field == 'cover' ? 1080 : 800,
//     );
//     if (xf == null) return;
//
//     final cropped = await ImageCropper().cropImage(
//       sourcePath:   xf.path,
//       aspectRatio:  field == 'cover'
//           ? const CropAspectRatio(ratioX: 16, ratioY: 9)
//           : const CropAspectRatio(ratioX: 1, ratioY: 1),
//       uiSettings: [
//         AndroidUiSettings(
//           toolbarTitle:              field == 'cover' ? 'Crop Cover' : 'Crop Avatar',
//           toolbarColor:              const Color(0xFF17102B),
//           toolbarWidgetColor:        Colors.white,
//           backgroundColor:           const Color(0xFF07050D),
//           activeControlsWidgetColor: const Color(0xFFF59E0B),
//           lockAspectRatio:           true,
//           hideBottomControls:        false,
//           showCropGrid:              true,
//           initAspectRatio: field == 'cover'
//               ? CropAspectRatioPreset.ratio16x9
//               : CropAspectRatioPreset.square,
//         ),
//         IOSUiSettings(
//           title:                  field == 'cover' ? 'Crop Cover' : 'Crop Avatar',
//           aspectRatioLockEnabled: true,
//           resetAspectRatioEnabled: false,
//           aspectRatioPickerButtonHidden: true,
//           rotateClockwiseButtonHidden: false,
//           hidesNavigationBar: false,
//         ),
//       ],
//     );
//     if (cropped == null) return;
//
//     if (!ctx.mounted) return;
//     if (field == 'avatar') {
//       ctx.read<ProfileBloc>().add(UploadAvatarEvent(File(cropped.path)));
//     } else {
//       ctx.read<ProfileBloc>().add(UploadCoverEvent(File(cropped.path)));
//     }
//   }
//
//   Future<ImageSource?> _showSourcePicker(BuildContext ctx) {
//     return showModalBottomSheet<ImageSource>(
//       context:          ctx,
//       useRootNavigator: true,
//       backgroundColor:  const Color(0xFF17102B),
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (_) => SafeArea(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Container(
//               width:  40,
//               height: 4,
//               margin: const EdgeInsets.symmetric(vertical: 12),
//               decoration: BoxDecoration(
//                 color:        Colors.white24,
//                 borderRadius: BorderRadius.circular(2),
//               ),
//             ),
//             ListTile(
//               leading: const Icon(Icons.photo_library_outlined,
//                   color: Colors.white70),
//               title: const Text('Choose from Gallery',
//                   style: TextStyle(color: Colors.white)),
//               onTap: () => Navigator.pop(ctx, ImageSource.gallery),
//             ),
//             ListTile(
//               leading: const Icon(Icons.camera_alt_outlined,
//                   color: Colors.white70),
//               title: const Text('Take a Photo',
//                   style: TextStyle(color: Colors.white)),
//               onTap: () => Navigator.pop(ctx, ImageSource.camera),
//             ),
//             const SizedBox(height: 12),
//           ],
//         ),
//       ),
//     );
//   }
//   // -------Edit BIO
//   // void _showEditSheet(BuildContext ctx, String currentBio) {
//   //   // Capture the bloc reference up-front so we never need to call
//   //   // ctx.read() again later (ctx may belong to a widget that gets
//   //   // rebuilt/removed by the time the user taps Save).
//   //   final bloc = ctx.read<ProfileBloc>();
//   //   final ctrl = TextEditingController(text: currentBio);
//   //   showModalBottomSheet(
//   //     context:            ctx,
//   //     useRootNavigator:   true,
//   //     backgroundColor:    const Color(0xFF17102B),
//   //     isScrollControlled: true,
//   //     shape: const RoundedRectangleBorder(
//   //       borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//   //     ),
//   //     builder: (sheetCtx) => Padding(
//   //       padding: EdgeInsets.only(
//   //         bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
//   //         left:   20,
//   //         right:  20,
//   //         top:    20,
//   //       ),
//   //       child: SingleChildScrollView(
//   //         child: Column(
//   //           mainAxisSize: MainAxisSize.min,
//   //           crossAxisAlignment: CrossAxisAlignment.start,
//   //           children: [
//   //             const Text(
//   //               'Edit Bio',
//   //               style: TextStyle(
//   //                 color:      Colors.white,
//   //                 fontSize:   18,
//   //                 fontWeight: FontWeight.bold,
//   //               ),
//   //             ),
//   //             const SizedBox(height: 16),
//   //             TextField(
//   //               controller: ctrl,
//   //               style:      const TextStyle(color: Colors.white),
//   //               maxLines:   4,
//   //               maxLength:  300,
//   //               decoration: const InputDecoration(
//   //                 hintText:    'Tell the world about yourself…',
//   //                 counterStyle: TextStyle(color: Colors.white38),
//   //               ),
//   //             ),
//   //             const SizedBox(height: 14),
//   //             SizedBox(
//   //               width: double.infinity,
//   //               child: ElevatedButton(
//   //                 onPressed: () {
//   //                   final newBio = ctrl.text.trim();
//   //                   bloc.add(UpdateBioEvent(newBio));
//   //                   Navigator.pop(sheetCtx);
//   //                 },
//   //                 child: const Text('Save'),
//   //               ),
//   //             ),
//   //             const SizedBox(height: 24),
//   //           ],
//   //         ),
//   //       ),
//   //     ),
//   //   ).whenComplete(() => ctrl.dispose());
//   // }
//   Future<void> _showEditSheet(BuildContext ctx, String currentBio) async {
//     // Capture BLoC before opening the sheet.
//     final bloc = ctx.read<ProfileBloc>();
//
//     final ctrl = TextEditingController(text: currentBio);
//
//     String? savedBio;
//
//     try {
//       await showModalBottomSheet<void>(
//         context: ctx,
//         useRootNavigator: true,
//         backgroundColor: const Color(0xFF17102B),
//         isScrollControlled: true,
//         shape: const RoundedRectangleBorder(
//           borderRadius: BorderRadius.vertical(
//             top: Radius.circular(20),
//           ),
//         ),
//         builder: (sheetCtx) {
//           return Padding(
//             padding: EdgeInsets.only(
//               bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
//               left: 20,
//               right: 20,
//               top: 20,
//             ),
//             child: SingleChildScrollView(
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   const Text(
//                     'Edit Bio',
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//
//                   const SizedBox(height: 16),
//
//                   TextField(
//                     controller: ctrl,
//                     style: const TextStyle(
//                       color: Colors.white,
//                     ),
//                     maxLines: 4,
//                     maxLength: 300,
//                     textInputAction: TextInputAction.newline,
//                     decoration: const InputDecoration(
//                       hintText: 'Tell the world about yourself…',
//                       hintStyle: TextStyle(
//                         color: Colors.white38,
//                       ),
//                       counterStyle: TextStyle(
//                         color: Colors.white38,
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 14),
//
//                   SizedBox(
//                     width: double.infinity,
//                     child: ElevatedButton(
//                       onPressed: () {
//                         final bio = ctrl.text.trim();
//
//                         // Store only.
//                         // DON'T update BLoC while the sheet is closing.
//                         savedBio = bio;
//
//                         // Close the keyboard first.
//                         FocusScope.of(sheetCtx).unfocus();
//
//                         // Then close the bottom sheet.
//                         Navigator.of(sheetCtx).pop();
//                       },
//                       child: const Text('Save'),
//                     ),
//                   ),
//
//                   const SizedBox(height: 24),
//                 ],
//               ),
//             ),
//           );
//         },
//       );
//
//       // IMPORTANT:
//       // The BottomSheet is completely closed now.
//       // Only after that do we update BLoC.
//       if (savedBio != null) {
//         bloc.add(UpdateBioEvent(savedBio!));
//       }
//     } finally {
//       // Dispose only after the BottomSheet has finished closing.
//       ctrl.dispose();
//     }
//   }
//   String _fmt(int n) {
//     if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
//     if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
//     return '$n';
//   }
// }
//
// class _CoverPhoto extends StatelessWidget {
//   final String?      coverUrl;
//   final bool         isMe;
//   final bool         isUploading;
//   final VoidCallback? onTap;
//
//   const _CoverPhoto({
//     required this.coverUrl,
//     required this.isMe,
//     required this.isUploading,
//     this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Stack(
//         fit: StackFit.expand,
//         children: [
//           coverUrl != null && coverUrl!.isNotEmpty
//               ? CachedNetworkImage(
//                   imageUrl:   coverUrl!,
//                   fit:        BoxFit.cover,
//                   errorWidget: (_, __, ___) => _GradientBg(),
//                 )
//               : _GradientBg(),
//           Positioned.fill(
//             child: DecoratedBox(
//               decoration: BoxDecoration(
//                 gradient: LinearGradient(
//                   begin:  Alignment.topCenter,
//                   end:    Alignment.bottomCenter,
//                   colors: [
//                     Colors.black.withOpacity(0.20),
//                     Colors.transparent,
//                     Colors.transparent,
//                     const Color(0xFF07050D).withOpacity(0.55),
//                     const Color(0xFF07050D),
//                   ],
//                   stops: const [0.0, 0.25, 0.55, 0.85, 1.0],
//                 ),
//               ),
//             ),
//           ),
//           if (isMe && !isUploading)
//             Positioned(
//               bottom: 12, right: 12,
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 10, vertical: 5),
//                 decoration: BoxDecoration(
//                   color:        Colors.black54,
//                   borderRadius: BorderRadius.circular(16),
//                 ),
//                 child: const Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Icon(Icons.camera_alt, color: Colors.white70, size: 14),
//                     SizedBox(width: 4),
//                     Text('Change Cover',
//                         style: TextStyle(color: Colors.white70, fontSize: 11)),
//                   ],
//                 ),
//               ),
//             ),
//           if (isUploading)
//             Container(
//               color: Colors.black54,
//               child: const Center(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     CircularProgressIndicator(color: Color(0xFFF59E0B)),
//                     SizedBox(height: 8),
//                     Text('Uploading…',
//                         style: TextStyle(color: Colors.white70)),
//                   ],
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
// }
//
// class _GradientBg extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) => Stack(
//         fit: StackFit.expand,
//         children: [
//           Container(
//             decoration: const BoxDecoration(
//               gradient: LinearGradient(
//                 begin:  Alignment.topLeft,
//                 end:    Alignment.bottomRight,
//                 colors: [
//                   Color(0xFF3A1F5C),
//                   Color(0xFF2B1F45),
//                   Color(0xFF0D0818),
//                 ],
//                 stops: [0.0, 0.55, 1.0],
//               ),
//             ),
//           ),
//           Container(
//             decoration: BoxDecoration(
//               gradient: RadialGradient(
//                 center: const Alignment(-0.6, -0.8),
//                 radius: 1.1,
//                 colors: [
//                   const Color(0xFFF59E0B).withOpacity(0.10),
//                   Colors.transparent,
//                 ],
//               ),
//             ),
//           ),
//         ],
//       );
// }
//
// class _AvatarWidget extends StatelessWidget {
//   final String?      avatarUrl;
//   final String?      frameUrl;
//   final bool         isMe;
//   final bool         isUploading;
//   final VoidCallback? onTap;
//
//   const _AvatarWidget({
//     required this.avatarUrl,
//     required this.frameUrl,
//     required this.isMe,
//     required this.isUploading,
//     this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Stack(
//         alignment: Alignment.center,
//         clipBehavior: Clip.none,
//         children: [
//           // Soft dual-tone glow behind the avatar for a premium, lit-from-within feel
//           Container(
//             width: 100, height: 100,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               gradient: RadialGradient(
//                 colors: [
//                   const Color(0xFF8B5CF6).withOpacity(0.20),
//                   const Color(0xFF8B5CF6).withOpacity(0.0),
//                 ],
//               ),
//               boxShadow: [
//                 BoxShadow(
//                   color:      const Color(0xFFF59E0B).withOpacity(0.22),
//                   blurRadius: 22,
//                   spreadRadius: 1,
//                 ),
//                 BoxShadow(
//                   color:      Colors.black.withOpacity(0.35),
//                   blurRadius: 10,
//                   offset:     const Offset(0, 4),
//                 ),
//               ],
//             ),
//           ),
//           // Gradient ring + avatar with SVGA frame, properly centered
//           Container(
//             width: 92, height: 92,
//             padding: const EdgeInsets.all(2.5),
//             decoration: const BoxDecoration(
//               shape: BoxShape.circle,
//               gradient: SweepGradient(
//                 colors: [
//                   Color(0xFF8B5CF6),
//                   Color(0xFFEC4899),
//                   Color(0xFF3498DB),
//                   Color(0xFF8B5CF6),
//                 ],
//               ),
//             ),
//             child: Container(
//               padding: const EdgeInsets.all(2),
//               decoration: const BoxDecoration(
//                 shape: BoxShape.circle,
//                 color: Color(0xFF07050D),
//               ),
//               child: isUploading
//                   ? Stack(alignment: Alignment.center, children: [
//                       CircleAvatar(radius: 44, backgroundColor: const Color(0xFF2B1F45)),
//                       const CircularProgressIndicator(color: Color(0xFFF59E0B), strokeWidth: 2),
//                     ])
//                   : FramedAvatar(
//                       avatarUrl: avatarUrl,
//                       frameUrl:  frameUrl,
//                       size:      82,
//                     ),
//             ),
//           ),
//           if (isMe && !isUploading)
//             Positioned(
//               bottom: (frameUrl != null && frameUrl!.isNotEmpty) ? 8 : 0,
//               right:  (frameUrl != null && frameUrl!.isNotEmpty) ? 8 : 0,
//               child: Container(
//                 width: 26, height: 26,
//                 decoration: BoxDecoration(
//                   color:  const Color(0xFFF59E0B),
//                   shape:  BoxShape.circle,
//                   border: Border.all(color: const Color(0xFF07050D), width: 2),
//                   boxShadow: [
//                     BoxShadow(
//                       color:      const Color(0xFFF59E0B).withOpacity(0.5),
//                       blurRadius: 6,
//                     ),
//                   ],
//                 ),
//                 child: const Icon(Icons.camera_alt, color: Colors.black, size: 14),
//               ),
//             ),
//           Positioned(
//             top: 4, right: 4,
//             child: Container(
//               width: 12, height: 12,
//               decoration: BoxDecoration(
//                 color:  const Color(0xFF27AE60),
//                 shape:  BoxShape.circle,
//                 border: Border.all(color: const Color(0xFF07050D), width: 2),
//                 boxShadow: [
//                   BoxShadow(
//                     color:      const Color(0xFF27AE60).withOpacity(0.6),
//                     blurRadius: 4,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _ActionButtons extends StatelessWidget {
//   final bool         isFollowing;
//   final VoidCallback onFollow;
//
//   const _ActionButtons({required this.isFollowing, required this.onFollow});
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       children: [
//         GestureDetector(
//           onTap: onFollow,
//           child: AnimatedContainer(
//             duration: const Duration(milliseconds: 200),
//             padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
//             decoration: BoxDecoration(
//               gradient: isFollowing
//                   ? null
//                   : const LinearGradient(
//                       colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
//                     ),
//               color: isFollowing ? Colors.white.withOpacity(0.06) : null,
//               border: Border.all(
//                 color: isFollowing
//                     ? const Color(0xFF7C3AED)
//                     : Colors.transparent,
//               ),
//               borderRadius: BorderRadius.circular(20),
//               boxShadow: isFollowing
//                   ? null
//                   : [
//                       BoxShadow(
//                         color:      const Color(0xFFEC4899).withOpacity(0.40),
//                         blurRadius: 12,
//                         offset:     const Offset(0, 3),
//                       ),
//                     ],
//             ),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Icon(
//                   isFollowing ? Icons.check_rounded : Icons.person_add_alt_1_rounded,
//                   color: Colors.white,
//                   size: 15,
//                 ),
//                 const SizedBox(width: 5),
//                 Text(
//                   isFollowing ? 'Following' : 'Follow',
//                   style: TextStyle(
//                     color:      isFollowing ? Colors.white70 : Colors.white,
//                     fontWeight: FontWeight.w700,
//                     fontSize:   13,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//         const SizedBox(width: 8),
//         Container(
//           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
//           decoration: BoxDecoration(
//             color:        Colors.white.withOpacity(0.05),
//             border:       Border.all(color: const Color(0xFF7C3AED)),
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: const Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Icon(Icons.chat_bubble_outline_rounded,
//                   color: Colors.white70, size: 14),
//               SizedBox(width: 5),
//               Text('Message',
//                   style: TextStyle(color: Colors.white70, fontSize: 13)),
//             ],
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// // ── Level badge ──────────────────────────────────────────────────────────────
//
// class _LevelBadge extends StatelessWidget {
//   final int level;
//   final VoidCallback? onTap;
//   const _LevelBadge({required this.level, this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     final style = getLevelStyle(level);
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: const EdgeInsets.fromLTRB(14, 7, 10, 7),
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin:  Alignment.topLeft,
//             end:    Alignment.bottomRight,
//             colors: [
//               style.badgeBg,
//               Color.lerp(style.badgeBg, Colors.black, 0.25)!,
//             ],
//           ),
//           borderRadius: BorderRadius.circular(22),
//           border: Border.all(color: Colors.white.withOpacity(0.15), width: 0.6),
//           boxShadow: [
//             BoxShadow(
//               color:      style.badgeBg.withOpacity(0.45),
//               blurRadius: 10,
//               spreadRadius: 0,
//               offset:     const Offset(0, 2),
//             ),
//           ],
//         ),
//         child: Row(mainAxisSize: MainAxisSize.min, children: [
//           if (style.emoji != null)
//             Text(style.emoji!, style: const TextStyle(fontSize: 13))
//           else
//             const Icon(Icons.eco_rounded, color: Colors.white, size: 14),
//           const SizedBox(width: 6),
//           Text(
//             'Level $level',
//             style: TextStyle(
//               color:      style.badgeText,
//               fontSize:   13,
//               fontWeight: FontWeight.bold,
//               letterSpacing: 0.3,
//             ),
//           ),
//           if (onTap != null) ...[
//             const SizedBox(width: 4),
//             Icon(Icons.chevron_right_rounded,
//                 color: style.badgeText.withOpacity(0.8), size: 18),
//           ],
//         ]),
//       ),
//     );
//   }
// }
//
// // ── Stat card ─────────────────────────────────────────────────────────────────
//
// class _StatCard extends StatelessWidget {
//   final String     label;
//   final String     value;
//   final IconData   icon;
//   final Color      color;
//   final VoidCallback? onTap;
//
//   const _StatCard({
//     required this.label,
//     required this.value,
//     required this.icon,
//     required this.color,
//     this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) => Expanded(
//     child: GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topLeft,
//             end:   Alignment.bottomRight,
//             colors: [
//               color.withOpacity(0.15),
//               color.withOpacity(0.05),
//             ],
//           ),
//           borderRadius: BorderRadius.circular(14),
//           border: Border.all(color: color.withOpacity(0.25)),
//         ),
//         child: Row(children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color:  color.withOpacity(0.15),
//               shape:  BoxShape.circle,
//             ),
//             child: Icon(icon, color: color, size: 18),
//           ),
//           const SizedBox(width: 10),
//           Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Text(value, style: TextStyle(
//               color:      color,
//               fontSize:   18,
//               fontWeight: FontWeight.bold,
//             )),
//             Text(label, style: const TextStyle(
//               color:    Colors.white38,
//               fontSize: 11,
//             )),
//           ]),
//         ]),
//       ),
//     ),
//   );
// }
//
// // ── Quick action buttons ─────────────────────────────────────────────────────
//
// class _QuickActions extends StatelessWidget {
//   final dynamic user;
//   const _QuickActions({required this.user});
//
//   @override
//   Widget build(BuildContext context) {
//     final items = [
//       _QItem(Icons.live_tv_rounded,        'My Live',      'Your live sessions',
//           const Color(0xFFEC4899), () => context.push('/my-lives')),
//       _QItem(Icons.card_giftcard_rounded, 'Daily Reward', 'Claim your rewards',
//           const Color(0xFFF59E0B), () => context.push('/daily-reward')),
//       _QItem(Icons.account_balance_wallet_rounded, 'Recharge', 'Coins & Diamonds',
//           const Color(0xFF8B5CF6), () => context.push('/wallet')),
//       _QItem(Icons.bar_chart_rounded,     'My Level',     'Check your progress',
//           const Color(0xFF27AE60), () => context.push('/level')),
//       _QItem(Icons.storefront_rounded,    'My Shop',      'Buy items & frames',
//           const Color(0xFF3498DB), () => context.push('/shop')),
//       _QItem(Icons.star_rounded,          'My Activity',  'History & records',
//           const Color(0xFFE74C3C), () => context.push('/transactions')),
//     ];
//
//     return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//
//       Row(
//         children: [
//           // ✨ Premium Icon
//           Container(
//             width: 32,
//             height: 32,
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [
//                   Color(0xFFFFD700),
//                   Color(0xFFFFA500),
//                 ],
//               ),
//               borderRadius: BorderRadius.circular(10),
//               boxShadow: [
//                 BoxShadow(
//                   color: const Color(0xFFFFB000).withOpacity(0.22),
//                   blurRadius: 10,
//                   spreadRadius: 1,
//                 ),
//               ],
//             ),
//             child: const Icon(
//               Icons.auto_awesome_rounded,
//               color: Color(0xFF24120A),
//               size: 18,
//             ),
//           ),
//
//           const SizedBox(width: 9),
//
//           // Quick Actions Text
//           ShaderMask(
//             shaderCallback: (bounds) => const LinearGradient(
//               colors: [
//                 Colors.white,
//                 Color(0xFFFFE7A0),
//                 Color(0xFFFFC247),
//               ],
//             ).createShader(bounds),
//             blendMode: BlendMode.srcIn,
//             child: const Text(
//               'Creator Hub',
//               style: TextStyle(
//                 color: Colors.white,
//                 fontSize: 16,
//                 fontWeight: FontWeight.w900,
//                 letterSpacing: 0.1,
//               ),
//             ),
//           ),
//
//           const Spacer(),
//
//           // View All
//           GestureDetector(
//             onTap: () => context.push('/shop'),
//             child: Container(
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 9,
//                 vertical: 6,
//               ),
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.055),
//                 borderRadius: BorderRadius.circular(9),
//                 border: Border.all(
//                   color: Colors.white.withOpacity(0.08),
//                 ),
//               ),
//               child: const Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Text(
//                     'View All',
//                     style: TextStyle(
//                       color: Color(0xFFB8AFC8),
//                       fontSize: 12,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                   SizedBox(width: 2),
//                   Icon(
//                     Icons.chevron_right_rounded,
//                     color: Color(0xFFB8AFC8),
//                     size: 17,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//       const SizedBox(height: 2),
//       // const SizedBox(height: 12),
//
//       GridView.count(
//         crossAxisCount: 3,
//         shrinkWrap: true,
//         physics: const NeverScrollableScrollPhysics(),
//         mainAxisSpacing: 10,
//         crossAxisSpacing: 10,
//         childAspectRatio: 0.92,
//         children: items.map((it) => _ActionBtn(item: it)).toList(),
//       ),
//     ]);
//   }
// }
//
// class _QItem {
//   final IconData     icon;
//   final String       title;
//   final String       subtitle;
//   final Color        color;
//   final VoidCallback onTap;
//   const _QItem(this.icon, this.title, this.subtitle, this.color, this.onTap);
// }
//
// class _ActionBtn extends StatelessWidget {
//   final _QItem item;
//   const _ActionBtn({required this.item});
//
//   @override
//   Widget build(BuildContext context) {
//     final deep = Color.lerp(item.color, const Color(0xFF0A0612), 0.55)!;
//     return GestureDetector(
//       onTap: item.onTap,
//       child: Container(
//         padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin:  Alignment.topLeft,
//             end:    Alignment.bottomRight,
//             colors: [
//               deep.withOpacity(0.95),
//               deep.withOpacity(0.65),
//             ],
//           ),
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(color: item.color.withOpacity(0.45)),
//           boxShadow: [
//             BoxShadow(
//               color:      item.color.withOpacity(0.18),
//               blurRadius: 8,
//               offset:     const Offset(0, 3),
//             ),
//           ],
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Container(
//               width:  34, height: 34,
//               alignment: Alignment.center,
//               decoration: BoxDecoration(
//                 color: item.color,
//                 shape: BoxShape.circle,
//                 boxShadow: [
//                   BoxShadow(
//                     color:      item.color.withOpacity(0.5),
//                     blurRadius: 6,
//                   ),
//                 ],
//               ),
//               child: Icon(item.icon, color: Colors.white, size: 17),
//             ),
//             const SizedBox(height: 7),
//             Text(item.title,
//               style: const TextStyle(
//                 color:      Colors.white,
//                 fontSize:   11.5,
//                 fontWeight: FontWeight.w800,
//               ),
//               textAlign: TextAlign.center,
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//             ),
//             const SizedBox(height: 1),
//             Text(item.subtitle,
//               style: TextStyle(
//                 color:    Colors.white.withOpacity(0.55),
//                 fontSize: 9,
//               ),
//               textAlign: TextAlign.center,
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _StatsCard extends StatelessWidget {
//   final String       followers;
//   final String       following;
//   final String?      coins;
//   final String?      diamonds;
//   final VoidCallback onFollowers;
//   final VoidCallback onFollowing;
//   final VoidCallback onWallet;
//
//   const _StatsCard({
//     required this.followers,
//     required this.following,
//     required this.coins,
//     required this.diamonds,
//     required this.onFollowers,
//     required this.onFollowing,
//     required this.onWallet,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(vertical: 6),
//       decoration: BoxDecoration(
//         color: Colors.white.withOpacity(0.04),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: Colors.white.withOpacity(0.08)),
//       ),
//       child: Row(
//         children: [
//           _StatCell(
//             icon:  Icons.people_alt_rounded,
//             value: followers,
//             label: 'Followers',
//             onTap: onFollowers,
//           ),
//           _StatCell(
//             icon:  Icons.person_add_alt_1_rounded,
//             value: following,
//             label: 'Following',
//             onTap: onFollowing,
//           ),
//           if (coins != null)
//             _StatCell(
//               icon:      Icons.monetization_on_rounded,
//               value:     coins!,
//               label:     'Coins',
//               color:     const Color(0xFFF59E0B),
//               highlight: true,
//               onTap:     onWallet,
//             ),
//           if (diamonds != null)
//             _StatCell(
//               icon:      Icons.diamond_rounded,
//               value:     diamonds!,
//               label:     'Diamonds',
//               color:     const Color(0xFF3498DB),
//               highlight: true,
//               onTap:     onWallet,
//             ),
//         ],
//       ),
//     );
//   }
// }
//
// class _StatCell extends StatelessWidget {
//   final IconData      icon;
//   final String        value;
//   final String        label;
//   final Color?        color;
//   final bool          highlight;
//   final VoidCallback? onTap;
//
//   const _StatCell({
//     required this.icon,
//     required this.value,
//     required this.label,
//     this.color,
//     this.highlight = false,
//     this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final tint = color ?? Colors.white70;
//     return Expanded(
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: onTap,
//           borderRadius: BorderRadius.circular(12),
//           child: Container(
//             margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
//             padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
//             decoration: BoxDecoration(
//               color: highlight ? tint.withOpacity(0.14) : null,
//               borderRadius: BorderRadius.circular(12),
//               border: highlight
//                   ? Border.all(color: tint.withOpacity(0.30))
//                   : null,
//             ),
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Icon(icon, color: highlight ? tint : Colors.white38, size: 16),
//                 const SizedBox(height: 5),
//                 Text(value,
//                     style: TextStyle(
//                         color: highlight ? tint : Colors.white,
//                         fontSize: 16,
//                         fontWeight: FontWeight.w800)),
//                 const SizedBox(height: 2),
//                 Text(label,
//                     style: const TextStyle(
//                         color: Colors.white54,
//                         fontSize: 10.5,
//                         fontWeight: FontWeight.w500)),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Upgrade level banner ─────────────────────────────────────────────────────
//
// class _UpgradeLevelBanner extends StatelessWidget {
//   final int          level;
//   final VoidCallback onTap;
//   const _UpgradeLevelBanner({required this.level, required this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
//         decoration: BoxDecoration(
//           gradient: const LinearGradient(
//             begin:  Alignment.topLeft,
//             end:    Alignment.bottomRight,
//             colors: [Color(0xFF6D28D9), Color(0xFFEC4899)],
//           ),
//           borderRadius: BorderRadius.circular(18),
//           boxShadow: [
//             BoxShadow(
//               color:      const Color(0xFFEC4899).withOpacity(0.30),
//               blurRadius: 16,
//               offset:     const Offset(0, 6),
//             ),
//           ],
//         ),
//         child: Row(
//           children: [
//             Container(
//               width:  46, height: 46,
//               alignment: Alignment.center,
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.18),
//                 shape: BoxShape.circle,
//               ),
//               child: Text(
//                 '$level',
//                 style: const TextStyle(
//                   color:      Colors.white,
//                   fontSize:   20,
//                   fontWeight: FontWeight.w900,
//                 ),
//               ),
//             ),
//             const SizedBox(width: 12),
//             const Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text('Upgrade Your Level',
//                       style: TextStyle(
//                           color: Colors.white,
//                           fontSize: 14.5,
//                           fontWeight: FontWeight.w800)),
//                   SizedBox(height: 2),
//                   Text('Complete missions and get more rewards!',
//                       style: TextStyle(
//                           color: Colors.white70, fontSize: 11.5)),
//                 ],
//               ),
//             ),
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.20),
//                 borderRadius: BorderRadius.circular(20),
//               ),
//               child: const Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Text('View Level',
//                       style: TextStyle(
//                           color: Colors.white,
//                           fontSize: 12,
//                           fontWeight: FontWeight.w700)),
//                   Icon(Icons.chevron_right_rounded,
//                       color: Colors.white, size: 16),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ── Stats Sheet ───────────────────────────────────────────────────────────────
//
// class _StatsSheet extends StatelessWidget {
//   final AppUser user;
//   const _StatsSheet({required this.user});
//
//   String _fmtTime(int hours, int minutes) {
//     final totalMins = minutes % 60;
//     if (hours == 0) return '${totalMins}m';
//     return '${hours}h ${totalMins}m';
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin:  Alignment.topCenter,
//           end:    Alignment.bottomCenter,
//           colors: [const Color(0xFF1D1338), const Color(0xFF17102B)],
//         ),
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             width: 40, height: 4,
//             margin: const EdgeInsets.only(bottom: 20),
//             decoration: BoxDecoration(
//                 color: Colors.white24, borderRadius: BorderRadius.circular(2)),
//           ),
//           const Row(
//             children: [
//               Icon(Icons.bar_chart, color: Color(0xFFF59E0B), size: 22),
//               SizedBox(width: 8),
//               Text('Live Stats',
//                   style: TextStyle(
//                       color: Colors.white, fontSize: 18,
//                       fontWeight: FontWeight.bold)),
//             ],
//           ),
//           const SizedBox(height: 20),
//           Row(
//             children: [
//               _StatItem(
//                 icon: '🎵', label: 'Audio Days',
//                 value: '${user.audioLiveDays}', unit: 'days',
//                 color: const Color(0xFFEC4899),
//               ),
//               const SizedBox(width: 12),
//               _StatItem(
//                 icon: '🎥', label: 'Video Days',
//                 value: '${user.videoLiveDays}', unit: 'days',
//                 color: const Color(0xFF3498DB),
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Row(
//             children: [
//               _StatItem(
//                 icon: '⏱', label: 'Total Live Time',
//                 value: _fmtTime(user.totalLiveHours, user.totalLiveMinutes),
//                 unit: '', color: const Color(0xFFE74C3C),
//               ),
//               const SizedBox(width: 12),
//               _StatItem(
//                 icon: '👥', label: 'Followers',
//                 value: '${user.followerCount}', unit: 'people',
//                 color: const Color(0xFF27AE60),
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Row(
//             children: [
//               _StatItem(
//                 icon: '🪙', label: 'Coins',
//                 value: '${user.coinBalance}', unit: '',
//                 color: const Color(0xFFF59E0B),
//               ),
//               const SizedBox(width: 12),
//               _StatItem(
//                 icon: '💎', label: 'Diamonds',
//                 value: '${user.diamondBalance}', unit: '',
//                 color: const Color(0xFF3498DB),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           const Text(
//             '🏅 A day is counted once you complete 40 mins in a single live session',
//             style: TextStyle(color: Colors.white24, fontSize: 10),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _StatItem extends StatelessWidget {
//   final String icon;
//   final String label;
//   final String value;
//   final String unit;
//   final Color  color;
//
//   const _StatItem({
//     required this.icon, required this.label, required this.value,
//     required this.unit, required this.color,
//   });
//
//   @override
//   Widget build(BuildContext context) => Expanded(
//         child: Container(
//           padding: const EdgeInsets.all(16),
//           decoration: BoxDecoration(
//             color:        color.withOpacity(0.1),
//             borderRadius: BorderRadius.circular(14),
//             border:       Border.all(color: color.withOpacity(0.3)),
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(icon, style: const TextStyle(fontSize: 24)),
//               const SizedBox(height: 8),
//               Text(value,
//                   style: TextStyle(
//                       color: color, fontSize: 22,
//                       fontWeight: FontWeight.w400)),
//               if (unit.isNotEmpty)
//                 Text(unit,
//                     style: TextStyle(
//                         color: color.withOpacity(0.7), fontSize: 11)),
//               const SizedBox(height: 4),
//               Text(label,
//                   style: const TextStyle(
//                       color: Colors.white54, fontSize: 11)),
//             ],
//           ),
//         ),
//       );
// }
//
// // ── Banned Users Sheet ────────────────────────────────────────────────────────
//
// class _BannedUsersSheet extends StatefulWidget {
//   const _BannedUsersSheet();
//
//   @override
//   State<_BannedUsersSheet> createState() => _BannedUsersSheetState();
// }
//
// class _BannedUsersSheetState extends State<_BannedUsersSheet> {
//   final _api   = getIt<AuthApi>();
//   List<dynamic> _bans    = [];
//   bool          _loading = true;
//   final Set<int> _unbanning = {};
//
//   @override
//   void initState() {
//     super.initState();
//     _load();
//   }
//
//   Future<void> _load() async {
//     setState(() => _loading = true);
//     try {
//       final bans = await _api.getMyBannedUsers();
//       setState(() { _bans = bans; _loading = false; });
//     } catch (_) {
//       setState(() => _loading = false);
//     }
//   }
//
//   Future<void> _unban(int userId) async {
//     setState(() => _unbanning.add(userId));
//     try {
//       await _api.unbanUser(userId.toString());
//       setState(() => _bans.removeWhere((b) => b['user_id'] == userId));
//     } catch (_) {}
//     setState(() => _unbanning.remove(userId));
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       height: MediaQuery.of(context).size.height * 0.65,
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin:  Alignment.topCenter,
//           end:    Alignment.bottomCenter,
//           colors: [const Color(0xFF1D1338), const Color(0xFF17102B)],
//         ),
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       child: Column(
//         children: [
//           Container(
//             width: 40, height: 4,
//             margin: const EdgeInsets.symmetric(vertical: 12),
//             decoration: BoxDecoration(
//                 color: Colors.white24,
//                 borderRadius: BorderRadius.circular(2)),
//           ),
//           const Text('Banned Users',
//               style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 16,
//                   fontWeight: FontWeight.bold)),
//           const SizedBox(height: 8),
//           const Divider(color: Colors.white12),
//           Expanded(child: _loading
//               ? const Center(
//                   child: CircularProgressIndicator(
//                       color: Color(0xFFF59E0B)))
//               : _bans.isEmpty
//                   ? const Center(
//                       child: Text('No banned users',
//                           style: TextStyle(
//                               color: Colors.white38, fontSize: 14)))
//                   : ListView.separated(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 12, vertical: 4),
//                       itemCount:   _bans.length,
//                       separatorBuilder: (_, __) =>
//                           const Divider(color: Colors.white10, height: 1),
//                       itemBuilder: (_, i) {
//                         final b         = _bans[i] as Map<String, dynamic>;
//                         final userId    = b['user_id'] as int;
//                         final username  = b['username']     as String? ?? '';
//                         final dispName  = b['display_name'] as String?;
//                         final avatarUrl = b['avatar_url']   as String?;
//                         final level     = b['level']        as int? ?? 1;
//                         final roomId    = b['room_id']      as String?;
//                         final isUnbanning = _unbanning.contains(userId);
//
//                         return ListTile(
//                           contentPadding: const EdgeInsets.symmetric(
//                               horizontal: 4, vertical: 2),
//                           leading: CircleAvatar(
//                             radius:          22,
//                             backgroundColor: const Color(0xFF2B1F45),
//                             backgroundImage: avatarUrl != null
//                                 ? CachedNetworkImageProvider(avatarUrl)
//                                 : null,
//                             child: avatarUrl == null
//                                 ? Text(
//                                     username.isNotEmpty
//                                         ? username[0].toUpperCase()
//                                         : '?',
//                                     style: const TextStyle(
//                                         color: Colors.white))
//                                 : null,
//                           ),
//                           title: Text(
//                             dispName ?? username,
//                             style: const TextStyle(
//                                 color: Colors.white,
//                                 fontWeight: FontWeight.w600,
//                                 fontSize: 13),
//                           ),
//                           subtitle: Text(
//                             roomId != null
//                                 ? 'Room ban'
//                                 : 'Banned',
//                             style: const TextStyle(
//                                 color: Colors.white38, fontSize: 11),
//                           ),
//                           trailing: isUnbanning
//                               ? const SizedBox(
//                                   width: 20, height: 20,
//                                   child: CircularProgressIndicator(
//                                       strokeWidth: 2,
//                                       color: Color(0xFFF59E0B)))
//                               : GestureDetector(
//                                   onTap: () => _unban(userId),
//                                   child: Container(
//                                     padding: const EdgeInsets.symmetric(
//                                         horizontal: 12, vertical: 6),
//                                     decoration: BoxDecoration(
//                                       color: Colors.white10,
//                                       borderRadius:
//                                           BorderRadius.circular(14),
//                                       border: Border.all(
//                                           color: Colors.white24),
//                                     ),
//                                     child: const Text('Unban',
//                                         style: TextStyle(
//                                             color: Colors.white70,
//                                             fontSize: 12)),
//                                   ),
//                                 ),
//                         );
//                       },
//                     )),
//         ],
//       ),
//     );
//   }
// }
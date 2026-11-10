import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/framed_avatar.dart';
import 'profile_theme.dart';

/// Top of the profile: back / cover / edit / settings, avatar, name, ID,
/// pill and crown — compact, sized by [ProfileScale].
///
/// Pure UI. Every action is passed in by ProfileScreen, which keeps the
/// original handlers (image picking, edit sheets, ID copy, settings menu).
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.name,
    required this.idText,
    required this.isVerified,
    required this.avatarUrl,
    required this.frameUrl,
    required this.coverUrl,
    required this.bio,
    required this.isMe,
    required this.uploadingAvatar,
    required this.uploadingCover,
    required this.onBack,
    required this.onCopyId,
    this.showVip = false,
    this.onEditProfile,
    this.onEditName,
    this.onAvatarTap,
    this.onCoverTap,
    this.settingsMenu,
  });

  final String  name;
  final String  idText;
  final bool    isVerified;
  final String? avatarUrl;
  final String? frameUrl;
  final String? coverUrl;
  final String? bio;
  final bool    isMe;
  final bool    uploadingAvatar;
  final bool    uploadingCover;
  /// Gold "VIP" ribbon under the avatar. Needs a real VIP flag from the
  /// user data — ProfileScreen passes false until one exists.
  final bool    showVip;

  final VoidCallback  onBack;
  final VoidCallback  onCopyId;
  final VoidCallback? onEditProfile;
  final VoidCallback? onEditName;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onCoverTap;
  /// The existing settings PopupMenuButton (built by ProfileScreen).
  final Widget?       settingsMenu;

  @override
  Widget build(BuildContext context) {
    final s        = ProfileScale.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final bioText  = (bio ?? '').trim();
    final btn      = 40 * s;
    final hasCover = coverUrl != null && coverUrl!.isNotEmpty;
    // With a photo: show a bit more of it, and let it run under the top of
    // the stats card (the card paints over it — premium overlap look).
    final extraCover = hasCover ? 24 * s : 0.0;
    final overlap    = hasCover ? 18 * s : 0.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0, right: 0, top: 0,
          bottom: -overlap,
          child: GestureDetector(
            onTap: onCoverTap,
            child: _HeaderBackground(coverUrl: coverUrl),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
              12, topInset + 4 * s, 12, 6 * s + extraCover),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize:       MainAxisSize.min,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: onBack,
                    child: GlassCircle(
                        icon: Icons.arrow_back_ios_new_rounded, size: btn),
                  ),
                  const Spacer(),
                  // Change cover — small round button (was a separate chip).
                  if (isMe && onCoverTap != null) ...[
                    GestureDetector(
                      onTap: uploadingCover ? null : onCoverTap,
                      child: GlassCircle(
                        icon: Icons.wallpaper_rounded,
                        size: btn,
                        child: uploadingCover
                            ? Padding(
                                padding: EdgeInsets.all(btn * 0.28),
                                child: const CircularProgressIndicator(
                                    strokeWidth: 1.6,
                                    color: ProfileColors.goldDeep),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (onEditProfile != null)
                    GestureDetector(
                      onTap: onEditProfile,
                      child: GlassCircle(icon: Icons.edit_rounded, size: btn),
                    ),
                  if (settingsMenu != null) ...[
                    const SizedBox(width: 8),
                    settingsMenu!,
                  ],
                ],
              ),
              SizedBox(height: 4 * s),
              LayoutBuilder(
                builder: (context, c) {
                  final avatarSize = 84 * s;
                  final crownSize  = 62 * s;
                  final showCrown  = c.maxWidth >= 300;
                  return Row(
                    children: [
                      _ProfileAvatar(
                        size:        avatarSize,
                        avatarUrl:   avatarUrl,
                        frameUrl:    frameUrl,
                        isMe:        isMe,
                        isUploading: uploadingAvatar,
                        showVip:     showVip,
                        onTap:       onAvatarTap,
                      ),
                      SizedBox(width: 10 * s),
                      Expanded(
                        child: _Identity(
                          name:       name,
                          idText:     idText,
                          isVerified: isVerified,
                          onEditName: onEditName,
                          onCopyId:   onCopyId,
                          onPhoto:    hasCover,
                        ),
                      ),
                      // Crown sits in its own slot — never over the text.
                      if (showCrown) ...[
                        const SizedBox(width: 4),
                        IgnorePointer(child: _GlowingCrown(size: crownSize)),
                      ],
                    ],
                  );
                },
              ),
              if (bioText.isNotEmpty) ...[
                SizedBox(height: 6 * s),
                Text(
                  bioText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color:    Colors.white70,
                    fontSize: 12 * s,
                    height:   1.3,
                    shadows:  hasCover ? _photoTextShadow : null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Soft shadow that keeps white text readable on bright cover photos.
const _photoTextShadow = [Shadow(color: Colors.black54, blurRadius: 6)];

class _HeaderBackground extends StatelessWidget {
  const _HeaderBackground({required this.coverUrl});

  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    final hasCover = coverUrl != null && coverUrl!.isNotEmpty;
    if (!hasCover) return const _DefaultHeaderBackground();

    final s        = ProfileScale.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final width    = MediaQuery.sizeOf(context).width;
    final dpr      = MediaQuery.devicePixelRatioOf(context);

    // Uploaded cover: shown bright and sharp — no blur, no color tint, no
    // full-header overlay. Only two light, targeted gradients.
    return Stack(
      fit: StackFit.expand,
      children: [
        CachedNetworkImage(
          imageUrl:          coverUrl!,
          fit:               BoxFit.cover,
          memCacheWidth:     (width * dpr).round(),
          fadeInDuration:    const Duration(milliseconds: 250),
          placeholder:       (_, __) => const ColoredBox(color: Color(0xFF14082E)),
          errorWidget:       (_, __, ___) => const _DefaultHeaderBackground(),
        ),
        // a) Top: thin dark fade so the status bar and round buttons read.
        Positioned(
          top: 0, left: 0, right: 0,
          height: topInset + 64 * s,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin:  Alignment.topCenter,
                end:    Alignment.bottomCenter,
                colors: [Color(0x59000000), Color(0x00000000)], // 35% → 0
              ),
            ),
          ),
        ),
        // b) Bottom: blend into the page background under the stats card.
        Positioned(
          left: 0, right: 0, bottom: 0,
          height: 72 * s,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin:  Alignment.topCenter,
                end:    Alignment.bottomCenter,
                colors: [
                  ProfileColors.bg.withValues(alpha: 0),
                  ProfileColors.bg,
                ],
              ),
            ),
          ),
        ),
        // c) Middle: nothing — the photo stays natural.
      ],
    );
  }
}

/// No-cover header: the purple neon look, unchanged.
class _DefaultHeaderBackground extends StatelessWidget {
  const _DefaultHeaderBackground();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin:  Alignment.topCenter,
              end:    Alignment.bottomCenter,
              colors: [Color(0xFF240C4D), Color(0xFF14082E), ProfileColors.bg],
              stops:  [0.0, 0.75, 1.0],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.7, -0.4),
              radius: 1.0,
              colors: [Color(0x707C3AED), Color(0x007C3AED)],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.9, -0.1),
              radius: 0.9,
              colors: [Color(0x55D946EF), Color(0x00D946EF)],
            ),
          ),
        ),
      ],
    );
  }
}

class _GlowingCrown extends StatelessWidget {
  const _GlowingCrown({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width:  size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width:  size,
            height: size,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x55FFB300), Color(0x00FFB300)],
              ),
            ),
          ),
          CrownIcon(size: size * 0.92, big: true),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.size,
    required this.avatarUrl,
    required this.frameUrl,
    required this.isMe,
    required this.isUploading,
    required this.showVip,
    this.onTap,
  });

  final double        size;
  final String?       avatarUrl;
  final String?       frameUrl;
  final bool          isMe;
  final bool          isUploading;
  final bool          showVip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ring  = size * 0.05;
    final inner = size - ring * 2 - 4;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width:  size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment:    Alignment.center,
          children: [
            Container(
              width:   size,
              height:  size,
              padding: EdgeInsets.all(ring),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const SweepGradient(
                  colors: [
                    ProfileColors.violet,
                    ProfileColors.pink,
                    ProfileColors.magenta,
                    ProfileColors.violet,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color:      ProfileColors.pink.withValues(alpha: 0.45),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Container(
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF0B0620),
                ),
                child: isUploading
                    ? const CircularProgressIndicator(
                        color: ProfileColors.goldDeep, strokeWidth: 2)
                    : FramedAvatar(
                        avatarUrl: avatarUrl,
                        frameUrl:  frameUrl,
                        size:      inner,
                      ),
              ),
            ),
            Positioned(
              top:   size * 0.03,
              right: size * 0.05,
              child: Container(
                width:  size * 0.17,
                height: size * 0.17,
                decoration: BoxDecoration(
                  color:  ProfileColors.green,
                  shape:  BoxShape.circle,
                  border: Border.all(color: const Color(0xFF0B0620), width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color:      ProfileColors.green.withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
            if (showVip)
              Positioned(
                bottom: -size * 0.04,
                child: _VipRibbon(fontSize: size * 0.13),
              ),
            if (isMe && !isUploading)
              Positioned(
                right:  -size * 0.04,
                bottom: size * 0.0,
                child: Container(
                  width:  size * 0.32,
                  height: size * 0.32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin:  Alignment.topLeft,
                      end:    Alignment.bottomRight,
                      colors: [Color(0xFF3B1A70), Color(0xFF1A0B36)],
                    ),
                    border: Border.all(color: ProfileColors.purple, width: 1.2),
                  ),
                  child: Icon(Icons.camera_alt_rounded,
                      color: Colors.white, size: size * 0.17),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VipRibbon extends StatelessWidget {
  const _VipRibbon({required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.8, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [Color(0xFFFFE58A), Color(0xFFE38B00)],
        ),
        border: Border.all(color: const Color(0xFF8A4B00)),
      ),
      child: Text(
        'VIP',
        style: TextStyle(
          color:         const Color(0xFF5A1F00),
          fontSize:      fontSize,
          fontWeight:    FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({
    required this.name,
    required this.idText,
    required this.isVerified,
    required this.onCopyId,
    this.onEditName,
    this.onPhoto = false,
  });

  final String        name;
  final String        idText;
  final bool          isVerified;
  final VoidCallback  onCopyId;
  final VoidCallback? onEditName;
  /// True when an uploaded cover photo is behind the text: name gets a
  /// shadow and the pills become dark glass so they read on any photo.
  final bool          onPhoto;

  @override
  Widget build(BuildContext context) {
    final s = ProfileScale.of(context);

    // Dark-glass pill style used on top of a photo.
    final photoPill = BoxDecoration(
      color:        Colors.black.withValues(alpha: 0.40),
      borderRadius: BorderRadius.circular(16),
      border:       Border.all(color: Colors.white.withValues(alpha: 0.28)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize:       MainAxisSize.min,
      children: [
        // Name shrinks to fit instead of being cut with "…".
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap:    onEditName,
          child: FittedBox(
            fit:       BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  style: TextStyle(
                    color:      Colors.white,
                    fontSize:   19 * s,
                    fontWeight: FontWeight.w800,
                    shadows:    onPhoto ? _photoTextShadow : null,
                  ),
                ),
                if (isVerified) ...[
                  const SizedBox(width: 5),
                  Icon(Icons.verified_rounded,
                      color: const Color(0xFF3B9CFF),
                      size: 19 * s,
                      shadows: const [
                        Shadow(color: Color(0xFF3B9CFF), blurRadius: 6),
                      ]),
                ],
                if (onEditName != null) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.edit_outlined,
                      color: onPhoto ? Colors.white70 : Colors.white38,
                      size: 13 * s,
                      shadows: onPhoto ? _photoTextShadow : null),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: 4 * s),
        GestureDetector(
          onTap: onCopyId,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 3 * s),
            decoration: onPhoto
                ? photoPill
                : BoxDecoration(
                    color: const Color(0xFF2A1452).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: ProfileColors.purple.withValues(alpha: 0.55)),
                  ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'ID: $idText',
                      maxLines: 1,
                      style: TextStyle(
                        color:      Colors.white,
                        fontSize:   13 * s,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.copy_rounded, color: Colors.white, size: 13 * s),
              ],
            ),
          ),
        ),
        SizedBox(height: 4 * s),
        Container(
          padding: const EdgeInsets.fromLTRB(2, 2, 10, 2),
          decoration: onPhoto
              ? photoPill.copyWith(borderRadius: BorderRadius.circular(18))
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4C1D95), Color(0xFF6B21A8)],
                  ),
                  border: Border.all(color: ProfileColors.purple),
                ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width:  20 * s,
                height: 20 * s,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                  ),
                ),
                child: Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 15 * s),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Live • Share • Connect',
                    maxLines: 1,
                    style: TextStyle(
                      color:      Colors.white,
                      fontSize:   11.5 * s,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

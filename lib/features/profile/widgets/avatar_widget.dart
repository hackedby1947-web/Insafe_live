import 'package:flutter/material.dart';
import '../../../core/widgets/framed_avatar.dart';

/// Profile avatar with optional SVGA frame, upload overlay and camera button.
/// Uses FramedAvatar internally so the frame is always centered.
class AvatarWidget extends StatelessWidget {
  final String? avatarUrl;
  final String? frameUrl;
  final bool    isMe;
  final bool    isUploading;
  final VoidCallback? onTap;

  const AvatarWidget({
    super.key,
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
          // ── Avatar with SVGA frame ──────────────────────────────────────
          isUploading
              ? SizedBox(
                  width: 88, height: 88,
                  child: Stack(alignment: Alignment.center, children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: const Color(0xFF2D1B4E),
                    ),
                    const CircularProgressIndicator(
                        color: Color(0xFFFFD700), strokeWidth: 2),
                  ]),
                )
              : FramedAvatar(
                  avatarUrl: avatarUrl,
                  frameUrl:  frameUrl,
                  size:      88,
                ),

          // ── Camera button (edit) ────────────────────────────────────────
          if (isMe && !isUploading)
            Positioned(
              bottom: 0,
              right:  frameUrl != null && frameUrl!.isNotEmpty ? 10 : 0,
              child: Container(
                width:  26,
                height: 26,
                decoration: BoxDecoration(
                  color:  const Color(0xFFFFD700),
                  shape:  BoxShape.circle,
                  border: Border.all(color: const Color(0xFF0F0A1A), width: 2),
                ),
                child: const Icon(Icons.camera_alt, color: Colors.black, size: 14),
              ),
            ),
        ],
      ),
    );
  }
}

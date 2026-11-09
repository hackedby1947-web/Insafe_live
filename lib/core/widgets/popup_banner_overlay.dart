import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:dexo_live/core/api/api_client.dart';
import 'package:dexo_live/core/di/injection.dart';

class PopupBannerOverlay {
  // Once shown this session → don't show again until app restart
  // Static resets when app is killed — so shows once per launch
  static bool _shown   = false;
  static bool _loading = false; // prevent concurrent calls

  static Future<void> checkAndShow(BuildContext context) async {
    if (_shown || _loading) return;
    _loading = true;

    try {
final data = await getIt<ApiClient>().get('/popup-banners/active');
      if (data == null) return;

      final banners = (data as List)
          .map((b) => Map<String, dynamic>.from(b as Map))
          .toList();

      if (banners.isEmpty) return;
      if (!context.mounted) return;

      // Mark shown ONLY after successful load
      _shown = true;

      // Show banners one by one — await each dialog before showing next
      for (int i = 0; i < banners.length; i++) {
        if (!context.mounted) break;
        await showDialog(
          context:            context,
          barrierDismissible: true,
          barrierColor:       Colors.black.withOpacity(0.85),
          builder:            (_) => _PopupBannerDialog(
            banner:  banners[i],
            current: i + 1,
            total:   banners.length,
          ),
        );
        // Small gap between banners
        if (i < banners.length - 1) {
          await Future.delayed(const Duration(milliseconds: 200));
        }
      }
    } catch (e) {
      debugPrint('[PopupBanner] Failed to load: $e');
      // Do NOT set _shown = true on error
      // Will retry on next checkAndShow call (e.g., next home screen visit)
    } finally {
      _loading = false;
    }
  }

  // Call this on logout to reset state
  static void reset() {
    _shown   = false;
    _loading = false;
  }
}

class _PopupBannerDialog extends StatelessWidget {
  final Map<String, dynamic> banner;
  final int current;
  final int total;

  const _PopupBannerDialog({
    required this.banner,
    required this.current,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl    = banner['image_url']    as String?;
    final title       = banner['title']        as String?;
    final actionUrl   = banner['action_url']   as String?;
    final actionLabel = banner['action_label'] as String?;

    final screenH = MediaQuery.of(context).size.height;
    final screenW = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding:    const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ── Banner card ──────────────────────────────────────────────────
          Container(
            width:           screenW,
            constraints:     BoxConstraints(maxHeight: screenH * 0.82),
            decoration: BoxDecoration(
              color:        const Color(0xFF1A0A2E),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: const Color(0xFF9B59B6).withOpacity(0.4)),
              boxShadow: [
                BoxShadow(
                  color:      Colors.black.withOpacity(0.6),
                  blurRadius: 30,
                  offset:     const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Banner image ─────────────────────────────────────────
                  if (imageUrl != null && imageUrl.isNotEmpty)
                    Flexible(
                      child: CachedNetworkImage(
                        imageUrl:   imageUrl,
                        fit:        BoxFit.cover,
                        width:      double.infinity,
                        placeholder: (_, __) => Container(
                          height: screenH * 0.5,
                          color:  const Color(0xFF0F0A1A),
                          child:  const Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFFFFD700), strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          height: screenH * 0.5,
                          color:  const Color(0xFF0F0A1A),
                          child:  const Center(
                            child: Icon(Icons.image_not_supported,
                                color: Colors.white24, size: 48),
                          ),
                        ),
                      ),
                    ),

                  // ── Title + Action ───────────────────────────────────────
                  if ((title != null && title.isNotEmpty) ||
                      (actionLabel != null && actionLabel.isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      child: Column(
                        children: [
                          if (title != null && title.isNotEmpty) ...[
                            Text(title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color:      Colors.white,
                                    fontSize:   17,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 14),
                          ],
                          if (actionLabel != null && actionLabel.isNotEmpty)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () async {
                                  Navigator.of(context).pop();
                                  if (actionUrl != null &&
                                      actionUrl.isNotEmpty) {
                                    final uri = Uri.tryParse(actionUrl);
                                    if (uri != null &&
                                        await canLaunchUrl(uri)) {
                                      await launchUrl(uri,
                                          mode: LaunchMode.externalApplication);
                                    }
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF9B59B6),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(double.infinity, 46),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(12)),
                                ),
                                child: Text(actionLabel,
                                    style: const TextStyle(
                                        fontSize:   15,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Close / Next button ──────────────────────────────────────────
          Positioned(
            top:   -14,
            right: -14,
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width:  34,
                height: 34,
                decoration: BoxDecoration(
                  color:  Colors.white,
                  shape:  BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color:      Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Icon(
                  total > 1 && current < total
                      ? Icons.arrow_forward
                      : Icons.close,
                  color: const Color(0xFF1A0A2E),
                  size:  18,
                ),
              ),
            ),
          ),

          // ── Counter pill ────────────────────────────────────────────────
          if (total > 1)
            Positioned(
              top:  -14,
              left: -14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color:        const Color(0xFF9B59B6),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color:      Colors.black.withOpacity(0.3),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Text(
                  '$current / $total',
                  style: const TextStyle(
                      color:      Colors.white,
                      fontSize:   11,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

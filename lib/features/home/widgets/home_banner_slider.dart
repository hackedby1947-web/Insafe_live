import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/banner_api.dart';
import '../../../core/di/injection.dart';

class HomeBannerSlider extends StatefulWidget {
  /// Shown while loading and when the admin has no banners
  /// (home page uses the built-in neon "INSAFE LIVE" hero).
  final Widget? fallback;
  const HomeBannerSlider({super.key, this.fallback});

  @override
  State<HomeBannerSlider> createState() => _HomeBannerSliderState();
}

class _HomeBannerSliderState extends State<HomeBannerSlider> {
  final _api = getIt<BannerApi>();
  final _controller = CarouselSliderController();

  List<Map<String, dynamic>> _banners = [];
  bool _loading = true;
  int _current = 0;

  // Banner ratio (width / height). Apnar image 1600x700 hole 16/7.
  // Image er ratio onujayi eta change korben (2/1, 21/9 etc.)
  static const double _ratio = 16 / 7;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _api.getBanners();
      if (mounted) setState(() { _banners = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onTap(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Grid er sathe edge mil rakhte: grid padding 12, tai 12 side margin
    const sideGap = 12.0;
    final screenW = MediaQuery.of(context).size.width;
    final bannerW = screenW - (sideGap * 2);
    final bannerH = bannerW / _ratio;

    if (_loading && widget.fallback != null) return widget.fallback!;
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: sideGap),
        child: AspectRatio(
          aspectRatio: _ratio,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A1035),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFFFFD700), strokeWidth: 2),
            ),
          ),
        ),
      );
    }

    if (_banners.isEmpty) return widget.fallback ?? const SizedBox.shrink();

    return Column(
      children: [
        CarouselSlider.builder(
          carouselController: _controller,
          itemCount: _banners.length,
          options: CarouselOptions(
            height: bannerH,
            // 1.0 = full width, shudhu margin diye gap rakhbo
            viewportFraction: 1.0,
            enlargeCenterPage: false,
            autoPlay: _banners.length > 1,
            autoPlayInterval: const Duration(seconds: 4),
            autoPlayAnimationDuration: const Duration(milliseconds: 600),
            autoPlayCurve: Curves.easeInOutCubic,
            onPageChanged: (i, _) => setState(() => _current = i),
          ),
          itemBuilder: (_, i, __) {
            final banner = _banners[i];
            final url = banner['image_url'] as String? ?? '';
            final link = banner['link_url'] as String?;
            final title = banner['title'] as String?;
            final hasTitle = title != null && title.isNotEmpty;
            final hasLink = link != null && link.isNotEmpty;

            return GestureDetector(
              onTap: () => _onTap(link),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: sideGap),
                // Neon frame (same look as the home hero)
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: const Color(0xFFC77DFF).withOpacity(0.85),
                    width: 1.6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF107A3).withOpacity(0.40),
                      blurRadius: 22,
                    ),
                    BoxShadow(
                      color: const Color(0xFF7B2FF7).withOpacity(0.55),
                      blurRadius: 10,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // cover = faka jayga/dark box thakbe na
                    CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.cover,
                      fadeInDuration: const Duration(milliseconds: 250),
                      placeholder: (_, __) => Container(
                        color: const Color(0xFF1A1035),
                        child: const Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFFFFD700), strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: const Color(0xFF1A1035),
                        child: const Icon(Icons.image_not_supported,
                            color: Colors.white24, size: 40),
                      ),
                    ),

                    // Gradient shudhu title thakle, na hole banner text
                    // dheke jabe
                    if (hasTitle)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.65),
                              ],
                            ),
                          ),
                        ),
                      ),

                    if (hasTitle)
                      Positioned(
                        bottom: 8,
                        left: 14,
                        right: 14,
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 4),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                    // Link indicator
                    if (hasLink)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white24, width: 0.5),
                          ),
                          child: const Icon(Icons.open_in_new_rounded,
                              color: Colors.white, size: 12),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),

        if (_banners.length > 1) ...[
          const SizedBox(height: 8),
          AnimatedSmoothIndicator(
            activeIndex: _current,
            count: _banners.length,
            onDotClicked: (i) => _controller.animateToPage(i),
            effect: const ExpandingDotsEffect(
              dotHeight: 6,
              dotWidth: 6,
              expansionFactor: 3,
              spacing: 5,
              activeDotColor: Color(0xFFFFD700),
              dotColor: Color(0xFF3A2662),
            ),
          ),
        ],
      ],
    );
  }
}

// import 'dart:async';
//
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:carousel_slider/carousel_slider.dart';
// import 'package:flutter/material.dart';
// import 'package:smooth_page_indicator/smooth_page_indicator.dart';
// import 'package:url_launcher/url_launcher.dart';
//
// import '../../../core/api/banner_api.dart';
// import '../../../core/di/injection.dart';
//
// class HomeBannerSlider extends StatefulWidget {
//   const HomeBannerSlider({super.key});
//
//   @override
//   State<HomeBannerSlider> createState() => _HomeBannerSliderState();
// }
//
// class _HomeBannerSliderState extends State<HomeBannerSlider> {
//   final _api = getIt<BannerApi>();
//   final _controller = CarouselSliderController();
//
//   List<Map<String, dynamic>> _banners = [];
//   bool   _loading  = true;
//   int    _current  = 0;
//
//   @override
//   void initState() {
//     super.initState();
//     _load();
//   }
//
//   Future<void> _load() async {
//     try {
//       final data = await _api.getBanners();
//       if (mounted) setState(() { _banners = data; _loading = false; });
//     } catch (_) {
//       if (mounted) setState(() => _loading = false);
//     }
//   }
//
//   void _onTap(String? url) async {
//     if (url == null || url.isEmpty) return;
//     final uri = Uri.tryParse(url);
//     if (uri != null && await canLaunchUrl(uri)) {
//       await launchUrl(uri, mode: LaunchMode.externalApplication);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     if (_loading) {
//       return Container(
//         height: 120,
//         margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
//         decoration: BoxDecoration(
//           color:        const Color.fromARGB(0, 26, 16, 53),
//           borderRadius: BorderRadius.circular(14),
//         ),
//         child: const Center(
//           child: CircularProgressIndicator(
//               color: Color(0xFFFFD700), strokeWidth: 2),
//         ),
//       );
//     }
//
//     if (_banners.isEmpty) return const SizedBox.shrink();
//
//     return Column(
//       children: [
//         CarouselSlider.builder(
//           carouselController: _controller,
//           itemCount:           _banners.length,
//           options: CarouselOptions(
//             height:           120,
//             viewportFraction: 1.0,
//             enlargeCenterPage: false,
//             enlargeFactor:    0.15,
//             autoPlay:         true,
//             autoPlayInterval: const Duration(seconds: 4),
//             autoPlayAnimationDuration: const Duration(milliseconds: 600),
//             autoPlayCurve:    Curves.easeInOut,
//             onPageChanged:    (i, _) => setState(() => _current = i),
//           ),
//           itemBuilder: (_, i, __) {
//             final banner = _banners[i];
//             final url    = banner['image_url'] as String? ?? '';
//             final link   = banner['link_url']  as String?;
//             final title  = banner['title']     as String?;
//
//             return GestureDetector(
//               onTap: () => _onTap(link),
//               child: Container(
//                 margin: const EdgeInsets.symmetric(horizontal: 4),
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(14),
//                   boxShadow: [
//                     BoxShadow(
//                       color:      Colors.black.withOpacity(0.4),
//                       blurRadius: 12,
//                       offset:     const Offset(0, 4),
//                     ),
//                   ],
//                 ),
//                 clipBehavior: Clip.antiAlias,
//                 child: Stack(
//                   fit: StackFit.expand,
//                   children: [
//                     // Banner image
//                     CachedNetworkImage(
//                       imageUrl:    url,
//                       fit:         BoxFit.contain,
//                       placeholder: (_, __) => Container(
//                         color: const Color(0xFF1A1035),
//                         child: const Center(
//                           child: CircularProgressIndicator(
//                               color: Color(0xFFFFD700), strokeWidth: 2),
//                         ),
//                       ),
//                       errorWidget: (_, __, ___) => Container(
//                         color: const Color(0xFF1A1035),
//                         child: const Icon(Icons.image_not_supported,
//                             color: Colors.white24, size: 40),
//                       ),
//                     ),
//
//                     // Gradient overlay
//                     Positioned(
//                       bottom: 0, left: 0, right: 0,
//                       child: Container(
//                         height: 60,
//                         decoration: BoxDecoration(
//                           gradient: LinearGradient(
//                             begin:  Alignment.topCenter,
//                             end:    Alignment.bottomCenter,
//                             colors: [
//                               Colors.transparent,
//                               Colors.black.withOpacity(0.7),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//
//                     // Title
//                     if (title != null && title.isNotEmpty)
//                       Positioned(
//                         bottom: 10, left: 14, right: 14,
//                         child: Text(
//                           title,
//                           style: const TextStyle(
//                             color:      Colors.white,
//                             fontSize:   13,
//                             fontWeight: FontWeight.bold,
//                             shadows: [
//                               Shadow(color: Colors.black, blurRadius: 4),
//                             ],
//                           ),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ),
//
//                     // Tap indicator for linked banners
//                     if (link != null && link.isNotEmpty)
//                       Positioned(
//                         top: 10, right: 10,
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 8, vertical: 3),
//                           decoration: BoxDecoration(
//                             color:        Colors.black45,
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: const Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Icon(Icons.open_in_new,
//                                   color: Colors.white70, size: 10),
//                               SizedBox(width: 3),
//                               Text('Tap',
//                                   style: TextStyle(
//                                       color:    Colors.white70,
//                                       fontSize: 9)),
//                             ],
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ),
//             );
//           },
//         ),
//
//         // Page indicator dots
//         if (_banners.length > 1) ...[
//           const SizedBox(height: 10),
//           AnimatedSmoothIndicator(
//             activeIndex: _current,
//             count:       _banners.length,
//             effect: const WormEffect(
//               dotHeight:    6,
//               dotWidth:     6,
//               activeDotColor: Color(0xFFFFD700),
//               dotColor:       Color(0xFF2D1B4E),
//               spacing:        5,
//             ),
//           ),
//         ],
//       ],
//     );
//   }
// }

import 'dart:async';

import 'package:flutter/material.dart';

import '../shopping_theme.dart';

class _Promo {
  const _Promo(this.tag, this.title, this.subtitle, this.icon, this.colors);

  final String      tag;
  final String      title;
  final String      subtitle;
  final IconData    icon;
  final List<Color> colors;
}

// TODO: connect API — promo banners from the backend.
const _promos = <_Promo>[
  _Promo('MEGA SALE', '50% OFF', 'On fashion & beauty this week',
      Icons.local_offer_rounded, [Color(0xFF7C3AED), Color(0xFFEC4899)]),
  _Promo('NEW ARRIVAL', 'Live Gear', 'Ring lights, mics & coolers',
      Icons.videocam_rounded, [Color(0xFF4338CA), Color(0xFFA855F7)]),
  _Promo('FREE DELIVERY', 'Over ৳2,000', 'Inside Dhaka, limited time',
      Icons.local_shipping_rounded, [Color(0xFFBE185D), Color(0xFFF59E0B)]),
];

/// Auto-sliding promo cards (widget-built) with page dots.
class PromoBannerCarousel extends StatefulWidget {
  const PromoBannerCarousel({super.key});

  @override
  State<PromoBannerCarousel> createState() => _PromoBannerCarouselState();
}

class _PromoBannerCarouselState extends State<PromoBannerCarousel> {
  final _page = PageController(viewportFraction: 0.92);
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_page.hasClients) return;
      final next = (_index + 1) % _promos.length;
      _page.animateToPage(next,
          duration: const Duration(milliseconds: 450), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Column(
      children: [
        SizedBox(
          height: 132 * s,
          child: PageView.builder(
            controller: _page,
            itemCount: _promos.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => Padding(
              padding: EdgeInsets.symmetric(horizontal: 5 * s),
              child: _PromoCard(promo: _promos[i]),
            ),
          ),
        ),
        SizedBox(height: 8 * s),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _promos.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: EdgeInsets.symmetric(horizontal: 3 * s),
                width: (i == _index ? 18 : 6) * s,
                height: 6 * s,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: i == _index ? ShopColors.violetHi : Colors.white24,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.promo});

  final _Promo promo;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Container(
      padding: EdgeInsets.fromLTRB(18 * s, 14 * s, 12 * s, 14 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end:   Alignment.bottomRight,
          colors: promo.colors,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: promo.colors.last.withValues(alpha: 0.35), blurRadius: 14)],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 3 * s),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.black.withValues(alpha: 0.25),
                  ),
                  child: Text(promo.tag,
                      style: TextStyle(
                          color: ShopColors.gold, fontSize: 11 * s, fontWeight: FontWeight.w800,
                          letterSpacing: 0.8)),
                ),
                SizedBox(height: 6 * s),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(promo.title,
                      style: TextStyle(
                          color: Colors.white, fontSize: 28 * s, fontWeight: FontWeight.w900, height: 1.1)),
                ),
                SizedBox(height: 4 * s),
                Text(promo.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5 * s)),
              ],
            ),
          ),
          Container(
            width: 72 * s, height: 72 * s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Icon(promo.icon, color: Colors.white, size: 38 * s),
          ),
        ],
      ),
    );
  }
}

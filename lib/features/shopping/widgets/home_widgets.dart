import 'dart:async';

import 'package:flutter/material.dart';

import '../models/shopping_models.dart';
import '../shopping_theme.dart';
import 'product_image.dart';
import 'small_widgets.dart';

// ── Header ──────────────────────────────────────────────────────────────────

/// Purple header: logo, title, bell + cart glass buttons, search pill.
/// [bottomInset] = space under the search bar that the banner overlaps.
class ShopHeader extends StatelessWidget {
  const ShopHeader({
    super.key,
    required this.notifications,
    required this.cartCount,
    required this.onBell,
    required this.onCart,
    required this.onSearch,
    required this.onFilter,
    this.bottomInset = 0,
  });

  final int    notifications;
  final int    cartCount;
  final VoidCallback onBell;
  final VoidCallback onCart;
  final ValueChanged<String> onSearch;
  final VoidCallback onFilter;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final s   = shopScale(context);
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(14 * s, top + 8 * s, 14 * s, 12 * s + bottomInset),
      decoration: BoxDecoration(
        gradient: ShopColors.header,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26 * s)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          ShopAsset('shopping_bag_logo.png',
              width: 40 * s, height: 44 * s,
              fallbackIcon: Icons.shopping_bag_rounded,
              fallbackColors: const [Color(0xFFB57BFF), Color(0xFF7C3AED)]),
          SizedBox(width: 10 * s),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Shopping',
                  maxLines: 1,
                  style: TextStyle(
                      color: Colors.white, fontSize: 25 * s,
                      fontWeight: FontWeight.w900, height: 1.1)),
              SizedBox(height: 2 * s),
              Text('Shop Smart • Live Better',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85), fontSize: 13 * s)),
            ]),
          ),
          _GlassButton(
            icon: Icons.notifications_none_rounded,
            badge: notifications, onTap: onBell, size: 38 * s, tooltip: 'Notifications',
          ),
          SizedBox(width: 9 * s),
          _GlassButton(
            icon: Icons.shopping_cart_outlined,
            badge: cartCount, onTap: onCart, size: 38 * s, tooltip: 'Cart',
          ),
        ]),
        SizedBox(height: 12 * s),
        _SearchPill(onSubmit: onSearch, onFilter: onFilter),
      ]),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.badge,
    required this.onTap,
    required this.size,
    required this.tooltip,
  });

  final IconData icon;
  final int      badge;
  final VoidCallback onTap;
  final double   size;
  final String   tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: size + 6, height: size + 6,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            Container(
              width: size, height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              ),
              child: Icon(icon, color: Colors.white, size: size * 0.55),
            ),
            if (badge > 0)
              Positioned(top: -2, right: -2, child: CountBadge(badge)),
          ]),
        ),
      ),
    );
  }
}

class _SearchPill extends StatefulWidget {
  const _SearchPill({required this.onSubmit, required this.onFilter});
  final ValueChanged<String> onSubmit;
  final VoidCallback onFilter;

  @override
  State<_SearchPill> createState() => _SearchPillState();
}

class _SearchPillState extends State<_SearchPill> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    widget.onSubmit(q);
  }

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    const none = InputBorder.none;
    return Container(
      height: 40 * s,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20 * s),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      padding: EdgeInsets.only(left: 12 * s),
      child: Row(children: [
        Icon(Icons.search_rounded, color: ShopColors.violet, size: 22 * s),
        SizedBox(width: 8 * s),
        Expanded(
          child: TextField(
            controller: _ctrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            style: TextStyle(color: ShopColors.ink, fontSize: 14 * s),
            cursorColor: ShopColors.violet,
            decoration: InputDecoration(
              hintText: 'Search products...',
              hintStyle: TextStyle(color: ShopColors.muted, fontSize: 14 * s),
              isDense: true,
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: none, enabledBorder: none, focusedBorder: none,
              errorBorder: none, disabledBorder: none, focusedErrorBorder: none,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Sort & filter',
          onPressed: widget.onFilter,
          icon: Icon(Icons.tune_rounded, color: ShopColors.text, size: 21 * s),
        ),
      ]),
    );
  }
}

// ── Banner carousel ─────────────────────────────────────────────────────────

class BannerCarousel extends StatefulWidget {
  const BannerCarousel({super.key, required this.banners, required this.onTap});
  final List<ShopBanner> banners;
  final ValueChanged<ShopBanner> onTap;

  static double heightFor(BuildContext context) => 145 * shopScale(context);

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  final _ctrl = PageController(viewportFraction: 0.93);
  Timer? _timer;
  int _index = 0;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_touching || !mounted || widget.banners.length < 2 || !_ctrl.hasClients) return;
      final next = (_index + 1) % widget.banners.length;
      _ctrl.animateToPage(next,
          duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final h = BannerCarousel.heightFor(context);
    return SizedBox(
      height: h,
      child: Listener(
        onPointerDown: (_) => _touching = true,
        onPointerUp: (_) => _touching = false,
        onPointerCancel: (_) => _touching = false,
        child: Stack(children: [
          PageView.builder(
            controller: _ctrl,
            itemCount: widget.banners.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => Padding(
              padding: EdgeInsets.symmetric(horizontal: 4 * s),
              child: _BannerSlide(
                banner: widget.banners[i],
                onTap: () => widget.onTap(widget.banners[i]),
              ),
            ),
          ),
          if (widget.banners.length > 1)
            Positioned(
              left: 0, right: 0, bottom: 9 * s,
              child: IgnorePointer(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(widget.banners.length, (i) {
                    final active = i == _index;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: EdgeInsets.symmetric(horizontal: 2.5 * s),
                      width: (active ? 16 : 6) * s, height: 6 * s,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: active ? 1 : 0.55),
                        borderRadius: BorderRadius.circular(3 * s),
                      ),
                    );
                  }),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _BannerSlide extends StatelessWidget {
  const _BannerSlide({required this.banner, required this.onTap});
  final ShopBanner banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final r = BorderRadius.circular(22 * s);
    final b = banner;
    final imageOnly = b.imageUrl != null && b.title == null;

    final Widget body;
    if (imageOnly) {
      body = ProductImage(url: b.imageUrl, fit: BoxFit.cover,
          cacheWidth: MediaQuery.sizeOf(context).width);
    } else {
      // subtitle line 1 = big line ("Up to 70% OFF", % highlighted),
      // line 2 = small line ("Shop More, Save More!").
      final lines = (b.subtitle ?? '').split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      final big   = lines.isNotEmpty ? lines.first : null;
      final small = lines.length > 1 ? lines.sublist(1).join(' ') : null;
      body = DecoratedBox(
        decoration: const BoxDecoration(gradient: ShopColors.banner),
        child: Stack(children: [
          Positioned(
            right: -6 * s, top: 6 * s, bottom: 6 * s,
            width: 160 * s,
            child: b.imageUrl != null
                ? ProductImage(url: b.imageUrl, fit: BoxFit.contain, cacheWidth: 160 * s)
                : ShopAsset('banner_cart.png',
                    width: 160 * s, height: 130 * s,
                    fallbackIcon: Icons.shopping_cart_rounded,
                    fallbackColors: [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0.05)]),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16 * s, 12 * s, 150 * s, 12 * s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 2.5 * s),
                  decoration: BoxDecoration(
                    color: ShopColors.yellow, borderRadius: BorderRadius.circular(10 * s)),
                  child: Text('Special Offer 🔥',
                      style: TextStyle(
                          color: ShopColors.ink, fontSize: 9.5 * s, fontWeight: FontWeight.w800)),
                ),
                SizedBox(height: 3 * s),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(b.title ?? '',
                      maxLines: 1,
                      style: TextStyle(
                          color: Colors.white, fontSize: 28 * s,
                          fontWeight: FontWeight.w900, height: 1.1)),
                ),
                if (big != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _HighlightPercent(big, size: 16 * s),
                  ),
                if (small != null)
                  Text(small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontSize: 10.5 * s)),
                SizedBox(height: 6 * s),
                Container(
                  height: 24 * s,
                  padding: EdgeInsets.symmetric(horizontal: 12 * s),
                  decoration: BoxDecoration(
                    color: ShopColors.yellow,
                    borderRadius: BorderRadius.circular(12 * s),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Shop Now',
                        style: TextStyle(
                            color: ShopColors.ink, fontSize: 11 * s, fontWeight: FontWeight.w800)),
                    Icon(Icons.chevron_right_rounded, color: ShopColors.ink, size: 16 * s),
                  ]),
                ),
              ],
            ),
          ),
        ]),
      );
    }

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: r,
          boxShadow: ShopColors.softShadow(0.22),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: r,
          child: ClipRRect(borderRadius: r, child: SizedBox.expand(child: body)),
        ),
      ),
    );
  }
}

/// "Up to 70% OFF" with the percentage big and yellow.
class _HighlightPercent extends StatelessWidget {
  const _HighlightPercent(this.text, {required this.size});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final m = RegExp(r'\d+\s?%').firstMatch(text);
    final base = TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w800);
    if (m == null) return Text(text, maxLines: 1, style: base);
    return Text.rich(
      TextSpan(style: base, children: [
        TextSpan(text: text.substring(0, m.start)),
        TextSpan(
          text: text.substring(m.start, m.end),
          style: TextStyle(color: ShopColors.yellow, fontSize: size * 1.55, fontWeight: FontWeight.w900),
        ),
        TextSpan(text: text.substring(m.end)),
      ]),
      maxLines: 1,
    );
  }
}

class BannerSkeleton extends StatelessWidget {
  const BannerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14 * s),
      child: ShopShimmer(
        child: SkeletonBox(height: BannerCarousel.heightFor(context), radius: 22 * s),
      ),
    );
  }
}

// ── Categories ──────────────────────────────────────────────────────────────

class CategoryStrip extends StatelessWidget {
  const CategoryStrip({super.key, required this.categories, required this.onTap});
  final List<ShopCategory> categories;
  final ValueChanged<ShopCategory> onTap;

  static double heightFor(BuildContext context) => 84 * shopScale(context);

  static const _fallback = [
    ('cat_mobile.png',      Icons.smartphone_rounded,   [Color(0xFFDDEBFF), Color(0xFF3B82F6)]),
    ('cat_laptop.png',      Icons.laptop_mac_rounded,   [Color(0xFFDDEBFF), Color(0xFF1D4ED8)]),
    ('cat_fashion.png',     Icons.checkroom_rounded,    [Color(0xFFFFE0F0), Color(0xFFEC4899)]),
    ('cat_electronics.png', Icons.headphones_rounded,   [Color(0xFFDDF6F5), Color(0xFF0F766E)]),
    ('cat_home.png',        Icons.home_rounded,         [Color(0xFFFFEDD5), Color(0xFFF97316)]),
  ];

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Container(
      height: heightFor(context),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20 * s),
        boxShadow: ShopColors.softShadow(0.07),
      ),
      child: LayoutBuilder(builder: (context, box) {
        final itemW = box.maxWidth / 5;
        return ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: categories.length,
          itemBuilder: (_, i) {
            final c  = categories[i];
            final fb = _fallback[i % _fallback.length];
            final circleColors = fb.$3;
            return SizedBox(
              width: itemW,
              child: InkWell(
                borderRadius: BorderRadius.circular(14 * s),
                onTap: () => onTap(c),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(2 * s, 7 * s, 2 * s, 4 * s),
                  child: Column(children: [
                    Container(
                      width: 42 * s, height: 42 * s,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle, color: circleColors[0]),
                      padding: EdgeInsets.all(5 * s),
                      child: ClipOval(
                        child: c.iconUrl != null
                            ? ProductImage(url: c.iconUrl, cacheWidth: 42 * s, iconSize: 16 * s)
                            : ShopAsset(fb.$1,
                                width: 32 * s, height: 32 * s,
                                fallbackIcon: fb.$2,
                                fallbackColors: [circleColors[1], circleColors[1].withValues(alpha: 0.75)]),
                      ),
                    ),
                    SizedBox(height: 4 * s),
                    Text(
                      c.name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      strutStyle: StrutStyle(fontSize: 10.5 * s, height: 1.1, forceStrutHeight: true),
                      style: TextStyle(
                          color: ShopColors.ink, fontSize: 10.5 * s, fontWeight: FontWeight.w600),
                    ),
                  ]),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

class CategorySkeleton extends StatelessWidget {
  const CategorySkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShopShimmer(
        child: SkeletonBox(height: CategoryStrip.heightFor(context), radius: 20 * shopScale(context)),
      );
}

// ── Info cards ──────────────────────────────────────────────────────────────

class InfoCards extends StatelessWidget {
  const InfoCards({super.key});

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return SizedBox(
      height: 68 * s,
      child: Row(children: [
        Expanded(
          child: _InfoCard(
            gradient: ShopColors.deliveryCard,
            asset: 'delivery_van.png', icon: Icons.local_shipping_rounded,
            title: 'Fast\nDelivery', subtitle: 'Across Bangladesh',
            arrowColor: ShopColors.violet,
          ),
        ),
        SizedBox(width: 7 * s),
        Expanded(
          child: _InfoCard(
            gradient: ShopColors.secureCard,
            asset: 'secure_shield.png', icon: Icons.verified_user_rounded,
            title: 'Secure\nPayment', subtitle: '100% Safe & Secure',
            arrowColor: ShopColors.teal,
          ),
        ),
      ]),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.gradient,
    required this.asset,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.arrowColor,
  });

  final Gradient gradient;
  final String   asset;
  final IconData icon;
  final String   title;
  final String   subtitle;
  final Color    arrowColor;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(18 * s),
        boxShadow: ShopColors.softShadow(0.12),
      ),
      padding: EdgeInsets.fromLTRB(6 * s, 6 * s, 7 * s, 6 * s),
      child: Row(children: [
        ShopAsset(asset,
            width: 54 * s, height: 50 * s,
            fallbackIcon: icon,
            fallbackColors: [Colors.white.withValues(alpha: 0.25), Colors.white.withValues(alpha: 0.10)]),
        SizedBox(width: 5 * s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(title,
                  maxLines: 2,
                  style: TextStyle(
                      color: Colors.white, fontSize: 13.5 * s,
                      fontWeight: FontWeight.w900, height: 1.1)),
              SizedBox(height: 2 * s),
              Row(children: [
                Expanded(
                  child: Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontSize: 8.5 * s)),
                ),
                Container(
                  width: 18 * s, height: 18 * s,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(Icons.arrow_forward_rounded, color: arrowColor, size: 12 * s),
                ),
              ]),
            ],
          ),
        ),
      ]),
    );
  }
}

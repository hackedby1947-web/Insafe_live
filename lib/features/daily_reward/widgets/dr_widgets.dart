import 'package:flutter/material.dart';

import '../../../core/widgets/diamond_icon.dart';

/// Visual building blocks of the Daily Reward screen (UI only — no API,
/// no state). Sizes are design values at 360 dp × [DrScale].

// ── Scale / colors / helpers ────────────────────────────────────────────────

/// Width-based scale: `(width / 360).clamp(0.9, 1.15)`.
class DrScale extends InheritedWidget {
  const DrScale({super.key, required this.scale, required super.child});

  final double scale;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DrScale>()?.scale ?? 1.0;

  static double forWidth(double w) => (w / 360).clamp(0.9, 1.15);

  @override
  bool updateShouldNotify(DrScale old) => old.scale != scale;
}

class DrColors {
  DrColors._();

  static const bgTop     = Color(0xFF12082E);
  static const bgMid     = Color(0xFF1E0B4A);
  static const bgBottom  = Color(0xFF0B0620);
  static const gold      = Color(0xFFFFD54A);
  static const goldDeep  = Color(0xFFFFA726);
  static const cyan      = Color(0xFF7FE7FF);
  static const purple    = Color(0xFF8B5CF6);
  static const violet    = Color(0xFF7C3AED);
  static const pink      = Color(0xFFEC4899);
  static const magenta   = Color(0xFFC026D3);
  static const soft      = Color(0xFFD9CFF2);
  static const green     = Color(0xFF34D399);
}

/// 4000 → "4,000".
String drFmt(int n) => n
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

// ── Background ──────────────────────────────────────────────────────────────

/// Full-screen background image (gift box + crown are inside the image),
/// cover + top-center, plus a very light dark overlay in the middle so the
/// glass cards stay readable. Missing image → navy/purple gradient.
class DailyRewardBackground extends StatelessWidget {
  const DailyRewardBackground({super.key});

  static const asset = 'assets/images/daily_reward_bg.png';

  /// Source image proportions (720 × 1600 reference art).
  static const aspect = 720 / 1600;
  /// Bottom of the crown, as a fraction of the image height.
  static const crownBottom = 0.135;
  /// Right edge of the gift box + its blue gem, fraction of the image width.
  static const giftRight = 0.48;

  /// Size of the image on screen with BoxFit.cover (top-center aligned).
  static Size coverSize(Size screen) {
    final h = screen.height > screen.width / aspect
        ? screen.height
        : screen.width / aspect;
    return Size(h * aspect, h);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dpr  = MediaQuery.devicePixelRatioOf(context);
    const gradient = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [DrColors.bgTop, DrColors.bgMid, DrColors.bgBottom],
          stops:  [0.0, 0.45, 1.0],
        ),
      ),
    );
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          gradient,
          Image.asset(
            asset,
            fit:             BoxFit.cover,
            alignment:       Alignment.topCenter,
            gaplessPlayback: true,
            filterQuality:   FilterQuality.medium,
            cacheWidth:      (size.width * dpr).round(),
            errorBuilder:    (_, __, ___) => const SizedBox.shrink(),
          ),
          // ~15 % black in the middle only (top art and bottom waves stay).
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin:  Alignment.topCenter,
                end:    Alignment.bottomCenter,
                colors: [
                  Color(0x00000000),
                  Color(0x26000000),
                  Color(0x26000000),
                  Color(0x00000000),
                ],
                stops: [0.12, 0.25, 0.85, 0.97],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Glass card ──────────────────────────────────────────────────────────────

/// Dark purple glass with a thin gradient border and a soft glow.
class DrGlass extends StatelessWidget {
  const DrGlass({
    super.key,
    required this.child,
    this.radius       = 18,
    this.padding      = EdgeInsets.zero,
    this.borderColors = const [Color(0xFF7C5BD6), Color(0xFF3B2470)],
    this.fill         = const [Color(0xB3261450), Color(0xB8180B38)],
    this.glow         = DrColors.purple,
    this.glowAlpha    = 0.18,
    this.glowBlur     = 10,
    this.borderWidth  = 1.1,
  });

  final Widget      child;
  final double      radius;
  final EdgeInsets  padding;
  final List<Color> borderColors;
  final List<Color> fill;
  final Color       glow;
  final double      glowAlpha;
  final double      glowBlur;
  final double      borderWidth;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
          colors: borderColors,
        ),
        boxShadow: glowAlpha <= 0
            ? null
            : [
                BoxShadow(
                  color:      glow.withValues(alpha: glowAlpha),
                  blurRadius: glowBlur,
                ),
              ],
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius - borderWidth),
            gradient: LinearGradient(
              begin:  Alignment.topLeft,
              end:    Alignment.bottomRight,
              colors: fill,
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

/// Back arrow (left), diamond balance chip (right) and the "Daily Reward"
/// title block at [titleLeft] / [titleTop] (computed by the screen from the
/// background image so it is right of the gift box and below the crown).
class DrHeader extends StatelessWidget {
  const DrHeader({
    super.key,
    required this.height,
    required this.balance,
    required this.onBack,
    required this.titleLeft,
    required this.titleTop,
  });

  final double       height;
  final int          balance;
  final VoidCallback onBack;
  final double       titleLeft;
  final double       titleTop;

  /// Height of the title + subtitle block (× scale). The title is
  /// FittedBox-scaled to the width right of the gift box (~0.77 ×), so the
  /// block is ≈ 51 dp; 54 leaves a little air.
  static const double titleBlock = 54;

  @override
  Widget build(BuildContext context) {
    final s = DrScale.of(context);
    return SizedBox(
      height: height,
      child: Builder(
        builder: (context) {
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Back.
              Positioned(
                left: 4 * s,
                top:  2 * s,
                child: IconButton(
                  onPressed: onBack,
                  icon: Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white, size: 24 * s),
                ),
              ),
              // Balance (not tappable — it wasn't before).
              Positioned(
                right: 16 * s,
                top:   12 * s,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DiamondIcon(size: 24 * s),
                    SizedBox(width: 8 * s),
                    Text(
                      drFmt(balance),
                      style: TextStyle(
                        color:      DrColors.gold,
                        fontSize:   22 * s,
                        fontWeight: FontWeight.w900,
                        shadows: const [
                          Shadow(color: Color(0x99FF9F1C), blurRadius: 8),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Title + subtitle.
              Positioned(
                left:  titleLeft,
                right: 12 * s,
                top:   titleTop,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize:       MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit:       BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize:   36 * s,
                            fontWeight: FontWeight.w900,
                            fontStyle:  FontStyle.italic,
                            height:     1.1,
                            shadows: const [
                              Shadow(color: Color(0x88000000), blurRadius: 6, offset: Offset(0, 2)),
                            ],
                          ),
                          children: const [
                            TextSpan(text: 'Daily ', style: TextStyle(color: Colors.white)),
                            TextSpan(text: 'Reward', style: TextStyle(color: DrColors.gold)),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 4 * s),
                    FittedBox(
                      fit:       BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Login daily & get amazing rewards!',
                        maxLines: 1,
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   14 * s,
                          fontWeight: FontWeight.w600,
                          fontStyle:  FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Calendar tile ───────────────────────────────────────────────────────────

/// Rounded purple tile with a calendar; shows a short day label, a gold
/// star (today) or the week grid (This Week card).
class DrCalendarTile extends StatelessWidget {
  const DrCalendarTile({
    super.key,
    required this.size,
    this.label,
    this.star   = false,
    this.dimmed = false,
  });

  final double  size;
  final String? label;
  final bool    star;
  final bool    dimmed;

  @override
  Widget build(BuildContext context) {
    final Widget inner;
    if (star) {
      inner = Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.calendar_today_rounded, color: DrColors.gold, size: size * 0.66),
          Padding(
            padding: EdgeInsets.only(top: size * 0.12),
            child: Icon(Icons.star_rounded, color: DrColors.gold, size: size * 0.3),
          ),
        ],
      );
    } else if (label != null) {
      inner = Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.calendar_today_rounded,
              color: Colors.white.withValues(alpha: dimmed ? 0.55 : 0.92),
              size: size * 0.68),
          Padding(
            padding: EdgeInsets.only(top: size * 0.14),
            child: Text(
              label!,
              style: TextStyle(
                color:      Colors.white.withValues(alpha: dimmed ? 0.6 : 1),
                fontSize:   size * 0.22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      );
    } else {
      inner = Icon(Icons.calendar_month_rounded, color: Colors.white, size: size * 0.62);
    }
    return Container(
      width:  size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: LinearGradient(
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
          colors: star
              ? const [Color(0xFF7A2BD0), Color(0xFF4B1595)]
              : const [Color(0xFF5B34B8), Color(0xFF2E1868)],
        ),
        border: Border.all(
          color: star ? const Color(0x99FFD54A) : const Color(0x557C5BD6),
        ),
      ),
      child: inner,
    );
  }
}

// ── This Week card ──────────────────────────────────────────────────────────

class DrWeekCard extends StatelessWidget {
  const DrWeekCard({
    super.key,
    required this.height,
    required this.sessionText,
    required this.qualified,
    required this.total,
  });

  final double height;
  /// Already formatted, e.g. "Longest session: 0 / 40 mins".
  final String sessionText;
  final bool   qualified;
  final int    total;

  @override
  Widget build(BuildContext context) {
    final s = DrScale.of(context);
    return SizedBox(
      height: height,
      child: DrGlass(
        radius:    20,
        glowAlpha: 0.28,
        borderColors: const [Color(0xFF9A6BFF), Color(0xFF4C2A9A), Color(0xFF7C4DDB)],
        padding: EdgeInsets.symmetric(horizontal: 14 * s),
        child: Row(
          children: [
            DrCalendarTile(size: (44 * s).clamp(0, height - 14)),
            SizedBox(width: 14 * s),
            Expanded(
              child: Column(
                mainAxisAlignment:  MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This Week',
                    maxLines: 1,
                    style: TextStyle(
                      color:      Colors.white,
                      fontSize:   18 * s,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 3 * s),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6 * s, vertical: 1.5 * s),
                    decoration: BoxDecoration(
                      color:        const Color(0x553B1F78),
                      borderRadius: BorderRadius.circular(6 * s),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        sessionText,
                        maxLines: 1,
                        style: TextStyle(
                          color: qualified ? DrColors.gold : DrColors.soft,
                          fontSize: 12 * s,
                          fontWeight: qualified ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8 * s),
            DiamondAmount(
              value: drFmt(total),
              size:  28 * s,
              gap:   8 * s,
              textStyle: TextStyle(
                color:      DrColors.cyan,
                fontSize:   25 * s,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Today card ──────────────────────────────────────────────────────────────

enum DrTodayState { claimable, claimed, notReady }

class DrTodayCard extends StatelessWidget {
  const DrTodayCard({
    super.key,
    required this.height,
    required this.dayName,
    required this.diamonds,
    required this.state,
    required this.busy,
    this.onClaim,
  });

  /// Card height (the "Today" badge sits on its top edge, extra).
  final double         height;
  final String         dayName;
  final int            diamonds;
  final DrTodayState   state;
  final bool           busy;
  final VoidCallback?  onClaim;

  /// How far the "Today" badge rises above the card.
  static double badgeRise(double s) => 11 * s;

  @override
  Widget build(BuildContext context) {
    final s = DrScale.of(context);
    final rise = badgeRise(s);
    return SizedBox(
      height: height + rise,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0, right: 0, bottom: 0, height: height,
            child: DrGlass(
              radius:      20,
              borderWidth: 1.8,
              glow:        DrColors.pink,
              glowAlpha:   0.45,
              glowBlur:    14,
              borderColors: const [Color(0xFFFFC94A), DrColors.pink, Color(0xFFFFB13D)],
              fill: const [Color(0xE6A21C6F), Color(0xE65B1AA8), Color(0xE63A1680)],
              padding: EdgeInsets.fromLTRB(12 * s, 0, 8 * s, 0),
              child: Row(
                children: [
                  DrCalendarTile(size: (46 * s).clamp(0, height - 14), star: true),
                  SizedBox(width: 10 * s),
                  Expanded(
                    child: Column(
                      mainAxisAlignment:  MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Long names (Wednesday) shrink a little to fit.
                        FittedBox(
                          fit:       BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            dayName,
                            maxLines: 1,
                            style: TextStyle(
                              color:      Colors.white,
                              fontSize:   20 * s,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        SizedBox(height: 2 * s),
                        Text(
                          'Login & get reward',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color:    Colors.white.withValues(alpha: 0.85),
                            fontSize: 13 * s,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DiamondAmount(
                    value: drFmt(diamonds),
                    size:  18 * s,
                    gap:   5 * s,
                    textStyle: TextStyle(
                      color:      Colors.white,
                      fontSize:   16 * s,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(width: 8 * s),
                  _ClaimButton(state: state, busy: busy, onTap: onClaim),
                ],
              ),
            ),
          ),
          // "Today" badge on the top edge, left aligned.
          Positioned(
            left: 26 * s,
            top:  0,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 3 * s),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12 * s),
                gradient: const LinearGradient(colors: [DrColors.magenta, DrColors.pink]),
                border: Border.all(color: const Color(0x99FFFFFF), width: 0.8),
                boxShadow: [
                  BoxShadow(color: DrColors.pink.withValues(alpha: 0.5), blurRadius: 8),
                ],
              ),
              child: Text(
                'Today',
                style: TextStyle(
                  color:      Colors.white,
                  fontSize:   13 * s,
                  fontWeight: FontWeight.w800,
                  height:     1.15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Big Claim pill: claimable → gradient + soft pulse + red dot; claimed →
/// green check "Claimed"; not ready (session too short) → dimmed, disabled.
class _ClaimButton extends StatefulWidget {
  const _ClaimButton({required this.state, required this.busy, this.onTap});

  final DrTodayState  state;
  final bool          busy;
  final VoidCallback? onTap;

  @override
  State<_ClaimButton> createState() => _ClaimButtonState();
}

class _ClaimButtonState extends State<_ClaimButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _ClaimButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final pulse = widget.state == DrTodayState.claimable && !widget.busy;
    if (pulse && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!pulse && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s         = DrScale.of(context);
    final claimable = widget.state == DrTodayState.claimable;
    final claimed   = widget.state == DrTodayState.claimed;

    final Widget label;
    if (widget.busy) {
      label = SizedBox(
        width: 18 * s, height: 18 * s,
        child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      );
    } else {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(claimed ? Icons.check_circle_rounded : Icons.card_giftcard_rounded,
              color: Colors.white, size: 18 * s),
          SizedBox(width: 6 * s),
          Text(
            claimed ? 'Claimed' : 'Claim',
            style: TextStyle(
              color:      Colors.white,
              fontSize:   16 * s,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      );
    }

    final pill = Container(
      width:   90 * s,
      height:  42 * s,
      padding: EdgeInsets.symmetric(horizontal: 8 * s),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22 * s),
        gradient: claimed
            ? const LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF15803D)])
            : const LinearGradient(colors: [DrColors.violet, DrColors.magenta, DrColors.pink]),
        border: Border.all(
          color: claimable ? const Color(0xFFFFD27A) : const Color(0x66FFFFFF),
          width: claimable ? 1.6 : 1,
        ),
        boxShadow: claimable
            ? [BoxShadow(color: DrColors.gold.withValues(alpha: 0.45), blurRadius: 12)]
            : null,
      ),
      child: FittedBox(fit: BoxFit.scaleDown, child: label),
    );

    return GestureDetector(
      onTap: (claimable && !widget.busy) ? widget.onTap : null,
      child: Opacity(
        opacity: widget.state == DrTodayState.notReady ? 0.55 : 1,
        child: ScaleTransition(
          scale: Tween(begin: 1.0, end: 1.05)
              .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              pill,
              if (claimable)
                Positioned(
                  top: -3 * s, right: -1 * s,
                  child: Container(
                    width: 12 * s, height: 12 * s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFF2D55),
                      border: Border.all(color: Colors.white, width: 1.4),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Day row ─────────────────────────────────────────────────────────────────

enum DrDayState { locked, claimable, claimed, missed }

class DrDayRow extends StatelessWidget {
  const DrDayRow({
    super.key,
    required this.height,
    required this.dayName,
    required this.shortName,
    required this.diamonds,
    required this.state,
    required this.busy,
    this.onClaim,
  });

  final double        height;
  final String        dayName;
  final String        shortName;
  final int           diamonds;
  final DrDayState    state;
  final bool          busy;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final s       = DrScale.of(context);
    final dim     = state == DrDayState.claimed || state == DrDayState.missed;
    final tile    = (44 * s).clamp(0.0, height - 12).toDouble();
    final button  = (40 * s).clamp(0.0, height - 12).toDouble();

    final Widget action;
    switch (state) {
      case DrDayState.claimed:
        action = _RoundButton(
          size: button,
          child: Icon(Icons.check_rounded, color: DrColors.green, size: button * 0.55),
        );
      case DrDayState.missed:
        action = _RoundButton(
          size: button,
          child: Icon(Icons.remove_circle_outline_rounded,
              color: Colors.white.withValues(alpha: 0.35), size: button * 0.5),
        );
      case DrDayState.claimable:
        // A past qualified day that wasn't collected yet (same claim logic).
        action = GestureDetector(
          onTap: busy ? null : onClaim,
          child: _RoundButton(
            size: button,
            gradient: const [DrColors.violet, DrColors.pink],
            child: busy
                ? SizedBox(
                    width: button * 0.45, height: button * 0.45,
                    child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Icon(Icons.card_giftcard_rounded, color: Colors.white, size: button * 0.5),
          ),
        );
      case DrDayState.locked:
        action = _RoundButton(
          size: button,
          child: Icon(Icons.lock_outline_rounded,
              color: Colors.white.withValues(alpha: 0.75), size: button * 0.52),
        );
    }

    return SizedBox(
      height: height,
      child: DrGlass(
        radius:    18,
        glowAlpha: 0.10,
        padding:   EdgeInsets.fromLTRB(12 * s, 0, 10 * s, 0),
        child: Opacity(
          opacity: dim ? 0.6 : 1,
          child: Row(
            children: [
              DrCalendarTile(size: tile, label: shortName, dimmed: dim),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  mainAxisAlignment:  MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color:      Colors.white,
                        fontSize:   18 * s,
                        fontWeight: FontWeight.w800,
                        height:     1.15,
                      ),
                    ),
                    SizedBox(height: 1 * s),
                    Text(
                      'Login & get reward',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color:    DrColors.soft,
                        fontSize: 13 * s,
                        height:   1.15,
                      ),
                    ),
                  ],
                ),
              ),
              DiamondAmount(
                value: drFmt(diamonds),
                size:  20 * s,
                gap:   6 * s,
                textStyle: TextStyle(
                  color:      Colors.white,
                  fontSize:   17 * s,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(width: 14 * s),
              action,
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.size, required this.child, this.gradient});

  final double       size;
  final Widget       child;
  final List<Color>? gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gradient == null ? const Color(0x661A0B3A) : null,
        gradient: gradient == null ? null : LinearGradient(colors: gradient!),
        border: Border.all(color: const Color(0x337C5BD6)),
      ),
      child: child,
    );
  }
}

// ── Tip card ────────────────────────────────────────────────────────────────

class DrTipCard extends StatelessWidget {
  const DrTipCard({super.key, required this.height});

  /// From [heightFor] (min 72 dp × scale).
  final double height;

  static const chestAsset = 'assets/images/reward_chest.png';

  // Layout values (× scale) shared by build() and heightFor().
  static const _padL = 12.0, _padV = 6.0;
  static const _bulb = 26.0, _bulbGap = 8.0;
  static const _font = 12.0, _lineH = 1.3;
  /// Chest image: [_chest] square, hanging [_chestOut] past the card's
  /// right edge (into the 12 dp screen side padding, never off-screen).
  /// The text keeps [_textInsetR] clear on the right, so the chest never
  /// covers it.
  static const _chest = 66.0, _chestOut = 10.0, _textInsetR = 58.0;

  static TextSpan _span(double s, {bool forMeasure = false}) {
    final body = TextStyle(
      color:    Colors.white.withValues(alpha: 0.92),
      fontSize: _font * s,
      height:   _lineH,
    );
    return TextSpan(
      style: body,
      children: [
        const TextSpan(text: 'Go live on video for '),
        TextSpan(
          text: '40+',
          style: TextStyle(
            color:      DrColors.gold,
            fontWeight: FontWeight.w900,
            fontSize:   14 * s,
          ),
        ),
        const TextSpan(
            text: ' continuous minutes in one session to qualify. '
                'Tap Collect to claim your daily '),
        forMeasure
            // Same width as the inline diamond (≈ 15.5 dp).
            ? const TextSpan(text: '\u2003\u2002')
            : WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: DiamondIcon(size: 12 * s),
              ),
        const TextSpan(
            text: ' diamonds. Uncollected rewards expire at the end of the week.'),
      ],
    );
  }

  /// Exact card height for a card of [width]: the measured text (real
  /// font, text scale) + padding, at least 72 dp × scale.
  static double heightFor(BuildContext context, double width, double s) {
    final textW = width - 2.2 - (_padL + _bulb + _bulbGap + _textInsetR) * s;
    final tp = TextPainter(
      text:          _span(s, forMeasure: true),
      textDirection: TextDirection.ltr,
      textScaler:    MediaQuery.textScalerOf(context),
    )..layout(maxWidth: textW);
    final h = tp.height + 2 * _padV * s + 2.2;
    tp.dispose();
    return h < 72 * s ? 72 * s : h;
  }

  @override
  Widget build(BuildContext context) {
    final s = DrScale.of(context);
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DrGlass(
              radius:    20,
              glowAlpha: 0.2,
              padding:   EdgeInsets.fromLTRB(
                  _padL * s, _padV * s, _textInsetR * s, _padV * s),
              child: Row(
                children: [
                  Icon(Icons.lightbulb_rounded,
                      color: const Color(0xFFFFD54A), size: _bulb * s,
                      shadows: const [Shadow(color: Color(0xAAFFC107), blurRadius: 12)]),
                  SizedBox(width: _bulbGap * s),
                  Expanded(child: Text.rich(_span(s))),
                ],
              ),
            ),
          ),
          // Floating 3D chest on the right, slightly over the card edge,
          // with a soft purple/gold glow. Hidden if the file is missing.
          Positioned(
            right: -_chestOut * s,
            top:   (height - _chest * s) / 2 - 3 * s, // lifted a touch
            width:  _chest * s,
            height: _chest * s,
            child: IgnorePointer(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width:  _chest * s * 0.62,
                    height: _chest * s * 0.62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color:        DrColors.purple.withValues(alpha: 0.55),
                          blurRadius:   20 * s,
                          spreadRadius: 2 * s,
                        ),
                        BoxShadow(
                          color:      DrColors.gold.withValues(alpha: 0.28),
                          blurRadius: 12 * s,
                        ),
                      ],
                    ),
                  ),
                  Image.asset(
                    chestAsset,
                    width:           _chest * s,
                    height:          _chest * s,
                    fit:             BoxFit.contain,
                    filterQuality:   FilterQuality.medium,
                    gaplessPlayback: true,
                    cacheWidth:      256,
                    errorBuilder:    (_, __, ___) => const SizedBox.shrink(),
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

// ── Skeleton (same heights) ─────────────────────────────────────────────────

/// Empty glass block with the given height (loading state).
class DrSkeletonCard extends StatelessWidget {
  const DrSkeletonCard({super.key, required this.height, this.radius = 18});

  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: DrGlass(radius: radius, glowAlpha: 0.06, child: const SizedBox.expand()),
      );
}


import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_svga/flutter_svga.dart';

import '../../../core/widgets/framed_avatar.dart';
import '../api/frame_api.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _api = FrameApi();

  List<FrameModel> _shop      = [];
  List<FrameModel> _inventory = [];
  bool _loadingShop      = true;
  bool _loadingInventory = true;
  int? _applyingId;
  int? _buyingId;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadShop();
    _loadInventory();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadShop() async {
    setState(() => _loadingShop = true);
    try {
      final data = await _api.getShop();
      if (mounted) setState(() { _shop = data; _loadingShop = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingShop = false);
    }
  }

  Future<void> _loadInventory() async {
    setState(() => _loadingInventory = true);
    try {
      final data = await _api.getInventory();
      if (mounted) setState(() { _inventory = data; _loadingInventory = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingInventory = false);
    }
  }

  Future<void> _onBuyTap(FrameModel frame) async {
    // পুরনো স্থায়ী ফ্রেম (plan নেই) → সরাসরি কেনা
    if (!frame.hasPlans) {
      _buy(frame, null);
      return;
    }
    final plan = await _pickPlan(frame);
    if (plan != null) _buy(frame, plan);
  }

  Future<FramePlan?> _pickPlan(FrameModel frame) {
    final renewing = frame.owned && !frame.isPermanent;
    return showModalBottomSheet<FramePlan>(
      context: context,
      backgroundColor: const Color(0xFF1A0A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(renewing ? 'Renew ${frame.name}' : frame.name,
                  style: const TextStyle(color: Colors.white,
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                renewing
                    ? 'New time is added on top of your remaining time.'
                    : 'Choose how long you want this frame.',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 12),
              for (final p in frame.plans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => Navigator.pop(ctx, p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2D1B4E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Text(p.label,
                              style: const TextStyle(color: Colors.white,
                                  fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text('🪙 ${p.price}',
                              style: const TextStyle(
                                  color: Color(0xFFFFD700),
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _buy(FrameModel frame, FramePlan? plan) async {
    if (_buyingId != null) return; // ডাবল-ট্যাপ গার্ড
    setState(() => _buyingId = frame.id);
    try {
      await _api.buy(frame.id, durationDays: plan?.durationDays);
      if (mounted) {
        _showSnack(
            plan == null
                ? '${frame.name} purchased!'
                : '${frame.name} · ${plan.label} purchased!',
            success: true);
        _loadShop();
        _loadInventory();
      }
    } catch (e) {
      if (mounted) {
        _showSnack(_errMsg(e, 'Purchase failed'));
        _loadShop();
      }
    } finally {
      if (mounted) setState(() => _buyingId = null);
    }
  }

  /// ApiClient এরর বানায় 'message|code:xxx' ফরম্যাটে
  String _errMsg(Object e, String fallback) {
    final raw = (e is DioException ? e.error : e)?.toString() ?? '';
    final code = RegExp(r'code:(\w+)').firstMatch(raw)?.group(1);
    switch (code) {
      case 'insufficient_coins':   return 'Insufficient coins';
      case 'frame_expired':        return 'This frame has expired. Please buy it again.';
      case 'already_owned':        return 'You already own this frame';
      case 'max_duration_reached': return 'You cannot add more time than the maximum limit';
      case 'busy':                 return 'Please wait a moment…';
      case 'not_for_sale':         return 'This frame is not for sale';
      case 'duration_required':
      case 'invalid_plan':         return 'Please choose a valid duration';
    }
    final msg = raw.split('|code:').first.trim();
    return msg.isNotEmpty && msg.length < 120 ? msg : fallback;
  }

  Future<void> _apply(FrameModel? frame) async {
    setState(() => _applyingId = frame?.id ?? -1);
    try {
      await _api.apply(frame?.id);
      if (mounted) {
        _showSnack(frame == null ? 'Frame removed' : '${frame.name} applied!',
            success: true);
        _loadInventory();
      }
    } catch (e) {
      if (mounted) {
        _showSnack(_errMsg(e, 'Failed to apply frame'));
        _loadInventory(); // মেয়াদ শেষ হলে তালিকা থেকে সরে যাবে
      }
    } finally {
      if (mounted) setState(() => _applyingId = null);
    }
  }

  void _showSnack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: success
          ? const Color(0xFF27AE60) : const Color(0xFFE74C3C),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A0A2E),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Shop', style: TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabs,
          labelColor: const Color(0xFFFFD700),
          unselectedLabelColor: Colors.white54,
          indicatorColor: const Color(0xFFFFD700),
          tabs: const [
            Tab(text: 'Inventory'),
            Tab(text: 'Shop'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildInventory(),
          _buildShop(),
        ],
      ),
    );
  }

  // ── Inventory tab ────────────────────────────────────────────────────────────

  Widget _buildInventory() {
    if (_loadingInventory) {
      return const Center(child: CircularProgressIndicator(
          color: Color(0xFFFFD700)));
    }

    if (_inventory.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🖼️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            const Text('No frames yet',
                style: TextStyle(color: Colors.white54, fontSize: 16)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => _tabs.animateTo(1),
              child: const Text('Browse Shop',
                  style: TextStyle(color: Color(0xFFFFD700))),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInventory,
      color: const Color(0xFFFFD700),
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount:    2,
          mainAxisSpacing:   12,
          crossAxisSpacing:  12,
          childAspectRatio:  0.78,
        ),
        itemCount: _inventory.length,
        itemBuilder: (_, i) => _FrameCard(
          frame:        _inventory[i],
          isInventory:  true,
          isApplying:   _applyingId == _inventory[i].id,
          onApply:      () => _apply(_inventory[i].isApplied ? null : _inventory[i]),
        ),
      ),
    );
  }

  // ── Shop tab ─────────────────────────────────────────────────────────────────

  Widget _buildShop() {
    if (_loadingShop) {
      return const Center(child: CircularProgressIndicator(
          color: Color(0xFFFFD700)));
    }

    if (_shop.isEmpty) {
      return const Center(
        child: Text('No frames available',
            style: TextStyle(color: Colors.white54, fontSize: 16)),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadShop,
      color: const Color(0xFFFFD700),
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount:    2,
          mainAxisSpacing:   12,
          crossAxisSpacing:  12,
          childAspectRatio:  0.78,
        ),
        itemCount: _shop.length,
        itemBuilder: (_, i) => _FrameCard(
          frame:       _shop[i],
          isInventory: false,
          isBuying:    _buyingId == _shop[i].id,
          onBuy:       () => _onBuyTap(_shop[i]),
        ),
      ),
    );
  }
}

// ── Frame Card ────────────────────────────────────────────────────────────────

class _FrameCard extends StatefulWidget {
  final FrameModel  frame;
  final bool        isInventory;
  final bool        isApplying;
  final bool        isBuying;
  final VoidCallback? onApply;
  final VoidCallback? onBuy;

  const _FrameCard({
    required this.frame,
    required this.isInventory,
    this.isApplying  = false,
    this.isBuying    = false,
    this.onApply,
    this.onBuy,
  });

  @override
  State<_FrameCard> createState() => _FrameCardState();
}

class _FrameCardState extends State<_FrameCard>
    with SingleTickerProviderStateMixin {
  SVGAAnimationController? _ctrl;
  bool _svgaLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadSvga();
  }

  Future<void> _loadSvga() async {
    if (widget.frame.svgaUrl.isEmpty) return;
    _ctrl = SVGAAnimationController(vsync: this);
    try {
      final item = await SVGAParser.shared.decodeFromURL(widget.frame.svgaUrl);
      if (!mounted) return;
      _ctrl!.videoItem = item;
      _ctrl!.repeat();
      if (mounted) setState(() => _svgaLoaded = true);
    } catch (_) {}
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  String? _leftText(FrameModel f) {
    if (f.isPermanent || f.timeLeft == null) return null;
    final d = f.timeLeft!;
    if (d.inDays >= 1)  return '⏳ ${d.inDays}d ${d.inHours % 24}h left';
    if (d.inHours >= 1) return '⏳ ${d.inHours}h ${d.inMinutes % 60}m left';
    return '⏳ ${d.inMinutes}m left';
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A0A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: frame.isApplied
              ? const Color(0xFFFFD700)
              : Colors.white12,
          width: frame.isApplied ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          // ── Preview ──────────────────────────────────────────────────────
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFF0A0618),
                borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
              ),
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Avatar placeholder
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: const Color(0xFF2D1B4E),
                      child: const Icon(Icons.person,
                          color: Colors.white38, size: 32),
                    ),
                    // SVGA frame preview
                    if (_svgaLoaded && _ctrl != null)
                      SizedBox(
                        width:  100,
                        height: 100,
                        child: SVGAImage(_ctrl!),
                      )
                    else if (frame.thumbnailUrl != null)
                      SizedBox(
                        width:  100,
                        height: 100,
                        child: CachedNetworkImage(
                          imageUrl: frame.thumbnailUrl!,
                          fit: BoxFit.contain,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ── Info + Action ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Text(
                  frame.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (_leftText(frame) != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    _leftText(frame)!,
                    style: TextStyle(
                      color: (frame.timeLeft?.inHours ?? 99) < 24
                          ? const Color(0xFFE67E22)
                          : Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 6),

                if (widget.isInventory)
                  // Apply / Remove button
                  SizedBox(
                    width: double.infinity,
                    height: 32,
                    child: ElevatedButton(
                      onPressed: widget.isApplying ? null : widget.onApply,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: frame.isApplied
                            ? const Color(0xFF2D1B4E)
                            : const Color(0xFF9B59B6),
                        foregroundColor: frame.isApplied
                            ? const Color(0xFFFFD700)
                            : Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        padding: EdgeInsets.zero,
                      ),
                      child: widget.isApplying
                          ? const SizedBox(width: 14, height: 14,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text(frame.isApplied ? 'Remove' : 'Wear',
                              style: const TextStyle(fontSize: 12,
                                  fontWeight: FontWeight.bold)),
                    ),
                  )

                else
                  // Buy button / owned badge
                  (frame.owned && !(frame.hasPlans && !frame.isPermanent))
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A3A2A),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF27AE60)),
                      ),
                      child: const Text('✓ Owned',
                          style: TextStyle(
                              color: Color(0xFF27AE60), fontSize: 12,
                              fontWeight: FontWeight.bold)),
                    )
                  : SizedBox(
                      width: double.infinity,
                      height: 32,
                      child: ElevatedButton(
                        onPressed: widget.isBuying ? null : widget.onBuy,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD700),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          padding: EdgeInsets.zero,
                        ),
                        child: widget.isBuying
                            ? const SizedBox(width: 14, height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.black))
                            : Text(
                                frame.owned
                                    ? 'Renew'
                                    : frame.hasPlans
                                        ? 'From 🪙 ${frame.minPlanPrice}'
                                        : frame.price == 0
                                            ? 'Free'
                                            : '🪙 ${frame.price}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

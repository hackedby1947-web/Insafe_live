// import 'package:flutter/material.dart';
// import 'package:flutter_svga/flutter_svga.dart';
// import 'package:go_router/go_router.dart';
//
// import '../../../core/api/api_client.dart';
// import '../../../core/di/injection.dart';
//
// // ── Palette (kept consistent with the rest of the app) ─────────────────────
// const _kBg       = Color(0xFF0F0A1A);
// const _kCard     = Color(0xFF17102B);
// const _kCardEdge = Color(0xFF2B1F45);
// const _kGold     = Color(0xFFF59E0B);
// const _kPurple   = Color(0xFF7C3AED);
// const _kGreen    = Color(0xFF27AE60);
//
// class LevelScreen extends StatefulWidget {
//   const LevelScreen({super.key});
//
//   @override
//   State<LevelScreen> createState() => _LevelScreenState();
// }
//
// class _LevelScreenState extends State<LevelScreen> {
//   final _client = getIt<ApiClient>();
//   Map<String, dynamic>? _data;
//   bool _loading = true;
//
//   @override
//   void initState() {
//     super.initState();
//     _load();
//   }
//
//   Future<void> _load() async {
//     try {
//       final data = await _client.get('/level/info');
//       if (mounted) setState(() { _data = Map<String, dynamic>.from(data); _loading = false; });
//     } catch (_) {
//       if (mounted) setState(() => _loading = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: _kBg,
//       body: SafeArea(
//         child: Column(
//           children: [
//             _Header(onGuideTap: () => _showGuideSheet(context)),
//             Expanded(
//               child: _loading
//                   ? const Center(child: CircularProgressIndicator(color: _kGold))
//                   : _data == null
//                       ? const Center(
//                           child: Text('Failed to load',
//                               style: TextStyle(color: Colors.white54)))
//                       : RefreshIndicator(
//                           onRefresh: _load,
//                           color: _kGold,
//                           backgroundColor: _kCard,
//                           child: SingleChildScrollView(
//                             physics: const AlwaysScrollableScrollPhysics(),
//                             padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 _HeroLevelCard(data: _data!),
//                                 const SizedBox(height: 20),
//                                 const _LevelBenefitsSection(),
//                                 const SizedBox(height: 16),
//                                 const _ProgressQuestCard(),
//                                 const SizedBox(height: 24),
//                                 _AllLevelsSection(data: _data!),
//                               ],
//                             ),
//                           ),
//                         ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   void _showGuideSheet(BuildContext context) {
//     final milestones =
//         (_data?['milestones'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     showModalBottomSheet(
//       context: context,
//       useRootNavigator: true,
//       isScrollControlled: true,
//       backgroundColor: _kCard,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (_) => SafeArea(
//         child: Padding(
//           padding: const EdgeInsets.all(20),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text('Level Guide',
//                   style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold)),
//               const SizedBox(height: 4),
//               const Text(
//                 'Send coins to earn EXP and climb through the tiers below.',
//                 style: TextStyle(color: Colors.white54, fontSize: 12),
//               ),
//               const SizedBox(height: 16),
//               for (final m in milestones)
//                 Padding(
//                   padding: const EdgeInsets.symmetric(vertical: 6),
//                   child: Row(
//                     children: [
//                       Text(m['emoji'] as String? ?? '🌱',
//                           style: const TextStyle(fontSize: 18)),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Text(m['label'] as String? ?? '',
//                             style: const TextStyle(
//                                 color: Colors.white, fontSize: 13)),
//                       ),
//                       Text(
//                         (m['max_level'] as int? ?? 0) > 0
//                             ? 'Lv.${m['min_level']}–${m['max_level']}'
//                             : 'Lv.${m['min_level']}+',
//                         style: const TextStyle(
//                             color: Colors.white38, fontSize: 12),
//                       ),
//                     ],
//                   ),
//                 ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Header ───────────────────────────────────────────────────────────────────
//
// class _Header extends StatelessWidget {
//   final VoidCallback onGuideTap;
//   const _Header({required this.onGuideTap});
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
//       child: Row(
//         children: [
//           _RoundIconButton(
//             icon: Icons.arrow_back_ios_new_rounded,
//             onTap: () => context.pop(),
//           ),
//           Expanded(
//             child: Column(
//               children: [
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: const [
//                     Icon(Icons.emoji_events_rounded, color: _kGold, size: 18),
//                     SizedBox(width: 6),
//                     Text('My Level',
//                         style: TextStyle(
//                             color: Colors.white,
//                             fontSize: 18,
//                             fontWeight: FontWeight.bold)),
//                   ],
//                 ),
//                 const SizedBox(height: 2),
//                 const Text('Grow More • Unlock More',
//                     style: TextStyle(color: Colors.white54, fontSize: 11)),
//               ],
//             ),
//           ),
//           GestureDetector(
//             onTap: onGuideTap,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 borderRadius: BorderRadius.circular(20),
//               ),
//               child: const Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Icon(Icons.help_outline_rounded, color: Colors.black87, size: 15),
//                   SizedBox(width: 5),
//                   Text('Level Guide',
//                       style: TextStyle(
//                           color: Colors.black87,
//                           fontSize: 12,
//                           fontWeight: FontWeight.w700)),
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
// class _RoundIconButton extends StatelessWidget {
//   final IconData icon;
//   final VoidCallback onTap;
//   const _RoundIconButton({required this.icon, required this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         width: 38, height: 38,
//         decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
//         child: Icon(icon, color: Colors.black87, size: 16),
//       ),
//     );
//   }
// }
//
// // ── Hero level card ──────────────────────────────────────────────────────────
//
// class _HeroLevelCard extends StatelessWidget {
//   final Map<String, dynamic> data;
//   const _HeroLevelCard({required this.data});
//
//   @override
//   Widget build(BuildContext context) {
//     final level      = data['current_level'] as int? ?? 1;
//     final nextLevel  = data['next_level']    as int? ?? level + 1;
//     final milestones = (data['milestones'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//
//     final currentIdx = milestones.indexWhere((m) => (m['current'] as bool? ?? false));
//     final Map<String, dynamic> tier = currentIdx >= 0
//         ? milestones[currentIdx]
//         : (milestones.isNotEmpty ? milestones.first : <String, dynamic>{});
//     final nextTier = (currentIdx >= 0 && currentIdx + 1 < milestones.length)
//         ? milestones[currentIdx + 1]
//         : null;
//
//     final color = Color(int.parse(
//         (tier['color'] as String? ?? '#27AE60').replaceFirst('#', '0xFF')));
//     final label = tier['label'] as String? ?? 'New Star';
//     final emoji = tier['emoji'] as String? ?? '🌱';
//
//     final progress    = (data['progress'] as num?)?.toDouble() ?? 0.0;
//     final coinsInto   = data['coins_into_level'] as int? ?? 0;
//     final coinsFor    = data['coins_for_level']  as int? ?? 1;
//     final maxLevel    = data['max_level']         as int? ?? 178;
//     final isMax       = level >= maxLevel;
//     final quote       = data['motivation_quote'] as String? ??
//         'Keep going! Every live moment makes you stronger.';
//
//     return Container(
//       padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [color.withOpacity(0.22), _kCard],
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//         ),
//         borderRadius: BorderRadius.circular(26),
//         border: Border.all(color: color.withOpacity(0.45), width: 1.4),
//         boxShadow: [
//           BoxShadow(color: color.withOpacity(0.18), blurRadius: 30, spreadRadius: -6),
//         ],
//       ),
//       child: Column(
//         children: [
//           // Row(
//           //   crossAxisAlignment: CrossAxisAlignment.center,
//           //   children: [
//           //     Expanded(
//           //       child: Column(
//           //         crossAxisAlignment: CrossAxisAlignment.start,
//           //         children: [
//           //           const Text('Current Level',
//           //               style: TextStyle(color: Colors.white54, fontSize: 11)),
//           //           const SizedBox(height: 4),
//           //           Text('Level $level',
//           //               style: const TextStyle(
//           //                   color: Colors.white,
//           //                   fontSize: 24,
//           //                   fontWeight: FontWeight.w800)),
//           //           const SizedBox(height: 8),
//           //           _TierPill(label: label, color: color, emoji: emoji, filled: true),
//           //         ],
//           //       ),
//           //     ),
//           //     _LevelBadge(
//           //       emoji: emoji,
//           //       color: color,
//           //       svgaUrl: tier['frame_svga'] as String?,
//           //       level: level,
//           //       size: 92,
//           //     ),
//           //     Expanded(
//           //       child: Column(
//           //         crossAxisAlignment: CrossAxisAlignment.end,
//           //         children: [
//           //           const Text('Next Level',
//           //               style: TextStyle(color: Colors.white54, fontSize: 11)),
//           //           const SizedBox(height: 4),
//           //           Row(
//           //             mainAxisSize: MainAxisSize.min,
//           //             children: [
//           //               Text(isMax ? 'MAX' : 'Level $nextLevel',
//           //                   style: const TextStyle(
//           //                       color: Colors.white,
//           //                       fontSize: 20,
//           //                       fontWeight: FontWeight.w800)),
//           //               if (!isMax)
//           //                 const Icon(Icons.chevron_right_rounded,
//           //                     color: Colors.white54, size: 20),
//           //             ],
//           //           ),
//           //           const SizedBox(height: 8),
//           //           if (nextTier != null)
//           //             _TierPill(
//           //               label: nextTier['label'] as String? ?? '',
//           //               color: Color(int.parse((nextTier['color'] as String? ??
//           //                       '#3498DB')
//           //                   .replaceFirst('#', '0xFF'))),
//           //               emoji: nextTier['emoji'] as String? ?? '⭐',
//           //               filled: false,
//           //             ),
//           //         ],
//           //       ),
//           //     ),
//           //   ],
//           // ),
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               // ───────── Current Level ─────────
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       'Current Level',
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: TextStyle(
//                         color: Colors.white54,
//                         fontSize: 11,
//                       ),
//                     ),
//
//                     const SizedBox(height: 4),
//
//                     Text(
//                       'Level $level',
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 24,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//
//                     const SizedBox(height: 8),
//
//                     // আগের design একই
//                     _TierPill(
//                       label: label,
//                       color: color,
//                       emoji: emoji,
//                       filled: true,
//                     ),
//                   ],
//                 ),
//               ),
//
//               // ছোট gap
//               const SizedBox(width: 4),
//
//               // ───────── Center Badge ─────────
//               SizedBox(
//                 width: 92,
//                 child: _LevelBadge(
//                   emoji: emoji,
//                   color: color,
//                   svgaUrl: tier['frame_svga'] as String?,
//                   level: level,
//                   size: 92,
//                 ),
//               ),
//
//               const SizedBox(width: 4),
//
//               // ───────── Next Level ─────────
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.end,
//                   children: [
//                     const Text(
//                       'Next Level',
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: TextStyle(
//                         color: Colors.white54,
//                         fontSize: 11,
//                       ),
//                     ),
//
//                     const SizedBox(height: 4),
//
//                     // এখানে Row-এর বদলে Flexible text
//                     Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Flexible(
//                           child: Text(
//                             isMax ? 'MAX' : 'Level $nextLevel',
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                             textAlign: TextAlign.right,
//                             style: const TextStyle(
//                               color: Colors.white,
//                               fontSize: 20,
//                               fontWeight: FontWeight.w800,
//                             ),
//                           ),
//                         ),
//
//                         if (!isMax) ...[
//                           const SizedBox(width: 1),
//                           const Icon(
//                             Icons.chevron_right_rounded,
//                             color: Colors.white54,
//                             size: 18,
//                           ),
//                         ],
//                       ],
//                     ),
//
//                     const SizedBox(height: 8),
//
//                     if (nextTier != null)
//                       _TierPill(
//                         label: nextTier['label'] as String? ?? '',
//                         color: Color(
//                           int.parse(
//                             (nextTier['color'] as String? ?? '#3498DB')
//                                 .replaceFirst('#', '0xFF'),
//                           ),
//                         ),
//                         emoji: nextTier['emoji'] as String? ?? '⭐',
//                         filled: false,
//                       ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 24),
//
//           // ── EXP bar ──────────────────────────────────────────────────────
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 isMax ? '${_fmt(coinsInto)} EXP' : '${_fmt(coinsInto)} / ${_fmt(coinsFor)} EXP',
//                 style: const TextStyle(color: Colors.white70, fontSize: 12),
//               ),
//               Text(
//                 isMax ? 'MAX LEVEL' : '${_fmt((coinsFor - coinsInto).clamp(0, 1 << 31))} EXP to next level',
//                 style: const TextStyle(color: Colors.white38, fontSize: 11),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           Row(
//             children: [
//               Expanded(
//                 child: ClipRRect(
//                   borderRadius: BorderRadius.circular(8),
//                   child: LinearProgressIndicator(
//                     value: progress,
//                     minHeight: 10,
//                     backgroundColor: Colors.white10,
//                     valueColor: AlwaysStoppedAnimation<Color>(
//                         isMax ? const Color(0xFFEF4444) : _kGreen),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Text('${(progress * 100).clamp(0, 100).toStringAsFixed(0)}%',
//                   style: const TextStyle(
//                       color: Colors.white70,
//                       fontSize: 12,
//                       fontWeight: FontWeight.w600)),
//             ],
//           ),
//           const SizedBox(height: 16),
//
//           // ── Quote pill ───────────────────────────────────────────────────
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
//             decoration: BoxDecoration(
//               color: Colors.white.withOpacity(0.05),
//               borderRadius: BorderRadius.circular(30),
//               border: Border.all(color: Colors.white12),
//             ),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 const Icon(Icons.emoji_events_rounded, color: _kGold, size: 14),
//                 const SizedBox(width: 8),
//                 Flexible(
//                   child: Text('"$quote"',
//                       textAlign: TextAlign.center,
//                       style: const TextStyle(
//                           color: Colors.white70,
//                           fontSize: 11.5,
//                           fontStyle: FontStyle.italic)),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   static String _fmt(num n) {
//     if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
//     if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
//     return n.toStringAsFixed(0);
//   }
// }
//
// class _TierPill extends StatelessWidget {
//   final String label;
//   final Color color;
//   final String emoji;
//   final bool filled;
//   const _TierPill({
//     required this.label, required this.color,
//     required this.emoji, required this.filled,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//       decoration: BoxDecoration(
//         color: filled ? color.withOpacity(0.22) : Colors.transparent,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: color.withOpacity(0.7)),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Text(emoji, style: const TextStyle(fontSize: 11)),
//           const SizedBox(width: 5),
//           Text(label,
//               style: TextStyle(
//                   color: color, fontSize: 11, fontWeight: FontWeight.w700)),
//         ],
//       ),
//     );
//   }
// }
//
// // ── Hexagon level badge (shared: hero card + list rows) ────────────────────
//
// class _LevelBadge extends StatefulWidget {
//   final String emoji;
//   final Color  color;
//   final String? svgaUrl;
//   final int    level;
//   final double size;
//   final bool   dim;
//   const _LevelBadge({
//     required this.emoji, required this.color, required this.level,
//     this.svgaUrl, this.size = 72, this.dim = false,
//   });
//
//   @override
//   State<_LevelBadge> createState() => _LevelBadgeState();
// }
//
// class _LevelBadgeState extends State<_LevelBadge> with SingleTickerProviderStateMixin {
//   SVGAAnimationController? _ctrl;
//
//   @override
//   void initState() {
//     super.initState();
//     final url = widget.svgaUrl;
//     if (url != null && url.isNotEmpty) _loadSvga(url);
//   }
//
//   Future<void> _loadSvga(String url) async {
//     final ctrl = SVGAAnimationController(vsync: this);
//     try {
//       final item = await SVGAParser.shared.decodeFromURL(url);
//       if (!mounted) { ctrl.dispose(); return; }
//       ctrl.videoItem = item;
//       ctrl.repeat();
//       if (mounted) setState(() => _ctrl = ctrl);
//     } catch (_) {
//       ctrl.dispose();
//     }
//   }
//
//   @override
//   void dispose() {
//     _ctrl?.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final s = widget.size;
//     final color = widget.dim ? Colors.white24 : widget.color;
//
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         SizedBox(
//           width: s * 1.3, height: s * 1.15,
//           child: Stack(
//             alignment: Alignment.center,
//             children: [
//               // ambient glow
//               if (!widget.dim)
//                 Container(
//                   width: s * 1.3, height: s * 1.3,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     gradient: RadialGradient(
//                       colors: [color.withOpacity(0.35), Colors.transparent],
//                     ),
//                   ),
//                 ),
//               // outer hex — gold rim
//               ClipPath(
//                 clipper: _HexagonClipper(),
//                 child: Container(
//                   width: s, height: s,
//                   color: widget.dim ? Colors.white12 : _kGold,
//                 ),
//               ),
//               // inner hex — tier color
//               ClipPath(
//                 clipper: _HexagonClipper(),
//                 child: Container(
//                   width: s - 7, height: s - 7,
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       colors: [color.withOpacity(widget.dim ? 0.5 : 1), color.withOpacity(0.55)],
//                       begin: Alignment.topLeft,
//                       end: Alignment.bottomRight,
//                     ),
//                   ),
//                   child: Center(
//                     child: Text(widget.emoji,
//                         style: TextStyle(fontSize: s * 0.38)),
//                   ),
//                 ),
//               ),
//               // animated svga frame overlay
//               if (_ctrl != null)
//                 Opacity(
//                   opacity: widget.dim ? 0.4 : 1,
//                   child: SizedBox(width: s * 1.25, height: s * 1.25, child: SVGAImage(_ctrl!)),
//                 ),
//             ],
//           ),
//         ),
//         Transform.translate(
//           offset: const Offset(0, -6),
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 colors: widget.dim
//                     ? const [Colors.white24, Colors.white12]
//                     : const [Color(0xFFFFE08A), _kGold],
//               ),
//               borderRadius: BorderRadius.circular(20),
//               border: Border.all(color: const Color(0xFF3A2A0A), width: 0.6),
//             ),
//             child: Text('Lv.${widget.level}',
//                 style: const TextStyle(
//                     color: Color(0xFF3A2A0A),
//                     fontSize: 10,
//                     fontWeight: FontWeight.w800)),
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// class _HexagonClipper extends CustomClipper<Path> {
//   @override
//   Path getClip(Size size) {
//     final w = size.width, h = size.height;
//     return Path()
//       ..moveTo(w * 0.5, 0)
//       ..lineTo(w, h * 0.25)
//       ..lineTo(w, h * 0.75)
//       ..lineTo(w * 0.5, h)
//       ..lineTo(0, h * 0.75)
//       ..lineTo(0, h * 0.25)
//       ..close();
//   }
//
//   @override
//   bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
// }
//
// // ── Level benefits (static info strip) ──────────────────────────────────────
//
// class _LevelBenefitsSection extends StatelessWidget {
//   const _LevelBenefitsSection();
//
//   static const _items = [
//     (icon: Icons.visibility_rounded,        label: 'More Exposure',       color: Color(0xFFE8547C)),
//     (icon: Icons.workspace_premium_rounded, label: 'Special Badge',       color: _kPurple),
//     (icon: Icons.card_giftcard_rounded,     label: 'Higher Gifts',        color: _kGold),
//     (icon: Icons.diamond_rounded,           label: 'Exclusive Features',  color: Color(0xFF3498DB)),
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: _kCard,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: _kCardEdge),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Row(
//                 children: const [
//                   Icon(Icons.star_rounded, color: _kGold, size: 18),
//                   SizedBox(width: 6),
//                   Text('Level Benefits',
//                       style: TextStyle(
//                           color: Colors.white,
//                           fontSize: 14,
//                           fontWeight: FontWeight.bold)),
//                 ],
//               ),
//               Row(
//                 children: const [
//                   Text('View All',
//                       style: TextStyle(color: Colors.white38, fontSize: 12)),
//                   Icon(Icons.chevron_right_rounded, color: Colors.white38, size: 16),
//                 ],
//               ),
//             ],
//           ),
//           const SizedBox(height: 16),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               for (final item in _items)
//                 Column(
//                   children: [
//                     Container(
//                       width: 48, height: 48,
//                       decoration: BoxDecoration(
//                         color: item.color.withOpacity(0.18),
//                         shape: BoxShape.circle,
//                       ),
//                       child: Icon(item.icon, color: item.color, size: 22),
//                     ),
//                     const SizedBox(height: 6),
//                     SizedBox(
//                       width: 68,
//                       child: Text(item.label,
//                           textAlign: TextAlign.center,
//                           style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
//                     ),
//                   ],
//                 ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ── Progress quest card (static promo card) ─────────────────────────────────
//
// class _ProgressQuestCard extends StatelessWidget {
//   const _ProgressQuestCard();
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           colors: [Color(0xFF3A1E63), Color(0xFF241242)],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: _kCardEdge),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 46, height: 46,
//             decoration: const BoxDecoration(
//               shape: BoxShape.circle,
//               gradient: LinearGradient(colors: [_kPurple, Color(0xFFEC4899)]),
//             ),
//             child: const Icon(Icons.track_changes_rounded, color: Colors.white, size: 22),
//           ),
//           const SizedBox(width: 14),
//           const Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text('My Progress Quest',
//                     style: TextStyle(
//                         color: Colors.white,
//                         fontSize: 13.5,
//                         fontWeight: FontWeight.bold)),
//                 SizedBox(height: 2),
//                 Text('Complete tasks to gain more EXP',
//                     style: TextStyle(color: Colors.white54, fontSize: 11)),
//               ],
//             ),
//           ),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
//             decoration: BoxDecoration(
//               color: _kPurple,
//               borderRadius: BorderRadius.circular(20),
//             ),
//             child: const Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Text('View Tasks',
//                     style: TextStyle(
//                         color: Colors.white,
//                         fontSize: 11.5,
//                         fontWeight: FontWeight.w700)),
//                 Icon(Icons.chevron_right_rounded, color: Colors.white, size: 15),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ── All levels list ──────────────────────────────────────────────────────────
//
// class _AllLevelsSection extends StatelessWidget {
//   final Map<String, dynamic> data;
//   const _AllLevelsSection({required this.data});
//
//   @override
//   Widget build(BuildContext context) {
//     final milestones = (data['milestones'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           children: const [
//             Icon(Icons.bar_chart_rounded, color: Colors.white70, size: 18),
//             SizedBox(width: 8),
//             Text('All Levels',
//                 style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold)),
//           ],
//         ),
//         const SizedBox(height: 2),
//         const Padding(
//           padding: EdgeInsets.only(left: 26),
//           child: Text('Unlock higher levels for more rewards',
//               style: TextStyle(color: Colors.white38, fontSize: 11.5)),
//         ),
//         const SizedBox(height: 14),
//         for (var i = 0; i < milestones.length; i++)
//           Padding(
//             padding: const EdgeInsets.only(bottom: 12),
//             child: _LevelRow(milestone: milestones[i], index: i),
//           ),
//       ],
//     );
//   }
// }
//
// class _LevelRow extends StatelessWidget {
//   final Map<String, dynamic> milestone;
//   final int index;
//   const _LevelRow({required this.milestone, required this.index});
//
//   @override
//   Widget build(BuildContext context) {
//     final m         = milestone;
//     final unlocked  = m['unlocked'] as bool? ?? false;
//     final current   = m['current']  as bool? ?? false;
//     final color     = Color(int.parse(
//         (m['color'] as String? ?? '#27AE60').replaceFirst('#', '0xFF')));
//     final emoji     = m['emoji']    as String? ?? '🌱';
//     final label     = m['label']    as String? ?? '';
//     final minLevel  = m['min_level'] as int? ?? 0;
//     final maxLevel  = m['max_level'] as int? ?? 0;
//     final rangeText = maxLevel > 0 ? 'Lv.$minLevel–$maxLevel' : 'Lv.$minLevel+';
//
//     // Tags: use real `perks` data from the API when present, otherwise fall
//     // back to a couple of honest, data-backed labels (no invented content).
//     final perks = (m['perks'] as List?)?.cast<String>();
//     final tags = perks ?? [
//       unlocked ? 'Unlocked' : 'Locked',
//       if ((m['frame_svga'] as String?)?.isNotEmpty == true) 'Animated Frame',
//     ];
//
//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: current
//             ? color.withOpacity(0.14)
//             : unlocked ? _kCard : const Color(0xFF120C22),
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(
//           color: current ? color : (unlocked ? _kCardEdge : Colors.white10),
//           width: current ? 1.6 : 1,
//         ),
//         boxShadow: current
//             ? [BoxShadow(color: color.withOpacity(0.25), blurRadius: 16, spreadRadius: -4)]
//             : null,
//       ),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _LevelBadge(
//             emoji: emoji,
//             color: color,
//             svgaUrl: m['frame_svga'] as String?,
//             level: minLevel,
//             size: 56,
//             dim: !unlocked,
//           ),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   children: [
//                     Text('Level ${index + 1}',
//                         style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 15,
//                             fontWeight: FontWeight.w800)),
//                     if (current) ...[
//                       const SizedBox(width: 8),
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                         decoration: BoxDecoration(
//                           color: color,
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                         child: const Text('Current',
//                             style: TextStyle(
//                                 color: Colors.white,
//                                 fontSize: 9.5,
//                                 fontWeight: FontWeight.w700)),
//                       ),
//                     ],
//                   ],
//                 ),
//                 const SizedBox(height: 2),
//                 Text(label,
//                     style: TextStyle(
//                         color: unlocked ? color : Colors.white38,
//                         fontSize: 12,
//                         fontWeight: FontWeight.w600)),
//                 const SizedBox(height: 8),
//                 Wrap(
//                   spacing: 6, runSpacing: 6,
//                   children: [
//                     for (final t in tags) _TagChip(text: t, unlocked: unlocked),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//           const SizedBox(width: 8),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.end,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Text(rangeText,
//                   style: const TextStyle(color: Colors.white38, fontSize: 11)),
//               const SizedBox(height: 24),
//               const Icon(Icons.chevron_right_rounded, color: Colors.white24, size: 18),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _TagChip extends StatelessWidget {
//   final String text;
//   final bool unlocked;
//   const _TagChip({required this.text, required this.unlocked});
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//       decoration: BoxDecoration(
//         color: Colors.white.withOpacity(0.05),
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Colors.white12),
//       ),
//       child: Text(text,
//           style: TextStyle(
//               color: unlocked ? Colors.white60 : Colors.white30,
//               fontSize: 9.5)),
//     );
//   }
// }
import 'package:dexo_live/core/widgets/banner_ad_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svga/flutter_svga.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/di/injection.dart';

// ── Palette (kept consistent with the rest of the app) ─────────────────────
const _kBg       = Color(0xFF0F0A1A);
const _kCard     = Color(0xFF17102B);
const _kCardEdge = Color(0xFF2B1F45);
const _kGold     = Color(0xFFF59E0B);
const _kPurple   = Color(0xFF7C3AED);
const _kGreen    = Color(0xFF27AE60);

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key});

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  final _client = getIt<ApiClient>();
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _client.get('/level/info');
      if (mounted) setState(() { _data = Map<String, dynamic>.from(data); _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onGuideTap: () => _showGuideSheet(context)),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: _kGold))
                  : _data == null
                  ? const Center(
                  child: Text('Failed to load',
                      style: TextStyle(color: Colors.white54)))
                  : RefreshIndicator(
                onRefresh: _load,
                color: _kGold,
                backgroundColor: _kCard,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeroLevelCard(data: _data!),
                      const SizedBox(height: 20),
                      const _LevelBenefitsSection(),
                      const SizedBox(height: 16),
                      const _ProgressQuestCard(),
                      const SizedBox(height: 24),
                      _AllLevelsSection(data: _data!),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: ColoredBox(
          color: Colors.black,
          child: SizedBox(
            height: 60,
            child: Center(child: BannerAdWidget()),
          ),
        ),
      ),

    );
  }

  void _showGuideSheet(BuildContext context) {
    final milestones =
        (_data?['milestones'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: _kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Level Guide',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                'Send coins to earn EXP and climb through the tiers below.',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 16),
              for (final m in milestones)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Text(m['emoji'] as String? ?? '🌱',
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(m['label'] as String? ?? '',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13)),
                      ),
                      Text(
                        (m['max_level'] as int? ?? 0) > 0
                            ? 'Lv.${m['min_level']}–${m['max_level']}'
                            : 'Lv.${m['min_level']}+',
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 12),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Header ───────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onGuideTap;
  const _Header({required this.onGuideTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          _RoundIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => context.pop(),
          ),
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.emoji_events_rounded, color: _kGold, size: 18),
                    SizedBox(width: 6),
                    Text('My Level',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 2),
                const Text('Grow More • Unlock More',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
          GestureDetector(
            onTap: onGuideTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.help_outline_rounded, color: Colors.black87, size: 15),
                  SizedBox(width: 5),
                  Text('Level Guide',
                      style: TextStyle(
                          color: Colors.black87,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38, height: 38,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.black87, size: 16),
      ),
    );
  }
}

// ── Hero level card ──────────────────────────────────────────────────────────

class _HeroLevelCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _HeroLevelCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final level      = data['current_level'] as int? ?? 1;
    final nextLevel  = data['next_level']    as int? ?? level + 1;
    final milestones = (data['milestones'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final currentIdx = milestones.indexWhere((m) => (m['current'] as bool? ?? false));
    final Map<String, dynamic> tier = currentIdx >= 0
        ? milestones[currentIdx]
        : (milestones.isNotEmpty ? milestones.first : <String, dynamic>{});
    final nextTier = (currentIdx >= 0 && currentIdx + 1 < milestones.length)
        ? milestones[currentIdx + 1]
        : null;

    final color = Color(int.parse(
        (tier['color'] as String? ?? '#27AE60').replaceFirst('#', '0xFF')));
    final label = tier['label'] as String? ?? 'New Star';
    final emoji = tier['emoji'] as String? ?? '🌱';

    final progress    = (data['progress'] as num?)?.toDouble() ?? 0.0;
    final coinsInto   = data['coins_into_level'] as int? ?? 0;
    final coinsFor    = data['coins_for_level']  as int? ?? 1;
    final maxLevel    = data['max_level']         as int? ?? 178;
    final isMax       = level >= maxLevel;
    final quote       = data['motivation_quote'] as String? ??
        'Keep going! Every live moment makes you stronger.';

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.22), _kCard],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: color.withOpacity(0.45), width: 1.4),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.18), blurRadius: 30, spreadRadius: -6),
        ],
      ),
      child: Column(
        children: [
          // Row(
          //   crossAxisAlignment: CrossAxisAlignment.center,
          //   children: [
          //     Expanded(
          //       child: Column(
          //         crossAxisAlignment: CrossAxisAlignment.start,
          //         children: [
          //           const Text('Current Level',
          //               style: TextStyle(color: Colors.white54, fontSize: 11)),
          //           const SizedBox(height: 4),
          //           Text('Level $level',
          //               style: const TextStyle(
          //                   color: Colors.white,
          //                   fontSize: 24,
          //                   fontWeight: FontWeight.w800)),
          //           const SizedBox(height: 8),
          //           _TierPill(label: label, color: color, emoji: emoji, filled: true),
          //         ],
          //       ),
          //     ),
          //     _LevelBadge(
          //       emoji: emoji,
          //       color: color,
          //       svgaUrl: tier['frame_svga'] as String?,
          //       level: level,
          //       size: 92,
          //     ),
          //     Expanded(
          //       child: Column(
          //         crossAxisAlignment: CrossAxisAlignment.end,
          //         children: [
          //           const Text('Next Level',
          //               style: TextStyle(color: Colors.white54, fontSize: 11)),
          //           const SizedBox(height: 4),
          //           Row(
          //             mainAxisSize: MainAxisSize.min,
          //             children: [
          //               Text(isMax ? 'MAX' : 'Level $nextLevel',
          //                   style: const TextStyle(
          //                       color: Colors.white,
          //                       fontSize: 20,
          //                       fontWeight: FontWeight.w800)),
          //               if (!isMax)
          //                 const Icon(Icons.chevron_right_rounded,
          //                     color: Colors.white54, size: 20),
          //             ],
          //           ),
          //           const SizedBox(height: 8),
          //           if (nextTier != null)
          //             _TierPill(
          //               label: nextTier['label'] as String? ?? '',
          //               color: Color(int.parse((nextTier['color'] as String? ??
          //                       '#3498DB')
          //                   .replaceFirst('#', '0xFF'))),
          //               emoji: nextTier['emoji'] as String? ?? '⭐',
          //               filled: false,
          //             ),
          //         ],
          //       ),
          //     ),
          //   ],
          // ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ───────── Current Level ─────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current Level',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Level $level',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // আগের design একই
                    _TierPill(
                      label: label,
                      color: color,
                      emoji: emoji,
                      filled: true,
                    ),
                  ],
                ),
              ),

              // ছোট gap
              const SizedBox(width: 4),

              // ───────── Center Badge ─────────
              SizedBox(
                width: 92,
                child: _LevelBadge(
                  emoji: emoji,
                  color: color,
                  svgaUrl: tier['frame_svga'] as String?,
                  level: level,
                  size: 92,
                ),
              ),

              const SizedBox(width: 4),

              // ───────── Next Level ─────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Next Level',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),

                    const SizedBox(height: 4),

                    // এখানে Row-এর বদলে Flexible text
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            isMax ? 'MAX' : 'Level $nextLevel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),

                        if (!isMax) ...[
                          const SizedBox(width: 1),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white54,
                            size: 18,
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 8),

                    if (nextTier != null)
                      _TierPill(
                        label: nextTier['label'] as String? ?? '',
                        color: Color(
                          int.parse(
                            (nextTier['color'] as String? ?? '#3498DB')
                                .replaceFirst('#', '0xFF'),
                          ),
                        ),
                        emoji: nextTier['emoji'] as String? ?? '⭐',
                        filled: false,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── EXP bar ──────────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isMax ? '${_fmt(coinsInto)} EXP' : '${_fmt(coinsInto)} / ${_fmt(coinsFor)} EXP',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                isMax ? 'MAX LEVEL' : '${_fmt((coinsFor - coinsInto).clamp(0, 1 << 31))} EXP to next level',
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation<Color>(
                        isMax ? const Color(0xFFEF4444) : _kGreen),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${(progress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),

          // ── Quote pill ───────────────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.emoji_events_rounded, color: _kGold, size: 14),
                const SizedBox(width: 8),
                Flexible(
                  child: Text('"$quote"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          fontStyle: FontStyle.italic)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _fmt(num n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toStringAsFixed(0);
  }
}

class _TierPill extends StatelessWidget {
  final String label;
  final Color color;
  final String emoji;
  final bool filled;
  const _TierPill({
    required this.label, required this.color,
    required this.emoji, required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? color.withOpacity(0.22) : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ── Hexagon level badge (shared: hero card + list rows) ────────────────────

class _LevelBadge extends StatefulWidget {
  final String emoji;
  final Color  color;
  final String? svgaUrl;
  final int    level;
  final double size;
  final bool   dim;
  const _LevelBadge({
    required this.emoji, required this.color, required this.level,
    this.svgaUrl, this.size = 72, this.dim = false,
  });

  @override
  State<_LevelBadge> createState() => _LevelBadgeState();
}

class _LevelBadgeState extends State<_LevelBadge> with SingleTickerProviderStateMixin {
  SVGAAnimationController? _ctrl;

  // Locked frames: keep full detail, just slightly desaturated + dimmed.
  static const _lockedFilter = ColorFilter.matrix(<double>[
    0.62, 0.30, 0.08, 0, 0,
    0.22, 0.70, 0.08, 0, 0,
    0.22, 0.30, 0.48, 0, 0,
    0,    0,    0,    0.88, 0,
  ]);

  @override
  void initState() {
    super.initState();
    final url = widget.svgaUrl;
    if (url != null && url.isNotEmpty) _loadSvga(url);
  }

  Future<void> _loadSvga(String url) async {
    final ctrl = SVGAAnimationController(vsync: this);
    try {
      final item = await SVGAParser.shared.decodeFromURL(url);
      if (!mounted) { ctrl.dispose(); return; }
      ctrl.videoItem = item;
      ctrl.repeat();
      if (mounted) setState(() => _ctrl = ctrl);
    } catch (_) {
      ctrl.dispose();
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final dim = widget.dim;
    final color = dim ? Colors.white24 : widget.color;
    final hasFrame = _ctrl != null;
    final box = s * 1.35; // square, big enough so the frame is never clipped

    Widget frame() => SizedBox(
      width: box, height: box,
      child: SVGAImage(_ctrl!, fit: BoxFit.contain),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: box, height: box,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // ambient glow
              if (!dim)
                Container(
                  width: box, height: box,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [color.withOpacity(0.30), Colors.transparent],
                    ),
                  ),
                ),

              if (hasFrame)
              // The SVGA already contains its own artwork, so don't draw the
              // hexagon + emoji behind it (that was making it look messy).
                RepaintBoundary(
                  child: dim
                      ? ColorFiltered(colorFilter: _lockedFilter, child: frame())
                      : frame(),
                )
              else ...[
                // Fallback (no SVGA / still loading): hexagon + emoji
                ClipPath(
                  clipper: _HexagonClipper(),
                  child: Container(
                    width: s, height: s,
                    color: dim ? Colors.white24 : _kGold,
                  ),
                ),
                ClipPath(
                  clipper: _HexagonClipper(),
                  child: Container(
                    width: s - 7, height: s - 7,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color.withOpacity(dim ? 0.6 : 1), color.withOpacity(0.55)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: Text(widget.emoji,
                          style: TextStyle(fontSize: s * 0.38)),
                    ),
                  ),
                ),
              ],

              // lock icon for locked tiers
              if (dim)
                Positioned(
                  right: box * 0.08, top: box * 0.08,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                        color: Color(0xCC000000), shape: BoxShape.circle),
                    child: Icon(Icons.lock_rounded,
                        color: Colors.white70, size: s * 0.2),
                  ),
                ),
            ],
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: dim
                    ? const [Color(0xFF8A7B5C), Color(0xFF6E6045)]
                    : const [Color(0xFFFFE08A), _kGold],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF3A2A0A), width: 0.6),
            ),
            child: Text('Lv.${widget.level}',
                style: TextStyle(
                    color: dim ? Colors.white : const Color(0xFF3A2A0A),
                    fontSize: 10,
                    fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }
}

class _HexagonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height;
    return Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w, h * 0.25)
      ..lineTo(w, h * 0.75)
      ..lineTo(w * 0.5, h)
      ..lineTo(0, h * 0.75)
      ..lineTo(0, h * 0.25)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ── Level benefits (static info strip) ──────────────────────────────────────

class _LevelBenefitsSection extends StatelessWidget {
  const _LevelBenefitsSection();

  static const _items = [
    (icon: Icons.visibility_rounded,        label: 'More Exposure',       color: Color(0xFFE8547C)),
    (icon: Icons.workspace_premium_rounded, label: 'Special Badge',       color: _kPurple),
    (icon: Icons.card_giftcard_rounded,     label: 'Higher Gifts',        color: _kGold),
    (icon: Icons.diamond_rounded,           label: 'Exclusive Features',  color: Color(0xFF3498DB)),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kCardEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.star_rounded, color: _kGold, size: 18),
                  SizedBox(width: 6),
                  Text('Level Benefits',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              Row(
                children: const [
                  Text('View All',
                      style: TextStyle(color: Colors.white38, fontSize: 12)),
                  Icon(Icons.chevron_right_rounded, color: Colors.white38, size: 16),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final item in _items)
                Column(
                  children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: item.color.withOpacity(0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item.icon, color: item.color, size: 22),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: 68,
                      child: Text(item.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Progress quest card (static promo card) ─────────────────────────────────

class _ProgressQuestCard extends StatelessWidget {
  const _ProgressQuestCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3A1E63), Color(0xFF241242)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kCardEdge),
      ),
      child: Row(
        children: [
          Container(
            width: 46, height: 46,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [_kPurple, Color(0xFFEC4899)]),
            ),
            child: const Icon(Icons.track_changes_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('My Progress Quest',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold)),
                SizedBox(height: 2),
                Text('Complete tasks to gain more EXP',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: _kPurple,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('View Tasks',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700)),
                Icon(Icons.chevron_right_rounded, color: Colors.white, size: 15),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── All levels list ──────────────────────────────────────────────────────────

class _AllLevelsSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _AllLevelsSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final milestones = (data['milestones'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.bar_chart_rounded, color: Colors.white70, size: 18),
            SizedBox(width: 8),
            Text('All Levels',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 2),
        const Padding(
          padding: EdgeInsets.only(left: 26),
          child: Text('Unlock higher levels for more rewards',
              style: TextStyle(color: Colors.white38, fontSize: 11.5)),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < milestones.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _LevelRow(milestone: milestones[i], index: i),
          ),
      ],
    );
  }
}

class _LevelRow extends StatelessWidget {
  final Map<String, dynamic> milestone;
  final int index;
  const _LevelRow({required this.milestone, required this.index});

  @override
  Widget build(BuildContext context) {
    final m         = milestone;
    final unlocked  = m['unlocked'] as bool? ?? false;
    final current   = m['current']  as bool? ?? false;
    final color     = Color(int.parse(
        (m['color'] as String? ?? '#27AE60').replaceFirst('#', '0xFF')));
    final emoji     = m['emoji']    as String? ?? '🌱';
    final label     = m['label']    as String? ?? '';
    final minLevel  = m['min_level'] as int? ?? 0;
    final maxLevel  = m['max_level'] as int? ?? 0;
    final rangeText = maxLevel > 0 ? 'Lv.$minLevel–$maxLevel' : 'Lv.$minLevel+';

    // Tags: use real `perks` data from the API when present, otherwise fall
    // back to a couple of honest, data-backed labels (no invented content).
    final perks = (m['perks'] as List?)?.cast<String>();
    final tags = perks ?? [
      unlocked ? 'Unlocked' : 'Locked',
      if ((m['frame_svga'] as String?)?.isNotEmpty == true) 'Animated Frame',
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: current
            ? color.withOpacity(0.14)
            : unlocked ? _kCard : const Color(0xFF120C22),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: current ? color : (unlocked ? _kCardEdge : Colors.white10),
          width: current ? 1.6 : 1,
        ),
        boxShadow: current
            ? [BoxShadow(color: color.withOpacity(0.25), blurRadius: 16, spreadRadius: -4)]
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LevelBadge(
            emoji: emoji,
            color: color,
            svgaUrl: m['frame_svga'] as String?,
            level: minLevel,
            size: 62,
            dim: !unlocked,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Level ${index + 1}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800)),
                    if (current) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('Current',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(label,
                    style: TextStyle(
                        color: unlocked ? color : Colors.white38,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6, runSpacing: 6,
                  children: [
                    for (final t in tags) _TagChip(text: t, unlocked: unlocked),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(rangeText,
                  style: const TextStyle(color: Colors.white38, fontSize: 11)),
              const SizedBox(height: 24),
              const Icon(Icons.chevron_right_rounded, color: Colors.white24, size: 18),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String text;
  final bool unlocked;
  const _TagChip({required this.text, required this.unlocked});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(text,
          style: TextStyle(
              color: unlocked ? Colors.white60 : Colors.white30,
              fontSize: 9.5)),
    );
  }
}
// import 'dart:async';
//
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:flutter/material.dart';
// import 'package:dexo_live/core/widgets/framed_avatar.dart';
//
// import '../../core/api/leaderboard_api.dart';
// import '../../core/di/injection.dart';
//
// class LeaderboardScreen extends StatefulWidget {
//   const LeaderboardScreen({super.key});
//
//   @override
//   State<LeaderboardScreen> createState() => _LeaderboardScreenState();
// }
//
// class _LeaderboardScreenState extends State<LeaderboardScreen>
//     with TickerProviderStateMixin {
//   final _api = getIt<LeaderboardApi>();
//
//   late TabController _typeTab;
//   late TabController _periodTab;
//
//   static const _types   = ['gifting', 'agency', 'income'];
//   static const _periods = ['daily', 'weekly', 'monthly'];
//   static const _typeLabels   = ['🎁 Gifting', '🏢 Agency', '💎 Income'];
//   static const _periodLabels = ['Today', 'This Week', 'This Month'];
//
//   List<Map<String, dynamic>> _data    = [];
//   bool                       _loading = true;
//   String?                    _error;
//
//   @override
//   void initState() {
//     super.initState();
//     _typeTab   = TabController(length: 3, vsync: this);
//     _periodTab = TabController(length: 3, vsync: this);
//     _typeTab.addListener(_onTabChange);
//     _periodTab.addListener(_onTabChange);
//     _load();
//   }
//
//   @override
//   void dispose() {
//     _typeTab.dispose();
//     _periodTab.dispose();
//     super.dispose();
//   }
//
//   void _onTabChange() {
//     if (!_typeTab.indexIsChanging && !_periodTab.indexIsChanging) return;
//     _load();
//   }
//
//   Future<void> _load() async {
//     setState(() { _loading = true; _error = null; });
//     try {
//       final data = await _api.getLeaderboard(
//         type:   _types[_typeTab.index],
//         period: _periods[_periodTab.index],
//       );
//       setState(() { _data = data; _loading = false; });
//     } catch (e) {
//       setState(() { _error = e.toString(); _loading = false; });
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFF0A0515),
//       body: Column(
//         children: [
//           // ── Header ─────────────────────────────────────────────────────────
//           Container(
//             decoration: const BoxDecoration(
//               gradient: LinearGradient(
//                 begin:  Alignment.topLeft,
//                 end:    Alignment.bottomRight,
//                 colors: [Color(0xFF1A0A2E), Color(0xFF2D1B4E)],
//               ),
//             ),
//             child: SafeArea(
//               bottom: false,
//               child: Column(
//                 children: [
//                   const Padding(
//                     padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
//                     child: Row(
//                       children: [
//                         Text('🏆',
//                             style: TextStyle(fontSize: 28)),
//                         SizedBox(width: 10),
//                         Text('Leaderboard',
//                             style: TextStyle(
//                               color:      Colors.white,
//                               fontSize:   22,
//                               fontWeight: FontWeight.w300,
//                             )),
//                       ],
//                     ),
//                   ),
//
//                   // Period tabs
//                   TabBar(
//                     controller:           _periodTab,
//                     indicatorColor:       const Color(0xFFFFD700),
//                     indicatorWeight:      3,
//                     labelColor:           const Color(0xFFFFD700),
//                     unselectedLabelColor: Colors.white38,
//                     labelStyle: const TextStyle(
//                         fontWeight: FontWeight.bold, fontSize: 13),
//                     tabs: _periodLabels
//                         .map((l) => Tab(text: l))
//                         .toList(),
//                   ),
//
//                   // Type tabs
//                   TabBar(
//                     controller:           _typeTab,
//                     indicatorColor:       const Color(0xFF9B59B6),
//                     indicatorWeight:      2,
//                     labelColor:           Colors.white,
//                     unselectedLabelColor: Colors.white38,
//                     labelStyle: const TextStyle(fontSize: 12),
//                     tabs: _typeLabels
//                         .map((l) => Tab(text: l))
//                         .toList(),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//
//           // ── Content ─────────────────────────────────────────────────────────
//           Expanded(
//             child: _loading
//                 ? const Center(
//                     child: CircularProgressIndicator(
//                         color: Color(0xFFFFD700)))
//                 : _error != null
//                     ? Center(
//                         child: Column(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             const Icon(Icons.error_outline,
//                                 color: Colors.white38, size: 48),
//                             const SizedBox(height: 8),
//                             Text(_error!,
//                                 style: const TextStyle(
//                                     color: Colors.white38)),
//                             const SizedBox(height: 12),
//                             ElevatedButton(
//                                 onPressed: _load,
//                                 child: const Text('Retry')),
//                           ],
//                         ))
//                     : _data.isEmpty
//                         ? const Center(
//                             child: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               children: [
//                                 Text('🏆',
//                                     style: TextStyle(fontSize: 64)),
//                                 SizedBox(height: 12),
//                                 Text('No data yet',
//                                     style: TextStyle(
//                                         color:    Colors.white38,
//                                         fontSize: 16)),
//                               ],
//                             ))
//                         : RefreshIndicator(
//                             onRefresh: _load,
//                             color:     const Color(0xFFFFD700),
//                             child: ListView(
//                               padding: const EdgeInsets.only(bottom: 20),
//                               children: [
//                                 // Top 3 podium
//                                 if (_data.length >= 1)
//                                   _Podium(
//                                     items:  _data.take(3).toList(),
//                                     isAgency: _typeTab.index == 1,
//                                   ),
//                                 const SizedBox(height: 8),
//                                 const Divider(color: Colors.white12),
//
//                                 // Rank 4-50
//                                 ..._data.skip(3).toList().asMap().entries.map(
//                                   (e) => _RankRow(
//                                     rank:     e.key + 4,
//                                     item:     e.value,
//                                     isAgency: _typeTab.index == 1,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ── Podium (top 3) ────────────────────────────────────────────────────────────
//
// class _Podium extends StatelessWidget {
//   final List<Map<String, dynamic>> items;
//   final bool                       isAgency;
//   const _Podium({required this.items, required this.isAgency});
//
//   @override
//   Widget build(BuildContext context) {
//     final first  = items.isNotEmpty ? items[0] : null;
//     final second = items.length > 1 ? items[1] : null;
//     final third  = items.length > 2 ? items[2] : null;
//
//     return Container(
//       margin: const EdgeInsets.all(16),
//       padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           begin:  Alignment.topCenter,
//           end:    Alignment.bottomCenter,
//           colors: [Color(0xFF1A0A2E), Color(0xFF120820)],
//         ),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: Colors.white10),
//       ),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.end,
//         children: [
//           // 2nd place
//           Expanded(
//             child: second != null
//                 ? _PodiumCard(
//                     rank:     2,
//                     item:     second,
//                     isAgency: isAgency,
//                     height:   120,
//                     color:    const Color(0xFFC0C0C0),
//                   )
//                 : const SizedBox(),
//           ),
//
//           // 1st place — taller
//           Expanded(
//             child: first != null
//                 ? _PodiumCard(
//                     rank:     1,
//                     item:     first,
//                     isAgency: isAgency,
//                     height:   150,
//                     color:    const Color(0xFFFFD700),
//                   )
//                 : const SizedBox(),
//           ),
//
//           // 3rd place
//           Expanded(
//             child: third != null
//                 ? _PodiumCard(
//                     rank:     3,
//                     item:     third,
//                     isAgency: isAgency,
//                     height:   100,
//                     color:    const Color(0xFFCD7F32),
//                   )
//                 : const SizedBox(),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _PodiumCard extends StatelessWidget {
//   final int                  rank;
//   final Map<String, dynamic> item;
//   final bool                 isAgency;
//   final double               height;
//   final Color                color;
//
//   const _PodiumCard({
//     required this.rank,
//     required this.item,
//     required this.isAgency,
//     required this.height,
//     required this.color,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final name     = isAgency
//         ? item['name'] as String? ?? ''
//         : item['display_name'] as String? ?? item['username'] as String? ?? '';
//     final avatar   = isAgency
//         ? item['logo_url'] as String?
//         : item['avatar_url'] as String?;
//     final frameUrl = isAgency ? null : item['frame_url'] as String?;
//     final score    = item['score'] as int? ??
//                      item['total_diamonds'] as int? ?? 0;
//     final avatarR  = rank == 1 ? 36.0 : 28.0;
//
//     return Column(
//       mainAxisAlignment: MainAxisAlignment.end,
//       children: [
//         // Crown for #1
//         if (rank == 1)
//           const Text('👑', style: TextStyle(fontSize: 22)),
//
//         // Avatar with frame
//         FramedAvatar(
//           avatarUrl: avatar,
//           frameUrl:  frameUrl,
//           size:      avatarR * 2,
//         ),
//         const SizedBox(height: 6),
//
//         // Name
//         Text(
//           name,
//           style: TextStyle(
//             color:      Colors.white,
//             fontSize:   rank == 1 ? 13 : 11,
//             fontWeight: FontWeight.bold,
//           ),
//           textAlign: TextAlign.center,
//           overflow:  TextOverflow.ellipsis,
//           maxLines:  1,
//         ),
//         const SizedBox(height: 2),
//
//         // Score
//         Text(
//           _fmt(score),
//           style: TextStyle(
//             color:      color,
//             fontSize:   rank == 1 ? 14 : 12,
//             fontWeight: FontWeight.w400,
//           ),
//         ),
//         const SizedBox(height: 6),
//
//         // Podium block
//         Container(
//           height:     height,
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin:  Alignment.topCenter,
//               end:    Alignment.bottomCenter,
//               colors: [color.withOpacity(0.3), color.withOpacity(0.1)],
//             ),
//             borderRadius: const BorderRadius.vertical(
//                 top: Radius.circular(8)),
//             border: Border.all(color: color.withOpacity(0.4)),
//           ),
//           child: Center(
//             child: Text(
//               '#$rank',
//               style: TextStyle(
//                 color:      color,
//                 fontSize:   rank == 1 ? 24 : 18,
//                 fontWeight: FontWeight.w400,
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// // ── Rank row (4-50) ────────────────────────────────────────────────────────────
//
// class _RankRow extends StatelessWidget {
//   final int                  rank;
//   final Map<String, dynamic> item;
//   final bool                 isAgency;
//
//   const _RankRow({
//     required this.rank,
//     required this.item,
//     required this.isAgency,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final name   = isAgency
//         ? item['name'] as String? ?? ''
//         : item['display_name'] as String? ?? item['username'] as String? ?? '';
//     final avatar   = isAgency
//         ? item['logo_url'] as String?
//         : item['avatar_url'] as String?;
//     final frameUrl = isAgency ? null : item['frame_url'] as String?;
//     final score  = item['score'] as int? ??
//                    item['total_diamonds'] as int? ?? 0;
//     final sub    = isAgency
//         ? '${item['member_count'] ?? 0} members'
//         : 'Lv. ${item['level'] ?? 1}';
//
//     return Container(
//       margin:  const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
//       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//       decoration: BoxDecoration(
//         color:        const Color(0xFF120820),
//         borderRadius: BorderRadius.circular(12),
//         border:       Border.all(color: Colors.white10),
//       ),
//       child: Row(
//         children: [
//           // Rank number
//           SizedBox(
//             width: 32,
//             child: Text(
//               '#$rank',
//               style: const TextStyle(
//                 color:      Colors.white38,
//                 fontSize:   13,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ),
//
//           // Avatar with frame
//           FramedAvatar(
//             avatarUrl: avatar,
//             frameUrl:  frameUrl,
//             size:      40,
//           ),
//           const SizedBox(width: 10),
//
//           // Name + sub
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(name,
//                     style: const TextStyle(
//                         color: Colors.white,
//                         fontWeight: FontWeight.bold,
//                         fontSize: 13),
//                     overflow: TextOverflow.ellipsis),
//                 Text(sub,
//                     style: const TextStyle(
//                         color: Colors.white38, fontSize: 11)),
//               ],
//             ),
//           ),
//
//           // Score
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.end,
//             children: [
//               Text(
//                 _fmt(score),
//                 style: const TextStyle(
//                   color:      Color(0xFFFFD700),
//                   fontWeight: FontWeight.w400,
//                   fontSize:   14,
//                 ),
//               ),
//               Text(
//                 isAgency ? '💎 diamonds' : '🪙 points',
//                 style: const TextStyle(
//                     color: Colors.white24, fontSize: 10),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// String _fmt(int n) {
//   if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
//   if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
//   return '$n';
// }



import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/widgets/framed_avatar.dart';
import '../../core/api/leaderboard_api.dart';
import '../../core/di/injection.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with TickerProviderStateMixin {
  final _api = getIt<LeaderboardApi>();

  late TabController _typeTab;
  late TabController _periodTab;

  static const _types = ['gifting', 'agency', 'income'];
  static const _periods = ['daily', 'weekly', 'monthly'];
  static const _typeLabels = ['💎 Gifting', '🏢 Agency', '⚡ Income'];
  static const _periodLabels = ['Today', 'Weekly', 'Monthly'];

  List<Map<String, dynamic>> _data = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _typeTab = TabController(length: 3, vsync: this);
    _periodTab = TabController(length: 3, vsync: this);
    _typeTab.addListener(_onTabChange);
    _periodTab.addListener(_onTabChange);
    _load();
  }

  @override
  void dispose() {
    _typeTab.dispose();
    _periodTab.dispose();
    super.dispose();
  }

  void _onTabChange() {
    if (!_typeTab.indexIsChanging && !_periodTab.indexIsChanging) return;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getLeaderboard(
        type: _types[_typeTab.index],
        period: _periods[_periodTab.index],
      );
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090A0F),
      body: Stack(
        children: [
          // ব্যাকগ্রাউন্ড গ্লো
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7DE0E8).withOpacity(0.15),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 150,
            left: -50,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF2A54).withOpacity(0.12),
                    blurRadius: 90,
                    spreadRadius: 40,
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // ── হেডার ও ফিল্টার ───────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFF2A54), Color(0xFFFF644E)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF2A54).withOpacity(0.4),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.bolt_rounded,
                                color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 12),
                          ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [Colors.white, Color(0xFFC0C0C0)],
                            ).createShader(bounds),
                            child: const Text(
                              'HALL OF FAME',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // টাইপ সুইচ
                      Container(
                        height: 36,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                        child: TabBar(
                          controller: _typeTab,
                          isScrollable: true,
                          dividerColor: Colors.transparent,
                          indicator: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF7DE0E8), Color(0xFF0072FF)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          labelColor: Colors.black,
                          unselectedLabelColor: Colors.white60,
                          labelPadding: const EdgeInsets.symmetric(horizontal: 10),
                          labelStyle: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 11),
                          tabs: _typeLabels.map((l) => Tab(text: l)).toList(),
                        ),
                      ),
                    ],
                  ),
                ),

                // পিরিয়ড ফিল্টার
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TabBar(
                    controller: _periodTab,
                    dividerColor: Colors.transparent,
                    indicator: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.18),
                        width: 0.8,
                      ),
                    ),
                    labelColor: const Color(0xFF7DE0E8),
                    unselectedLabelColor: Colors.white38,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 12),
                    tabs: _periodLabels.map((l) => Tab(text: l)).toList(),
                  ),
                ),

                const SizedBox(height: 8),

                // ── কন্টেন্ট বডি ───────────────────────────────────────────
                Expanded(
                  child: _loading
                      ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF7DE0E8),
                    ),
                  )
                      : _error != null
                      ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi_off_rounded,
                            color: Colors.white24, size: 50),
                        const SizedBox(height: 10),
                        Text(_error!,
                            style: const TextStyle(
                                color: Colors.white38)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _load,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF7DE0E8),
                            foregroundColor: Colors.black,
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                      : _data.isEmpty
                      ? const Center(
                    child: Text('No Leaderboard Data',
                        style: TextStyle(
                            color: Colors.white38,
                            fontSize: 15)),
                  )
                      : RefreshIndicator(
                    onRefresh: _load,
                    color: const Color(0xFF7DE0E8),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      children: [
                        if (_data.isNotEmpty)
                          _Top3Champions(
                            items: _data.take(3).toList(),
                            isAgency: _typeTab.index == 1,
                          ),

                        const SizedBox(height: 16),

                        ..._data
                            .skip(3)
                            .toList()
                            .asMap()
                            .entries
                            .map(
                              (e) => _ModernRankTile(
                            rank: e.key + 4,
                            item: e.value,
                            isAgency: _typeTab.index == 1,
                          ),
                        ),
                      ],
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

class _Top3Champions extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final bool isAgency;

  const _Top3Champions({required this.items, required this.isAgency});

  @override
  Widget build(BuildContext context) {
    final first = items.isNotEmpty ? items[0] : null;
    final second = items.length > 1 ? items[1] : null;
    final third = items.length > 2 ? items[2] : null;

    return Column(
      children: [
        if (first != null)
          _ChampionCard(
            rank: 1,
            item: first,
            isAgency: isAgency,
          ),
        const SizedBox(height: 10),

        Row(
          children: [
            if (second != null)
              Expanded(
                child: _ChampionCard(
                  rank: 2,
                  item: second,
                  isAgency: isAgency,
                ),
              ),
            if (second != null && third != null) const SizedBox(width: 10),
            if (third != null)
              Expanded(
                child: _ChampionCard(
                  rank: 3,
                  item: third,
                  isAgency: isAgency,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChampionCard extends StatelessWidget {
  final int rank;
  final Map<String, dynamic> item;
  final bool isAgency;

  const _ChampionCard({
    required this.rank,
    required this.item,
    required this.isAgency,
  });

  @override
  Widget build(BuildContext context) {
    final name = isAgency
        ? item['name'] as String? ?? ''
        : item['display_name'] as String? ?? item['username'] as String? ?? '';
    final avatar = isAgency
        ? item['logo_url'] as String?
        : item['avatar_url'] as String?;
    final frameUrl = isAgency ? null : item['frame_url'] as String?;
    final score =
        item['score'] as int? ?? item['total_diamonds'] as int? ?? 0;

    final isFirst = rank == 1;
    final accentColor = isFirst
        ? const Color(0xFFFFD700)
        : (rank == 2 ? const Color(0xFFE0E0E0) : const Color(0xFFE5A059));

    return Container(
      padding: EdgeInsets.all(isFirst ? 14 : 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withOpacity(isFirst ? 0.22 : 0.12),
            Colors.white.withOpacity(0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withOpacity(isFirst ? 0.5 : 0.25),
          width: isFirst ? 1.2 : 0.8,
        ),
        boxShadow: [
          if (isFirst)
            BoxShadow(
              color: accentColor.withOpacity(0.15),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              FramedAvatar(
                avatarUrl: avatar,
                frameUrl: frameUrl,
                size: isFirst ? 50 : 38,
              ),
              Positioned(
                bottom: -2,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '#$rank',
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w900,
                      fontSize: 9,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isFirst ? 14 : 12,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isFirst)
                      const Text('👑', style: TextStyle(fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      isAgency ? Icons.apartment : Icons.diamond_rounded,
                      color: accentColor,
                      size: 12,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      _fmt(score),
                      style: TextStyle(
                        color: accentColor,
                        fontSize: isFirst ? 13 : 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModernRankTile extends StatelessWidget {
  final int rank;
  final Map<String, dynamic> item;
  final bool isAgency;

  const _ModernRankTile({
    required this.rank,
    required this.item,
    required this.isAgency,
  });

  @override
  Widget build(BuildContext context) {
    final name = isAgency
        ? item['name'] as String? ?? ''
        : item['display_name'] as String? ?? item['username'] as String? ?? '';
    final avatar = isAgency
        ? item['logo_url'] as String?
        : item['avatar_url'] as String?;
    final frameUrl = isAgency ? null : item['frame_url'] as String?;
    final score =
        item['score'] as int? ?? item['total_diamonds'] as int? ?? 0;
    final sub = isAgency
        ? '${item['member_count'] ?? 0} Members'
        : 'Level ${item['level'] ?? 1}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),

          FramedAvatar(
            avatarUrl: avatar,
            frameUrl: frameUrl,
            size: 34,
          ),
          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  sub,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('⚡', style: TextStyle(fontSize: 10)),
                const SizedBox(width: 4),
                Text(
                  _fmt(score),
                  style: const TextStyle(
                    color: Color(0xFF7DE0E8),
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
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

String _fmt(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}
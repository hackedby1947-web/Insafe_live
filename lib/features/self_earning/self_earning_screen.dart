// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';
// import 'package:google_mobile_ads/google_mobile_ads.dart';
// import '../../core/api/api_client.dart';
// import '../../core/di/injection.dart';
// import '../../core/services/device_id_service.dart';
//
// const int kRedeemThreshold = 1000; // 1000 coin হলে redeem/recharge করা যাবে
//
// class SelfEarningScreen extends StatefulWidget {
//   const SelfEarningScreen({super.key});
//   @override
//   State<SelfEarningScreen> createState() => _SelfEarningScreenState();
// }
//
// class _SelfEarningScreenState extends State<SelfEarningScreen> {
//   final _client = getIt<ApiClient>();
//
//   int  _coinBalance        = 0;
//   int  _selfEarningBalance = 0;
//   int  _watchedToday       = 0;
//   int  _dailyLimit         = 15;
//   int  _redeemThreshold    = kRedeemThreshold;
//   String? _displayId;
//   String? _deviceId;
//   bool _loading             = true;
//   bool _adLoading           = false; // ad load/show চলাকালীন বাটন disable রাখতে
//   bool _redeeming           = false;
//   RewardedAd? _rewardedAd;
//
//   static const _adUnitId = 'ca-app-pub-4819803462385482/6525718111'; // TEST ID // আসল AdMob unit id বসান
//
//   // static const _adUnitId = 'ca-app-pub-3940256099942544/5224354917'; // TEST ID // আসল AdMob unit id বসান
//
//   @override
//   void initState() {
//     super.initState();
//     _load(); // এখন device register + ad load দুটোই এর ভিতরে হয়
//   }
//
//   @override
//   void dispose() {
//     _rewardedAd?.dispose();
//     super.dispose();
//   }
//
//   Future<void> _load() async {
//     setState(() => _loading = true);
//     try {
//       final res = await _client.get('/self-earning') as Map<String, dynamic>;
//       if (mounted) setState(() {
//         _coinBalance        = (res['coin_balance']         as num?)?.toInt() ?? 0;
//         _selfEarningBalance = (res['self_earning_balance'] as num?)?.toInt() ?? 0;
//         _watchedToday        = (res['watched_today']        as num?)?.toInt() ?? 0;
//         _dailyLimit          = (res['daily_limit']          as num?)?.toInt() ?? 15;
//         _redeemThreshold     = (res['redeem_threshold']     as num?)?.toInt() ?? kRedeemThreshold;
//         _displayId            = res['display_id']?.toString();
//         _loading             = false;
//       });
//
//       // একবার device_id রেজিস্টার করে রাখা — ad দেখানোর আগে এটা backend-এ থাকতে হবে,
//       // কারণ ironSource/Meta callback-এ device_id থাকে না, server এই stored id ব্যবহার করে।
//       _deviceId = await DeviceIdService.getId();
//       await _client.post('/self-earning/device', data: {'device_id': _deviceId});
//
//       _loadRewardedAd();
//     } catch (_) {
//       if (mounted) setState(() => _loading = false);
//     }
//   }
//
//   void _loadRewardedAd() {
//     if (_displayId == null || _deviceId == null) return; // এখনো status লোড হয়নি
//     RewardedAd.load(
//       adUnitId: _adUnitId,
//       request: const AdRequest(),
//       rewardedAdLoadCallback: RewardedAdLoadCallback(
//         onAdLoaded: (ad) {
//           ad.setServerSideOptions(ServerSideVerificationOptions(
//             userId: _displayId,   // real id না — display_id
//             customData: _deviceId,
//           ));
//           _rewardedAd = ad;
//         },
//         onAdFailedToLoad: (_) => _rewardedAd = null,
//       ),
//     );
//   }
//
//   Future<void> _watchAd() async {
//     if (_adLoading) return;
//     if (_watchedToday >= _dailyLimit) {
//       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//         content: Text('আজকের জন্য ad দেখার সীমা শেষ, কাল আবার আসুন'),
//         backgroundColor: Color(0xFFE74C3C),
//       ));
//       return;
//     }
//     if (_rewardedAd == null) {
//       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//         content: Text('Ad এখনো লোড হয়নি, একটু পর আবার চেষ্টা করুন'),
//         backgroundColor: Color(0xFFE74C3C),
//       ));
//       _loadRewardedAd();
//       return;
//     }
//
//     setState(() => _adLoading = true);
//     _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
//       onAdDismissedFullScreenContent: (ad) {
//         ad.dispose();
//         _rewardedAd = null;
//         _loadRewardedAd(); // পরের বারের জন্য নতুন ad prefetch
//         // AdMob-এর SSV callback ব্যাকএন্ডে পৌঁছাতে কিছুটা সময় নেয় (২-১০ সেকেন্ড)
//         Future.delayed(const Duration(seconds: 4), () {
//           if (mounted) { setState(() => _adLoading = false); _load(); }
//         });
//       },
//       onAdFailedToShowFullScreenContent: (ad, err) {
//         ad.dispose();
//         _rewardedAd = null;
//         if (mounted) setState(() => _adLoading = false);
//         _loadRewardedAd();
//       },
//     );
//
//     _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
//       // এখানে সরাসরি balance বাড়াবেন না — শুধু UI feedback, আসল credit হবে SSV callback থেকে
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//           content: Text('ধন্যবাদ! কয়েন যোগ হচ্ছে...'),
//           backgroundColor: Color(0xFF27AE60),
//         ));
//       }
//     });
//   }
//
//   Future<void> _redeem() async {
//     if (_redeeming) return;
//     setState(() => _redeeming = true);
//     try {
//       final res = await _client.post('/self-earning/redeem') as Map<String, dynamic>;
//       if (mounted) {
//         setState(() {
//           _coinBalance        = (res['coin_balance']         as num?)?.toInt() ?? _coinBalance;
//           _selfEarningBalance = (res['self_earning_balance'] as num?)?.toInt() ?? 0;
//           _redeeming           = false;
//         });
//         showDialog(
//           context: context,
//           builder: (_) => AlertDialog(
//             backgroundColor: const Color(0xFF1A0A2E),
//             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//             content: Column(mainAxisSize: MainAxisSize.min, children: [
//               const Text('🎉', style: TextStyle(fontSize: 48)),
//               const SizedBox(height: 12),
//               const Text('Redeem সফল হয়েছে!',
//                   style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
//               const SizedBox(height: 8),
//               const Text('কয়েন আপনার Wallet balance-এ যোগ হয়ে গেছে',
//                   style: TextStyle(color: Colors.white60, fontSize: 13), textAlign: TextAlign.center),
//             ]),
//             actions: [
//               TextButton(onPressed: () => Navigator.pop(context), child: const Text('ঠিক আছে')),
//             ],
//           ),
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() => _redeeming = false);
//         ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//           content: Text(e.toString().replaceAll('Exception: ', '')),
//           backgroundColor: const Color(0xFFE74C3C),
//         ));
//       }
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final canRedeem = _selfEarningBalance >= _redeemThreshold;
//     final progress  = (_selfEarningBalance / _redeemThreshold).clamp(0.0, 1.0);
//
//     return Scaffold(
//       backgroundColor: const Color(0xFF0A0612),
//       appBar: AppBar(
//         backgroundColor: Colors.transparent,
//         elevation: 0,
//         title: const Text('Self Earning', style: TextStyle(color: Colors.white)),
//         iconTheme: const IconThemeData(color: Colors.white),
//       ),
//       body: _loading
//           ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
//           : RefreshIndicator(
//         onRefresh: _load,
//         child: ListView(
//           padding: const EdgeInsets.all(16),
//           children: [
//             // ── কয়েন ব্যালেন্স কার্ড ──
//             Container(
//               padding: const EdgeInsets.all(20),
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                   colors: [Color(0xFF10B981), Color(0xFF059669)],
//                   begin: Alignment.topLeft, end: Alignment.bottomRight,
//                 ),
//                 borderRadius: BorderRadius.circular(20),
//               ),
//               child: Column(children: [
//                 const Text('Self Earning ব্যালেন্স', style: TextStyle(color: Colors.white70, fontSize: 13)),
//                 const SizedBox(height: 6),
//                 Text('$_selfEarningBalance',
//                     style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
//                 const SizedBox(height: 14),
//                 ClipRRect(
//                   borderRadius: BorderRadius.circular(8),
//                   child: LinearProgressIndicator(
//                     value: progress, minHeight: 8,
//                     backgroundColor: Colors.white24,
//                     valueColor: const AlwaysStoppedAnimation(Colors.white),
//                   ),
//                 ),
//                 const SizedBox(height: 6),
//                 Text(
//                   canRedeem
//                       ? 'Redeem করার জন্য প্রস্তুত!'
//                       : '$_redeemThreshold কয়েন হলে redeem করতে পারবেন (আরও ${_redeemThreshold - _selfEarningBalance} বাকি)',
//                   style: const TextStyle(color: Colors.white70, fontSize: 12),
//                 ),
//                 const SizedBox(height: 10),
//                 Text('Wallet balance: $_coinBalance coin',
//                     style: const TextStyle(color: Colors.white38, fontSize: 11)),
//               ]),
//             ),
//
//             const SizedBox(height: 20),
//
//             // ── Watch Ad কার্ড ──
//             Container(
//               padding: const EdgeInsets.all(18),
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.05),
//                 borderRadius: BorderRadius.circular(18),
//                 border: Border.all(color: Colors.white.withOpacity(0.08)),
//               ),
//               child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                 Row(children: [
//                   const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFF59E0B), size: 28),
//                   const SizedBox(width: 10),
//                   const Text('বিজ্ঞাপন দেখে কয়েন জিতুন',
//                       style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
//                 ]),
//                 const SizedBox(height: 6),
//                 Text('আজ দেখেছেন: $_watchedToday / $_dailyLimit',
//                     style: const TextStyle(color: Colors.white38, fontSize: 12)),
//                 const SizedBox(height: 14),
//                 SizedBox(
//                   width: double.infinity,
//                   child: ElevatedButton.icon(
//                     onPressed: _adLoading ? null : _watchAd,
//                     icon: _adLoading
//                         ? const SizedBox(width: 16, height: 16,
//                         child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
//                         : const Icon(Icons.ondemand_video_rounded),
//                     label: Text(_adLoading ? 'অপেক্ষা করুন...' : 'বিজ্ঞাপন দেখুন'),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFFF59E0B),
//                       foregroundColor: Colors.black,
//                       padding: const EdgeInsets.symmetric(vertical: 14),
//                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
//                     ),
//                   ),
//                 ),
//               ]),
//             ),
//
//             const SizedBox(height: 20),
//
//             // ── Redeem বাটন ──
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton(
//                 onPressed: (canRedeem && !_redeeming) ? _redeem : null,
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: canRedeem ? const Color(0xFF8B5CF6) : Colors.white12,
//                   foregroundColor: Colors.white,
//                   padding: const EdgeInsets.symmetric(vertical: 16),
//                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
//                 ),
//                 child: _redeeming
//                     ? const SizedBox(width: 18, height: 18,
//                     child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
//                     : Text(canRedeem
//                     ? 'রিডিম করুন → Wallet-এ যোগ হবে'
//                     : 'রিডিম করতে ${_redeemThreshold - _selfEarningBalance} কয়েন লাগবে'),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../core/api/api_client.dart';
import '../../core/di/injection.dart';
import '../../core/services/device_id_service.dart';
import '../../core/widgets/banner_ad_widget.dart';

const int kRedeemThreshold = 1000; // 1000 coin হলে redeem/recharge করা যাবে

class SelfEarningScreen extends StatefulWidget {
  const SelfEarningScreen({super.key});
  @override
  State<SelfEarningScreen> createState() => _SelfEarningScreenState();
}

class _SelfEarningScreenState extends State<SelfEarningScreen> {
  final _client = getIt<ApiClient>();

  int  _coinBalance        = 0;
  int  _selfEarningBalance = 0;
  int  _watchedToday       = 0;
  int  _dailyLimit         = 15;
  int  _redeemThreshold    = kRedeemThreshold;
  String? _displayId;
  String? _deviceId;
  bool _loading             = true;
  bool _adLoading           = false; // ad load/show চলাকালীন বাটন disable রাখতে
  bool _redeeming           = false;
  RewardedAd? _rewardedAd;

  static const _adUnitId = 'ca-app-pub-4819803462385482/6525718111'; // TEST ID // আসল AdMob unit id বসান

  @override
  void initState() {
    super.initState();
    _load(); // এখন device register + ad load দুটোই এর ভিতরে হয়
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await _client.get('/self-earning') as Map<String, dynamic>;
      if (mounted) setState(() {
        _coinBalance        = (res['coin_balance']         as num?)?.toInt() ?? 0;
        _selfEarningBalance = (res['self_earning_balance'] as num?)?.toInt() ?? 0;
        _watchedToday        = (res['watched_today']        as num?)?.toInt() ?? 0;
        _dailyLimit          = (res['daily_limit']          as num?)?.toInt() ?? 15;
        _redeemThreshold     = (res['redeem_threshold']     as num?)?.toInt() ?? kRedeemThreshold;
        _displayId            = res['display_id']?.toString();
        _loading             = false;
      });

      // একবার device_id রেজিস্টার করে রাখা — ad দেখানোর আগে এটা backend-এ থাকতে হবে,
      // কারণ ironSource/Meta callback-এ device_id থাকে না, server এই stored id ব্যবহার করে।
      _deviceId = await DeviceIdService.getId();
      await _client.post('/self-earning/device', data: {'device_id': _deviceId});

      _loadRewardedAd();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _loadRewardedAd() {
    if (_displayId == null || _deviceId == null) return; // এখনো status লোড হয়নি
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.setServerSideOptions(ServerSideVerificationOptions(
            userId: _displayId,   // real id না — display_id
            customData: _deviceId,
          ));
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (_) => _rewardedAd = null,
      ),
    );
  }

  Future<void> _watchAd() async {
    if (_adLoading) return;
    if (_watchedToday >= _dailyLimit) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('আজকের জন্য ad দেখার সীমা শেষ, কাল আবার আসুন'),
        backgroundColor: Color(0xFFE74C3C),
      ));
      return;
    }
    if (_rewardedAd == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ad এখনো লোড হয়নি, একটু পর আবার চেষ্টা করুন'),
        backgroundColor: Color(0xFFE74C3C),
      ));
      _loadRewardedAd();
      return;
    }

    setState(() => _adLoading = true);
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd(); // পরের বারের জন্য নতুন ad prefetch
        // AdMob-এর SSV callback ব্যাকএন্ডে পৌঁছাতে কিছুটা সময় নেয় (২-১০ সেকেন্ড)
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) { setState(() => _adLoading = false); _load(); }
        });
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        _rewardedAd = null;
        if (mounted) setState(() => _adLoading = false);
        _loadRewardedAd();
      },
    );

    _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
      // এখানে সরাসরি balance বাড়াবেন না — শুধু UI feedback, আসল credit হবে SSV callback থেকে
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('ধন্যবাদ! কয়েন যোগ হচ্ছে...'),
          backgroundColor: Color(0xFF27AE60),
        ));
      }
    });
  }

  Future<void> _redeem() async {
    if (_redeeming) return;
    setState(() => _redeeming = true);
    try {
      final res = await _client.post('/self-earning/redeem') as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _coinBalance        = (res['coin_balance']         as num?)?.toInt() ?? _coinBalance;
          _selfEarningBalance = (res['self_earning_balance'] as num?)?.toInt() ?? 0;
          _redeeming           = false;
        });
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: const Color(0xFF1A0A2E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('🎉', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              const Text('Redeem সফল হয়েছে!',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('কয়েন আপনার Wallet balance-এ যোগ হয়ে গেছে',
                  style: TextStyle(color: Colors.white60, fontSize: 13), textAlign: TextAlign.center),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('ঠিক আছে')),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _redeeming = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: const Color(0xFFE74C3C),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canRedeem = _selfEarningBalance >= _redeemThreshold;
    final progress  = (_selfEarningBalance / _redeemThreshold).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0612),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Self Earning', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── কয়েন ব্যালেন্স কার্ড ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF059669)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(children: [
                const Text('Self Earning ব্যালেন্স', style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                Text('$_selfEarningBalance',
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress, minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  canRedeem
                      ? 'Redeem করার জন্য প্রস্তুত!'
                      : '$_redeemThreshold কয়েন হলে redeem করতে পারবেন (আরও ${_redeemThreshold - _selfEarningBalance} বাকি)',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 10),
                Text('Wallet balance: $_coinBalance coin',
                    style: const TextStyle(color: Colors.white38, fontSize: 11)),
              ]),
            ),

            const SizedBox(height: 20),

            // ── Watch Ad কার্ড ──
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFF59E0B), size: 28),
                  const SizedBox(width: 10),
                  const Text('বিজ্ঞাপন দেখে কয়েন জিতুন',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 6),
                Text('আজ দেখেছেন: $_watchedToday / $_dailyLimit',
                    style: const TextStyle(color: Colors.white38, fontSize: 12)),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _adLoading ? null : _watchAd,
                    icon: _adLoading
                        ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.ondemand_video_rounded),
                    label: Text(_adLoading ? 'অপেক্ষা করুন...' : 'বিজ্ঞাপন দেখুন'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 20),

            // ── Redeem বাটন ──
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (canRedeem && !_redeeming) ? _redeem : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: canRedeem ? const Color(0xFF8B5CF6) : Colors.white12,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _redeeming
                    ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(canRedeem
                    ? 'রিডিম করুন → Wallet-এ যোগ হবে'
                    : 'রিডিম করতে ${_redeemThreshold - _selfEarningBalance} কয়েন লাগবে'),
              ),
            ),

            const SizedBox(height: 20),
            const Center(child: BannerAdWidget()),
          ],
        ),
      ),
    );
  }
}
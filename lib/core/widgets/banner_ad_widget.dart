import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// যেকোনো স্ক্রিনে `const BannerAdWidget()` বসিয়ে দিলেই ব্যানার অ্যাড দেখাবে।
/// AdMob console থেকে পাওয়া আসল ব্যানার ad unit ID নিচে বসান (rewarded ad unit-এর থেকে আলাদা)।
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  // TODO: এখানে আসল Banner Ad Unit ID বসান (এটা test ID, rewarded ad unit-এরটার মতো না)
  static const _adUnitId = 'ca-app-pub-4819803462385482/1506994021'; // TEST banner ID

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  void _loadBanner() {
    _bannerAd = BannerAd(
      adUnitId: _adUnitId,
      size: AdSize.banner, // 320x50 — চাইলে AdSize.largeBanner (320x100) বা AdSize.mediumRectangle ব্যবহার করতে পারেন
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          // লোড ব্যর্থ হলে widget ফাঁকা থাকবে, UI ভাঙবে না
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_bannerAd == null || !_isLoaded) {
      return const SizedBox.shrink(); // লোড না হওয়া পর্যন্ত জায়গা না নেওয়া
    }
    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

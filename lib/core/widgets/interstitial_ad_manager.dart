import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Interstitial ad: app open হলেই preload হয়, button চাপলে সাথে সাথে দেখায়।
class InterstitialAdManager {
  InterstitialAdManager._();

  static InterstitialAd? _interstitialAd;
  static DateTime? _loadedAt;
  static bool _isLoading = false;
  static bool _isShowing = false;
  static int _retryCount = 0;

  static const int _maxRetries = 5;

  // Interstitial ad ১ ঘণ্টা পর expire হয়, তাই ৫০ মিনিটের পর আবার লোড করা হয়
  static const Duration _maxAge = Duration(minutes: 50);

  // শুধু Android — debug এ Google এর TEST ID (নিজের real ad এ click করলে
  // AdMob account ban হতে পারে), release এ আপনার real ID
  // static const String _testAndroidId = '';
  static const String _realAndroidId = 'ca-app-pub-4819803462385482/4962934015';

  // static String get _adUnitId => kDebugMode ? _testAndroidId : _realAndroidId;
  static String get _adUnitId => _realAndroidId;

  static bool get _isExpired =>
      _loadedAt != null && DateTime.now().difference(_loadedAt!) > _maxAge;

  /// Ready কি না (expire হলে false)
  static bool get isReady => _interstitialAd != null && !_isExpired;

  /// App open এ একবার call করুন। আবার call করলেও সমস্যা নেই (loaded/loading থাকলে কিছু করে না)।
  static void loadAd() {
    if (_isShowing) return;

    if (_interstitialAd != null) {
      if (!_isExpired) {
        debugPrint('Interstitial: already loaded');
        return;
      }
      debugPrint('Interstitial: expired, reloading');
      _interstitialAd!.dispose();
      _interstitialAd = null;
      _loadedAt = null;
    }

    if (_isLoading) {
      debugPrint('Interstitial: already loading');
      return;
    }

    _isLoading = true;
    debugPrint('Interstitial: loading...');

    InterstitialAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _isLoading = false;
          _retryCount = 0;
          _interstitialAd = ad;
          _loadedAt = DateTime.now();
          debugPrint('Interstitial: LOADED');
        },
        onAdFailedToLoad: (LoadAdError error) {
          _isLoading = false;
          _interstitialAd = null;
          _loadedAt = null;
          debugPrint('Interstitial: FAILED TO LOAD: $error');
          _scheduleRetry();
        },
      ),
    );
  }

  // Load fail করলে ১৫, ৩০, ৪৫... সেকেন্ড পর আবার চেষ্টা (সর্বোচ্চ ৫ বার)
  static void _scheduleRetry() {
    if (_retryCount >= _maxRetries) return;
    _retryCount++;
    final delay = Duration(seconds: 15 * _retryCount);
    debugPrint('Interstitial: retry #$_retryCount in ${delay.inSeconds}s');
    Future.delayed(delay, loadAd);
  }

  /// Ad দেখিয়ে শেষে [onAdDismissed] call করে।
  /// Ad ready না থাকলে (বা fail করলে) সাথে সাথে [onAdDismissed] call হয়,
  /// তাই user আটকে যায় না।
  static void showAd({void Function()? onAdDismissed}) {
    if (_isShowing) {
      debugPrint('Interstitial: already showing');
      return;
    }

    final ad = _interstitialAd;

    if (ad == null || _isExpired) {
      debugPrint('Interstitial: NOT READY - continuing without ad');
      if (ad != null) {
        ad.dispose();
        _interstitialAd = null;
        _loadedAt = null;
      }
      loadAd();
      onAdDismissed?.call();
      return;
    }

    // দেখানোর আগেই reference সরিয়ে দিই, যাতে double tap এ দুইবার না দেখায়
    _interstitialAd = null;
    _loadedAt = null;
    _isShowing = true;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        debugPrint('Interstitial: SHOWN');
      },
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Interstitial: DISMISSED');
        _isShowing = false;
        ad.dispose();
        loadAd(); // পরের ad আগে থেকে load
        onAdDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial: FAILED TO SHOW: $error');
        _isShowing = false;
        ad.dispose();
        loadAd();
        onAdDismissed?.call();
      },
      onAdClicked: (ad) => debugPrint('Interstitial: CLICKED'),
      onAdImpression: (ad) => debugPrint('Interstitial: IMPRESSION'),
    );

    debugPrint('Interstitial: SHOW CALL');
    ad.show();
  }

  static void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _loadedAt = null;
    _isLoading = false;
    _isShowing = false;
    _retryCount = 0;
  }
}
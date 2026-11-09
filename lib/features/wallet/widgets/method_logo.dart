import 'package:flutter/material.dart';

/// bKash / Nagad / Rocket-এর অফিসিয়াল লোগো দেখায়।
///
/// `assets/icons/<key>.png` ফাইলটা না পাওয়া গেলে (এখনো অ্যাড করা হয়নি,
/// বা ফাইলনেম ভুল) ক্র্যাশ না করে জেনেরিক ওয়ালেট আইকনে fallback করে —
/// তাই লোগো যোগ করার আগে-পরে দুই অবস্থাতেই অ্যাপ চলবে।
class MethodLogo extends StatelessWidget {
  const MethodLogo({
    super.key,
    required this.methodKey,
    this.size = 28,
    this.fallbackColor,
  });

  /// 'bkash' | 'nagad' | 'rocket' — ব্যাকএন্ডের payment_method কী-এর সাথে মিলবে
  final String methodKey;
  final double size;
  final Color? fallbackColor;

  static const _fallbackIcons = {
    'bkash': Icons.account_balance_wallet_rounded,
    'nagad': Icons.account_balance_wallet_rounded,
    'rocket': Icons.rocket_launch_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.asset(
        'assets/images/$methodKey.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Icon(
          _fallbackIcons[methodKey] ?? Icons.account_balance_wallet_rounded,
          size: size,
          color: fallbackColor ?? Colors.white38,
        ),
      ),
    );
  }
}
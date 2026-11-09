import 'package:dio/dio.dart';

import '../models/coin_package.dart';
import '../../features/wallet/models/withdraw_models.dart';
import 'api_client.dart';

/// সার্ভার থেকে আসা বিজনেস-লজিক এরর (ব্যালেন্স নেই, পেন্ডিং আছে, ইত্যাদি)।
/// মেসেজ সরাসরি ইউজারকে দেখানোর উপযোগী — ব্যাকএন্ড বাংলায় পাঠায়।
class WithdrawException implements Exception {
  final String message;
  const WithdrawException(this.message);

  @override
  String toString() => message;
}

class WalletApi {
  final ApiClient _client;

  WalletApi({required ApiClient client}) : _client = client;

  Future<Map<String, dynamic>> getBalance() async {
    return await _client.get('/wallet/balance') as Map<String, dynamic>;
  }

  Future<List<CoinPackage>> getPackages() async {
    final res = await _client.get('/wallet/packages');
    final list = res is List ? res : (res as Map<String, dynamic>)['data'] as List;
    return list
        .map((e) => CoinPackage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> purchaseCoins({
    required int packageId,
    required String receipt,
    required String store,
  }) async {
    return await _client.post('/wallet/purchase', data: {
      'package_id': packageId,
      'store_receipt': receipt,
      'store': store,
    }) as Map<String, dynamic>;
  }

  // ── Withdrawal ────────────────────────────────────────────────────────────

  /// রেট, মিনিমাম, মেথড লিস্ট — উইথড্র স্ক্রিন খোলার সময় একবার লোড হয়
  Future<WithdrawConfig> getWithdrawConfig() async {
    try {
      final res = await _client.get('/wallet/withdraw/config');
      return WithdrawConfig.fromJson(res as Map<String, dynamic>);
    } on DioException catch (e) {
      throw WithdrawException(_message(e));
    }
  }

  Future<WithdrawRequestModel> requestWithdrawal({
    required int amount,
    required String method, // bkash | nagad | rocket
    required String accountNumber,
    String accountType = 'personal',
    String? holderName,
  }) async {
    try {
      final res = await _client.post('/wallet/withdraw', data: {
        'amount': amount,
        'payment_method': method,
        'account_number': accountNumber,
        'account_type': accountType,
        if (holderName != null && holderName.trim().isNotEmpty)
          'holder_name': holderName.trim(),
      }) as Map<String, dynamic>;

      return WithdrawRequestModel.fromJson(
          res['withdrawal'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw WithdrawException(_message(e));
    }
  }

  Future<List<WithdrawRequestModel>> getWithdrawals({String? status}) async {
    try {
      final res = await _client.get('/wallet/withdrawals',
          params: {if (status != null) 'status': status});
      final list = (res as Map<String, dynamic>)['data'] as List? ?? const [];
      return list
          .map((e) => WithdrawRequestModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw WithdrawException(_message(e));
    }
  }

  Future<void> cancelWithdrawal(int id) async {
    try {
      await _client.post('/wallet/withdrawals/$id/cancel');
    } on DioException catch (e) {
      throw WithdrawException(_message(e));
    }
  }

  // ── Helper ────────────────────────────────────────────────────────────────

  /// ApiClient-এর ইন্টারসেপ্টর মেসেজটা `error` ফিল্ডে স্ট্রিং হিসেবে বসায়
  /// (কখনো `message|code:xxx` ফরম্যাটে), তাই দুই জায়গা থেকেই পড়ি।
  String _message(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
    if (data is Map && data['errors'] is Map) {
      final first = (data['errors'] as Map).values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    final err = e.error;
    if (err is String && err.isNotEmpty) return err.split('|code:').first;
    return 'নেটওয়ার্ক সমস্যা, আবার চেষ্টা করুন।';
  }
}

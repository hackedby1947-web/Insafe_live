import 'package:flutter/material.dart';

/// GET /wallet/withdraw/config — উইথড্র স্ক্রিন এই ডাটা দিয়ে রেন্ডার হয়
class WithdrawConfig {
  final String currency; // diamond | coin
  final int available;
  final double rateBdt;
  final int minAmount;
  final int maxAmount;
  final bool hasPending;
  final List<WithdrawMethod> methods;

  const WithdrawConfig({
    required this.currency,
    required this.available,
    required this.rateBdt,
    required this.minAmount,
    required this.maxAmount,
    required this.hasPending,
    required this.methods,
  });

  factory WithdrawConfig.fromJson(Map<String, dynamic> j) => WithdrawConfig(
        currency: (j['currency'] as String?) ?? 'diamond',
        available: (j['available'] as num?)?.toInt() ?? 0,
        rateBdt: (j['rate_bdt'] as num?)?.toDouble() ?? 0,
        minAmount: (j['min_amount'] as num?)?.toInt() ?? 0,
        maxAmount: (j['max_amount'] as num?)?.toInt() ?? 0,
        hasPending: j['has_pending'] == true,
        methods: ((j['methods'] as List?) ?? const [])
            .map((m) => WithdrawMethod.fromJson(m as Map<String, dynamic>))
            .toList(),
      );

  String get emoji => currency == 'coin' ? '🪙' : '💎';
  String get unitLabel => currency == 'coin' ? 'Coins' : 'Diamonds';

  double toBdt(int amount) => amount * rateBdt;
}

class WithdrawMethod {
  final String key; // bkash | nagad | rocket
  final String label;
  final num feePct;

  const WithdrawMethod({
    required this.key,
    required this.label,
    required this.feePct,
  });

  factory WithdrawMethod.fromJson(Map<String, dynamic> j) => WithdrawMethod(
        key: j['key'] as String,
        label: j['label'] as String,
        feePct: (j['fee_pct'] as num?) ?? 0,
      );

  Color get color => switch (key) {
        'bkash' => const Color(0xFFE2136E),
        'nagad' => const Color(0xFFEE1C25),
        'rocket' => const Color(0xFF8C3494),
        _ => const Color(0xFF6C3483),
      };
}

class WithdrawRequestModel {
  final int id;
  final int amount;
  final String currency;
  final double bdtAmount;
  final String paymentMethod;
  final String accountNumber; // সার্ভার থেকে মাস্ক করা আসে
  final String status; // pending | approved | paid | rejected
  final String statusLabel;
  final String? trxId;
  final String? adminNote;
  final DateTime? createdAt;
  final DateTime? processedAt;

  const WithdrawRequestModel({
    required this.id,
    required this.amount,
    required this.currency,
    required this.bdtAmount,
    required this.paymentMethod,
    required this.accountNumber,
    required this.status,
    required this.statusLabel,
    this.trxId,
    this.adminNote,
    this.createdAt,
    this.processedAt,
  });

  factory WithdrawRequestModel.fromJson(Map<String, dynamic> j) =>
      WithdrawRequestModel(
        id: (j['id'] as num).toInt(),
        amount: (j['amount'] as num?)?.toInt() ?? 0,
        currency: (j['currency'] as String?) ?? 'diamond',
        bdtAmount: (j['bdt_amount'] as num?)?.toDouble() ?? 0,
        paymentMethod: (j['payment_method'] as String?) ?? '',
        accountNumber: (j['account_number'] as String?) ?? '',
        status: (j['status'] as String?) ?? 'pending',
        statusLabel: (j['status_label'] as String?) ?? '',
        trxId: j['trx_id'] as String?,
        adminNote: j['admin_note'] as String?,
        createdAt: j['created_at'] != null
            ? DateTime.tryParse(j['created_at'] as String)
            : null,
        processedAt: j['processed_at'] != null
            ? DateTime.tryParse(j['processed_at'] as String)
            : null,
      );

  bool get isPending => status == 'pending';
  bool get isSuccess => status == 'paid';
  bool get canCancel => status == 'pending';

  Color get statusColor => switch (status) {
        'paid' => const Color(0xFF27AE60),
        'approved' => const Color(0xFF3498DB),
        'rejected' => const Color(0xFFE74C3C),
        _ => const Color(0xFFF39C12),
      };

  IconData get statusIcon => switch (status) {
        'paid' => Icons.check_circle_rounded,
        'approved' => Icons.verified_rounded,
        'rejected' => Icons.cancel_rounded,
        _ => Icons.schedule_rounded,
      };

  String get methodLabel => switch (paymentMethod) {
        'bkash' => 'bKash',
        'nagad' => 'Nagad',
        'rocket' => 'Rocket',
        _ => paymentMethod,
      };
}

/// বাংলাদেশি মোবাইল নম্বর ভ্যালিডেশন
class BdNumber {
  BdNumber._();

  static final RegExp _re = RegExp(r'^01[3-9]\d{8}$');

  /// +8801X… / 8801X… / 1X… → 01X…
  static String normalize(String input) {
    var n = input.replaceAll(RegExp(r'\D'), '');
    if (n.startsWith('880')) n = n.substring(3);
    if (n.length == 10 && n.startsWith('1')) n = '0$n';
    return n;
  }

  static bool isValid(String input) => _re.hasMatch(normalize(input));

  static String? validate(String? input) {
    if (input == null || input.trim().isEmpty) return 'নম্বর দিন';
    if (!isValid(input)) return 'সঠিক ১১ ডিজিটের নম্বর দিন (017XXXXXXXX)';
    return null;
  }
}

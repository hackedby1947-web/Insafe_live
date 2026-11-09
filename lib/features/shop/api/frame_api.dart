

import '../../../core/api/api_client.dart';
import '../../../core/di/injection.dart';

class FramePlan {
  final int durationDays;
  final int price;
  const FramePlan({required this.durationDays, required this.price});

  factory FramePlan.fromJson(Map<String, dynamic> j) => FramePlan(
    durationDays: (j['duration_days'] as num).toInt(),
    price:        (j['price'] as num).toInt(),
  );

  String get label {
    switch (durationDays) {
      case 7:  return '7 Days';
      case 14: return '14 Days';
      case 30: return '1 Month';
      case 90: return '3 Months';
      default: return '$durationDays Days';
    }
  }
}

class FrameModel {
  final int     id;
  final String  name;
  final String  svgaUrl;
  final String? thumbnailUrl;
  final int     price;
  final bool    owned;
  final bool    isApplied;
  final List<FramePlan> plans;
  final bool      isPermanent;
  /// সার্ভারের remaining_seconds থেকে হিসাব করা (ফোনের ঘড়ি ভুল থাকলেও সমস্যা নেই)
  final DateTime? expiresAt;

  const FrameModel({
    required this.id,
    required this.name,
    required this.svgaUrl,
    this.thumbnailUrl,
    this.price    = 0,
    this.owned    = false,
    this.isApplied = false,
    this.plans       = const [],
    this.isPermanent = false,
    this.expiresAt,
  });

  bool get hasPlans => plans.isNotEmpty;
  int  get minPlanPrice => plans.isEmpty
      ? price
      : plans.map((p) => p.price).reduce((a, b) => a < b ? a : b);

  Duration? get timeLeft {
    if (expiresAt == null) return null;
    final d = expiresAt!.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  factory FrameModel.fromJson(Map<String, dynamic> j) {
    final remaining = (j['remaining_seconds'] as num?)?.toInt();
    DateTime? exp;
    if (remaining != null) {
      exp = DateTime.now().add(Duration(seconds: remaining));
    } else if (j['expires_at'] != null) {
      exp = DateTime.tryParse(j['expires_at'] as String);
    }
    return FrameModel(
    id:           (j['id'] as num).toInt(),
    name:         j['name']          as String,
    svgaUrl:      j['svga_url']      as String,
    thumbnailUrl: j['thumbnail_url'] as String?,
    price:        (j['price'] as num?)?.toInt() ?? 0,
    owned:        j['owned']         as bool? ?? false,
    isApplied:    j['is_applied']    as bool? ?? false,
    plans: ((j['plans'] as List?) ?? const [])
        .map((e) => FramePlan.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    isPermanent:  j['is_permanent']  as bool? ?? false,
    expiresAt:    exp,
  );
  }
}

class FrameApi {
  final _client = getIt<ApiClient>();

  Future<List<FrameModel>> getShop() async {
    final data = await _client.get('/frames/shop');
    return (data as List).map((j) => FrameModel.fromJson(j)).toList();
  }

  Future<List<FrameModel>> getInventory() async {
    final data = await _client.get('/frames/inventory');
    return (data as List).map((j) => FrameModel.fromJson(j)).toList();
  }

  /// durationDays: 7 / 14 / 30 / 90 (plan-ওয়ালা ফ্রেমে বাধ্যতামূলক)
  Future<Map<String, dynamic>> buy(int frameId, {int? durationDays}) async {
    return await _client.post('/frames/buy', data: {
      'frame_id': frameId,
      if (durationDays != null) 'duration_days': durationDays,
    });
  }

  Future<Map<String, dynamic>> apply(int? frameId) async {
    return await _client.post('/frames/apply', data: {'frame_id': frameId});
  }
}

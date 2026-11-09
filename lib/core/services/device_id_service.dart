import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// একবার generate করা device_id persist করে রাখে — app uninstall/reinstall
/// না হলে সবসময় একই থাকবে। Ad-reward fraud-protection-এর জন্য ব্যবহৃত হয়,
/// তাই এটা user_id-এর সাথে বদলায় না।
class DeviceIdService {
  static const _key = 'self_earning_device_id';
  static String? _cached;

  static Future<String> getId() async {
    if (_cached != null) return _cached!;
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_key);
    if (id == null) {
      id = const Uuid().v4();
      await prefs.setString(_key, id);
    }
    _cached = id;
    return id;
  }
}
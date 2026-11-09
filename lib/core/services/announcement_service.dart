import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../di/injection.dart';
import '../models/notification_item.dart';

/// Admin broadcast notifications.
/// - Popup on app open (each announcement max [maxPopupShows] times)
/// - Also listed in the notification screen (bell icon)
class AnnouncementService {
  static const int maxPopupShows = 2;

  static const _kShownPrefix = 'ann_shown_';   // + id  -> int (popup count)
  static const _kSeen        = 'ann_seen_ids'; // list of ids already read
  static const _kHidden      = 'ann_hidden_ids'; // list of ids user deleted

  static bool _popupChecked = false; // once per app launch

  // ── API ──────────────────────────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> fetchActive() async {
    final res  = await getIt<ApiClient>().get('/announcements/active');
    final list = res is List ? res : (res is Map ? (res['data'] as List? ?? []) : []);
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ── Notification list integration ───────────────────────────────────────
  static Future<List<NotificationItem>> loadAsNotifications() async {
    try {
      final prefs  = await SharedPreferences.getInstance();
      final seen   = (prefs.getStringList(_kSeen)   ?? []).toSet();
      final hidden = (prefs.getStringList(_kHidden) ?? []).toSet();
      final list   = await fetchActive();

      return list
          .where((a) => !hidden.contains('${a['id']}'))
          .map((a) => NotificationItem(
                id:        'ann_${a['id']}',
                type:      'announcement',
                data:      {'title': a['title'] ?? '', 'message': a['message'] ?? ''},
                isRead:    seen.contains('${a['id']}'),
                createdAt: DateTime.tryParse('${a['created_at']}')?.toLocal() ??
                           DateTime.now(),
              ))
          .toList();
    } catch (e) {
      debugPrint('[Announcement] load failed: $e');
      return [];
    }
  }

  static Future<int> unseenCount() async =>
      (await loadAsNotifications()).where((n) => !n.isRead).length;

  static String _rawId(String notifId) => notifId.replaceFirst('ann_', '');

  static Future<void> markSeen(Iterable<String> notifIds) async {
    final prefs = await SharedPreferences.getInstance();
    final seen  = (prefs.getStringList(_kSeen) ?? []).toSet()
      ..addAll(notifIds.map(_rawId));
    await prefs.setStringList(_kSeen, seen.toList());
  }

  static Future<void> hide(String notifId) async {
    final prefs  = await SharedPreferences.getInstance();
    final hidden = (prefs.getStringList(_kHidden) ?? []).toSet()..add(_rawId(notifId));
    await prefs.setStringList(_kHidden, hidden.toList());
  }

  // ── Popup on app open ───────────────────────────────────────────────────
  static Future<void> checkAndShow(BuildContext context) async {
    if (_popupChecked) return;
    _popupChecked = true;
    try {
      final prefs  = await SharedPreferences.getInstance();
      final hidden = (prefs.getStringList(_kHidden) ?? []).toSet();
      final all    = await fetchActive();

      // only those shown fewer than 2 times so far
      final toShow = all.where((a) {
        final id = '${a['id']}';
        if (hidden.contains(id)) return false;
        return (prefs.getInt('$_kShownPrefix$id') ?? 0) < maxPopupShows;
      }).toList();

      for (final a in toShow) {
        if (!context.mounted) return;
        final key = '$_kShownPrefix${a['id']}';
        await prefs.setInt(key, (prefs.getInt(key) ?? 0) + 1);

        await showDialog(
          context: context,
          barrierColor: Colors.black.withOpacity(0.85),
          builder: (_) => _AnnouncementDialog(
            title:   '${a['title'] ?? ''}',
            message: '${a['message'] ?? ''}',
          ),
        );
      }
    } catch (e) {
      _popupChecked = false; // retry on next home visit
      debugPrint('[Announcement] popup failed: $e');
    }
  }

  static void reset() => _popupChecked = false; // call on logout
}

class _AnnouncementDialog extends StatelessWidget {
  final String title;
  final String message;
  const _AnnouncementDialog({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1A0A2E),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF6C3483)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.campaign_rounded, color: Color(0xFFFFD700), size: 44),
            const SizedBox(height: 10),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

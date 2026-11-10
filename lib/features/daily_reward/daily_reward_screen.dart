import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/diamond_icon.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/di/injection.dart';

class DailyRewardScreen extends StatefulWidget {
  const DailyRewardScreen({super.key});
  @override
  State<DailyRewardScreen> createState() => _DailyRewardScreenState();
}

class _DailyRewardScreenState extends State<DailyRewardScreen> {
  final _client = getIt<ApiClient>();

  List<Map<String, dynamic>> _week = [];
  int    _diamondBalance = 0;
  bool   _loading        = true;
  // Track which days are currently being collected (loading state per day)
  final Set<String> _collecting = {};

  static const _dayNames = [
    'Monday', 'Tuesday', 'Wednesday',
    'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await _client.get('/daily-reward') as Map<String, dynamic>;
      if (mounted) setState(() {
        _week           = List<Map<String, dynamic>>.from(res['week'] as List? ?? []);
        _diamondBalance = (res['diamond_balance'] as num?)?.toInt() ?? 0;
        _loading        = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _collect(String date) async {
    if (_collecting.contains(date)) return;
    setState(() => _collecting.add(date));
    try {
      final res = await _client.post('/daily-reward/collect', data: {'date': date})
      as Map<String, dynamic>;
      if (mounted) {
        // Update balance and mark day as collected locally
        setState(() {
          _diamondBalance = (res['diamond_balance'] as num?)?.toInt() ?? _diamondBalance;
          _week = _week.map((day) {
            if ((day['date'] as String?) == date) {
              return {...day, 'collected': true, 'can_collect': false};
            }
            return day;
          }).toList();
          _collecting.remove(date);
        });
        _showCollectedDialog((res['diamonds_earned'] as num?)?.toInt() ?? 4000);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _collecting.remove(date));

      // api_client wraps the server message in DioException.error
      // (optionally as "message|code:xxx"). Show only the clean message.
      String msg = e.toString().replaceAll('Exception: ', '');
      if (e is DioException && e.error != null) {
        msg = e.error.toString().split('|code:').first;
      }

      // Already collected (double tap / stale list) -> re-sync with server
      // so the row turns green instead of showing a dead Collect button.
      final alreadyCollected = msg.toLowerCase().contains('already collected');
      if (alreadyCollected) {
        _load();
      }

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: alreadyCollected
            ? const Color(0xFF27AE60)
            : const Color(0xFFE74C3C),
      ));
    }
  }

  void _showCollectedDialog(int amount) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            const Text('Reward Collected!',
                style: TextStyle(color: Colors.white,
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('+${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}',
                  style: const TextStyle(
                      color: Color(0xFFFFD700),
                      fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(width: 6),
              const DiamondIcon(size: 28),
            ]),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD700),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Awesome!',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0415),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Daily Reward',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(children: [
              const DiamondIcon(size: 16),
              const SizedBox(width: 4),
              Text(
                _diamondBalance.toString().replaceAllMapped(
                    RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ','),
                style: const TextStyle(
                    color: Color(0xFFFFD700),
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
            ]),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD700)))
          : RefreshIndicator(
        onRefresh: _load,
        color: const Color(0xFFFFD700),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('This Week',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4)),
              const SizedBox(height: 14),

              ..._buildDayList(),

              const SizedBox(height: 24),

              // Info note
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('💡', style: TextStyle(fontSize: 15)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Go live on video for 40+ continuous minutes in one session to qualify. '
                            'Tap Collect to claim your daily 💎 diamonds. '
                            'Uncollected rewards expire at the end of the week.',
                        style: TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDayList() {
    final days = List<Map<String, dynamic>>.from(_week);
    while (days.length < 7) {
      days.add({
        'collected': false, 'is_today': false,
        'is_future': true, 'can_collect': false,
        'qualified': false, 'live_minutes': 0, 'mins_needed': 40,
      });
    }

    return List.generate(7, (i) {
      final day        = days[i];
      final date       = day['date'] as String? ?? '';
      final collected  = day['collected']   as bool? ?? false;
      final isToday    = day['is_today']    as bool? ?? false;
      final isFuture   = day['is_future']   as bool? ?? false;
      final canCollect = day['can_collect'] as bool? ?? false;
      final qualified  = day['qualified']   as bool? ?? false;
      final liveMin    = (day['live_minutes'] as num?)?.toInt() ?? 0;
      final minsNeeded = (day['mins_needed']  as num?)?.toInt() ?? 40;
      final diamonds   = (day['diamonds']     as num?)?.toInt() ?? 4000;
      final isCollecting = _collecting.contains(date);

      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _DayRow(
          dayName:      _dayNames[i],
          date:         date,
          diamonds:     diamonds,
          collected:    collected,
          isToday:      isToday,
          isFuture:     isFuture,
          canCollect:   canCollect,
          qualified:    qualified,
          liveMinutes:  liveMin,
          minsNeeded:   minsNeeded,
          isCollecting: isCollecting,
          onCollect:    canCollect ? () => _collect(date) : null,
        ),
      );
    });
  }
}

// ── Day Row ───────────────────────────────────────────────────────────────────

class _DayRow extends StatelessWidget {
  final String      dayName;
  final String      date;
  final int         diamonds;
  final bool        collected;
  final bool        isToday;
  final bool        isFuture;
  final bool        canCollect;
  final bool        qualified;
  final int         liveMinutes;
  final int         minsNeeded;
  final bool        isCollecting;
  final VoidCallback? onCollect;

  const _DayRow({
    required this.dayName,
    required this.date,
    required this.diamonds,
    required this.collected,
    required this.isToday,
    required this.isFuture,
    required this.canCollect,
    required this.qualified,
    required this.liveMinutes,
    required this.minsNeeded,
    required this.isCollecting,
    this.onCollect,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg, border, labelColor;

    if (collected) {
      bg         = const Color(0xFF27AE60).withOpacity(0.10);
      border     = const Color(0xFF27AE60).withOpacity(0.4);
      labelColor = const Color(0xFF27AE60);
    } else if (canCollect && isToday) {
      // Today AND can collect — bright gold with stronger border
      bg         = const Color(0xFFFFD700).withOpacity(0.12);
      border     = const Color(0xFFFFD700);
      labelColor = const Color(0xFFFFD700);
    } else if (canCollect) {
      bg         = const Color(0xFFFFD700).withOpacity(0.08);
      border     = const Color(0xFFFFD700).withOpacity(0.7);
      labelColor = const Color(0xFFFFD700);
    } else if (isToday) {
      // Today but not yet qualified — purple highlight
      bg         = const Color(0xFF6C3483).withOpacity(0.15);
      border     = const Color(0xFF9B59B6);
      labelColor = Colors.white;
    } else if (isFuture) {
      bg         = Colors.white.withOpacity(0.02);
      border     = Colors.white10;
      labelColor = Colors.white24;
    } else {
      // Past, not qualified
      bg         = Colors.transparent;
      border     = Colors.white10;
      labelColor = Colors.white38;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: border,
            width: (canCollect || isToday) ? 1.5 : 1),
        boxShadow: canCollect
            ? [BoxShadow(
            color:      const Color(0xFFFFD700).withOpacity(0.12),
            blurRadius: 10)]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Day name + today badge
              Expanded(
                child: Row(children: [
                  Text(dayName,
                      style: TextStyle(
                          color:      labelColor,
                          fontSize:   15,
                          fontWeight: FontWeight.w600)),
                  if (isToday) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color:        const Color(0xFF9B59B6).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border:       Border.all(
                            color: const Color(0xFF9B59B6).withOpacity(0.5)),
                      ),
                      child: const Text('Today',
                          style: TextStyle(
                              color: Color(0xFF9B59B6),
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ]),
              ),

              // Reward amount
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  diamonds.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ','),
                  style: TextStyle(
                      color:      labelColor,
                      fontSize:   13,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 4),
                const DiamondIcon(size: 13),
              ]),

              const SizedBox(width: 12),

              // Action: collected / collect button / lock / missed
              if (collected)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color:        const Color(0xFF27AE60).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border:       Border.all(
                        color: const Color(0xFF27AE60).withOpacity(0.4)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.check_circle, color: Color(0xFF27AE60), size: 14),
                    SizedBox(width: 4),
                    Text('Collected',
                        style: TextStyle(
                            color: Color(0xFF27AE60),
                            fontSize: 11, fontWeight: FontWeight.bold)),
                  ]),
                )
              else if (canCollect)
                GestureDetector(
                  onTap: isCollecting ? null : onCollect,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD700), Color(0xFFB8860B)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: isCollecting
                        ? const SizedBox(
                        width: 14, height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.black))
                        : const Text('Collect',
                        style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ),
                )
              else if (isFuture)
                  const Icon(Icons.lock_outline, color: Colors.white12, size: 20)
                else
                // Past, not qualified (missed)
                  const Icon(Icons.remove_circle_outline,
                      color: Colors.white24, size: 20),
            ],
          ),

          // Progress bar — show for non-future days that aren't collected
          if (!isFuture && !collected) ...[
            const SizedBox(height: 10),
            _ProgressBar(
              liveMinutes: liveMinutes,
              qualified:   qualified,
            ),
          ],
        ],
      ),
    );
  }
}

// ── Live minutes progress bar ─────────────────────────────────────────────────

class _ProgressBar extends StatelessWidget {
  final int  liveMinutes;
  final bool qualified;

  const _ProgressBar({required this.liveMinutes, required this.qualified});

  @override
  Widget build(BuildContext context) {
    final progress = (liveMinutes / 40).clamp(0.0, 1.0);
    final Color barColor = qualified
        ? const Color(0xFFFFD700)
        : const Color(0xFF9B59B6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value:           progress,
            minHeight:       5,
            backgroundColor: Colors.white10,
            valueColor:      AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          qualified
              ? '✓ $liveMinutes mins continuous — Qualified!'
              : 'Longest session: $liveMinutes / 40 mins',
          style: TextStyle(
              color:    qualified ? const Color(0xFFFFD700) : Colors.white38,
              fontSize: 11,
              fontWeight: qualified ? FontWeight.w600 : FontWeight.normal),
        ),
      ],
    );
  }
}
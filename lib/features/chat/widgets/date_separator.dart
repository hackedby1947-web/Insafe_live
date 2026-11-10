import 'package:flutter/material.dart';

import 'chat_colors.dart';
import 'chat_date_utils.dart';

/// Small centered glass pill between messages of different days:
/// "Today", "Yesterday", "9 Nov" or "9 Nov 2025".
class DateSeparator extends StatelessWidget {
  const DateSeparator({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final s = chatScale(context);
    return Padding(
      padding: EdgeInsets.only(top: 4 * s, bottom: 12 * s),
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 5 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xB31E1035),
            border: Border.all(color: ChatColors.purple.withValues(alpha: 0.4)),
          ),
          child: Text(
            formatDateSeparator(date),
            style: TextStyle(color: ChatColors.lavender, fontSize: 13 * s),
          ),
        ),
      ),
    );
  }
}

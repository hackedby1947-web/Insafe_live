import 'package:flutter/material.dart';

import 'chat_colors.dart';

/// "New Message" pill: purple gradient, glowing border, compose-plus icon.
class NewMessageButton extends StatelessWidget {
  const NewMessageButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = chatScale(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height:  50 * s,
        padding: EdgeInsets.symmetric(horizontal: 26 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            begin:  Alignment.topCenter,
            end:    Alignment.bottomCenter,
            colors: [Color(0xFF9B5CFF), Color(0xFF6A1FD6)],
          ),
          border: Border.all(color: const Color(0xFFC9A6FF), width: 1.3),
          boxShadow: [
            BoxShadow(color: ChatColors.violetHi.withValues(alpha: 0.55), blurRadius: 18),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.maps_ugc_outlined, color: Colors.white, size: 24 * s),
            SizedBox(width: 12 * s),
            Text(
              'New Message',
              style: TextStyle(
                color: Colors.white, fontSize: 16 * s, fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

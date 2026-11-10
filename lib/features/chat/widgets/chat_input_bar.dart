import 'package:flutter/material.dart';

import 'chat_colors.dart';
import 'glass_icon_button.dart';

/// Rounded glass container used by the input bar (and the voice-recording
/// rows): margin 12, radius 30, padding 8, translucent dark purple fill,
/// glowing purple border, SafeArea bottom.
class ChatInputShell extends StatelessWidget {
  const ChatInputShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = chatScale(context);
    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: 8 * s),
      child: Container(
        margin:  EdgeInsets.fromLTRB(12 * s, 4 * s, 12 * s, 0),
        padding: EdgeInsets.all(8 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30 * s),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end:   Alignment.bottomCenter,
            colors: [Color(0xD9241050), Color(0xE6140832)],
          ),
          border: Border.all(color: const Color(0xB39B6BFF), width: 1.3),
          boxShadow: [
            BoxShadow(color: ChatColors.violetHi.withValues(alpha: 0.45), blurRadius: 16),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// [+] [image] [gift] · Expanded pill (TextField + emoji) · [send/mic].
/// Single line ≈ 64 dp tall; grows only while the user types more lines
/// (max 5). All actions are the screen's existing handlers; with an empty
/// field the round button keeps the existing mic (voice message) action.
class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hasText,
    required this.sending,
    required this.onPlus,
    required this.onImage,
    required this.onGift,
    required this.onSend,
    required this.onMic,
  });

  final TextEditingController controller;
  final FocusNode             focusNode;
  final bool                  hasText;
  final bool                  sending;
  final VoidCallback          onPlus;
  final VoidCallback          onImage;
  final VoidCallback          onGift;
  final VoidCallback          onSend;
  final VoidCallback          onMic;

  @override
  Widget build(BuildContext context) {
    final s    = chatScale(context);
    // 32 / 42 dp (not 42 / 48): at 360 dp that leaves the text field room
    // (~117 dp) for "Type a message..." on one line.
    final btn  = 32 * s;
    final send = 42 * s;
    final gap  = 5 * s;
    final font = 14 * s;

    return ChatInputShell(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GlassIconButton(icon: Icons.add_rounded, size: btn, onTap: onPlus),
          SizedBox(width: gap),
          GlassIconButton(icon: Icons.image_outlined, size: btn, onTap: onImage),
          SizedBox(width: gap),
          GlassIconButton(
            icon:      Icons.card_giftcard_rounded,
            size:      btn,
            onTap:     onGift,
            iconColor: const Color(0xFF5A2E00),
            glow:      ChatColors.gold,
            gradient:  const LinearGradient(
              begin: Alignment.topCenter,
              end:   Alignment.bottomCenter,
              colors: [Color(0xFFFFE27A), Color(0xFFFFB627), Color(0xFFE38B00)],
            ),
          ),
          SizedBox(width: gap),
          // Pill: TextField fills it; emoji icon on the right.
          Expanded(
            child: Container(
              constraints: BoxConstraints(minHeight: send),
              padding: EdgeInsets.only(left: 10 * s, right: 2 * s),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24 * s),
                color: const Color(0x4D3A1A78),
                border: Border.all(color: ChatColors.borderSoft),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextField(
                      controller:   controller,
                      focusNode:    focusNode,
                      minLines:     1,
                      maxLines:     5,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      cursorColor:  ChatColors.lavender,
                      style: TextStyle(color: Colors.white, fontSize: font, height: 1.25),
                      decoration: chatFieldDecoration(
                        hint:     'Type a message...',
                        fontSize: font,
                        contentPadding: EdgeInsets.symmetric(vertical: 10 * s),
                      ),
                    ),
                  ),
                  // No emoji picker in the app: opens the keyboard (which
                  // has the system emoji panel).
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => focusNode.requestFocus(),
                    child: Padding(
                      padding: EdgeInsets.all(3 * s),
                      child: Icon(Icons.sentiment_satisfied_alt_rounded,
                          color: ChatColors.lavender, size: 22 * s),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: gap),
          // Send (or mic when empty) — purple → pink gradient with glow.
          GestureDetector(
            onTap: sending ? null : (hasText ? onSend : onMic),
            child: Container(
              width:  send,
              height: send,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: sending
                    ? null
                    : const LinearGradient(
                        begin: Alignment.topLeft,
                        end:   Alignment.bottomRight,
                        colors: [ChatColors.violet, ChatColors.pink],
                      ),
                color: sending ? Colors.white12 : null,
                border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
                boxShadow: sending
                    ? null
                    : [BoxShadow(color: ChatColors.pink.withValues(alpha: 0.5), blurRadius: 14)],
              ),
              child: sending
                  ? SizedBox(
                      width: 20 * s, height: 20 * s,
                      child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Icon(hasText ? Icons.send_rounded : Icons.mic_rounded,
                      color: Colors.white, size: 21 * s),
            ),
          ),
        ],
      ),
    );
  }
}

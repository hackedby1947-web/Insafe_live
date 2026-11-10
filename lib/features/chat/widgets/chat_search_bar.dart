import 'package:flutter/material.dart';

import 'chat_colors.dart';

/// Full-width pill search field (56 dp): lavender search icon + a
/// borderless single-line TextField that fills the pill.
class ChatSearchBar extends StatelessWidget {
  const ChatSearchBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode             focusNode;
  final ValueChanged<String>  onChanged;

  @override
  Widget build(BuildContext context) {
    final s = chatScale(context);
    return Container(
      height: 56 * s,
      padding: EdgeInsets.symmetric(horizontal: 18 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0x803A1A78), Color(0x66231050)],
        ),
        border: Border.all(color: ChatColors.border, width: 1.2),
        boxShadow: [
          BoxShadow(color: ChatColors.purple.withValues(alpha: 0.25), blurRadius: 14),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: ChatColors.lavender, size: 24 * s),
          SizedBox(width: 12 * s),
          Expanded(
            child: TextField(
              controller:  controller,
              focusNode:   focusNode,
              onChanged:   onChanged,
              maxLines:    1,
              textInputAction: TextInputAction.search,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: ChatColors.lavender,
              style: TextStyle(color: Colors.white, fontSize: 15.5 * s),
              decoration: chatFieldDecoration(
                hint:     'Search messages...',
                fontSize: 15.5 * s,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) => v.text.isEmpty
                ? const SizedBox.shrink()
                : GestureDetector(
                    onTap: () {
                      controller.clear();
                      onChanged('');
                    },
                    child: Padding(
                      padding: EdgeInsets.only(left: 8 * s),
                      child: Icon(Icons.close_rounded, color: ChatColors.lavender, size: 20 * s),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

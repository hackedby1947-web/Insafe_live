import 'package:flutter/material.dart';

import 'chat_colors.dart';

/// Right-aligned bubble for my messages: purple gradient (#7B2FF7 →
/// #A64DFF), radius 22, glossy top highlight, soft purple glow, thin
/// lighter border. [child] is the message content (text / image / voice /
/// gift); the time + read ticks sit bottom-right inside the bubble.
class MessageBubbleSent extends StatelessWidget {
  const MessageBubbleSent({
    super.key,
    required this.child,
    required this.time,
    required this.isRead,
    this.contentPadding,
  });

  final Widget      child;
  final String      time;
  /// Read → double cyan tick; otherwise a single grey tick (sent). The API
  /// has no separate "delivered" state.
  final bool        isRead;
  final EdgeInsets? contentPadding;

  /// Time + read ticks.
  Widget _meta(double s) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            time,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12 * s),
          ),
          SizedBox(width: 5 * s),
          Icon(
            isRead ? Icons.done_all_rounded : Icons.done_rounded,
            size:  16 * s,
            color: isRead ? ChatColors.tickRead : Colors.white.withValues(alpha: 0.6),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final s   = chatScale(context);
    final max = MediaQuery.sizeOf(context).width * 0.75;
    const r   = 22.0;

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r),
            gradient: ChatColors.sentGradient,
            border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1),
            boxShadow: [
              BoxShadow(color: const Color(0xFFA855F7).withValues(alpha: 0.45), blurRadius: 16),
            ],
          ),
          child: Stack(
            children: [
              // Glossy highlight on the top ~40 %.
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment:    Alignment.topCenter,
                  heightFactor: 0.4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(r - 1)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end:   Alignment.bottomCenter,
                      colors: [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)],
                    ),
                  ),
                ),
                ),
              ),
              Padding(
                padding: contentPadding ??
                    EdgeInsets.fromLTRB(16 * s, 10 * s, 14 * s, 8 * s),
                child: contentPadding == null
                    // Text / voice / gift: content left, time right, bubble
                    // as wide as the wider of the two.
                    ? IntrinsicWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            child,
                            SizedBox(height: 3 * s),
                            Align(alignment: Alignment.centerRight, child: _meta(s)),
                          ],
                        ),
                      )
                    // Media (image grid): no intrinsic sizing.
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          child,
                          SizedBox(height: 3 * s),
                          Padding(
                            padding: EdgeInsets.only(right: 6 * s),
                            child: _meta(s),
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
}

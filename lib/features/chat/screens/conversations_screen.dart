import 'dart:async';
import 'package:dexo_live/core/widgets/banner_ad_widget.dart';
import '../../../core/services/realtime_service.dart';
import '../../../core/di/injection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/chat_bloc.dart';
import '../models/dm_models.dart';
import '../widgets/chat_art.dart';
import '../widgets/chat_colors.dart';
import '../widgets/chat_list_item.dart';
import '../widgets/chat_search_bar.dart';
import '../widgets/glass_icon_button.dart';
import '../widgets/new_message_button.dart';
import 'chat_screen.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen>
    with WidgetsBindingObserver {
  StreamSubscription? _wsSub;

  // UI-only: filters the already-loaded conversations by name / last message.
  final _searchCtrl  = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<ChatBloc>().add(LoadConversationsEvent());
    // Listen for incoming DM messages via WS — refresh conversation list
    _wsSub = getIt<RealtimeService>().events.listen((event) {
      if (event.type == 'dm.message' && mounted) {
        context.read<ChatBloc>().add(LoadConversationsEvent());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<ChatBloc>().add(LoadConversationsEvent());
    }
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _openChat(DmUser user) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChatScreen(otherUser: user)),
      );

  // There is no "new chat" flow in the app yet: chats start from a
  // profile. TODO(chat): open a user picker here when one exists.
  void _newMessage() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Open someone\'s profile and tap Message to start a chat.'),
    ));
  }

  List<DmConversation> _filter(List<DmConversation> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((c) =>
        c.otherUser.username.toLowerCase().contains(q) ||
        (c.lastMessage?.body.toLowerCase().contains(q) ?? false)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = chatScale(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: ChatColors.bgTop,
        body: Stack(
          children: [
            const Positioned.fill(
              child: RepaintBoundary(child: CustomPaint(painter: _ListBackground())),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _header(s),
                  Padding(
                    padding: EdgeInsets.fromLTRB(16 * s, 4 * s, 16 * s, 14 * s),
                    child: ChatSearchBar(
                      controller: _searchCtrl,
                      focusNode:  _searchFocus,
                      onChanged:  (v) => setState(() => _query = v),
                    ),
                  ),
                  Expanded(child: _list(s)),
                  Padding(
                    padding: EdgeInsets.only(top: 10 * s, bottom: 16 * s),
                    child: NewMessageButton(onTap: _newMessage),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: const SafeArea(
          top: false,
          child: SizedBox(
            height: 60,
            child: Center(child: BannerAdWidget()),
          ),
        ),
      ),
    );
  }

  Widget _header(double s) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16 * s, 10 * s, 16 * s, 12 * s),
      child: Row(
        children: [
          // Widget-built chat bubble icon (no image asset).
          ChatHeaderIcon(size: 56 * s),
          SizedBox(width: 14 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Messages',
                    style: TextStyle(
                      color: Colors.white, fontSize: 27 * s, fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                ),
                SizedBox(height: 2 * s),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Chat, Connect & Share 💜',
                    style: TextStyle(color: ChatColors.lavender, fontSize: 14 * s),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10 * s),
          GlassIconButton(
            icon:  Icons.search_rounded,
            size:  44 * s,
            onTap: () => _searchFocus.requestFocus(),
          ),
          SizedBox(width: 10 * s),
          GlassIconButton(
            icon:  Icons.edit_square,
            size:  44 * s,
            onTap: _newMessage,
          ),
        ],
      ),
    );
  }

  Widget _list(double s) {
    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (p, c) =>
          p.conversations != c.conversations ||
          p.convsLoading != c.convsLoading ||
          p.convsError != c.convsError,
      builder: (context, state) {
        if (state.convsLoading && state.conversations.isEmpty) {
          return const Center(
              child: CircularProgressIndicator(color: ChatColors.violetHi));
        }

        if (state.convsError != null && state.conversations.isEmpty) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline, color: Colors.white38, size: 48),
              const SizedBox(height: 12),
              const Text('Could not load messages',
                  style: TextStyle(color: Colors.white54)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () =>
                    context.read<ChatBloc>().add(LoadConversationsEvent()),
                child: const Text('Retry'),
              ),
            ]),
          );
        }

        if (state.conversations.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ChatBubblesIllustration(width: 240 * s),
                SizedBox(height: 12 * s),
                Text('No messages yet',
                    style: TextStyle(
                        color: Colors.white, fontSize: 18 * s, fontWeight: FontWeight.bold)),
                SizedBox(height: 8 * s),
                Text(
                  'Follow someone and start a conversation\nfrom their profile.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ChatColors.lavenderLo, fontSize: 14 * s),
                ),
              ]),
            ),
          );
        }

        final items = _filter(state.conversations);
        final gap   = 12 * s;

        return RefreshIndicator(
          color: ChatColors.violetHi,
          onRefresh: () async =>
              context.read<ChatBloc>().add(LoadConversationsEvent()),
          child: LayoutBuilder(
            builder: (context, box) {
              final listH = items.length * (ChatListItem.height * s + gap);
              final illoW = (box.maxWidth * 0.78).clamp(0.0, 330.0).toDouble();
              // Illustration only below a short list (≤ 4 chats) and only
              // in real free space — never over conversations.
              final showIllo = items.length <= 4 &&
                  box.maxHeight - listH >=
                      ChatBubblesIllustration.heightFor(illoW) + 24 * s;
              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 14 * s),
                    sliver: SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => SizedBox(height: gap),
                      itemBuilder: (_, i) => ChatListItem(
                        conv:  items[i],
                        onTap: () => _openChat(items[i].otherUser),
                      ),
                    ),
                  ),
                  if (items.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: 40 * s),
                        child: Center(
                          child: Text('No chats match "$_query"',
                              style: TextStyle(
                                  color: ChatColors.lavenderLo, fontSize: 14 * s)),
                        ),
                      ),
                    ),
                  if (showIllo)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: ChatBubblesIllustration(width: illoW)),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// Dark purple gradient with soft purple glow / wave shapes (top-right and
/// bottom). Static.
class _ListBackground extends CustomPainter {
  const _ListBackground();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [ChatColors.bgTop, ChatColors.bgBottom],
        ).createShader(rect),
    );

    void glow(Offset c, double r, Color color) => canvas.drawCircle(
          c, r,
          Paint()
            ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
                .createShader(Rect.fromCircle(center: c, radius: r)),
        );

    final w = size.width, h = size.height;
    glow(Offset(w * 1.0, h * 0.02), w * 0.65, const Color(0x447B2FF7));
    glow(Offset(w * 0.5, h * 1.02), w * 0.80, const Color(0x447B2FF7));

    Path wave(double y0, double amp) => Path()
      ..moveTo(0, y0)
      ..quadraticBezierTo(w * 0.3, y0 - amp, w * 0.6, y0 + amp * 0.4)
      ..quadraticBezierTo(w * 0.85, y0 + amp, w, y0 - amp * 0.6)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave(h * 0.90, h * 0.03), Paint()..color = const Color(0x2A6A1FD6));
    canvas.drawPath(wave(h * 0.94, h * 0.025), Paint()..color = const Color(0x336A1FD6));

    // Top-right sweep.
    final sweep = Path()
      ..moveTo(w * 0.45, 0)
      ..quadraticBezierTo(w * 0.8, h * 0.08, w, h * 0.17)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(sweep, Paint()..color = const Color(0x1F8B5CF6));
  }

  @override
  bool shouldRepaint(_ListBackground oldDelegate) => false;
}

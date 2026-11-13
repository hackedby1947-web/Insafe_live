import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'dart:io';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_sound/flutter_sound.dart' hide AudioSource;
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';

import '../../chat/api/chat_api.dart';
import 'package:dexo_live/core/api/gift_api.dart';
import 'package:dexo_live/core/di/injection.dart';
import 'package:dexo_live/core/models/gift.dart';
import '../../../core/services/realtime_service.dart';
import '../models/dm_models.dart';
import '../widgets/chat_colors.dart';
import '../widgets/chat_date_utils.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/conversation_header.dart';
import '../widgets/date_separator.dart';
import '../widgets/message_bubble_received.dart';
import '../widgets/message_bubble_sent.dart';

class ChatScreen extends StatefulWidget {
  final DmUser otherUser;
  const ChatScreen({super.key, required this.otherUser});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl    = TextEditingController();
  final _focus   = FocusNode(); // input field (emoji icon focuses it)
  final _scroll  = ScrollController();
  final _picker  = ImagePicker();
  final _api     = ChatApi(client: getIt());
  final _recorder = FlutterSoundRecorder();
  bool _recorderReady = false;
  StreamSubscription? _wsSub;

  int?             _convId;
  List<DmMessage>  _messages   = [];
  bool             _loading    = true;
  bool             _loadingMore = false;
  bool             _hasMore    = true;
  int              _page       = 1;
  bool             _sending    = false;
  bool             _hasText    = false;
  String?          _error;
  List<File>       _pendingImages = []; // for multiple image selection

  // Voice recording state
  bool    _isRecording    = false;
  bool    _recordingReady = false;
  String? _recordingPath;
  int     _recordSeconds  = 0;
  Timer?  _recordTimer;

  @override
  void initState() {
    super.initState();
    _init();
    // Reactive send/mic button
    _ctrl.addListener(() {
      final hasText = _ctrl.text.trim().isNotEmpty;
      if (hasText != _hasText) setState(() => _hasText = hasText);
    });
    _scroll.addListener(() {
      // Load older messages when scrolled near the top. The list is reversed,
      // so the visual top is the END of the scroll range.
      final p = _scroll.position;
      if (p.pixels >= p.maxScrollExtent - 80 && !_loadingMore && _hasMore) {
        _loadMore();
      }
    });
  }

  static const _bgAsset = 'assets/images/level_bg.png';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(_bgAsset), context);
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    _scroll.dispose();
    if (_recorderReady) _recorder.closeRecorder();
    _recordTimer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final data   = await _api.findOrCreate(widget.otherUser.id);
      final convId = data['conversation_id'] as int;
      final msgs   = await _api.getMessages(convId, page: 1);
      if (!mounted) return;
      setState(() {
        _convId   = convId;
        _messages = msgs.reversed.toList();
        _hasMore  = msgs.length >= 20;
        _page     = 2;
        _loading  = false;
      });
      // No scroll on open: the reversed list already starts at the newest
      // message (was: animateTo(maxScrollExtent) → visible scroll from top).
      _listenWs();
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadMore() async {
    if (!_hasMore || _loadingMore || _convId == null) return;
    setState(() => _loadingMore = true);
    try {
      final msgs = await _api.getMessages(_convId!, page: _page);
      if (!mounted) return;
      final older = msgs.reversed.toList();
      setState(() {
        _messages    = [...older, ..._messages];
        _hasMore     = msgs.length >= 20;
        _page++;
        _loadingMore = false;
      });
      // No position fix needed: in the reversed list older messages are
      // added ABOVE (end of the scroll range), so the messages on screen stay
      // exactly where they are (the old "+ added * 60" guess made it jump).
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _listenWs() {
    _wsSub = getIt<RealtimeService>().events.listen((event) {
      if (event.type == 'dm.message') {
        try {
          final msg = DmMessage.fromJson(
              event.data['message'] as Map<String, dynamic>);
          if (msg.conversationId == _convId && mounted) {
            // At (or within ~150 dp of) the newest message → follow it.
            // Reading older messages → stay where you are.
            final atBottom = _isNearBottom();
            setState(() => _messages.add(msg));
            if (atBottom) _scrollToBottom();
          }
        } catch (_) {}
      }
    });
  }

  /// Newest message = offset 0 (the list is reversed). Short animation is
  /// only used for NEW messages (sent / received), never on open.
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients && _scroll.position.pixels > 0) {
        _scroll.animateTo(0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut);
      }
    });
  }

  /// True when the view is at the newest message or within ~150 dp of it.
  bool _isNearBottom() =>
      !_scroll.hasClients || _scroll.position.pixels <= 150;

  Future<void> _sendText() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _convId == null || _sending) return;
    _ctrl.clear();
    setState(() => _sending = true);
    try {
      final msg = await _api.sendText(_convId!, text);
      if (!mounted) return;
      setState(() { _messages.add(msg); _sending = false; });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to send: $e'),
        backgroundColor: const Color(0xFFE74C3C),
      ));
    }
  }

  Future<void> _pickImage() async {
    if (_convId == null) return;
    try {
      final files = await _picker.pickMultiImage(imageQuality: 80);
      if (files.isEmpty || !mounted) return;
      setState(() => _sending = true);
      if (files.length == 1) {
        // Single image — send as before
        final url = await _api.uploadImage(File(files[0].path));
        final msg = await _api.sendImage(_convId!, url);
        if (!mounted) return;
        setState(() { _messages.add(msg); _sending = false; });
      } else {
        // Multiple images — upload all and send as one message
        final urls = <String>[];
        for (final f in files) {
          urls.add(await _api.uploadImage(File(f.path)));
        }
        // Send first image as main, attach rest as extra_urls
        final msg = await _api.sendImages(_convId!, urls);
        if (!mounted) return;
        setState(() { _messages.add(msg); _sending = false; });
      }
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Image failed: $e'),
        backgroundColor: const Color(0xFFE74C3C),
      ));
    }
  }

  // ── Voice recording ──────────────────────────────────────────────────────

  Future<void> _startRecording() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Microphone permission denied'),
        backgroundColor: Color(0xFFE74C3C),
      ));
      return;
    }
    if (!_recorderReady) {
      await _recorder.openRecorder();
      _recorderReady = true;
    }
    final dir  = await getTemporaryDirectory();
    final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.aac';
    await _recorder.startRecorder(toFile: path, codec: Codec.aacADTS);
    setState(() {
      _isRecording    = true;
      _recordingReady = false;
      _recordingPath  = path;
      _recordSeconds  = 0;
    });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSeconds++);
    });
  }

  Future<void> _stopRecording() async {
    _recordTimer?.cancel();
    await _recorder.stopRecorder();
    if (mounted) setState(() {
      _isRecording    = false;
      _recordingReady = _recordSeconds >= 1; // min 1 second
    });
  }

  void _cancelRecording() {
    _recordTimer?.cancel();
    _recorder.stopRecorder();
    setState(() {
      _isRecording    = false;
      _recordingReady = false;
      _recordingPath  = null;
      _recordSeconds  = 0;
    });
  }

  Future<void> _sendVoice() async {
    if (_recordingPath == null || _convId == null) return;
    final path     = _recordingPath!;
    final duration = _recordSeconds;
    setState(() {
      _sending        = true;
      _recordingReady = false;
      _recordingPath  = null;
      _recordSeconds  = 0;
    });
    try {
      // rename to .aac for upload
      final url = await _api.uploadVoice(File(path), duration);
      final msg = await _api.sendVoice(_convId!, url, duration);
      if (!mounted) return;
      setState(() { _messages.add(msg); _sending = false; });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Voice failed: $e'),
        backgroundColor: const Color(0xFFE74C3C),
      ));
    }
  }

  void _showGiftPicker() {
    if (_convId == null) return;
    final convId = _convId!;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GiftPickerSheet(
        onGiftSent: (giftId, qty) async {
          Navigator.pop(context);
          setState(() => _sending = true);
          try {
            final res = await _api.sendGift(convId, giftId, qty);
            final msg = DmMessage.fromJson(
                res['message'] as Map<String, dynamic>);
            if (!mounted) return;
            setState(() { _messages.add(msg); _sending = false; });
            _scrollToBottom();
          } catch (e) {
            if (!mounted) return;
            setState(() => _sending = false);
          }
        },
        receiverName: widget.otherUser.username,
      ),
    );
  }

  String _fmtDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  /// "+" → the existing attachment actions (photo, voice, gift).
  void _showAttachSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A0B3D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        Widget item(IconData icon, String label, Color color, VoidCallback action) =>
            ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.2),
                child: Icon(icon, color: color),
              ),
              title: Text(label, style: const TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(sheetCtx);
                action();
              },
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              item(Icons.image_outlined, 'Photo', ChatColors.violetHi, _pickImage),
              item(Icons.mic_rounded, 'Voice message', ChatColors.pink, _startRecording),
              item(Icons.card_giftcard_rounded, 'Send gift', ChatColors.gold, _showGiftPicker),
            ]),
          ),
        );
      },
    );
  }

  // Calls / menu don't exist in the app yet.
  // TODO(chat): wire audio call, video call and the ⋮ menu when available.
  void _comingSoon(String what) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$what is coming soon'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Stack(
        children: [
          // Fixed background (outside the Scaffold, so the keyboard never
          // resizes / re-crops it). The podium sits behind the input bar.
          Positioned.fill(
            child: Image.asset(
              _bgAsset,
              fit:             BoxFit.cover,
              alignment:       Alignment.bottomCenter,
              gaplessPlayback: true,
              filterQuality:   FilterQuality.medium,
              cacheWidth:      (mq.size.width * mq.devicePixelRatio).round().clamp(1, 1080),
              errorBuilder: (_, __, ___) => const ColoredBox(color: ChatColors.bgTop),
            ),
          ),
          // Light overlay for text readability.
          const Positioned.fill(child: ColoredBox(color: Color(0x33000000))),
          Scaffold(
            backgroundColor: Colors.transparent,
            body: Column(children: [
              Expanded(
                child: Stack(children: [
                  Positioned.fill(child: _buildMessages()),
                  Positioned(
                    left: 0, right: 0, top: 0,
                    child: ConversationHeader(
                      user:        widget.otherUser,
                      onBack:      () => Navigator.maybePop(context),
                      // The API has no presence / typing data → no status
                      // line (shown automatically once statusText is set).
                      statusText:  null,
                      onAudioCall: () => _comingSoon('Audio call'),
                      onVideoCall: () => _comingSoon('Video call'),
                      onMenu:      () => _comingSoon('Chat menu'),
                    ),
                  ),
                ]),
              ),
              _buildInputBar(),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    final headerH = ConversationHeader.heightOf(context);
    final state = _buildMessagesInner(headerH);
    // Loading / error / empty views sit below the header too.
    return state is ListView
        ? state
        : Padding(padding: EdgeInsets.only(top: headerH), child: state);
  }

  Widget _buildMessagesInner(double headerH) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(
          color: ChatColors.violetHi));
    }
    if (_error != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.error_outline, color: Colors.white38, size: 48),
        const SizedBox(height: 8),
        Text(_error!, style: const TextStyle(color: Colors.white54, fontSize: 13),
            textAlign: TextAlign.center),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: _init, child: const Text('Retry')),
      ]));
    }
    if (_messages.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('👋', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 12),
        Text('Say hi to ${widget.otherUser.username}!',
            style: const TextStyle(color: ChatColors.lavender, fontSize: 14)),
      ]));
    }
    // reverse: true → the list starts at the BOTTOM (newest message) on the
    // very first frame; no scrolling on open. _messages stays oldest → newest;
    // only the index is mapped here (list index 0 = newest = _messages.last).
    // The padding keeps its visual sides (SliverPadding handles reverse).
    final n = _messages.length;
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: EdgeInsets.fromLTRB(12, headerH + 10, 12, 12),
      itemCount: n + (_loadingMore ? 1 : 0),
      itemBuilder: (_, i) {
        // Show spinner at top for loading older messages (last index when
        // reversed = visual top)
        if (_loadingMore && i == n) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: SizedBox(
              width: 20, height: 20,
              child: CircularProgressIndicator(
                  color: ChatColors.violetHi, strokeWidth: 2),
            )),
          );
        }
        final msgIndex = n - 1 - i; // chronological index in _messages
        final msg = _messages[msgIndex];
        final bubble = _MessageBubble(
          msg: msg,
          isMine: msg.senderId != widget.otherUser.id,
          other: widget.otherUser,
        );
        // Day separator above the oldest loaded message and wherever the
        // day changes. Computed from the current list (oldest → newest), so
        // prepending older pages never duplicates or misplaces it.
        final newDay = msgIndex == 0 ||
            !isSameDay(_messages[msgIndex - 1].createdAt, msg.createdAt);
        if (!newDay) return bubble;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [DateSeparator(date: msg.createdAt), bubble],
        );
      },
    );
  }

  Widget _buildInputBar() {
    // ── Recording active ──────────────────────────────────────────────────
    if (_isRecording) {
      return ChatInputShell(
        child: Row(children: [
          // Cancel
          GestureDetector(
            onTap: _cancelRecording,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.delete_outline, color: Color(0xFFE74C3C), size: 28),
            ),
          ),
          const SizedBox(width: 8),
          // Waveform + timer
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0x4D3A1A78),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: ChatColors.border),
              ),
              child: Row(children: [
                const _PulsingDot(),
                const SizedBox(width: 10),
                Text(_fmtDuration(_recordSeconds),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 14,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 10),
                const Expanded(child: _WaveformAnimation()),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          // Stop
          GestureDetector(
            onTap: _stopRecording,
            child: Container(
              width: 44, height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFE74C3C), shape: BoxShape.circle),
              child: const Icon(Icons.stop, color: Colors.white, size: 22),
            ),
          ),
        ]),
      );
    }

    // ── Recording ready to send ───────────────────────────────────────────
    if (_recordingReady) {
      return ChatInputShell(
        child: Row(children: [
          // Discard
          GestureDetector(
            onTap: _cancelRecording,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.delete_outline, color: Colors.white54, size: 26),
            ),
          ),
          const SizedBox(width: 8),
          // Preview player
          Expanded(
            child: _VoicePreviewPlayer(
              path: _recordingPath!,
              duration: _recordSeconds,
            ),
          ),
          const SizedBox(width: 8),
          // Send
          GestureDetector(
            onTap: _sending ? null : _sendVoice,
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _sending ? Colors.white12 : null,
                gradient: _sending
                    ? null
                    : const LinearGradient(
                        colors: [ChatColors.violet, ChatColors.pink]),
              ),
              child: _sending
                  ? const Padding(padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ]),
      );
    }

    // ── Normal input ──────────────────────────────────────────────────────
    return ChatInputBar(
      controller: _ctrl,
      focusNode:  _focus,
      hasText:    _hasText,
      sending:    _sending,
      onPlus:     _showAttachSheet,
      onImage:    _pickImage,
      onGift:     _showGiftPicker,
      onSend:     _sendText,
      onMic:      _startRecording,
    );
  }
}

// ── Message Bubble ────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final DmMessage msg;
  final bool isMine;
  final DmUser other;
  const _MessageBubble({required this.msg, required this.isMine, required this.other});

  @override
  Widget build(BuildContext context) {
    // Today "9:38 PM" · "Yesterday, 9:38 PM" · "9 Nov, 9:38 PM" ·
    // "9 Nov 2025, 9:38 PM".
    final time    = formatMessageTime(msg.createdAt);
    final content = msg.isGift   ? _GiftBubble(msg: msg, isMine: isMine)
                  : msg.isImage  ? _ImageBubble(msg: msg, isMine: isMine)
                  : msg.isVoice  ? _VoiceBubble(msg: msg, isMine: isMine)
                  :                _TextBubble(msg: msg, isMine: isMine);
    // Images get a thin frame instead of the text padding.
    final pad = msg.isImage ? const EdgeInsets.fromLTRB(5, 5, 5, 6) : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: isMine
          ? MessageBubbleSent(
              time:   time,
              isRead: msg.isRead,
              contentPadding: pad,
              child:  content,
            )
          // The app doesn't group messages → avatar on every received one.
          : MessageBubbleReceived(
              time:      time,
              avatarUrl: other.avatarUrl,
              initial:   other.username.isNotEmpty
                  ? other.username.characters.first.toUpperCase() : '?',
              contentPadding: pad,
              child:     content,
            ),
    );
  }
}

// ── Text Bubble ───────────────────────────────────────────────────────────────

class _TextBubble extends StatelessWidget {
  final DmMessage msg;
  final bool isMine;
  const _TextBubble({required this.msg, required this.isMine});

  // Detect URLs in text and split into parts
  List<_TextPart> _parseParts(String text) {
    final urlRegex = RegExp(
      r'(https?://[^\s]+)',
      caseSensitive: false,
    );
    final parts = <_TextPart>[];
    int last = 0;
    for (final match in urlRegex.allMatches(text)) {
      if (match.start > last) {
        parts.add(_TextPart(text.substring(last, match.start), false));
      }
      parts.add(_TextPart(match.group(0)!, true));
      last = match.end;
    }
    if (last < text.length) {
      parts.add(_TextPart(text.substring(last), false));
    }
    return parts.isEmpty ? [_TextPart(text, false)] : parts;
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text  = msg.body ?? '';
    final parts = _parseParts(text);
    final hasLinks = parts.any((p) => p.isLink);
    final s     = chatScale(context);
    final style = TextStyle(color: Colors.white, fontSize: 16 * s, height: 1.35);

    return hasLinks
        ? RichText(
            text: TextSpan(
              children: parts.map((p) {
                if (p.isLink) {
                  return WidgetSpan(
                    child: GestureDetector(
                      onTap: () => _openUrl(p.text),
                      child: Text(p.text,
                          style: style.copyWith(
                              color:      const Color(0xFF7FDBFF),
                              decoration: TextDecoration.underline,
                              decorationColor: const Color(0xFF7FDBFF))),
                    ),
                  );
                }
                return TextSpan(text: p.text, style: style);
              }).toList(),
            ),
          )
        : Text(text, style: style, softWrap: true);
  }
}

class _TextPart {
  final String text;
  final bool   isLink;
  const _TextPart(this.text, this.isLink);
}

// ── Image Bubble ──────────────────────────────────────────────────────────────

class _ImageBubble extends StatelessWidget {
  final DmMessage msg;
  final bool      isMine;
  const _ImageBubble({required this.msg, required this.isMine});

  void _openFullScreen(BuildContext context, int startIndex) {
    final urls = msg.imageUrls.isNotEmpty
        ? msg.imageUrls
        : [msg.body ?? ''];
    Navigator.of(context).push(PageRouteBuilder(
      opaque:       false,
      barrierColor: Colors.black87,
      pageBuilder:  (_, __, ___) => _DmFullScreenGallery(
        urls: urls, startIndex: startIndex),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final urls = msg.imageUrls.isNotEmpty
        ? msg.imageUrls
        : [msg.body ?? ''];

    return ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: urls.length == 1
              ? GestureDetector(
                  onTap: () => _openFullScreen(context, 0),
                  child: CachedNetworkImage(
                    imageUrl: urls[0],
                    width: 200, height: 200, fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      width: 200, height: 200,
                      color: const Color(0xFF2D1B4E),
                      child: const Center(
                        child: CircularProgressIndicator(
                            color: ChatColors.violetHi))),
                    errorWidget: (_, __, ___) => Container(
                      width: 200, height: 200,
                      color: const Color(0xFF2D1B4E),
                      child: const Icon(Icons.broken_image,
                          color: Colors.white38, size: 40)),
                  ),
                )
              // Multi-image grid
              : SizedBox(
                  width: 200,
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics:    const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount:   urls.length >= 3 ? 3 : 2,
                      crossAxisSpacing: 2, mainAxisSpacing: 2,
                      childAspectRatio: 1,
                    ),
                    itemCount:   urls.length.clamp(0, 6),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _openFullScreen(context, i),
                      child: Stack(fit: StackFit.expand, children: [
                        CachedNetworkImage(
                            imageUrl: urls[i], fit: BoxFit.cover),
                        if (i == 5 && urls.length > 6)
                          Container(
                            color: Colors.black54,
                            child: Center(
                              child: Text('+${urls.length - 6}',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
    );
  }
}

// ── DM Full Screen Gallery ────────────────────────────────────────────────────

class _DmFullScreenGallery extends StatefulWidget {
  final List<String> urls;
  final int          startIndex;
  const _DmFullScreenGallery({required this.urls, required this.startIndex});
  @override State<_DmFullScreenGallery> createState() => _DmFullScreenGalleryState();
}

class _DmFullScreenGalleryState extends State<_DmFullScreenGallery> {
  late int _current;
  @override void initState() { super.initState(); _current = widget.startIndex; }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.pop(context),
    child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Center(
          child: widget.urls.length == 1
              ? InteractiveViewer(
                  child: CachedNetworkImage(
                      imageUrl: widget.urls[0], fit: BoxFit.contain))
              : CarouselSlider(
                  options: CarouselOptions(
                    height:              MediaQuery.of(context).size.height,
                    viewportFraction:    1.0,
                    initialPage:         widget.startIndex,
                    enableInfiniteScroll: false,
                    onPageChanged: (i, _) => setState(() => _current = i),
                  ),
                  items: widget.urls.map((url) => InteractiveViewer(
                    child: CachedNetworkImage(
                        imageUrl: url, fit: BoxFit.contain),
                  )).toList(),
                ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8, right: 12,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                  color: Colors.black54, shape: BoxShape.circle),
              child: const Icon(Icons.close, color: Colors.white, size: 20),
            ),
          ),
        ),
        if (widget.urls.length > 1)
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 20,
            left: 0, right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.urls.length, (i) => Container(
                width: _current == i ? 16 : 6, height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: _current == i ? Colors.white : Colors.white38,
                  borderRadius: BorderRadius.circular(3),
                ),
              )),
            ),
          ),
      ]),
    ),
  );
}

// ── Voice Bubble ──────────────────────────────────────────────────────────────

class _VoiceBubble extends StatefulWidget {
  final DmMessage msg;
  final bool isMine;
  const _VoiceBubble({required this.msg, required this.isMine});

  @override
  State<_VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<_VoiceBubble> {
  final _player    = AudioPlayer();
  bool  _error     = false; // true when audio fails to load/play
  bool  _playing   = false;
  bool  _loading   = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _playSub;

  @override
  void initState() {
    super.initState();
    _posSub  = _player.positionStream.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _durSub  = _player.durationStream.listen((d) {
      if (d != null && mounted) setState(() => _duration = d);
    });
    _playSub = _player.playerStateStream.listen((s) {
      if (mounted) {
        setState(() => _playing = s.playing);
        if (s.processingState == ProcessingState.completed) {
          _player.seek(Duration.zero);
          setState(() { _playing = false; _position = Duration.zero; });
        }
      }
    });
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _playSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      await _player.pause();
      return;
    }
    setState(() { _loading = true; _error = false; });
    try {
      if (_player.processingState == ProcessingState.idle ||
          _player.processingState == ProcessingState.completed) {
        final url = widget.msg.body ?? '';
        if (url.isEmpty) throw Exception('No audio URL');
        // Set proper audio source with headers for CDN
        await _player.setAudioSource(
          AudioSource.uri(
            Uri.parse(url),
            headers: const {'Accept': 'audio/*'},
          ),
        );
      }
      await _player.play();
    } catch (e) {
      debugPrint('[VoiceBubble] play error: $e');
      if (mounted) setState(() => _error = true);
    }
    if (mounted) setState(() => _loading = false);
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final totalSecs = widget.msg.voiceDuration ?? _duration.inSeconds;
    final progress  = _duration.inMilliseconds > 0
        ? _position.inMilliseconds / _duration.inMilliseconds
        : 0.0;

    return SizedBox(
          width: 190,
          child: Row(children: [
            // Play/Pause button
            GestureDetector(
              onTap: _togglePlay,
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: _loading
                    ? const Padding(padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Icon(
                        _playing ? Icons.pause : Icons.play_arrow,
                        color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(width: 10),
            // Waveform + progress
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                      minHeight: 3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Time
                  Text(
                    _playing
                        ? '${_fmt(_position)} / ${_fmt(_duration)}'
                        : _fmt(Duration(seconds: totalSecs)),
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.mic, color: Colors.white54, size: 14),
          ]),
    );
  }
}

// ── Gift Bubble ───────────────────────────────────────────────────────────────

class _GiftBubble extends StatelessWidget {
  final DmMessage msg; final bool isMine;
  const _GiftBubble({required this.msg, required this.isMine});
  @override
  Widget build(BuildContext context) {
    final gift = msg.gift;
    return Row(mainAxisSize: MainAxisSize.min, children: [
            if (gift != null && gift.thumbnailUrl.isNotEmpty)
              CachedNetworkImage(imageUrl: gift.thumbnailUrl,
                  width: 48, height: 48, fit: BoxFit.contain,
                  errorWidget: (_, __, ___) =>
                      const Text('🎁', style: TextStyle(fontSize: 32)))
            else const Text('🎁', style: TextStyle(fontSize: 32)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(gift?.name ?? 'Gift', style: const TextStyle(
                  color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              if (msg.giftQuantity > 1)
                Text('x${msg.giftQuantity}', style: const TextStyle(
                    color: Color(0xFFFFD700), fontSize: 12)),
              Text('${msg.diamondValue} diamonds', style: TextStyle(
                  color: isMine ? Colors.white70 : ChatColors.lavender, fontSize: 11)),
            ]),
          ]);
  }
}

// ── Voice Preview Player (before sending) ─────────────────────────────────────

class _VoicePreviewPlayer extends StatefulWidget {
  final String path;
  final int    duration;
  const _VoicePreviewPlayer({required this.path, required this.duration});

  @override
  State<_VoicePreviewPlayer> createState() => _VoicePreviewPlayerState();
}

class _VoicePreviewPlayerState extends State<_VoicePreviewPlayer> {
  final _player = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((s) {
      if (mounted) {
        setState(() => _playing = s.playing);
        if (s.processingState == ProcessingState.completed) {
          _player.seek(Duration.zero);
          setState(() => _playing = false);
        }
      }
    });
  }

  @override
  void dispose() { _player.dispose(); super.dispose(); }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
    } else {
      if (_player.processingState == ProcessingState.idle) {
        await _player.setFilePath(widget.path);
      }
      await _player.play();
    }
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFF2D1B4E),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFF9B59B6)),
    ),
    child: Row(children: [
      GestureDetector(
        onTap: _toggle,
        child: Icon(
          _playing ? Icons.pause : Icons.play_arrow,
          color: Colors.white, size: 22),
      ),
      const SizedBox(width: 10),
      const Icon(Icons.mic, color: Color(0xFF9B59B6), size: 14),
      const SizedBox(width: 6),
      Text(_fmt(widget.duration),
          style: const TextStyle(color: Colors.white70, fontSize: 13)),
    ]),
  );
}

// ── Pulsing Dot (recording indicator) ────────────────────────────────────────

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _anim,
    child: Container(
      width: 10, height: 10,
      decoration: const BoxDecoration(
          color: Color(0xFFE74C3C), shape: BoxShape.circle),
    ),
  );
}

// ── Waveform Animation ────────────────────────────────────────────────────────

class _WaveformAnimation extends StatefulWidget {
  const _WaveformAnimation();
  @override
  State<_WaveformAnimation> createState() => _WaveformAnimationState();
}

class _WaveformAnimationState extends State<_WaveformAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 800))
      ..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => CustomPaint(
      size: const Size(double.infinity, 24),
      painter: _WaveformPainter(_ctrl.value),
    ),
  );
}

class _WaveformPainter extends CustomPainter {
  final double t;
  _WaveformPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9B59B6)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const bars  = 20;
    final gap   = size.width / bars;
    final heights = [0.3, 0.6, 1.0, 0.7, 0.4, 0.8, 0.5, 0.9, 0.3, 0.7,
                     0.6, 1.0, 0.4, 0.8, 0.5, 0.3, 0.9, 0.6, 0.7, 0.4];

    for (var i = 0; i < bars; i++) {
      final phase  = (t + i / bars) % 1.0;
      final height = size.height * heights[i] *
          (0.5 + 0.5 * (1 + (phase * 2 * 3.14159).truncateToDouble() % 1));
      final x = gap * i + gap / 2;
      canvas.drawLine(
        Offset(x, size.height / 2 - height / 2),
        Offset(x, size.height / 2 + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) => old.t != t;
}

// ── Gift Picker ───────────────────────────────────────────────────────────────

class _GiftPickerSheet extends StatefulWidget {
  final Future<void> Function(int giftId, int qty) onGiftSent;
  final String receiverName;
  const _GiftPickerSheet({required this.onGiftSent, required this.receiverName});

  @override
  State<_GiftPickerSheet> createState() => _GiftPickerSheetState();
}

class _GiftPickerSheetState extends State<_GiftPickerSheet> {
  List<Gift> _gifts   = [];
  Gift?      _selected;
  int        _qty     = 1;
  bool       _loading = true;
  String?    _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final gifts = await GiftApi(client: getIt()).getGifts();
      if (mounted) setState(() { _gifts = gifts; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.5,
      decoration: const BoxDecoration(
        color: Color(0xFF1A0A2E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(children: [
        Container(width: 40, height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: Colors.white24,
                borderRadius: BorderRadius.circular(2))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            const Text('🎁 ', style: TextStyle(fontSize: 18)),
            Text('Send gift to ${widget.receiverName}',
                style: const TextStyle(color: Colors.white, fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ]),
        ),
        const SizedBox(height: 8),
        const Divider(color: Colors.white12),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(
                  color: Color(0xFF9B59B6)))
              : _error != null
                  ? Center(child: Text(_error!,
                      style: const TextStyle(color: Colors.white38)))
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4, crossAxisSpacing: 8,
                              mainAxisSpacing: 8, childAspectRatio: 0.75),
                      itemCount: _gifts.length,
                      itemBuilder: (_, i) {
                        final g   = _gifts[i];
                        final sel = _selected?.id == g.id;
                        return GestureDetector(
                          onTap: () => setState(() => _selected = g),
                          child: Container(
                            decoration: BoxDecoration(
                              color: sel
                                  ? const Color(0xFF9B59B6).withOpacity(0.3)
                                  : const Color(0xFF2D1B4E),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: sel ? const Color(0xFF9B59B6)
                                      : Colors.transparent, width: 2),
                            ),
                            padding: const EdgeInsets.all(6),
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                              CachedNetworkImage(imageUrl: g.thumbnailUrl,
                                  height: 44,
                                  errorWidget: (_, __, ___) => const Text('🎁',
                                      style: TextStyle(fontSize: 28))),
                              const SizedBox(height: 4),
                              Text(g.name, style: const TextStyle(
                                  color: Colors.white, fontSize: 10),
                                  textAlign: TextAlign.center, maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              Text('${g.coinPrice}', style: const TextStyle(
                                  color: Color(0xFFFFD700), fontSize: 9)),
                            ]),
                          ),
                        );
                      },
                    ),
        ),
        if (_selected != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(color: Color(0xFF0F0A1A),
                border: Border(top: BorderSide(color: Colors.white12))),
            child: Row(children: [
              GestureDetector(
                onTap: () => setState(() { if (_qty > 1) _qty--; }),
                child: Container(width: 28, height: 28,
                    decoration: const BoxDecoration(color: Color(0xFF2D1B4E),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.remove, color: Colors.white, size: 16)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('$_qty', style: const TextStyle(
                    color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              GestureDetector(
                onTap: () => setState(() { if (_qty < 99) _qty++; }),
                child: Container(width: 28, height: 28,
                    decoration: const BoxDecoration(color: Color(0xFF2D1B4E),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.add, color: Colors.white, size: 16)),
              ),
              const SizedBox(width: 12),
              Text('${_selected!.coinPrice * _qty} coins',
                  style: const TextStyle(color: Color(0xFFFFD700),
                      fontSize: 14, fontWeight: FontWeight.bold)),
              const Spacer(),
              ElevatedButton(
                onPressed: () => widget.onGiftSent(_selected!.id, _qty),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9B59B6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 10),
                ),
                child: const Text('Send Gift',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ]),
          ),
      ]),
    );
  }
}
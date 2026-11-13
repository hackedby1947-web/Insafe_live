import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dexo_live/core/widgets/banner_ad_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/api/post_api.dart';
import '../profile/widgets/short_profile_sheet.dart';
import 'package:carousel_slider/carousel_slider.dart';
import '../../core/di/injection.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../core/widgets/framed_avatar.dart';
import 'widgets/discover_header.dart';
import 'widgets/discover_widgets.dart';

class NewsfeedScreen extends StatefulWidget {
  /// true when shown inside DiscoverScreen (which owns the only header).
  final bool embedded;
  const NewsfeedScreen({super.key, this.embedded = false});

  @override
  State<NewsfeedScreen> createState() => _NewsfeedScreenState();
}

class _NewsfeedScreenState extends State<NewsfeedScreen> {
  final _api        = getIt<PostApi>();
  final _scroll     = ScrollController();

  List<Map<String, dynamic>> _posts   = [];
  bool  _loading  = true;
  bool  _loadMore = false;
  bool  _hasMore  = true;
  int   _page     = 1;

  // Delete UI state: request in flight / deleted and collapsing out.
  final Set<int> _deleting = {};
  final Set<int> _removing = {};

  @override
  void initState() {
    super.initState();
    _load();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200
        && !_loadMore && _hasMore) {
      _loadMorePosts();
    }
  }

  Future<void> _load() async {
    setState(() { _loading = true; _page = 1; _hasMore = true; });
    try {
      final res = await _api.getFeed(page: 1);
      if (mounted) setState(() {
        _posts   = List<Map<String, dynamic>>.from(res['data'] as List);
        _hasMore = res['has_more'] as bool? ?? false;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMorePosts() async {
    if (!_hasMore || _loadMore) return;
    setState(() => _loadMore = true);
    try {
      final res = await _api.getFeed(page: _page + 1);
      final newPosts = List<Map<String, dynamic>>.from(res['data'] as List);
      if (mounted) setState(() {
        _page++;
        _posts.addAll(newPosts);
        _hasMore  = res['has_more'] as bool? ?? false;
        _loadMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadMore = false);
    }
  }

  Future<void> _toggleLike(int postId) async {
    try {
      final res = await _api.toggleLike(postId);
      if (mounted) setState(() {
        final idx = _posts.indexWhere((p) => p['id'] == postId);
        if (idx != -1) {
          _posts[idx]['is_liked']    = res['liked'];
          _posts[idx]['likes_count'] = res['likes_count'];
        }
      });
    } catch (_) {}
  }

  void _openComments(Map<String, dynamic> post) {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => _CommentsSheet(
        post:   post,
        postApi: _api,
        onCommentAdded: () => setState(() {
          final idx = _posts.indexWhere((p) => p['id'] == post['id']);
          if (idx != -1) {
            _posts[idx]['comments_count'] =
                (_posts[idx]['comments_count'] as int) + 1;
          }
        }),
      ),
    );
  }

  // ── Delete own post ─────────────────────────────────────────────────────

  String? get _myId {
    final auth = context.read<AuthBloc>().state;
    return auth is AuthAuthenticated ? '${auth.user.id}' : null;
  }

  void _openPostMenu(int id) {
    if (_deleting.contains(id) || _removing.contains(id)) return;
    showModalBottomSheet<void>(
      context:         context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _PostMenuSheet(
        onDelete: () {
          Navigator.pop(sheetCtx);
          _confirmDelete(id);
        },
      ),
    );
  }

  Future<void> _confirmDelete(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: DvColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: DvColors.purple.withValues(alpha: 0.45)),
        ),
        title: const Text('Delete this post?',
            style: TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Cancel',
                style: TextStyle(color: DvColors.soft)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Delete',
                style: TextStyle(
                    color: Color(0xFFFF4D5E), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) _deletePost(id);
  }

  Future<void> _deletePost(int id) async {
    if (_deleting.contains(id) || _removing.contains(id)) return;
    setState(() => _deleting.add(id));
    try {
      await _api.deletePost(id);
      if (!mounted) return;
      // Card collapses first; _onPostRemoved drops it from the list.
      setState(() {
        _deleting.remove(id);
        _removing.add(id);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting.remove(id));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(
              'Could not delete post: ${e.toString().replaceAll('Exception: ', '')}'),
          action: SnackBarAction(
            label:     'Retry',
            onPressed: () => _deletePost(id),
          ),
        ));
    }
  }

  void _onPostRemoved(int id) {
    if (!mounted) return;
    setState(() {
      _posts.removeWhere((p) => p['id'] == id);
      _removing.remove(id);
    });
  }

  // Same create-post flow the old yellow "+" button used.
  Future<void> _openCreatePost() async {
    final created = await context.push<bool>('/newsfeed/create');
    if (created == true) _load();
  }

  Widget _composer() {
    final auth = context.watch<AuthBloc>().state;
    final me   = auth is AuthAuthenticated ? auth.user : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
      child: FeedComposerCard(
        avatarUrl: me?.avatarUrl,
        name:      me?.displayName ?? me?.username ?? '',
        onTap:     _openCreatePost,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = RefreshIndicator(
      color:           Colors.white,
      backgroundColor: DvColors.purple,
      onRefresh:       _load,
      child: ListView.builder(
        controller: _scroll,
        physics:    const AlwaysScrollableScrollPhysics(),
        padding:    const EdgeInsets.only(top: 2, bottom: 20),
        itemCount:  1 + (_loading ? 1 : _posts.length + (_loadMore ? 1 : 0)),
        // Posts are keyed by id so removing one never hands its (collapsed)
        // state to the next card, and cards below keep their state.
        findChildIndexCallback: (key) {
          if (_loading || key is! ValueKey<int>) return null;
          final idx = _posts.indexWhere((p) => p['id'] == key.value);
          return idx < 0 ? null : idx + 1;
        },
        itemBuilder: (_, index) {
          if (index == 0) return _composer();
          final i = index - 1;
          if (_loading || i == _posts.length) {
            return Padding(
              padding: EdgeInsets.all(_loading ? 48 : 20),
              child: const Center(
                child: CircularProgressIndicator(
                    color: DvColors.violet, strokeWidth: 2),
              ),
            );
          }
          final post = _posts[i];
          final id   = post['id'] as int;
          final myId = _myId;
          final mine = myId != null &&
              '${(post['user'] as Map?)?['id']}' == myId;
          return _RemovablePost(
            key:       ValueKey<int>(id),
            removing:  _removing.contains(id),
            onRemoved: () => _onPostRemoved(id),
            child: _PostCard(
              post:       post,
              onLike:     () => _toggleLike(id),
              onComment:  () => _openComments(post),
              onUserTap:  (uid) => ShortProfileSheet.show(context, uid),
              isMine:     mine,
              deleting:   _deleting.contains(id),
              onMore:     () => _openPostMenu(id),
            ),
          );
        },
      ),
    );

    return Scaffold(
      // Inside Discover the parent paints the gradient background and header.
      backgroundColor: widget.embedded ? Colors.transparent : DvColors.bgTop,
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: DvColors.bgTop,
              foregroundColor: Colors.white,
              elevation:       0,
              title: const Text('Newsfeed',
                  style: TextStyle(
                      color:      Colors.white,
                      fontWeight: FontWeight.bold)),
            ),
      body: widget.embedded ? list : DiscoverBackground(child: list),
      // Feed er ekdom niche fixed banner ad
      bottomNavigationBar: const SafeArea(
        top: false,
        child: SizedBox(
          height: 60, // banner 50px + ektu gap
          child: Center(child: BannerAdWidget()),
        ),
      ),

    );
  }
}

// ── Post Card ─────────────────────────────────────────────────────────────────

class _PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final VoidCallback         onLike;
  final VoidCallback         onComment;
  final ValueChanged<String> onUserTap;
  final bool                 isMine;   // own post → "..." menu (Delete)
  final bool                 deleting; // delete request in flight
  final VoidCallback         onMore;

  const _PostCard({
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onUserTap,
    required this.isMine,
    required this.deleting,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final user    = post['user']    as Map<String, dynamic>?;
    final media   = post['media']   as List? ?? [];
    final caption = post['caption'] as String?;
    final isLiked = post['is_liked'] as bool? ?? false;
    final likes   = post['likes_count']    as int? ?? 0;
    final comments = post['comments_count'] as int? ?? 0;
    final preview = post['preview_comments'] as List? ?? [];
    final time    = post['created_at'] as String? ?? '';
    final name    = user?['display_name'] as String? ??
        user?['username'] as String? ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
      child: AbsorbPointer(
        absorbing: deleting,
        child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity:  deleting ? 0.55 : 1,
        child: GradientBorderBox(
        radius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 4, 10),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => onUserTap('${user?['id']}'),
                    child: _PostAvatar(user: user, name: name),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap:    () => onUserTap('${user?['id']}'),
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Fixed line height: emojis, Bengali and decorative
                          // Unicode names can't push the layout around.
                          Text(
                            name,
                            maxLines:  1,
                            softWrap:  false,
                            overflow:  TextOverflow.ellipsis,
                            strutStyle: const StrutStyle(
                              fontSize:        16,
                              height:          1.3,
                              forceStrutHeight: true,
                            ),
                            style: const TextStyle(
                                color:      Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize:   16),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            time,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: DvColors.soft, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Fixed 40×40 slot on every card so the header never shifts;
                  // only the owner gets the "..." button.
                  SizedBox(
                    width: 40, height: 40,
                    child: !isMine
                        ? null
                        : deleting
                            ? const Center(
                                child: SizedBox(
                                  width: 18, height: 18,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                ),
                              )
                            : IconButton(
                                onPressed: onMore,
                                padding:   EdgeInsets.zero,
                                tooltip:   'Post options',
                                icon: const Icon(Icons.more_horiz_rounded,
                                    color: Colors.white, size: 26),
                              ),
                  ),
                ],
              ),
            ),

            // Caption
            if (caption != null && caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: Text(caption,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 15, height: 1.4)),
              ),

            // Media
            if (media.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _MediaGrid(media: media),
                ),
              ),

            // Actions
            SizedBox(
              height: 48,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    // Like
                    GestureDetector(
                      onTap:    onLike,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            _LikeBadge(liked: isLiked),
                            const SizedBox(width: 8),
                            Text(compactCount(likes),
                                style: const TextStyle(
                                    color:      Colors.white,
                                    fontSize:   15,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Comment
                    GestureDetector(
                      onTap:    onComment,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 8),
                        child: Row(
                          children: [
                            Icon(Icons.chat_bubble_outline_rounded,
                                color: Colors.white.withValues(alpha: 0.9),
                                size: 22),
                            const SizedBox(width: 8),
                            Text(compactCount(comments),
                                style: const TextStyle(
                                    color:      Colors.white,
                                    fontSize:   15,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Share (own and other users' posts)
                    _ShareButton(post: post),
                  ],
                ),
              ),
            ),

            // Preview comments
            if (preview.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: preview.take(2).map((c) {
                    final cm = c as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: RichText(
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12.5),
                          children: [
                            TextSpan(
                              text: '${cm['username']} ',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color:      Colors.white),
                            ),
                            TextSpan(text: cm['body'] as String? ?? ''),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}

/// Fades + collapses a deleted post, then calls [onRemoved].
class _RemovablePost extends StatelessWidget {
  final bool         removing;
  final VoidCallback onRemoved;
  final Widget       child;
  const _RemovablePost({
    super.key,
    required this.removing,
    required this.onRemoved,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween:    Tween(begin: 1, end: removing ? 0 : 1),
      duration: const Duration(milliseconds: 260),
      curve:    Curves.easeInOut,
      onEnd:    removing ? onRemoved : null,
      child:    child,
      builder: (_, v, c) => ClipRect(
        child: Align(
          alignment:    Alignment.topCenter,
          heightFactor: v,
          child: Opacity(opacity: v, child: c),
        ),
      ),
    );
  }
}

/// Dark-glass sheet for the owner's "..." menu (Delete only).
class _PostMenuSheet extends StatelessWidget {
  final VoidCallback onDelete;
  const _PostMenuSheet({required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: GradientBorderBox(
          radius: 20,
          fill:   const Color(0xF21A0B3D),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                decoration: BoxDecoration(
                  color:        Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: Color(0xFFFF4D5E)),
                title: const Text('Delete post',
                    style: TextStyle(
                        color:      Color(0xFFFF4D5E),
                        fontSize:   15,
                        fontWeight: FontWeight.w600)),
                onTap: onDelete,
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fixed 52×52 slot so a backend frame (drawn 1.5× by FramedAvatar) never
/// changes the row height. Frame → FramedAvatar, otherwise a gradient ring.
class _PostAvatar extends StatelessWidget {
  final Map<String, dynamic>? user;
  final String                name;
  const _PostAvatar({required this.user, required this.name});

  @override
  Widget build(BuildContext context) {
    final avatar   = user?['avatar_url'] as String?;
    final frame    = user?['frame_url']  as String?;
    final hasFrame = frame != null && frame.isNotEmpty;
    final verified = user?['is_verified'] == true;

    return SizedBox(
      width: 52, height: 52,
      child: Stack(
        clipBehavior: Clip.none,
        alignment:    Alignment.center,
        children: [
          OverflowBox(
            minWidth: 0, minHeight: 0, maxWidth: 70, maxHeight: 70,
            child: hasFrame
                ? FramedAvatar(avatarUrl: avatar, frameUrl: frame, size: 44)
                : RingAvatar(url: avatar, name: name, size: 50),
          ),
          if (verified)
            Positioned(
              top: -1, right: -1,
              child: Container(
                width: 18, height: 18,
                decoration: BoxDecoration(
                  shape:    BoxShape.circle,
                  gradient: DvColors.pill,
                  border:   Border.all(color: DvColors.card, width: 1.5),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 11),
              ),
            ),
        ],
      ),
    );
  }
}

/// Opens the native share sheet with the post caption (or its public image
/// URL when there is no caption) plus the app's Play Store link. The app has
/// no post deep link, so the store link is built from the real package id.
class _ShareButton extends StatefulWidget {
  final Map<String, dynamic> post;
  const _ShareButton({required this.post});

  @override
  State<_ShareButton> createState() => _ShareButtonState();
}

class _ShareButtonState extends State<_ShareButton> {
  bool _busy = false;

  static String? _storeLink;

  static Future<String> _appLink() async {
    if (_storeLink != null) return _storeLink!;
    final info = await PackageInfo.fromPlatform();
    return _storeLink =
        'https://play.google.com/store/apps/details?id=${info.packageName}';
  }

  /// Share count only if the post data already carries one.
  int? get _shareCount {
    final v = widget.post['shares_count'] ?? widget.post['share_count'];
    return v is int ? v : null;
  }

  String _shareText(String appLink) {
    var caption = (widget.post['caption'] as String? ?? '').trim();
    if (caption.length > 300) {
      caption = '${caption.substring(0, 300).trimRight()}…';
    }
    if (caption.isNotEmpty) return '$caption\n$appLink';

    final media = widget.post['media'] as List? ?? const [];
    final url   = media.isNotEmpty ? (media.first as Map)['url'] : null;
    if (url is String && url.startsWith('https://')) {
      return '$url\n$appLink';
    }
    return appLink;
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final box    = context.findRenderObject() as RenderBox?;
      final origin = box != null && box.hasSize
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      final text = _shareText(await _appLink());
      await SharePlus.instance.share(
        ShareParams(text: text, sharePositionOrigin: origin),
      );
    } catch (_) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text("Couldn't open share")));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _shareCount;
    return GestureDetector(
      onTap:    _share,
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize:      MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.flip(
                flipX: true,
                child: Icon(Icons.reply_outlined,
                    color: Colors.white.withValues(alpha: 0.9), size: 24),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(compactCount(count),
                    style: const TextStyle(
                        color:      Colors.white,
                        fontSize:   15,
                        fontWeight: FontWeight.w500)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Existing heart like icon inside a small circle — gradient + filled when liked.
class _LikeBadge extends StatelessWidget {
  final bool liked;
  const _LikeBadge({required this.liked});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 28, height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: liked
            ? const LinearGradient(
                begin:  Alignment.topLeft,
                end:    Alignment.bottomRight,
                colors: [Color(0xFFFF6B8B), Color(0xFFE0245E)],
              )
            : null,
        color:  liked ? null : Colors.white.withValues(alpha: 0.08),
        border: liked
            ? null
            : Border.all(color: Colors.white.withValues(alpha: 0.25)),
        boxShadow: liked
            ? [
                BoxShadow(
                  color:      const Color(0xFFE0245E).withValues(alpha: 0.5),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(
        liked ? Icons.favorite : Icons.favorite_border,
        color: Colors.white,
        size:  16,
      ),
    );
  }
}

// ── Media Grid ────────────────────────────────────────────────────────────────

class _MediaGrid extends StatelessWidget {
  final List media;
  const _MediaGrid({required this.media});

  static const _placeholderRatio = 4 / 3;

  void _openFullScreen(BuildContext context, int startIndex) {
    final urls = media.map((m) => (m as Map)['url'] as String).toList();
    Navigator.of(context).push(PageRouteBuilder(
      opaque:           false,
      barrierColor:     Colors.black87,
      pageBuilder: (_, __, ___) => _FullScreenGallery(
        urls:       urls,
        startIndex: startIndex,
      ),
    ));
  }

  /// Real ratio when the post data has width/height, else a fixed ratio —
  /// either way the box size is known before the image loads (no jump).
  double _ratioOf(Map m) {
    final w = m['width'], h = m['height'];
    if (w is num && h is num && w > 0 && h > 0) {
      return (w / h).clamp(0.8, 1.91).toDouble();
    }
    return _placeholderRatio;
  }

  Widget _placeholder() => Container(
        color: const Color(0xFF2A1657),
        alignment: Alignment.center,
        child: Icon(Icons.image_outlined,
            color: Colors.white.withValues(alpha: 0.18), size: 36),
      );

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final dpr     = MediaQuery.devicePixelRatioOf(context);

    if (media.length == 1) {
      final m = media[0] as Map;
      return GestureDetector(
        onTap: () => _openFullScreen(context, 0),
        child: AspectRatio(
          aspectRatio: _ratioOf(m),
          child: CachedNetworkImage(
            imageUrl:      m['url'] as String,
            fit:           BoxFit.cover,
            width:         double.infinity,
            memCacheWidth: (screenW * dpr).round(),
            placeholder:   (_, __) => _placeholder(),
            errorWidget:   (_, __, ___) => _placeholder(),
          ),
        ),
      );
    }

    final cols = media.length >= 3 ? 3 : 2;
    return GridView.builder(
      shrinkWrap:  true,
      physics:     const NeverScrollableScrollPhysics(),
      padding:     EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount:   cols,
        crossAxisSpacing: 2,
        mainAxisSpacing:  2,
        childAspectRatio: 1,
      ),
      itemCount:   media.length.clamp(0, 6),
      itemBuilder: (_, i) {
        final url = (media[i] as Map)['url'] as String;
        return GestureDetector(
          onTap: () => _openFullScreen(context, i),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl:      url,
                fit:           BoxFit.cover,
                memCacheWidth: (screenW / cols * dpr).round(),
                placeholder:   (_, __) => _placeholder(),
                errorWidget:   (_, __, ___) => _placeholder(),
              ),
              if (i == 5 && media.length > 6)
                Container(
                  color: Colors.black54,
                  child: Center(
                    child: Text('+${media.length - 6}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 22,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ── Full Screen Gallery ───────────────────────────────────────────────────────

class _FullScreenGallery extends StatefulWidget {
  final List<String> urls;
  final int          startIndex;
  const _FullScreenGallery({required this.urls, required this.startIndex});

  @override
  State<_FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<_FullScreenGallery> {
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.startIndex;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // Carousel
            Center(
              child: widget.urls.length == 1
                  ? InteractiveViewer(
                      child: CachedNetworkImage(
                        imageUrl: widget.urls[0],
                        fit:      BoxFit.contain,
                      ),
                    )
                  : CarouselSlider(
                      options: CarouselOptions(
                        height:           MediaQuery.of(context).size.height,
                        viewportFraction: 1.0,
                        initialPage:      widget.startIndex,
                        enableInfiniteScroll: false,
                        onPageChanged: (i, _) =>
                            setState(() => _current = i),
                      ),
                      items: widget.urls.map((url) => InteractiveViewer(
                        child: CachedNetworkImage(
                          imageUrl: url,
                          fit:      BoxFit.contain,
                        ),
                      )).toList(),
                    ),
            ),

            // Close button
            Positioned(
              top:   MediaQuery.of(context).padding.top + 8,
              right: 12,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:  Colors.black54,
                    shape:  BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ),
            ),

            // Page indicator
            if (widget.urls.length > 1)
              Positioned(
                bottom: MediaQuery.of(context).padding.bottom + 20,
                left: 0, right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(widget.urls.length, (i) => Container(
                    width:  _current == i ? 16 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color:        _current == i
                          ? Colors.white
                          : Colors.white38,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  )),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Comments Sheet ────────────────────────────────────────────────────────────

class _CommentsSheet extends StatefulWidget {
  final Map<String, dynamic> post;
  final PostApi              postApi;
  final VoidCallback         onCommentAdded;

  const _CommentsSheet({
    required this.post,
    required this.postApi,
    required this.onCommentAdded,
  });

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _ctrl     = TextEditingController();
  final _scroll   = ScrollController();
  List<Map<String, dynamic>> _comments = [];
  bool _loading  = true;
  bool _posting  = false;
  bool _hasMore  = true;
  int  _page     = 1;

  @override
  void initState() {
    super.initState();
    _load();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 100
          && !_loading && _hasMore) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final res = await widget.postApi.getComments(
          widget.post['id'] as int, page: 1);
      final data = res['data'] as List? ?? [];
      if (mounted) setState(() {
        _comments = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _hasMore  = (res['last_page'] as int? ?? 1) > 1;
        _loading  = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loading = true);
    try {
      final res = await widget.postApi.getComments(
          widget.post['id'] as int, page: ++_page);
      final data = res['data'] as List? ?? [];
      if (mounted) setState(() {
        _comments.addAll(
            data.map((e) => Map<String, dynamic>.from(e as Map)));
        _hasMore = _page < (res['last_page'] as int? ?? 1);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _post() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _posting) return;
    setState(() => _posting = true);
    try {
      final res = await widget.postApi.addComment(
          widget.post['id'] as int, text);
      _ctrl.clear();
      if (mounted) setState(() {
        _comments.insert(0, Map<String, dynamic>.from(res));
        _posting = false;
      });
      widget.onCommentAdded();
    } catch (_) {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color:        Color(0xFF1A0A2E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
          Text('${widget.post['comments_count']} Comments',
              style: const TextStyle(
                  color:      Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize:   16)),
          const Divider(color: Colors.white12),
          Expanded(
            child: _loading && _comments.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFFFFD700)))
                : _comments.isEmpty
                    ? const Center(
                        child: Text('No comments yet',
                            style: TextStyle(color: Colors.white38)))
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        itemCount: _comments.length,
                        itemBuilder: (_, i) {
                          final c    = _comments[i];
                          final user = c['user'] as Map<String, dynamic>?;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius:          16,
                                  backgroundColor: const Color(0xFF2D1B4E),
                                  backgroundImage: user?['avatar_url'] != null
                                      ? CachedNetworkImageProvider(
                                          user!['avatar_url'] as String)
                                      : null,
                                  child: user?['avatar_url'] == null
                                      ? Text(
                                          (user?['username'] as String? ?? '?')
                                              .substring(0, 1)
                                              .toUpperCase(),
                                          style: const TextStyle(
                                              color:    Colors.white,
                                              fontSize: 11))
                                      : null,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user?['username'] as String? ?? '',
                                        style: const TextStyle(
                                          color:      Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize:   13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        c['body'] as String? ?? '',
                                        style: const TextStyle(
                                            color:    Colors.white70,
                                            fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          // Input
          SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 12, right: 12, top: 8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText:      'Write a comment…',
                        hintStyle:     const TextStyle(color: Colors.white38),
                        filled:        true,
                        fillColor:     const Color(0xFF2D1B4E),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                      onSubmitted: (_) => _post(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _post,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color:  Color(0xFF6C3483),
                        shape:  BoxShape.circle,
                      ),
                      child: _posting
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send,
                              color: Colors.white, size: 18),
                    ),
                  ),

                ],
              ),
            ),
          ),

        ],

      ),

    );
  }
}
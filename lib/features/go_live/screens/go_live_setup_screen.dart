import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../bloc/go_live_bloc.dart';
import '../../../core/api/leaderboard_api.dart';
import '../../../core/di/injection.dart';

// ── New palette (completely different from the old purple/gold theme) ──────
const _bg        = Color(0xFF0B0F14); // near-black slate
const _panel     = Color(0xFF141A21); // card surface
const _panelAlt  = Color(0xFF1C242D); // slightly lighter surface
const _stroke    = Color(0xFF2A333D); // hairline borders
const _accent    = Color(0xFF00E0B8); // teal — primary accent
const _accent2   = Color(0xFF6C8CFF); // periwinkle — secondary accent
const _live      = Color(0xFFFF5D73); // coral — "go live" action
const _warn      = Color(0xFFFF6B6B);
const _textMute  = Color(0xFF8B96A3);

class GoLiveSetupScreen extends StatefulWidget {
  const GoLiveSetupScreen({super.key});

  @override
  State<GoLiveSetupScreen> createState() => _GoLiveSetupScreenState();
}

class _GoLiveSetupScreenState extends State<GoLiveSetupScreen> {
  final _titleCtrl  = TextEditingController();
  final _picker     = ImagePicker();

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  void _showJoinAgencyDialog(BuildContext ctx) {
    final codeCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
          decoration: const BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _stroke,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _accent2.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.corporate_fare_rounded,
                        color: _accent2, size: 22),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Join an agency to go live',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Streaming needs an agency membership. Drop the code you were given below.',
                style: TextStyle(color: _textMute, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: codeCtrl,
                autofocus: true,
                style: const TextStyle(
                  color: Colors.white,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
                textCapitalization: TextCapitalization.characters,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: '• • • • • •',
                  hintStyle: const TextStyle(color: Color(0xFF3A4550)),
                  filled: true,
                  fillColor: _panelAlt,
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _accent2, width: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: const BorderSide(color: _stroke),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Not now',
                          style: TextStyle(color: _textMute)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        final code = codeCtrl.text.trim().toUpperCase();
                        if (code.isEmpty) return;
                        try {
                          final res = await getIt<LeaderboardApi>()
                              .requestJoinAgency(code);
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            final agencyName =
                                (res['agency'] as Map?)?['name'] ?? '';
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                              content: Text(
                                '⏳ Request sent to $agencyName! '
                                'You can go live once approved.',
                              ),
                              backgroundColor: _panelAlt,
                              duration: const Duration(seconds: 4),
                            ));
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            final msg = e.toString().contains('already')
                                ? 'Request already sent — waiting for approval.'
                                : 'Invalid agency code.';
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                              content: Text(msg),
                              backgroundColor: _warn,
                            ));
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent2,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Send request',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GoLiveBloc, GoLiveState>(
      listener: (ctx, state) {
        if (state.status == GoLiveStatus.success &&
            state.createdRoomId != null) {
          context.go(
            '/live/${state.createdRoomId}'
            '?host=true'
            '&token=${Uri.encodeComponent(state.agoraToken ?? '')}'
            '&channel=${Uri.encodeComponent(state.channelId ?? '')}'
            '${state.roomPasswordFromServer != null ? '&pwd=${Uri.encodeComponent(state.roomPasswordFromServer!)}' : ''}',
          );
        }
        if (state.status == GoLiveStatus.error &&
            (state.errorMessage?.contains('no_agency') == true ||
             state.errorMessage?.contains('agency') == true ||
             state.errorMessage?.contains('join an agency') == true)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            // Reset bloc state so it doesn't loop
            ctx.read<GoLiveBloc>().emit(
                state.copyWith(status: GoLiveStatus.idle));
            _showJoinAgencyDialog(ctx);
          });
          return;
        }
        if (state.status == GoLiveStatus.error) {
          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
            content:         Text(state.errorMessage ?? 'Failed to start'),
            backgroundColor: _warn,
          ));
          ctx.read<GoLiveBloc>().emit(state.copyWith(status: GoLiveStatus.idle));
        }
      },
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: BlocBuilder<GoLiveBloc, GoLiveState>(
            builder: (ctx, state) => Column(
              children: [
                // ── Custom top bar ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 18),
                        onPressed: () => context.pop(),
                      ),
                      const Spacer(),
                      const Text(
                        'Set up your stream',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),

                Expanded(
                  child: Stack(
                    children: [
                      ListView(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 130),
                        children: [
                          // ── Cover + title combined row ────────────────
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () => _pickThumbnail(ctx),
                                child: Container(
                                  width: 96,
                                  height: 96,
                                  decoration: BoxDecoration(
                                    color: _panel,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: _stroke,
                                      style: BorderStyle.solid,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(22),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        if (state.thumbnailFile != null)
                                          Image.file(state.thumbnailFile!,
                                              fit: BoxFit.cover)
                                        else if (state.thumbnailUrl != null)
                                          CachedNetworkImage(
                                            imageUrl: state.thumbnailUrl!,
                                            fit: BoxFit.cover,
                                          )
                                        else
                                          const Center(
                                            child: Icon(
                                              Icons.add_a_photo_rounded,
                                              color: _accent,
                                              size: 26,
                                            ),
                                          ),
                                        Positioned(
                                          right: 6,
                                          bottom: 6,
                                          child: Container(
                                            padding: const EdgeInsets.all(5),
                                            decoration: const BoxDecoration(
                                              color: _accent,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.camera_alt_rounded,
                                              size: 12,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text('COVER & TITLE',
                                        style: TextStyle(
                                          color: _textMute,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.2,
                                        )),
                                    const SizedBox(height: 8),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: _panel,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                        border: Border.all(color: _stroke),
                                      ),
                                      child: TextField(
                                        controller: _titleCtrl,
                                        maxLines: 3,
                                        minLines: 3,
                                        maxLength: 100,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14),
                                        onChanged: (v) => ctx
                                            .read<GoLiveBloc>()
                                            .add(GoLiveTitleChanged(v)),
                                        decoration: const InputDecoration(
                                          hintText:
                                              'Give your stream a title…',
                                          hintStyle:
                                              TextStyle(color: Color(0xFF3A4550)),
                                          border: InputBorder.none,
                                          contentPadding:
                                              EdgeInsets.all(12),
                                          counterStyle:
                                              TextStyle(color: Color(0xFF3A4550), fontSize: 10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 26),

                          // ── Stream type: pill switcher ────────────────
                          const _SectionTitle('FORMAT'),
                          const SizedBox(height: 10),
                          _FormatSwitch(
                            selected: state.type,
                            onSelect: (t) => ctx
                                .read<GoLiveBloc>()
                                .add(GoLiveTypeSelected(t)),
                          ),
                          const SizedBox(height: 26),

                          // ── Category: horizontal scroll rail ──────────
                          const _SectionTitle('CATEGORY'),
                          const SizedBox(height: 10),
                          _CategoryRail(
                            selected: state.category,
                            onSelect: (c) => ctx
                                .read<GoLiveBloc>()
                                .add(GoLiveCategorySelected(c)),
                          ),
                          const SizedBox(height: 26),

                          // ── Seat stepper (audio_board only) ───────────
                          if (state.type == 'audio_board') ...[
                            const _SectionTitle('SEATS'),
                            const SizedBox(height: 10),
                            _SeatStepper(
                              selected: state.seatCount,
                              onSelect: (count) => context
                                  .read<GoLiveBloc>()
                                  .add(GoLiveSeatCountChanged(count)),
                            ),
                            const SizedBox(height: 26),
                          ],

                          // ── Access row ─────────────────────────────────
                          const _SectionTitle('ACCESS'),
                          const SizedBox(height: 10),
                          _AccessRow(
                            isPrivate: state.isPrivate,
                            onChanged: (v) => ctx
                                .read<GoLiveBloc>()
                                .add(GoLivePrivacyChanged(v)),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            child: state.isPrivate
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: _panel,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                        border:
                                            Border.all(color: _stroke),
                                      ),
                                      child: TextField(
                                        style: const TextStyle(
                                            color: Colors.white),
                                        onChanged: (v) => ctx
                                            .read<GoLiveBloc>()
                                            .add(GoLivePasswordChanged(v)),
                                        obscureText: false,
                                        maxLength: 20,
                                        keyboardType:
                                            TextInputType.visiblePassword,
                                        decoration: const InputDecoration(
                                          hintText: 'Set a room password',
                                          hintStyle: TextStyle(
                                              color: Color(0xFF3A4550)),
                                          prefixIcon: Icon(
                                              Icons.key_rounded,
                                              color: _accent2,
                                              size: 18),
                                          border: InputBorder.none,
                                          contentPadding: EdgeInsets
                                              .symmetric(vertical: 14),
                                          helperText:
                                              'Share this with people you invite',
                                          helperStyle: TextStyle(
                                              color: _textMute,
                                              fontSize: 11),
                                        ),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          const SizedBox(height: 26),

                          // ── Tips banner ────────────────────────────────
                          _TipsBanner(type: state.type),
                        ],
                      ),

                      // ── Bottom action ────────────────────────────────
                      Positioned(
                        left: 0, right: 0, bottom: 0,
                        child: Container(
                          padding: EdgeInsets.fromLTRB(
                              18, 16, 18,
                              MediaQuery.of(context).padding.bottom + 16),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, _bg],
                              stops: [0.0, 0.35],
                            ),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            height: 58,
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: state.canStart
                                    ? () => ctx
                                        .read<GoLiveBloc>()
                                        .add(GoLiveStartEvent())
                                    : null,
                                child: AnimatedOpacity(
                                  duration:
                                      const Duration(milliseconds: 150),
                                  opacity: state.canStart ? 1 : 0.4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 18),
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(20),
                                      gradient: const LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [_live, Color(0xFFFF9457)],
                                      ),
                                      boxShadow: state.canStart
                                          ? [
                                              BoxShadow(
                                                color:
                                                    _live.withOpacity(0.35),
                                                blurRadius: 22,
                                                offset: const Offset(0, 10),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: state.status ==
                                            GoLiveStatus.creating
                                        ? const Center(
                                            child: SizedBox(
                                              width: 22,
                                              height: 22,
                                              child:
                                                  CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2.2,
                                              ),
                                            ),
                                          )
                                        : Row(
                                            children: [
                                              // Pulsing live dot inside a soft ring
                                              Container(
                                                width: 26,
                                                height: 26,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Colors.white
                                                      .withOpacity(0.18),
                                                ),
                                                child: Container(
                                                  width: 9,
                                                  height: 9,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: Colors.white,
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.white
                                                            .withOpacity(
                                                                0.8),
                                                        blurRadius: 8,
                                                        spreadRadius: 1,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              const Expanded(
                                                child: Text(
                                                  'Start streaming',
                                                  textAlign:
                                                      TextAlign.center,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 16,
                                                    fontWeight:
                                                        FontWeight.w800,
                                                    letterSpacing: 0.3,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                width: 30,
                                                height: 30,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Colors.black
                                                      .withOpacity(0.14),
                                                ),
                                                child: const Icon(
                                                  Icons
                                                      .arrow_forward_rounded,
                                                  color: Colors.white,
                                                  size: 16,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickThumbnail(BuildContext ctx) async {
    final xf = await _picker.pickImage(
      source:   ImageSource.gallery,
      maxWidth: 1280,
    );
    if (xf == null) return;
    // ignore: use_build_context_synchronously
    ctx.read<GoLiveBloc>().add(GoLiveThumbnailPicked(File(xf.path)));
  }
}

// ── New sub-widgets, styled to look nothing like the old ones ──────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          color: _textMute,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      );
}

/// Segmented pill switch for stream format — replaces the old vertical
/// list-card selector entirely.
class _FormatSwitch extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const _FormatSwitch({required this.selected, required this.onSelect});

  static const _types = [
    ('video',       Icons.videocam_rounded,      'Video'),
    ('audio_board', Icons.groups_2_rounded,      'Party room'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _stroke),
      ),
      child: Row(
        children: _types.map((t) {
          final isSelected = selected == t.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(t.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? _accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(t.$2,
                        size: 20,
                        color: isSelected ? Colors.black : _textMute),
                    const SizedBox(height: 4),
                    Text(
                      t.$3,
                      style: TextStyle(
                        color: isSelected ? Colors.black : _textMute,
                        fontSize: 12.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Horizontally scrolling category rail — replaces the old wrap-of-chips.
class _CategoryRail extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const _CategoryRail({required this.selected, required this.onSelect});

  static const _cats = [
    ('entertainment', '🎭'), ('music', '🎵'), ('gaming', '🎮'),
    ('talk', '💬'), ('dance', '💃'), ('sports', '⚽'),
    ('cooking', '🍳'), ('travel', '✈️'), ('fashion', '👗'),
    ('education', '📚'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final key        = _cats[i].$1;
          final isSelected = selected == key;
          return GestureDetector(
            onTap: () => onSelect(key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 68,
              decoration: BoxDecoration(
                color: isSelected ? _accent2.withOpacity(0.16) : _panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? _accent2 : _stroke,
                  width: isSelected ? 1.4 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_cats[i].$2, style: const TextStyle(fontSize: 22)),
                  const SizedBox(height: 6),
                  Text(
                    key[0].toUpperCase() + key.substring(1),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? Colors.white : _textMute,
                      fontSize: 9.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Stepper-style seat picker — replaces the old 4-box row.
class _SeatStepper extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const _SeatStepper({required this.selected, required this.onSelect});

  static const _options = [2, 4, 8, 12, 16];

  @override
  Widget build(BuildContext context) {
    final index = _options.indexOf(selected).clamp(0, _options.length - 1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _stroke),
      ),
      child: Row(
        children: [
          _StepBtn(
            icon: Icons.remove_rounded,
            enabled: index > 0,
            onTap: () => onSelect(_options[(index - 1).clamp(0, _options.length - 1)]),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  '$selected seats',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_options.length, (i) {
                    final active = i == index;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: active ? _accent : _stroke,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          _StepBtn(
            icon: Icons.add_rounded,
            enabled: index < _options.length - 1,
            onTap: () => onSelect(
                _options[(index + 1).clamp(0, _options.length - 1)]),
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  const _StepBtn(
      {required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _panelAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon,
            color: enabled ? Colors.white : _stroke, size: 18),
      ),
    );
  }
}

/// Compact single-row access control — replaces the old bordered card.
class _AccessRow extends StatelessWidget {
  final bool isPrivate;
  final ValueChanged<bool> onChanged;
  const _AccessRow({required this.isPrivate, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => onChanged(!isPrivate),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _stroke),
        ),
        child: Row(
          children: [
            Icon(
              isPrivate ? Icons.shield_rounded : Icons.travel_explore_rounded,
              color: isPrivate ? _accent2 : _accent,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isPrivate ? 'Private stream' : 'Anyone can join',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Switch.adaptive(
              value: isPrivate,
              activeColor: _accent2,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tips banner — a slim horizontal-icon banner instead of the old bullet list card.
class _TipsBanner extends StatelessWidget {
  final String type;
  const _TipsBanner({required this.type});

  @override
  Widget build(BuildContext context) {
    final tip = switch (type) {
      'video' =>
        'Good lighting and an active chat keep viewers around longer.',
      'audio' =>
        'A quiet room and headphones make a big difference in audio quality.',
      _ =>
        'Invite up to 16 speakers on stage — tap any empty seat to invite someone.',
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _accent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _accent.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome_rounded, color: _accent, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tip,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

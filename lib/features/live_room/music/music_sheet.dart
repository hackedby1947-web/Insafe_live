import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'room_music_controller.dart';

/// audio_board_v3: music sheet for the host and seated admins.
/// Playlist, play/pause, previous/next, repeat, progress, music volume and
/// microphone volume. Same dark purple style as the rest of the room.
class MusicSheet extends StatefulWidget {
  final RoomMusicController controller;
  const MusicSheet({super.key, required this.controller});

  static Future<void> show(BuildContext context, RoomMusicController controller) {
    return showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => MusicSheet(controller: controller),
    );
  }

  @override
  State<MusicSheet> createState() => _MusicSheetState();
}

class _MusicSheetState extends State<MusicSheet> {
  static const _bg     = Color(0xFF1A0A2E);
  static const _card   = Color(0xFF2D1B4E);
  static const _accent = Color(0xFF9B59B6);
  static const _gold   = Color(0xFFFFD700);

  RoomMusicController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.loadPrefs();
    c.startProgress();
  }

  @override
  void dispose() {
    c.stopProgress();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.audio, allowMultiple: true);
      if (res == null) return;
      final skipped = c.addTracks(res.files);
      if (skipped > 0 && mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
          content: Text("Some files can't be used. Pick songs saved on this phone."),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(content: Text("Couldn't open your music files.")));
      }
    }
  }

  String _fmt(int ms) {
    final s = (ms ~/ 1000).clamp(0, 359999);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => Container(
        constraints: BoxConstraints(maxHeight: h * 0.82),
        decoration: const BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                      color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 12),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.music_note_rounded, color: _accent, size: 18),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text('Music',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Everyone in the room hears the music. Works with headphones too.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
              const SizedBox(height: 12),
              _nowPlaying(),
              if (c.error != null) ...[
                const SizedBox(height: 8),
                Text(c.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12)),
              ],
              const SizedBox(height: 12),
              _volume(Icons.music_note_rounded, 'Music volume', c.musicVolume, c.setMusicVolume),
              _volume(Icons.mic_rounded, 'Microphone volume', c.micVolume, c.setMicVolume),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pick,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add music from this phone'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 6),
              if (c.tracks.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Column(children: [
                    Icon(Icons.library_music_outlined, color: Colors.white24, size: 44),
                    SizedBox(height: 6),
                    Text('No songs yet', style: TextStyle(color: Colors.white38)),
                  ]),
                )
              else
                for (var i = 0; i < c.tracks.length; i++) _trackTile(i),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nowPlaying() {
    final dur = c.durationMs;
    final pos = c.positionMs.clamp(0, dur > 0 ? dur : 0);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6C3483)),
      ),
      child: Column(
        children: [
          Row(children: [
            Icon(c.playing && !c.paused ? Icons.equalizer : Icons.music_note,
                color: _gold, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(c.title ?? 'Pick a song below',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ),
          ]),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              activeTrackColor: _accent,
              inactiveTrackColor: Colors.white12,
              thumbColor: _gold,
            ),
            child: Slider(
              value: dur > 0 ? pos.toDouble() : 0,
              max: dur > 0 ? dur.toDouble() : 1,
              onChanged: (c.playing && dur > 0) ? (v) => c.seek(v.toInt()) : null,
            ),
          ),
          Row(children: [
            Text(_fmt(pos), style: const TextStyle(color: Colors.white38, fontSize: 10)),
            const Spacer(),
            Text(_fmt(dur), style: const TextStyle(color: Colors.white38, fontSize: 10)),
          ]),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              _ctrl(Icons.repeat_rounded, c.toggleRepeat, active: c.repeat, tip: 'Repeat'),
              _ctrl(Icons.skip_previous_rounded, c.tracks.isEmpty ? null : c.previous, tip: 'Previous'),
              _ctrl(c.playing && !c.paused ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  (c.tracks.isEmpty) ? null : () {
                    if (!c.playing && c.index < 0) {
                      c.playIndex(0);
                    } else {
                      c.togglePause();
                    }
                  },
                  big: true, tip: 'Play / Pause'),
              _ctrl(Icons.skip_next_rounded, c.tracks.isEmpty ? null : c.next, tip: 'Next'),
              _ctrl(Icons.stop_rounded, c.playing ? c.stop : null, tip: 'Stop'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ctrl(IconData icon, VoidCallback? onTap, {bool big = false, bool active = false, String? tip}) {
    final color = onTap == null
        ? Colors.white24
        : active ? _gold : Colors.white;
    return IconButton(
      tooltip: tip,
      onPressed: onTap,
      iconSize: big ? 34 : 24,
      icon: big
          ? Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(color: Color(0xFF6C3483), shape: BoxShape.circle),
              child: Icon(icon, color: color),
            )
          : Icon(icon, color: color),
    );
  }

  Widget _volume(IconData icon, String label, int value, Future<void> Function(int) onChanged) {
    return Row(children: [
      Icon(icon, color: Colors.white54, size: 18),
      const SizedBox(width: 6),
      Flexible(
        flex: 2,
        child: Text(label,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ),
      Expanded(
        flex: 3,
        child: Slider(
          value: value.toDouble(),
          max: 100,
          activeColor: _accent,
          inactiveColor: Colors.white12,
          onChanged: (v) => onChanged(v.round()),
        ),
      ),
      SizedBox(
        width: 30,
        child: Text('$value', textAlign: TextAlign.end,
            style: const TextStyle(color: Colors.white38, fontSize: 11)),
      ),
    ]);
  }

  Widget _trackTile(int i) {
    final t = c.tracks[i];
    final active = i == c.index;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(active && c.playing && !c.paused ? Icons.equalizer : Icons.music_note,
          color: active ? _gold : Colors.white38, size: 20),
      title: Text(t.name,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? _gold : Colors.white,
            fontSize: 13,
            fontWeight: active ? FontWeight.bold : FontWeight.normal,
          )),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline, color: Colors.white24, size: 18),
        onPressed: () => c.removeTrack(i),
      ),
      onTap: () => c.playIndex(i),
    );
  }
}

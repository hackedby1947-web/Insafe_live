import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voxa_rtc_engine/voxa_rtc_engine.dart'
    show AudioMixingStateType, AudioMixingReasonType;

import '../../../core/constants/live_constants.dart';
import '../../../core/services/agora_service.dart';

/// audio_board_v3: in-app music player for the host and seated admins.
///
/// Plays files picked from the phone through the RTC audio mixing API: the
/// music is MIXED INTO the published audio (every listener hears it) and
/// played locally to the host's headphones / speaker. It does not depend on
/// the microphone hearing the music, so it works with wired and Bluetooth
/// headphones too. Nothing is recorded or uploaded.
class RoomMusicController extends ChangeNotifier {
  RoomMusicController({required this.agora, required this.onPlayingChanged});

  final AgoraService agora;

  /// (playing, title) → the room sends music.state and updates the mini bar.
  final void Function(bool playing, String? title) onPlayingChanged;

  static const _kMusicVol = 'room_music_volume';
  static const _kMicVol   = 'room_mic_volume';

  final List<PlatformFile> tracks = [];
  int    index     = -1;
  bool   playing   = false; // a track is loaded (playing or paused)
  bool   paused    = false;
  bool   repeat    = false;
  int    musicVolume = LiveConstants.musicDefaultVolume;
  int    micVolume   = LiveConstants.micDefaultVolume;
  int    positionMs  = 0;
  int    durationMs  = 0;
  String? error;

  bool _autoPaused = false;   // paused by a phone call / mute, resume later
  bool _prefsLoaded = false;
  bool _disposed = false;
  Timer? _poll;
  DateTime? _lastEnd;

  String? get title => (index >= 0 && index < tracks.length)
      ? _niceName(tracks[index].name)
      : null;

  static String _niceName(String file) {
    final dot = file.lastIndexOf('.');
    return dot > 0 ? file.substring(0, dot) : file;
  }

  Future<void> loadPrefs() async {
    if (_prefsLoaded) return;
    _prefsLoaded = true;
    try {
      final p = await SharedPreferences.getInstance();
      musicVolume = p.getInt(_kMusicVol) ?? musicVolume;
      micVolume   = p.getInt(_kMicVol) ?? micVolume;
      await agora.setMicVolume(micVolume);
      _notify();
    } catch (_) {}
  }

  /// Adds picked files (only files with a local path; duplicates skipped).
  /// Returns how many could not be added.
  int addTracks(List<PlatformFile> files) {
    var skipped = 0;
    for (final f in files) {
      if (f.path == null || f.path!.isEmpty) {
        skipped++;
        continue;
      }
      if (tracks.any((t) => t.path == f.path)) continue;
      tracks.add(f);
    }
    _notify();
    return skipped;
  }

  void removeTrack(int i) {
    if (i < 0 || i >= tracks.length) return;
    if (i == index) {
      stop();
    } else if (i < index) {
      index--;
    }
    tracks.removeAt(i);
    _notify();
  }

  Future<bool> playIndex(int i) async {
    if (i < 0 || i >= tracks.length) return false;
    final path = tracks[i].path;
    if (path == null) return false;
    error = null;
    if (playing) {
      try { await agora.stopAudioMix(); } catch (_) {}
    }
    index = i;
    positionMs = 0;
    durationMs = 0;
    try {
      await agora.startAudioMix(path);
      await agora.setMusicVolume(musicVolume);
      playing = true;
      paused  = false;
      _autoPaused = false;
      if (kDebugMode) debugPrint('[MUSIC] playing track ${i + 1}/${tracks.length}');
      onPlayingChanged(true, title);
      _refreshProgress();
      _notify();
      return true;
    } catch (e) {
      playing = false;
      paused  = false;
      error   = "This file can't be played. Try another song (MP3, M4A, AAC, WAV).";
      if (kDebugMode) debugPrint('[MUSIC] start failed: ${e.runtimeType}');
      onPlayingChanged(false, null);
      _notify();
      return false;
    }
  }

  Future<void> togglePause() async {
    if (!playing) {
      if (index >= 0) await playIndex(index);
      return;
    }
    if (paused) {
      await agora.resumeAudioMix();
      paused = false;
      _autoPaused = false;
      onPlayingChanged(true, title);
    } else {
      await agora.pauseAudioMix();
      paused = true;
      onPlayingChanged(false, title);
    }
    _notify();
  }

  Future<void> next() async {
    if (tracks.isEmpty) return;
    await playIndex(index < 0 ? 0 : (index + 1) % tracks.length);
  }

  Future<void> previous() async {
    if (tracks.isEmpty) return;
    // past 3 s → restart the song, like every player
    if (positionMs > 3000 && index >= 0) {
      await seek(0);
      return;
    }
    await playIndex(index <= 0 ? tracks.length - 1 : index - 1);
  }

  /// Stops and releases the music (seat left, room left, muted by host...).
  Future<void> stop() async {
    if (!playing) return;
    playing = false;
    paused  = false;
    _autoPaused = false;
    positionMs = 0;
    try { await agora.stopAudioMix(); } catch (_) {}
    onPlayingChanged(false, null);
    _notify();
  }

  void toggleRepeat() {
    repeat = !repeat;
    _notify();
  }

  Future<void> seek(int ms) async {
    if (!playing) return;
    positionMs = ms;
    try { await agora.seekMusic(ms); } catch (_) {}
    _notify();
  }

  Future<void> setMusicVolume(int v) async {
    musicVolume = v.clamp(0, 100);
    if (playing) {
      try { await agora.setMusicVolume(musicVolume); } catch (_) {}
    }
    _notify();
    _save(_kMusicVol, musicVolume);
  }

  Future<void> setMicVolume(int v) async {
    micVolume = v.clamp(0, 100);
    try { await agora.setMicVolume(micVolume); } catch (_) {}
    _notify();
    _save(_kMicVol, micVolume);
  }

  /// A phone / WhatsApp call took the microphone: pause, resume afterwards.
  Future<void> pauseForInterruption() async {
    if (!playing || paused) return;
    await agora.pauseAudioMix();
    paused = true;
    _autoPaused = true;
    if (kDebugMode) debugPrint('[MUSIC] paused by an interruption');
    onPlayingChanged(false, title);
    _notify();
  }

  Future<void> resumeAfterInterruption() async {
    if (!playing || !paused || !_autoPaused) return;
    await agora.resumeAudioMix();
    paused = false;
    _autoPaused = false;
    if (kDebugMode) debugPrint('[MUSIC] resumed after the interruption');
    onPlayingChanged(true, title);
    _notify();
  }

  /// RTC mixing state → next song / repeat / error.
  void onMixingState(AudioMixingStateType state, AudioMixingReasonType reason) {
    if (!playing) return;
    if (state == AudioMixingStateType.audioMixingStateFailed) {
      error = "This song can't be played. Try another file.";
      playing = false;
      paused = false;
      onPlayingChanged(false, null);
      _notify();
      return;
    }
    final ended = state == AudioMixingStateType.audioMixingStateStopped &&
        (reason == AudioMixingReasonType.audioMixingReasonAllLoopsCompleted ||
            reason == AudioMixingReasonType.audioMixingReasonOneLoopCompleted);
    if (!ended) return;
    final now = DateTime.now();
    if (_lastEnd != null && now.difference(_lastEnd!) < const Duration(seconds: 1)) return;
    _lastEnd = now;
    playing = false; // the mix already stopped
    if (repeat) {
      playIndex(index);
    } else if (index < tracks.length - 1) {
      playIndex(index + 1);
    } else {
      positionMs = 0;
      agora.stopAudioMix(); // restores the chat scenario
      onPlayingChanged(false, null);
      _notify();
    }
  }

  // ── progress bar (only while the music sheet is open) ─────────────────────

  void startProgress() {
    _poll?.cancel();
    _poll = Timer.periodic(LiveConstants.musicProgressPoll, (_) => _refreshProgress());
    _refreshProgress();
  }

  void stopProgress() {
    _poll?.cancel();
    _poll = null;
  }

  Future<void> _refreshProgress() async {
    if (!playing || _disposed) return;
    try {
      final d = await agora.musicDurationMs();
      final p = await agora.musicPositionMs();
      if (d != durationMs || p != positionMs) {
        durationMs = d;
        positionMs = p;
        _notify();
      }
    } catch (_) {}
  }

  void _save(String key, int value) {
    SharedPreferences.getInstance().then((p) => p.setInt(key, value)).catchError((_) => true);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _poll?.cancel();
    super.dispose();
  }
}

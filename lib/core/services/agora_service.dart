import 'dart:async';

import 'package:voxa_rtc_engine/voxa_rtc_engine.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../constants/api_constants.dart';
import '../services/app_config_service.dart';

/// IMPORTANT: register this as a SINGLETON in injection.dart
///   getIt.registerLazySingleton<AgoraService>(() => AgoraService());
/// and pass getIt<AgoraService>() to LiveRoomBloc.
///
/// One engine lives for the whole app session. Switching rooms only
/// leaves the old channel and joins the new one (fast), it never
/// releases / recreates the engine.
class AgoraService {
  RtcEngine? _engine;
  bool   _initialized = false;
  String _initializedAppId = '';
  bool   _inChannel = false;

  /// null = engine not configured yet, true = video mode, false = audio mode
  bool? _modeVideo;

  /// Serialises initialize() calls so two rooms can never create two engines.
  Future<void> _initLock = Future.value();

  /// Non-null while dispose() (leave channel) is running.
  Completer<void>? _disposing;

  /// Bumped on every dispose/release. A join that started before the bump
  /// aborts instead of joining the old room after the user already left.
  int _epoch = 0;

  // State that lives on the shared engine and must be reset between rooms.
  bool _remoteAudioMuted = false;
  bool _audioMixing      = false;

  /// Host mic mute flag. While music is playing we keep the audio track
  /// published (so the song reaches viewers) and only silence the mic volume.
  bool _micMuted = false;

  /// Channel we are currently in. Events coming from any other channel
  /// (late events of the previous room) are ignored.
  String? _channelId;

  ValueChanged<int>?    onUserJoined;
  ValueChanged<int>?    onUserOffline;
  void Function(int uid, bool muted)? onRemoteVideoMuted;
  ValueChanged<int>?    onUserSpeaking;
  /// board_join_fix: a remote uid publishes audio (a broadcaster, not just present).
  ValueChanged<int>?    onRemotePublishing;
  VoidCallback?         onJoinedChannel;
  ValueChanged<String>? onError;

  // live_stability_v2: health callbacks (set by the active LiveRoomBloc).
  /// (connection state, reason) of the CURRENT channel.
  void Function(ConnectionStateType state, ConnectionChangedReasonType reason)? onConnectionState;
  /// Local microphone capture state.
  void Function(LocalAudioStreamState state, LocalAudioStreamReason reason)? onLocalAudioState;
  /// Local camera capture state (camera sources only, not screen share).
  void Function(LocalVideoStreamState state, LocalVideoStreamReason reason)? onLocalVideoState;
  /// Rejoined the current channel after a network loss.
  VoidCallback? onRejoined;
  /// The RTC token expires in ~30 s (willExpire = true) or already expired.
  void Function(bool willExpire)? onTokenNeeded;

  /// Last connection state Agora reported for the current channel.
  ConnectionStateType connectionState = ConnectionStateType.connectionStateDisconnected;
  /// Last local audio / video capture state.
  LocalAudioStreamState localAudioState = LocalAudioStreamState.localAudioStreamStateStopped;
  LocalVideoStreamState localVideoState = LocalVideoStreamState.localVideoStreamStateStopped;

  // audio_board_v3 ───────────────────────────────────────────────────────────
  /// Music file state (playing / paused / stopped / failed).
  void Function(AudioMixingStateType state, AudioMixingReasonType reason)? onMixingState;
  /// Microphone volume 0–100 (the "Microphone" slider; mic on = this gain).
  int _micVolume = 100;
  /// Muted by the host / an admin: NOTHING is published (mic and music),
  /// whatever the user taps.
  bool _serverMuted = false;
  bool get serverMuted => _serverMuted;
  /// The music scenario is active (audio rooms switch Chatroom → GameStreaming
  /// while music plays: Chatroom turns on DTX, which cuts music).
  bool _musicScenario = false;

  // Last join parameters, for a full re-join of the same channel.
  int  _lastUid    = 0;
  bool _lastIsHost = false;
  String? get channelId => _channelId;

  RtcEngine? get engine        => _engine;
  bool get isInitialized       => _initialized;
  bool get inChannel           => _inChannel;

  // ───────────────── INIT ─────────────────

  /// Call once when the feed opens (or at app start after login) so the
  /// first room join does not pay the engine-creation cost.
  Future<void> warmUp() async {
    try {
      await initialize(isVideo: true);
    } catch (e) {
      debugPrint('[Agora] warmUp failed: $e');
    }
  }

  Future<void> initialize({required bool isVideo}) {
    final run = _initLock.then((_) => _initializeLocked(isVideo: isVideo));
    // keep the chain alive even if this call throws
    _initLock = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  Future<void> _initializeLocked({required bool isVideo}) async {
    // Wait for the previous room's leaveChannel to finish
    await _disposing?.future;

    final currentAppId =
        AppConfigService.instance?.agoraAppId ?? ApiConstants.agoraAppId;

    // Engine already exists with the same App ID: reuse it.
    if (_initialized && _engine != null && _initializedAppId == currentAppId) {
      await _applyMode(isVideo);
      debugPrint('[Agora] Engine reused for new room. isVideo=$isVideo');
      return;
    }

    // First time, App ID changed, or a half-initialised engine: start clean.
    if (_engine != null) {
      final old = _engine!;
      _engine = null;
      _initialized = false;
      _modeVideo = null;
      try { await old.leaveChannel(); } catch (_) {}
      try { await old.release(); } catch (_) {}
    }

    if (isVideo) {
      final statuses = await [
        Permission.camera,
        Permission.microphone,
      ].request();

      if (statuses[Permission.camera] != PermissionStatus.granted ||
          statuses[Permission.microphone] != PermissionStatus.granted) {
        throw Exception('Camera and microphone permissions are required.');
      }
    } else {
      final status = await Permission.microphone.request();
      if (status != PermissionStatus.granted) {
        throw Exception('Microphone permission is required.');
      }
    }

    final engine = createAgoraRtcEngine();
    _engine = engine;

    debugPrint('[AgoraService] 🎙️ Initializing with App ID: $currentAppId');
    await engine.initialize(
      RtcEngineContext(
        appId: currentAppId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        logConfig: const LogConfig(level: LogLevel.logLevelWarn),
      ),
    );

    // EVENT HANDLERS (registered once; they call whatever callbacks the
    // currently active LiveRoomBloc has assigned)
    engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          debugPrint('[Agora] Joined channel: ${connection.channelId}');
          _inChannel = true;
          // A late success for a room we already left must not mark the
          // current room as joined.
          if (connection.channelId != _channelId) return;
          onJoinedChannel?.call();
        },

        onLeaveChannel: (connection, stats) {
          debugPrint('[Agora] Left channel');
          _inChannel = false;
        },

        onAudioMixingStateChanged: (state, reason) {
          debugPrint('[Agora] mixing state=$state reason=$reason');
          onMixingState?.call(state, reason); // audio_board_v3: music player
        },

        onUserJoined: (connection, remoteUid, elapsed) {
          if (connection.channelId != _channelId) return; // old room event
          debugPrint('[Agora] Remote joined: $remoteUid');
          onUserJoined?.call(remoteUid);
        },

        onUserOffline: (connection, remoteUid, reason) {
          if (connection.channelId != _channelId) return; // old room event
          debugPrint('[Agora] Remote left: $remoteUid');
          onUserOffline?.call(remoteUid);
        },

        // board_join_fix: a remote user really PUBLISHES audio. (voxa reports
        // onUserJoined for every participant, audience included — that is
        // presence, not publishing.)
        onRemoteAudioStateChanged: (connection, remoteUid, state, reason, elapsed) {
          if (connection.channelId != _channelId) return; // old room event
          if (state == RemoteAudioState.remoteAudioStateDecoding) {
            onRemotePublishing?.call(remoteUid);
          }
        },

        onRemoteVideoStateChanged:
            (connection, remoteUid, state, reason, elapsed) {
          if (connection.channelId != _channelId) return; // old room event
          // state: 0=stopped, 1=starting, 2=decoding(playing), 3=frozen
          // reason: 5=remote muted, 6=remote unmuted
          debugPrint(
              '[Agora] RemoteVideoState uid=$remoteUid state=${state.index} reason=${reason.index}');

          if (state.index == 2) {
            onRemoteVideoMuted?.call(remoteUid, false);
          } else if (state.index == 0) {
            onRemoteVideoMuted?.call(remoteUid, true);
          } else if (reason.index == 5) {
            onRemoteVideoMuted?.call(remoteUid, true);
          } else if (reason.index == 6) {
            onRemoteVideoMuted?.call(remoteUid, false);
          }
        },

        // 🔥 SPEAKING DETECTION
        onAudioVolumeIndication:
            (connection, speakers, speakerNumber, totalVolume) {
          for (final speaker in speakers) {
            if ((speaker.volume ?? 0) > 30) {
              onUserSpeaking?.call(speaker.uid ?? 0);
            }
          }
        },

        onError: (err, msg) {
          debugPrint('[Agora] ❌ Error code=$err — $msg');
          onError?.call(msg);
        },

        onTokenPrivilegeWillExpire: (connection, token) {
          debugPrint('[Agora] ⚠️ Token will expire');
          // live_stability_v2: renew before it expires (was only logged).
          if (connection.channelId != _channelId) return;
          onTokenNeeded?.call(true);
        },

        onConnectionStateChanged: (connection, state, reason) {
          debugPrint('[Agora] 🔌 Connection state=$state reason=$reason');
          // live_stability_v2: report to the room (was only logged).
          if (connection.channelId != _channelId) return;
          connectionState = state;
          onConnectionState?.call(state, reason);
        },

        onRequestToken: (connection) {
          debugPrint('[Agora] 🔑 Token expired — need refresh');
          if (connection.channelId != _channelId) return;
          onTokenNeeded?.call(false);
        },

        // ── live_stability_v2 ────────────────────────────────────────────
        onRejoinChannelSuccess: (connection, elapsed) {
          if (kDebugMode) debugPrint('[LIVE-HEALTH] agora rejoined channel after ${elapsed}ms');
          if (connection.channelId != _channelId) return;
          onRejoined?.call();
        },

        onLocalAudioStateChanged: (connection, state, reason) {
          if (kDebugMode) debugPrint('[LIVE-HEALTH] agora local audio ${state.name} (${reason.name})');
          localAudioState = state;
          onLocalAudioState?.call(state, reason);
        },

        onLocalVideoStateChanged: (source, state, reason) {
          // Screen-share states are handled by the screen-share code.
          if (source != VideoSourceType.videoSourceCamera &&
              source != VideoSourceType.videoSourceCameraPrimary) {
            return;
          }
          if (kDebugMode) debugPrint('[LIVE-HEALTH] agora local video ${state.name} (${reason.name})');
          localVideoState = state;
          onLocalVideoState?.call(state, reason);
        },

        onAudioDeviceStateChanged: (deviceId, deviceType, deviceState) {
          // Headset / Bluetooth / earpiece changes (also during a phone call).
          if (kDebugMode) debugPrint('[LIVE-HEALTH] agora audio device ${deviceType.name} → ${deviceState.name}');
        },
      ),
    );

    await _applyMode(isVideo);

    // ENABLE SPEAKING DETECTION
    await engine.enableAudioVolumeIndication(
      interval: 200,
      smooth: 3,
      reportVad: true,
    );

    _initialized = true;
    _initializedAppId = currentAppId;

    debugPrint(
        '[Agora] Initialized. isVideo=$isVideo appId=${currentAppId.substring(0, 8)}...');
  }

  /// Switch the shared engine between video-room and audio-room settings.
  /// Does nothing if it is already in the requested mode (saves native calls
  /// on every swipe in the video feed).
  Future<void> _applyMode(bool isVideo) async {
    final e = _engine;
    if (e == null || _modeVideo == isVideo) return;

    if (isVideo) {
      await e.enableVideo();
      await e.enableAudio();
      // Music-friendly profile so songs are not treated as noise
      await e.setAudioProfile(
        profile: AudioProfileType.audioProfileMusicHighQualityStereo,
        scenario: AudioScenarioType.audioScenarioGameStreaming,
      );
      await e.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 960, height: 540),
          frameRate: 30,
          bitrate: 0,
          orientationMode: OrientationMode.orientationModeAdaptive,
          degradationPreference: DegradationPreference.maintainBalanced,
        ),
      );
    } else {
      await e.disableVideo();
      await e.enableAudio();
      await e.setAudioProfile(
        profile: AudioProfileType.audioProfileMusicHighQualityStereo,
        scenario: AudioScenarioType.audioScenarioChatroom,
      );
    }
    _modeVideo = isVideo;
  }

  // ───────────────── JOIN CHANNEL ─────────────────

  Future<void> joinChannel({
    required String token,
    required String channelId,
    required int uid,
    required bool isHost,
  }) async {
    // Never join while the previous room is still being left
    await _disposing?.future;

    final engine = _engine;
    if (!_initialized || engine == null) {
      debugPrint('[Agora] Cannot join — not initialized');
      return;
    }

    final epoch = _epoch;

    // Safety: if for any reason we are still in a channel, leave it first
    if (_inChannel) {
      try { await engine.leaveChannel(); } catch (_) {}
      _inChannel = false;
    }
    if (epoch != _epoch) return; // user already left this room

    await engine.setClientRole(
      role: isHost
          ? ClientRoleType.clientRoleBroadcaster
          : ClientRoleType.clientRoleAudience,
    );
    if (epoch != _epoch) return;

    // Remember which channel we are in so late events of old rooms are ignored
    _channelId = channelId;
    _lastUid    = uid;      // live_stability_v2: for rejoinChannel()
    _lastIsHost = isHost;
    connectionState = ConnectionStateType.connectionStateConnecting;

    await engine.joinChannel(
      token: token,
      channelId: channelId,
      uid: uid,
      options: ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        clientRoleType: isHost
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
        publishCameraTrack: isHost,
        publishMicrophoneTrack: isHost,
        autoSubscribeAudio: true,
        autoSubscribeVideo: true,
      ),
    );

    if (isHost) {
      await engine.startPreview();
    }

    debugPrint(
        '[Agora] joinChannel called. channel=$channelId uid=$uid isHost=$isHost');
  }

  // ───────────────── live_stability_v2: RECOVERY ─────────────────

  /// Give Agora a fresh token for the current channel.
  Future<void> renewToken(String token) async {
    final e = _engine;
    if (e == null || _channelId == null) return;
    await e.renewToken(token);
  }

  /// Re-applies what the user WANTS (not a default) after a call / resume /
  /// capture failure: capture on, mic muted or not, camera published or not.
  /// [rePublish] also re-sends the broadcaster role and publish options.
  Future<void> recoverLocalMedia({
    required bool micOn,
    required bool cameraOn,
    bool rePublish = false,
  }) async {
    final e = _engine;
    if (e == null || !_inChannel) return;
    await e.enableLocalAudio(true);
    if (rePublish) {
      await e.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
      await e.updateChannelMediaOptions(ChannelMediaOptions(
        clientRoleType:         ClientRoleType.clientRoleBroadcaster,
        publishMicrophoneTrack: true,
        publishCameraTrack:     cameraOn,
      ));
    }
    await muteLocalAudio(!micOn);
    if (_modeVideo == true) {
      if (cameraOn) {
        await e.enableLocalVideo(true);
        await muteLocalVideo(false);
      } else {
        await muteLocalVideo(true);
      }
    }
    if (kDebugMode) {
      debugPrint('[LIVE-HEALTH] agora media re-applied mic=$micOn camera=$cameraOn rePublish=$rePublish');
    }
  }

  /// Last-resort recovery: leave and join the SAME channel again with a fresh
  /// token (same uid and role as the last join).
  Future<void> rejoinChannel(String token) async {
    final channel = _channelId;
    if (channel == null || _engine == null) return;
    if (kDebugMode) debugPrint('[LIVE-HEALTH] agora full re-join of the channel');
    await joinChannel(token: token, channelId: channel, uid: _lastUid, isHost: _lastIsHost);
  }

  // ───────────────── CONTROLS ─────────────────

  Future<void> muteLocalAudio(bool muted) async {
    _micMuted = muted;
    final e = _engine;
    if (e == null) return;
    if (_serverMuted) {
      // audio_board_v3: muted by host/admin → nothing goes out (mic + music)
      await e.muteLocalAudioStream(true);
      return;
    }
    if (_audioMixing) {
      // While music plays: keep the track published, only silence the mic
      await e.muteLocalAudioStream(false);
      await e.adjustRecordingSignalVolume(muted ? 0 : _micVolume);
    } else {
      await e.muteLocalAudioStream(muted);
      await e.adjustRecordingSignalVolume(_micVolume);
    }
  }

  // ── audio_board_v3: mute by host/admin, volumes, listener-side mute ───────

  /// Muted by the host / an admin: stop publishing everything. Unmuting
  /// does NOT switch the mic on — the user's own mute state stays.
  Future<void> setServerMuted(bool muted) async {
    _serverMuted = muted;
    final e = _engine;
    if (e == null) return;
    if (muted) {
      await e.muteLocalAudioStream(true);
    } else {
      await muteLocalAudio(_micMuted); // back to the user's own choice
    }
  }

  /// Microphone volume 0–100 (applied while the mic is on).
  Future<void> setMicVolume(int volume) async {
    _micVolume = volume.clamp(0, 100);
    final e = _engine;
    if (e == null || _micMuted || _serverMuted) return;
    await e.adjustRecordingSignalVolume(_micVolume);
  }

  /// Music volume 0–100 for both the listeners and the local playout.
  Future<void> setMusicVolume(int volume) async {
    await _engine?.adjustAudioMixingVolume(volume.clamp(0, 100));
  }

  Future<int> musicDurationMs() async => await _engine?.getAudioMixingDuration() ?? 0;
  Future<int> musicPositionMs() async => await _engine?.getAudioMixingCurrentPosition() ?? 0;
  Future<void> seekMusic(int ms) async => _engine?.setAudioMixingPosition(ms);

  /// Listener side backstop: silence a user muted by the host/admin even if
  /// his own app ignores the flag (RTC cannot mute a remote user server-side).
  Future<void> setRemoteAudioMuted(int uid, bool muted) async {
    if (_engine == null || uid <= 0) return;
    await _engine!.muteRemoteAudioStream(uid: uid, mute: muted);
  }

  Future<void> muteLocalVideo(bool muted) async {
    await _engine?.muteLocalVideoStream(muted);

    if (muted) {
      await _engine?.stopPreview();
      // Stop publishing video track to remote users
      await _engine?.updateChannelMediaOptions(
        const ChannelMediaOptions(publishCameraTrack: false),
      );
    } else {
      await _engine?.startPreview();
      // Start publishing video track to remote users
      await _engine?.updateChannelMediaOptions(
        const ChannelMediaOptions(publishCameraTrack: true),
      );
    }
    debugPrint('[Agora] Camera ${muted ? "off" : "on"} — publishing=${!muted}');
  }

  // ── Voice Effects ─────────────────────────────────────────────────────────

  String? _activeVoiceEffect;
  String? get activeVoiceEffect => _activeVoiceEffect;

  /// Apply a voice effect preset. Pass null to turn off.
  Future<void> setVoiceEffect(String? effectKey) async {
    if (_engine == null) return;

    // Reset all effects first
    await _engine!.setVoiceConversionPreset(VoiceConversionPreset.voiceConversionOff);
    await _engine!.setAudioEffectPreset(AudioEffectPreset.audioEffectOff);
    await _engine!.setLocalVoicePitch(1.0);

    _activeVoiceEffect = effectKey;
    if (effectKey == null) return;

    switch (effectKey) {
      case 'child':
        await _engine!.setVoiceConversionPreset(VoiceConversionPreset.voiceChangerSweet);
        await _engine!.setLocalVoicePitch(1.7);
      case 'female':
        await _engine!.setVoiceConversionPreset(VoiceConversionPreset.voiceChangerSweet);
      case 'male':
        await _engine!.setVoiceConversionPreset(VoiceConversionPreset.voiceChangerSolid);
      case 'giant':
        await _engine!.setVoiceConversionPreset(VoiceConversionPreset.voiceChangerDarthVader);
        await _engine!.setLocalVoicePitch(0.6);
      case 'robot':
        await _engine!.setVoiceConversionPreset(VoiceConversionPreset.voiceChangerShinChan);
      case 'chipmunk':
        await _engine!.setLocalVoicePitch(1.9);
      case 'oldman':
        await _engine!.setVoiceConversionPreset(VoiceConversionPreset.voiceChangerBass);
        await _engine!.setLocalVoicePitch(0.75);
      case 'ktv':
        await _engine!.setAudioEffectPreset(AudioEffectPreset.roomAcousticsKtv);
      case 'ethereal':
        await _engine!.setAudioEffectPreset(AudioEffectPreset.roomAcousticsEthereal);
      case 'bass':
        await _engine!.setVoiceConversionPreset(VoiceConversionPreset.voiceChangerBass);
    }
  }

  Future<void> switchCamera() async {
    await _engine?.switchCamera();
  }

  Future<void> setSpeakerphone(bool speaker) async {
    await _engine?.setEnableSpeakerphone(speaker);
  }

  Future<void> setClientRole(bool isBroadcaster, {bool publishCamera = false}) async {
    final role = isBroadcaster
        ? ClientRoleType.clientRoleBroadcaster
        : ClientRoleType.clientRoleAudience;

    await _engine?.setClientRole(role: role);

    await _engine?.updateChannelMediaOptions(
      ChannelMediaOptions(
        clientRoleType:         role,
        // Only broadcasters can publish — audience cannot
        publishMicrophoneTrack: isBroadcaster,
        publishCameraTrack:     isBroadcaster ? publishCamera : false,
        autoSubscribeAudio:     true,
        autoSubscribeVideo:     true,
      ),
    );
    debugPrint('[Agora] setClientRole broadcaster=$isBroadcaster publishCamera=$publishCamera');
  }

  // ── Screen Share ────────────────────────────────────────────────────────

  bool _isScreenSharing = false;
  bool get isScreenSharing => _isScreenSharing;

  /// Start screen capture and publish as a secondary video track.
  /// On Android this captures the entire screen.
  /// On iOS requires Broadcast Extension (ReplayKit).
  Future<bool> startScreenShare() async {
    if (_engine == null || !_initialized) return false;
    try {
      await _engine!.startScreenCapture(
        const ScreenCaptureParameters2(
          captureAudio: false,
          captureVideo: true,
          videoParams: ScreenVideoParameters(
            dimensions: VideoDimensions(width: 1280, height: 720),
            frameRate: 15,
            bitrate: 1000,
          ),
        ),
      );
      await _engine!.updateChannelMediaOptions(
        const ChannelMediaOptions(
          publishScreenCaptureVideo: true,
          publishScreenCaptureAudio: false,
          publishCameraTrack:        false,
        ),
      );
      _isScreenSharing = true;
      debugPrint('[Agora] Screen share started');
      return true;
    } catch (e) {
      debugPrint('[Agora] Screen share error: $e');
      return false;
    }
  }

  Future<void> stopScreenShare() async {
    if (_engine == null) return;
    try {
      await _engine!.stopScreenCapture();
      await _engine!.updateChannelMediaOptions(
        const ChannelMediaOptions(
          publishScreenCaptureVideo: false,
          publishCameraTrack:        true,
        ),
      );
      _isScreenSharing = false;
      debugPrint('[Agora] Screen share stopped');
    } catch (e) {
      debugPrint('[Agora] Stop screen share error: $e');
    }
  }

  // ── Audio Mixing (music for all listeners) ──────────────────────────────

  Future<void> startAudioMix(String filePath) async {
    _audioMixing = true;
    final e = _engine;
    if (e == null) return;
    // audio_board_v3: audio rooms use the Chatroom scenario, which turns on
    // DTX (the encoder drops "quiet" frames — that cuts music). While music
    // plays, use the music scenario (no DTX, 128 kbps stereo profile is
    // already set), and restore Chatroom when it stops.
    if (_modeVideo == false && !_musicScenario) {
      try {
        await e.setAudioScenario(AudioScenarioType.audioScenarioGameStreaming);
        _musicScenario = true;
      } catch (_) {}
    }
    final r = await e.startAudioMixing(
      filePath: filePath,
      loopback: false, // false = audience hears it
      cycle:    1,
    );
    // debugPrint('[Agora] startAudioMixing result=$r');
    if (_serverMuted) {
      await e.muteLocalAudioStream(true); // muted by host/admin: music too
    } else if (_micMuted) {
      // keep track published so the song reaches viewers, mic itself silent
      await e.muteLocalAudioStream(false);
      await e.adjustRecordingSignalVolume(0);
    }
  }

  Future<void> _restoreChatScenario() async {
    if (!_musicScenario) return;
    _musicScenario = false;
    try {
      await _engine?.setAudioScenario(AudioScenarioType.audioScenarioChatroom);
    } catch (_) {}
  }

  Future<void> pauseAudioMix() async {
    await _engine?.pauseAudioMixing();
  }

  Future<void> resumeAudioMix() async {
    await _engine?.resumeAudioMixing();
  }

  Future<void> stopAudioMix() async {
    _audioMixing = false;
    await _engine?.stopAudioMixing();
    if (_micMuted) {
      await _engine?.adjustRecordingSignalVolume(_micVolume);
      await _engine?.muteLocalAudioStream(true);
    }
    await _restoreChatScenario(); // audio_board_v3
  }

  // ── PK opponent stream — second Agora engine ───────────────────────────────
  // We use a second RtcEngine instance to subscribe to the opponent's channel
  // while the main engine stays on the current room's channel.
  RtcEngine? _pkEngine;
  bool       _pkEngineActive = false;
  VoidCallback? onPkEngineReady;

  bool get pkEngineActive => _pkEngineActive;

  Future<void> startPkOpponentStream({
    required String channelId,
    required String token,
    required int    uid,
  }) async {
    await stopPkOpponentStream(); // clean up any previous
    try {
      _pkEngine = createAgoraRtcEngine();
      await _pkEngine!.initialize(RtcEngineContext(
        appId:         _initializedAppId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ));
      await _pkEngine!.setClientRole(role: ClientRoleType.clientRoleAudience);
      await _pkEngine!.enableVideo();
      await _pkEngine!.enableAudio();
      await _pkEngine!.joinChannel(
        token:     token,
        channelId: channelId,
        uid:       uid,
        options:   const ChannelMediaOptions(
          clientRoleType:        ClientRoleType.clientRoleAudience,
          autoSubscribeVideo:    true,
          autoSubscribeAudio:    true,
          publishMicrophoneTrack: false,
          publishCameraTrack:    false,
        ),
      );
      _pkEngineActive = true;
      _pkOpponentChannelId = channelId;
      _pkOpponentToken     = token;
      _pkOpponentUid       = uid;
      debugPrint('[Agora] PK second engine joined: channel=$channelId uid=$uid');
      // Notify listeners that PK engine is ready to render
      onPkEngineReady?.call();
    } catch (e) {
      debugPrint('[Agora] PK second engine error: $e');
      await _releasePkEngine();
    }
  }

  Future<void> stopPkOpponentStream() async {
    await _releasePkEngine();
    clearPkOpponentStream();
  }

  /// Releases the PK engine, but NEVER the main engine: if the SDK handed us
  /// the same instance for both, releasing it would kill the live room's
  /// engine and the next join would hang on "connecting".
  Future<void> _releasePkEngine() async {
    final pk = _pkEngine;
    _pkEngine = null;
    _pkEngineActive = false;
    if (pk == null || identical(pk, _engine)) return;
    try { await pk.leaveChannel(); } catch (_) {}
    try { await pk.release(); } catch (_) {}
  }

  /// Get remote video view from the PK (second) engine
  Widget pkRemoteVideoView(int uid) {
    if (_pkEngine == null || _pkOpponentChannelId == null) {
      return const SizedBox.shrink();
    }
    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: _pkEngine!,
        canvas: VideoCanvas(
          uid:        uid,
          renderMode: RenderModeType.renderModeHidden,
        ),
        connection: RtcConnection(channelId: _pkOpponentChannelId!),
      ),
    );
  }

  // ── PK opponent stream subscription ─────────────────────────────────────
  // Subscribe to opponent's channel without leaving the main channel.
  // Uses a separate RtcConnection for the opponent's channel.
  // This allows split-screen PK without interrupting the host's own stream.

  String? _pkOpponentChannelId;
  String? _pkOpponentToken;
  int?    _pkOpponentUid;

  String? get pkOpponentChannelId => _pkOpponentChannelId;
  String? get pkOpponentToken     => _pkOpponentToken;
  int?    get pkOpponentUid       => _pkOpponentUid;

  void setPkOpponentStream({
    required String channelId,
    required String token,
    required int    uid,
  }) {
    _pkOpponentChannelId = channelId;
    _pkOpponentToken     = token;
    _pkOpponentUid       = uid;
    debugPrint('[Agora] PK opponent stream set: channel=$channelId uid=$uid');
  }

  void clearPkOpponentStream() {
    _pkOpponentChannelId = null;
    _pkOpponentToken     = null;
    _pkOpponentUid       = null;
    debugPrint('[Agora] PK opponent stream cleared');
  }

  Future<void> leaveChannel() async {
    await _engine?.leaveChannel();
    _inChannel = false;
    debugPrint('[Agora] Left channel');
  }

  Future<void> startVideoPreview() async {
    await _engine?.startPreview();
  }

  Future<void> stopVideoPreview() async {
    await _engine?.stopPreview();
  }

  // ───────────────── VIDEO VIEWS ─────────────────

  Widget localVideoView() {
    if (_engine == null) return const SizedBox.shrink();

    return AgoraVideoView(
      controller: VideoViewController(
        rtcEngine: _engine!,
        canvas: const VideoCanvas(
          uid: 0,
          renderMode: RenderModeType.renderModeHidden,
          mirrorMode: VideoMirrorModeType.videoMirrorModeEnabled,
        ),
      ),
    );
  }

  Widget remoteVideoView(int uid, String channelId) {
    if (_engine == null) return const SizedBox.shrink();

    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: _engine!,
        canvas: VideoCanvas(
          uid: uid,
          renderMode: RenderModeType.renderModeHidden,
          mirrorMode: VideoMirrorModeType.videoMirrorModeEnabled,
        ),
        connection: RtcConnection(channelId: channelId),
      ),
    );
  }

  // ───────────────── MUTE ALL ─────────────────

  /// Mute/unmute all remote audio locally.
  /// This is client-side only — does not affect anyone else.
  Future<void> muteAllRemoteAudio(bool mute) async {
    if (_engine == null || !_initialized) return;
    await _engine!.muteAllRemoteAudioStreams(mute);
    _remoteAudioMuted = mute;
    debugPrint('[Agora] All remote audio ${mute ? 'muted' : 'unmuted'} locally');
  }

  // ───────────────── DISPOSE (leave room) ─────────────────
  // The engine is NEVER released between rooms. We only leave the channel and
  // reset per-room state, so the next room can join immediately.
  // Callbacks are NOT cleared: the next room's bloc assigns its own.

  Future<void> dispose() async {
    _epoch++; // aborts any join that is still in flight for the old room

    final done = Completer<void>();
    _disposing = done;

    try {
      final engine = _engine;
      _inChannel = false;
      _channelId = null; // ignore any late event from the room we just left
      connectionState = ConnectionStateType.connectionStateDisconnected; // live_stability_v2

      if (engine != null) {
        // 1) the only things the next join actually has to wait for
        try {
          // Bounded: with no network, leave can wait on the server, and the
          // next join / Retry waits for this dispose to finish.
          await engine.leaveChannel().timeout(const Duration(seconds: 3));
        } catch (e) {
          debugPrint('[Agora] leaveChannel error: $e');
        }
        try {
          await engine.stopPreview();
        } catch (_) {}

        // 2) reset state that would otherwise leak into the next room,
        //    only when it was actually changed (usually skipped)
        if (_remoteAudioMuted) {
          try { await engine.muteAllRemoteAudioStreams(false); } catch (_) {}
          _remoteAudioMuted = false;
        }
        if (_audioMixing) {
          try { await engine.stopAudioMixing(); } catch (_) {}
          _audioMixing = false;
        }
        // audio_board_v3: the next room starts without a host/admin mute and
        // with the normal audio-room scenario.
        _serverMuted = false;
        await _restoreChatScenario();
        if (_micMuted) {
          // restore mic volume so the next room does not start silent
          try { await engine.adjustRecordingSignalVolume(100); } catch (_) {}
          _micMuted = false;
        }
        if (_isScreenSharing) {
          try { await engine.stopScreenCapture(); } catch (_) {}
          _isScreenSharing = false;
        }
        if (_activeVoiceEffect != null) {
          try { await setVoiceEffect(null); } catch (_) {}
        }
      }

      _activeVoiceEffect = null;
      debugPrint('[Agora] ✅ Left channel, engine kept alive');
    } finally {
      done.complete();
      if (identical(_disposing, done)) _disposing = null;
    }
  }

  /// Hard release — call only when the app is fully exiting or on logout.
  /// Do NOT call this from LiveRoomBloc.close().
  Future<void> release() async {
    _epoch++;
    await _disposing?.future;
    await _releasePkEngine();
    clearPkOpponentStream();

    final engine = _engine;
    _engine           = null;
    _initialized      = false;
    _inChannel        = false;
    _channelId        = null;
    _modeVideo        = null;
    _initializedAppId = '';
    _remoteAudioMuted = false;
    _audioMixing      = false;
    _micMuted         = false;
    _isScreenSharing  = false;

    if (engine != null) {
      try { await engine.leaveChannel(); } catch (_) {}
      try { await engine.release(); } catch (_) {}
    }

    onUserJoined       = null;
    onUserOffline      = null;
    onRemoteVideoMuted = null;
    onUserSpeaking     = null;
    onJoinedChannel    = null;
    onError            = null;
    debugPrint('[Agora] Engine released');
  }
}
import 'package:flutter/material.dart';
import 'package:voxa_beauty/voxa_beauty.dart';
import 'package:voxa_rtc_engine/voxa_rtc_engine.dart';

/// Controls real-time beauty processing via the `voxa_beauty` package.
/// Wraps: skin smoothing, whitening, rosy tone, sharpness.
/// Must be called after AgoraService.initialize().
///
/// Public API is unchanged from the Agora version (every method still takes
/// the RtcEngine), so beauty_panel.dart and live_room_bloc.dart need no edits.
///
/// Beauty key: create one under "Beauty" in the VoxaRTC console, then build
/// with  --dart-define=VOXA_BEAUTY_KEY=vbk_xxxxxxxx
///  - no key        → camera goes out untouched (no beauty)
///  - free key      → smoothing, whitening (+ warmth, saturation)
///  - paid key      → also sharpen, rosy, clarity, face shaping, filters...
class BeautyService {
  static const String _beautyKey = String.fromEnvironment(
    'VOXA_BEAUTY_KEY',
    defaultValue: 'vbk_xwmpd21xcnmhtde0h8s1vetwdd',
  );

  VoxaBeauty? _beauty;
  RtcEngine?  _boundEngine;
  bool _keyApplied = false;

  bool _enabled = false;
  double _smoothness = 0.5; // 0.0 – 1.0
  double _whitening  = 0.5; // 0.0 – 1.0
  double _redness    = 0.1; // 0.0 – 1.0  → mapped to Voxa "rosy" (paid key)
  double _sharpness  = 0.3; // 0.0 – 1.0  → mapped to Voxa "sharpen" (paid key)

  bool   get isEnabled  => _enabled;
  double get smoothness => _smoothness;
  double get whitening  => _whitening;
  double get redness    => _redness;
  double get sharpness  => _sharpness;

  // ── Internal: one VoxaBeauty per engine instance ──────────────────────────

  Future<VoxaBeauty> _get(RtcEngine engine) async {
    // AgoraService can release/recreate the engine (App ID change) —
    // re-bind if the engine instance is different from last time.
    if (_beauty == null || !identical(_boundEngine, engine)) {
      _beauty      = VoxaBeauty(engine);
      _boundEngine = engine;
      _keyApplied  = false;
    }
    if (!_keyApplied && _beautyKey.isNotEmpty) {
      await _beauty!.setLicenseKey(_beautyKey);
      _beauty!.licenseStatus.listen((status) {
        if (status.isRefused) {
          debugPrint('[Beauty] ❌ key refused: ${status.code}');
        }
      });
      _keyApplied = true;
    }
    return _beauty!;
  }

  /// False on platforms voxa_beauty does not cover yet (iOS is "planned").
  /// Use it to hide the beauty toggle instead of showing one that does nothing.
  Future<bool> isSupported(RtcEngine engine) async =>
      (await _get(engine)).isSupported;

  // ── Enable / Disable ──────────────────────────────────────────────────────

  Future<void> enable(RtcEngine engine) async {
    final beauty = await _get(engine);
    if (!beauty.isSupported) {
      debugPrint('[Beauty] Not supported on this platform');
      return;
    }
    _enabled = true;
    try {
      await beauty.enable();
      await _apply(engine);
      debugPrint('[Beauty] Enabled');
    } catch (e) {
      _enabled = false;
      debugPrint('[Beauty] enable failed: $e');
    }
  }

  Future<void> disable(RtcEngine engine) async {
    _enabled = false;
    try {
      final beauty = await _get(engine);
      await beauty.disable();
      debugPrint('[Beauty] Disabled');
    } catch (e) {
      debugPrint('[Beauty] disable failed: $e');
    }
  }

  Future<void> toggle(RtcEngine engine) async {
    if (_enabled) {
      await disable(engine);
    } else {
      await enable(engine);
    }
  }

  // ── Adjust individual settings ────────────────────────────────────────────

  Future<void> setSmoothing(RtcEngine engine, double value) async {
    _smoothness = value.clamp(0.0, 1.0);
    if (_enabled) await _apply(engine);
  }

  Future<void> setWhitening(RtcEngine engine, double value) async {
    _whitening = value.clamp(0.0, 1.0);
    if (_enabled) await _apply(engine);
  }

  Future<void> setRedness(RtcEngine engine, double value) async {
    _redness = value.clamp(0.0, 1.0);
    if (_enabled) await _apply(engine);
  }

  Future<void> setSharpness(RtcEngine engine, double value) async {
    _sharpness = value.clamp(0.0, 1.0);
    if (_enabled) await _apply(engine);
  }

  // ── Presets ───────────────────────────────────────────────────────────────

  Future<void> applyPreset(RtcEngine engine, BeautyPreset preset) async {
    switch (preset) {
      case BeautyPreset.natural:
        _smoothness = 0.3;
        _whitening  = 0.2;
        _redness    = 0.1;
        _sharpness  = 0.2;
      case BeautyPreset.soft:
        _smoothness = 0.7;
        _whitening  = 0.5;
        _redness    = 0.2;
        _sharpness  = 0.1;
      case BeautyPreset.glamour:
        _smoothness = 0.9;
        _whitening  = 0.8;
        _redness    = 0.3;
        _sharpness  = 0.4;
      case BeautyPreset.clear:
        _smoothness = 0.2;
        _whitening  = 0.3;
        _redness    = 0.0;
        _sharpness  = 0.8;
    }
    final beauty = await _get(engine);
    if (!beauty.isSupported) return;
    _enabled = true;
    await beauty.enable();
    await _apply(engine);
  }

  // ── Private ───────────────────────────────────────────────────────────────

  Future<void> _apply(RtcEngine engine) async {
    try {
      final beauty = await _get(engine);

      // Free-key controls (smoothing + whitening).
      await beauty.setRetouch(smooth: _smoothness, white: _whitening);

      // Paid-key controls. Without a paid key these are not applied — the
      // smoothing/whitening above still work.
      await beauty.setRetouch(rosy: _redness, sharpen: _sharpness);
    } catch (e) {
      debugPrint('[Beauty] apply failed: $e');
    }
  }
}

enum BeautyPreset { natural, soft, glamour, clear }


// import 'package:voxa_rtc_engine/voxa_rtc_engine.dart';
// import 'package:flutter/material.dart';
//
// /// Controls Agora's built-in real-time beauty processing.
// /// Wraps: skin smoothing, whitening, redness reduction, sharpness.
// /// Must be called after AgoraService.initialize().
// class BeautyService {
//   bool _enabled = false;
//   double _smoothness = 0.5; // 0.0 – 1.0
//   double _whitening  = 0.5; // 0.0 – 1.0
//   double _redness    = 0.1; // 0.0 – 1.0 (lower = more reduction)
//   double _sharpness  = 0.3; // 0.0 – 1.0
//
//   bool   get isEnabled  => _enabled;
//   double get smoothness => _smoothness;
//   double get whitening  => _whitening;
//   double get redness    => _redness;
//   double get sharpness  => _sharpness;
//
//   // ── Enable / Disable ──────────────────────────────────────────────────────
//
//   Future<void> enable(RtcEngine engine) async {
//     _enabled = true;
//     await _apply(engine);
//     debugPrint('[Beauty] Enabled');
//   }
//
//   Future<void> disable(RtcEngine engine) async {
//     _enabled = false;
//     await engine.setBeautyEffectOptions(
//       enabled: false,
//       options: const BeautyOptions(),
//     );
//     debugPrint('[Beauty] Disabled');
//   }
//
//   Future<void> toggle(RtcEngine engine) async {
//     if (_enabled) {
//       await disable(engine);
//     } else {
//       await enable(engine);
//     }
//   }
//
//   // ── Adjust individual settings ────────────────────────────────────────────
//
//   Future<void> setSmoothing(RtcEngine engine, double value) async {
//     _smoothness = value.clamp(0.0, 1.0);
//     if (_enabled) await _apply(engine);
//   }
//
//   Future<void> setWhitening(RtcEngine engine, double value) async {
//     _whitening = value.clamp(0.0, 1.0);
//     if (_enabled) await _apply(engine);
//   }
//
//   Future<void> setRedness(RtcEngine engine, double value) async {
//     _redness = value.clamp(0.0, 1.0);
//     if (_enabled) await _apply(engine);
//   }
//
//   Future<void> setSharpness(RtcEngine engine, double value) async {
//     _sharpness = value.clamp(0.0, 1.0);
//     if (_enabled) await _apply(engine);
//   }
//
//   // ── Presets ───────────────────────────────────────────────────────────────
//
//   Future<void> applyPreset(RtcEngine engine, BeautyPreset preset) async {
//     switch (preset) {
//       case BeautyPreset.natural:
//         _smoothness = 0.3;
//         _whitening  = 0.2;
//         _redness    = 0.1;
//         _sharpness  = 0.2;
//       case BeautyPreset.soft:
//         _smoothness = 0.7;
//         _whitening  = 0.5;
//         _redness    = 0.2;
//         _sharpness  = 0.1;
//       case BeautyPreset.glamour:
//         _smoothness = 0.9;
//         _whitening  = 0.8;
//         _redness    = 0.3;
//         _sharpness  = 0.4;
//       case BeautyPreset.clear:
//         _smoothness = 0.2;
//         _whitening  = 0.3;
//         _redness    = 0.0;
//         _sharpness  = 0.8;
//     }
//     _enabled = true;
//     await _apply(engine);
//   }
//
//   // ── Private ───────────────────────────────────────────────────────────────
//
//   Future<void> _apply(RtcEngine engine) async {
//     await engine.setBeautyEffectOptions(
//       enabled: true,
//       options: BeautyOptions(
//         lighteningContrastLevel:
//             LighteningContrastLevel.lighteningContrastNormal,
//         lighteningLevel: _whitening,   // skin whitening/brightening
//         smoothnessLevel: _smoothness,  // skin smoothing
//         rednessLevel:    _redness,     // redness reduction
//         sharpnessLevel:  _sharpness,   // image sharpness
//       ),
//     );
//   }
// }
//
// enum BeautyPreset { natural, soft, glamour, clear }

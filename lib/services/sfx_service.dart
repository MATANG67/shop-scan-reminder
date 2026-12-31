import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppSfx {
  shutterOpen('sfx/shutter_open.mp3', 0.85),
  tapClick('sfx/tap_click.mp3', 0.55),
  tabSwitch('sfx/tab_switch.mp3', 0.65),
  sheetOpen('sfx/sheet_open.mp3', 0.65),
  togglePop('sfx/toggle_pop.mp3', 0.65),
  scanMatch('sfx/scan_match.mp3', 0.90),
  scanError('sfx/scan_error.mp3', 0.85),
  successChime('sfx/success_chime.mp3', 0.85),
  cashRegister('sfx/cash_register.mp3', 0.90),
  deleteWhoosh('sfx/delete_whoosh.mp3', 0.70),
  cameraShutter('sfx/camera_shutter.mp3', 0.80);

  final String assetPath;
  final double defaultVolume;

  const AppSfx(this.assetPath, this.defaultVolume);
}

class SfxService {
  SfxService._();
  static final SfxService instance = SfxService._();

  static const String _prefKey = 'moneyzment_sfx_enabled';

  bool _enabled = true;
  bool _initialized = false;
  int _poolIndex = 0;
  final List<AudioPlayer> _pool = [];

  @visibleForTesting
  AppSfx? lastPlayed;

  bool get isEnabled => _enabled;

  bool get _isWidgetTest {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return true;
    }
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_prefKey) ?? true;
    } catch (_) {}

    if (_initialized || _isWidgetTest) {
      _initialized = true;
      return;
    }
    _initialized = true;

    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
      for (int i = 0; i < 4; i++) {
        final player = AudioPlayer();
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        _pool.add(player);
      }
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, enabled);
    } catch (_) {}
    if (enabled) {
      unawaited(play(AppSfx.togglePop));
    }
  }

  Future<void> play(AppSfx sfx, {bool haptic = true}) async {
    if (!_enabled) return;
    lastPlayed = sfx;

    if (haptic && !_isWidgetTest) {
      try {
        switch (sfx) {
          case AppSfx.tapClick:
          case AppSfx.togglePop:
          case AppSfx.cameraShutter:
            HapticFeedback.selectionClick();
            break;
          case AppSfx.tabSwitch:
          case AppSfx.sheetOpen:
            HapticFeedback.lightImpact();
            break;
          case AppSfx.shutterOpen:
          case AppSfx.scanMatch:
          case AppSfx.successChime:
          case AppSfx.cashRegister:
            HapticFeedback.mediumImpact();
            break;
          case AppSfx.scanError:
          case AppSfx.deleteWhoosh:
            HapticFeedback.heavyImpact();
            break;
        }
      } catch (_) {}
    }

    if (_isWidgetTest) return;

    if (!_initialized) {
      await init();
    }
    if (_pool.isEmpty) return;

    try {
      final player = _pool[_poolIndex % _pool.length];
      _poolIndex++;
      await player.stop();
      await player.setVolume(sfx.defaultVolume);
      await player.play(AssetSource(sfx.assetPath));
    } catch (_) {}
  }

  void playTap() => unawaited(play(AppSfx.tapClick));
  void playTabSwitch() => unawaited(play(AppSfx.tabSwitch));
  void playSheetOpen() => unawaited(play(AppSfx.sheetOpen));
  void playToggle() => unawaited(play(AppSfx.togglePop));
  void playShutterOpen() => unawaited(play(AppSfx.shutterOpen));
  void playScanMatch() => unawaited(play(AppSfx.scanMatch));
  void playScanError() => unawaited(play(AppSfx.scanError));
  void playSuccess() => unawaited(play(AppSfx.successChime));
  void playCashRegister() => unawaited(play(AppSfx.cashRegister));
  void playDelete() => unawaited(play(AppSfx.deleteWhoosh));
  void playCameraShutter() => unawaited(play(AppSfx.cameraShutter));
}

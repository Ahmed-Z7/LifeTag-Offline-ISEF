import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:flutter/foundation.dart';

class AlarmService {
  final AudioPlayer _player = AudioPlayer();
  Timer? _safetyTimer;
  bool _isLooping = false;

  /// Plays a short, non-looping alert tone for foreground notifications
  Future<void> playShortAlert() async {
    debugPrint('SOS_STATE: Playing short foreground alert');
    try {
      await _player.stop();
      await _player.setReleaseMode(ReleaseMode.release);
      await _player.play(AssetSource('alarm.mp3'), volume: 0.7);
      
      // Short vibration pulse
      bool? hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        Vibration.vibrate(duration: 500);
      }
    } catch (e) {
      debugPrint('SOS_ERROR: Foreground alert failed: $e');
    }
  }

  /// Starts the continuous looping SOS alarm (Background/Locked)
  Future<void> startSOSAlarm() async {
    if (_isLooping) {
      debugPrint('SOS_STATE: Alarm already looping, ignoring duplicate start');
      return;
    }
    _isLooping = true;

    debugPrint('SOS_STATE: Starting continuous SOS loop (120s safety timeout)');

    // 1. Start Audio Loop
    try {
      await _player.stop();
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(AssetSource('alarm.mp3'), volume: 1.0);
      debugPrint('ALARM_SOUND_STARTED: Audio loop started successfully');
    } catch (e) {
      debugPrint('ALARM_SOUND_FAILED: Audio loop failed: $e');
    }

    // 2. Start Vibration Loop
    bool? hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) {
      debugPrint('VIBRATION_STARTED: Vibration loop started');
      Vibration.vibrate(
        pattern: [500, 1000, 500, 1000],
        repeat: 0, // loop until cancel
      );
    }

    // 3. Start Safety Timeout (120s)
    _safetyTimer?.cancel();
    _safetyTimer = Timer(const Duration(seconds: 120), () {
      debugPrint('SOS_STATE: Safety timeout reached. Auto-silencing...');
      stopAlarm();
    });
  }

  Future<void> stopAlarm() async {
    if (!_isLooping) return;
    _isLooping = false;

    debugPrint('SOS_STATE: Stopping SOS loop');
    _safetyTimer?.cancel();
    await _player.stop();
    Vibration.cancel();
  }
}

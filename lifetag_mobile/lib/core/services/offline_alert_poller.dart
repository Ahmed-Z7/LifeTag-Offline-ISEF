import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/providers.dart';

/// Offline replacement for Firebase push notifications.
/// Every 3 seconds the guardian app asks the Life Tag server (on the local Wi-Fi)
/// whether the linked bracelet was scanned. A new emergency triggers the same
/// alarm / acknowledge flow that an FCM push would.
class OfflineAlertPoller {
  final Ref _ref;
  Timer? _timer;
  bool _busy = false;
  final Set<String> _seen = {};

  OfflineAlertPoller(this._ref);

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 3), (_) => _tick());
    _tick();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    if (_busy) return;
    _busy = true;
    try {
      final guardianId = int.tryParse(_ref.read(persistenceServiceProvider).getUserId() ?? '');
      if (guardianId == null) return;

      final res = await _ref
          .read(dioClientProvider)
          .dio
          .get('/emergency/pending/guardian/$guardianId');
      final body = res.data;
      if (body is! Map || body['success'] != true || body['data'] == null) return;

      final s = Map<String, dynamic>.from(body['data'] as Map);
      final sessionId = s['id']?.toString();
      if (sessionId == null || _seen.contains(sessionId)) return;

      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      if (prefs.getString('last_handled_session_id') == sessionId) {
        _seen.add(sessionId);
        return;
      }
      _seen.add(sessionId);

      debugPrint('OFFLINE_ALERT: new emergency session $sessionId');
      await _ref.read(notificationServiceProvider).handleEmergencyData({
        'type': 'emergency',
        'sessionId': sessionId,
        'tagGuid': s['tagGuid']?.toString() ?? '',
        'latitude': s['latitude']?.toString() ?? '0',
        'longitude': s['longitude']?.toString() ?? '0',
        'timestamp': s['createdAt']?.toString() ?? DateTime.now().toUtc().toIso8601String(),
        'title': 'LIFE TAG SOS ALERT',
        'body': 'Emergency triggered! Tap to respond immediately.',
      });
    } catch (e) {
      // Server not reachable yet (phone not on the demo Wi-Fi): try again next tick.
    } finally {
      _busy = false;
    }
  }
}

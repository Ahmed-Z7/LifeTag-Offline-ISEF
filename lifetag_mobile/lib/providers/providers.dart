import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/dio_client.dart';
import '../core/persistence/persistence_service.dart';
import '../features/emergency/services/emergency_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/offline_alert_poller.dart';

/// Offline ISEF demo: the laptop running the Life Tag server on the local Wi-Fi.
const String kOfflineServerUrl = 'http://192.168.8.10:5094';
const String kOnlineServerUrl = 'https://life-tag.runasp.net';

/// The public build talks to the hosted server and gets its alerts from Firebase.
const bool kOnlineBuild = bool.fromEnvironment('LIFETAG_ONLINE');
const String kDefaultServerUrl = kOnlineBuild ? kOnlineServerUrl : kOfflineServerUrl;
const String _serverUrlKey = 'server_url';

String normalizeServerUrl(String raw) {
  var url = raw.trim();
  if (url.isEmpty) return kDefaultServerUrl;
  if (!url.startsWith('http://') && !url.startsWith('https://')) url = 'http://$url';
  url = url.replaceAll(RegExp(r'/+$'), '');
  if (url.endsWith('/api')) url = url.substring(0, url.length - 4);
  return url;
}

/// Server address (without /api), saved on the phone and editable from the
/// login and settings screens.
final serverUrlProvider = StateProvider<String>((ref) {
  if (kOnlineBuild) return kOnlineServerUrl;
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.getString(_serverUrlKey) ?? kDefaultServerUrl;
});

Future<void> setServerUrl(WidgetRef ref, String raw) async {
  final url = normalizeServerUrl(raw);
  await ref.read(sharedPreferencesProvider).setString(_serverUrlKey, url);
  ref.read(serverUrlProvider.notifier).state = url;
}

final offlineAlertPollerProvider = Provider<OfflineAlertPoller>((ref) {
  final poller = OfflineAlertPoller(ref);
  ref.onDispose(poller.stop);
  return poller;
});

final navigatorKeyProvider = Provider<GlobalKey<NavigatorState>>((ref) {
  return GlobalKey<NavigatorState>();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref);
});

// SharedPreferences provider - initialized in main.dart
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

// PersistenceService provider
final persistenceServiceProvider = Provider<PersistenceService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return PersistenceService(prefs);
});

// DioClient provider
final dioClientProvider = Provider<DioClient>((ref) {
  final persistence = ref.watch(persistenceServiceProvider);
  final baseUrl = '${ref.watch(serverUrlProvider)}/api';
  
  return DioClient(
    baseUrl: baseUrl,
    persistenceService: persistence,
  );
});

// EmergencyService provider
final emergencyServiceProvider = Provider<MobileEmergencyService>((ref) {
  final client = ref.watch(dioClientProvider);
  return MobileEmergencyService(client);
});

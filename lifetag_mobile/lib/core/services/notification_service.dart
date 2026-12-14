import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/providers.dart';
import '../../features/emergency/providers/emergency_provider.dart';
import 'alarm_service.dart';

class NotificationService extends WidgetsBindingObserver {
  static const MethodChannel _nativeAlarmChannel =
      MethodChannel('com.lifetag/emergency_alarm');

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final AlarmService _alarm = AlarmService();
  final Ref _ref;

  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;
  Map<String, dynamic>? _pendingEmergencyData;
  bool _isSOSActive = false;
  int? _activeNotificationId;
  bool _permissionsCheckedThisRun = false;

  NotificationService(this._ref) {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    debugPrint('SOS_STATE: Lifecycle changed to $state');
    if (state == AppLifecycleState.resumed) {
      debugPrint('APP_RESUMED: Checking for pending emergency state...');
      _checkNativeAndRouteToPendingEmergency();
    }
  }

  static const AndroidNotificationChannel _emergencyChannel =
      AndroidNotificationChannel(
    'sos_alarm_v2',
    'Emergency SOS Alarm',
    description: 'Critical alarm & call-priority emergency alerts',
    importance: Importance.max,
    playSound: false,
    enableVibration: true,
    showBadge: true,
  );

  Future<void> initialize() async {
    _nativeAlarmChannel.setMethodCallHandler((call) async {
      if (call.method == 'onEmergencyIntent' && call.arguments is Map) {
        final map = Map<String, dynamic>.from(call.arguments as Map);
        debugPrint('NATIVE_SOS_INTENT: Routing to EmergencyAlarmScreen');
        await _handleNativeLaunchedEmergency(map);
      }
    });

    // 1. Setup Local Notifications Channel
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_emergencyChannel);

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/launcher_icon'),
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        debugPrint('NOTIFICATION_TAPPED: Local notification tapped');
        _checkNativeAndRouteToPendingEmergency();
      },
    );

    // 2. Request notification permissions cleanly (Android 13+ / iOS)
    try {
      await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        criticalAlert: true,
      );
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
    } catch (e) {
      debugPrint('Permission request error: $e');
    }

    // 3. Handle Terminated State Launch (Native Intent/Service OR FCM initialMessage)
    final nativePending = await _fetchNativePendingEmergency();
    if (nativePending != null) {
      debugPrint('SOS_STATE: App launched from native SOS alarm');
      _isSOSActive = true;
      _pendingEmergencyData = nativePending;
      _ref.read(emergencyNotifierProvider.notifier).setActiveSession(nativePending);
    } else {
      final RemoteMessage? initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('SOS_STATE: App launched from TERMINATED FCM state');
        await _processEmergency(initialMessage, isTerminated: true);
      }
    }

    // 4. Handle Foreground Messages
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('SOS_STATE: Message received in FOREGROUND');
      _processEmergency(message);
    });

    // 5. Handle Background Clicks
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint('NOTIFICATION_TAPPED: Message received from BACKGROUND tap');
      _processEmergency(message);
    });
  }

  /// Called by SplashScreen before its delay so lockscreen/closed SOS launches immediately.
  Future<Map<String, dynamic>?> getLaunchEmergency() async {
    final nativePending = await _fetchNativePendingEmergency();
    if (nativePending != null) {
      _isSOSActive = true;
      _pendingEmergencyData = nativePending;
      return nativePending;
    }
    if (_pendingEmergencyData != null && _isSOSActive) {
      return _pendingEmergencyData;
    }
    return null;
  }

  /// Ensures Android 13+ notification, Android 14 fullScreenIntent, and Samsung battery exemption.
  Future<void> ensureEmergencyPermissions() async {
    if (_permissionsCheckedThisRun || _isSOSActive) return;
    _permissionsCheckedThisRun = true;

    try {
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
      await _nativeAlarmChannel.invokeMethod('ensurePermissions');
    } catch (e) {
      debugPrint('ensureEmergencyPermissions error: $e');
    }
  }

  Future<Map<String, dynamic>?> _fetchNativePendingEmergency() async {
    try {
      final raw = await _nativeAlarmChannel.invokeMethod('getPendingEmergency');
      if (raw is Map) {
        final map = Map<String, dynamic>.from(raw);
        if (map['sessionId'] != null && map['sessionId'].toString().isNotEmpty) {
          return map;
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch native pending emergency: $e');
    }
    return null;
  }

  Future<void> _handleNativeLaunchedEmergency(Map<String, dynamic> data) async {
    final sessionId = data['sessionId']?.toString();
    if (sessionId == null || sessionId.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_handled_session_id', sessionId);

    _isSOSActive = true;
    _pendingEmergencyData = data;
    await _ref.read(emergencyNotifierProvider.notifier).setActiveSession(data);
    _navigateToAlarm(data);
  }

  Future<void> _processEmergency(
    RemoteMessage message, {
    bool isTerminated = false,
  }) async {
    final data = Map<String, dynamic>.from(message.data);
    if (message.notification?.title != null) data['title'] = message.notification!.title;
    if (message.notification?.body != null) data['body'] = message.notification!.body;
    await handleEmergencyData(data, isTerminated: isTerminated);
  }

  /// Shared entry point for an emergency, whether it came from an FCM push (online)
  /// or from the local server poller (offline ISEF demo).
  Future<void> handleEmergencyData(
    Map<String, dynamic> data, {
    bool isTerminated = false,
  }) async {
    if (data['type'] != 'emergency') return;

    final sessionId = data['sessionId']?.toString();
    if (sessionId == null) return;
    debugPrint('EMERGENCY_RECEIVED: session $sessionId');

    // If the native alarm already triggered for this session (e.g. locked screen),
    // avoid double-playing Dart AudioPlayer and simply route to the SOS screen.
    final nativePending = await _fetchNativePendingEmergency();
    if (nativePending != null &&
        nativePending['sessionId']?.toString() == sessionId) {
      await _handleNativeLaunchedEmergency(nativePending);
      return;
    }

    // Duplicate Protection (Persistent)
    final prefs = await SharedPreferences.getInstance();
    final lastSession = prefs.getString('last_handled_session_id');

    if (lastSession == sessionId) {
      debugPrint('SOS_STATE: Duplicate session $sessionId detected.');
      if (_isSOSActive && _pendingEmergencyData != null) {
        _checkNativeAndRouteToPendingEmergency();
      }
      return;
    }

    if (_isSOSActive) {
      debugPrint('SOS_ALREADY_ACTIVE: Ignoring new emergency $sessionId.');
      return;
    }

    await prefs.setString('last_handled_session_id', sessionId);
    debugPrint('SOS_STATE: Processing NEW emergency session $sessionId');
    await _ref.read(emergencyNotifierProvider.notifier).setActiveSession(data);

    if (_lifecycleState == AppLifecycleState.resumed && !isTerminated) {
      // FOREGROUND FLOW
      await _alarm.playShortAlert();
      _navigateToAcknowledge(data);
    } else {
      // BACKGROUND / LOCKED: try the native full-screen alarm service first
      final startedNative = await _startNativeAlarm(data);
      if (!startedNative) _showFullscreenAlarm(data);
    }
  }

  Future<bool> _startNativeAlarm(Map<String, dynamic> data) async {
    try {
      final ok = await _nativeAlarmChannel.invokeMethod('startNativeAlarm', {
        'sessionId': data['sessionId']?.toString() ?? '',
        'tagGuid': data['tagGuid']?.toString() ?? '',
        'latitude': data['latitude']?.toString() ?? '0',
        'longitude': data['longitude']?.toString() ?? '0',
        'timestamp': data['timestamp']?.toString() ?? '',
      });
      if (ok == true) {
        _isSOSActive = true;
        _pendingEmergencyData = data;
        return true;
      }
    } catch (e) {
      debugPrint('Native alarm unavailable, using Flutter fallback: $e');
    }
    return false;
  }

  void _showFullscreenAlarm(Map<String, dynamic> data) {
    debugPrint('FULLSCREEN_TRIGGERED: Initiating fallback Flutter alarm');
    _isSOSActive = true;
    _pendingEmergencyData = data;

    _alarm.startSOSAlarm();

    final title = data['title']?.toString() ?? '!!! LIFE TAG SOS !!!';
    final body = data['body']?.toString() ?? 'EMERGENCY TRIGGERED - OPEN APP NOW';
    _activeNotificationId = data['sessionId']?.hashCode ?? 9911;

    _localNotifications.show(
      _activeNotificationId!,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _emergencyChannel.id,
          _emergencyChannel.name,
          channelDescription: _emergencyChannel.description,
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.call,
          visibility: NotificationVisibility.public,
          ongoing: true,
          autoCancel: false,
          playSound: false,
          icon: '@mipmap/launcher_icon',
          styleInformation: BigTextStyleInformation(body, contentTitle: title),
        ),
      ),
    );
  }

  Future<void> _checkNativeAndRouteToPendingEmergency() async {
    final nativePending = await _fetchNativePendingEmergency();
    if (nativePending != null) {
      _isSOSActive = true;
      _pendingEmergencyData = null;
      _navigateToAlarm(nativePending);
      return;
    }

    if (_pendingEmergencyData != null && _isSOSActive) {
      debugPrint('PENDING_EMERGENCY_FOUND: Routing to SOS screen now');
      final data = _pendingEmergencyData!;
      _pendingEmergencyData = null;
      _navigateToAlarm(data);
    }
  }

  void _navigateToAlarm(Map<String, dynamic> data) {
    debugPrint('SOS_SCREEN_OPENED: Rendering fullscreen Flutter route');
    Future.delayed(const Duration(milliseconds: 100), () {
      final context = _ref.read(navigatorKeyProvider).currentContext;
      if (context != null) {
        context.go('/emergency-alarm', extra: data);
      } else {
        _pendingEmergencyData = data;
      }
    });
  }

  void _navigateToAcknowledge(Map<String, dynamic> data) {
    Future.delayed(const Duration(milliseconds: 100), () {
      final context = _ref.read(navigatorKeyProvider).currentContext;
      if (context != null) {
        context.go('/emergency-acknowledge', extra: data);
      }
    });
  }

  Future<void> dismissKeyguard() async {
    try {
      await _nativeAlarmChannel.invokeMethod('dismissKeyguard');
    } catch (e) {
      debugPrint('dismissKeyguard error: $e');
    }
  }

  Future<void> stopSOS() async {
    await _alarm.stopAlarm();
    try {
      await _nativeAlarmChannel.invokeMethod('stopAlarm');
    } catch (e) {
      debugPrint('Native stopAlarm error: $e');
    }

    _isSOSActive = false;
    _pendingEmergencyData = null;
    if (_activeNotificationId != null) {
      await _localNotifications.cancel(_activeNotificationId!);
      _activeNotificationId = null;
    }
  }
}

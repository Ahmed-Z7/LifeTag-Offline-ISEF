import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/persistence/persistence_service.dart';
import '../../../providers/providers.dart';
import '../services/emergency_service.dart';

class EmergencyState {
  final Map<String, dynamic>? activeSession;
  final bool isLoading;

  const EmergencyState({
    this.activeSession,
    this.isLoading = false,
  });

  bool get hasActiveChat => activeSession != null;

  int? get sessionId {
    if (activeSession == null) return null;
    final id = activeSession!['sessionId'] ?? activeSession!['id'];
    return id is int ? id : int.tryParse(id?.toString() ?? '');
  }

  EmergencyState copyWith({
    Map<String, dynamic>? activeSession,
    bool clearActiveSession = false,
    bool? isLoading,
  }) {
    return EmergencyState(
      activeSession: clearActiveSession ? null : (activeSession ?? this.activeSession),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class EmergencyNotifier extends StateNotifier<EmergencyState> {
  final MobileEmergencyService _emergencyService;
  final PersistenceService _persistence;

  EmergencyNotifier(
    this._emergencyService,
    this._persistence,
  ) : super(const EmergencyState()) {
    _init();
  }

  Future<void> _init() async {
    await loadActiveSession();
  }

  /// Loads the active session from persistence and validates its status with the server
  Future<void> loadActiveSession() async {
    final rawJson = _persistence.getActiveSessionData();
    if (rawJson == null) {
      // No local session — try to recover from server by guardian ID
      await _recoverSessionFromServer();
      return;
    }

    try {
      final data = jsonDecode(rawJson) as Map<String, dynamic>;
      state = state.copyWith(activeSession: data);

      final rawId = data['sessionId'] ?? data['id'];
      final sessionId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      if (sessionId != null) {
        await verifySession(sessionId);
      }
    } catch (e) {
      debugPrint('Error loading active session: $e');
      await clearActiveSession();
    }
  }

  /// Queries the backend for an active Acknowledged session tied to this guardian.
  /// Called when there is no locally cached session (e.g. after reinstall).
  Future<void> _recoverSessionFromServer() async {
    final userIdStr = _persistence.getUserId();
    if (userIdStr == null) return;
    final guardianId = int.tryParse(userIdStr);
    if (guardianId == null) return;

    try {
      final res = await _emergencyService.getActiveSessionByGuardian(guardianId);
      if (res.data['success'] == true) {
        final session = res.data['data'] as Map<String, dynamic>;
        final normalized = Map<String, dynamic>.from(session);
        if (normalized['sessionId'] == null && normalized['id'] != null) {
          normalized['sessionId'] = normalized['id'];
        }
        await _persistence.setActiveSessionData(jsonEncode(normalized));
        state = state.copyWith(activeSession: normalized);
        debugPrint('Recovered active session ${normalized['sessionId']} from server.');
      } else {
        debugPrint('No active session to recover from server.');
      }
    } catch (e) {
      debugPrint('Could not recover session from server: $e');
    }
  }

  /// Sets or updates the active emergency session data
  Future<void> setActiveSession(Map<String, dynamic> data) async {
    try {
      final normalized = Map<String, dynamic>.from(data);
      if (normalized['sessionId'] == null && normalized['id'] != null) {
        normalized['sessionId'] = normalized['id'];
      }

      await _persistence.setActiveSessionData(jsonEncode(normalized));
      state = state.copyWith(activeSession: normalized);
      debugPrint('Active emergency session updated: ${normalized['sessionId']}');
    } catch (e) {
      debugPrint('Failed to save active session: $e');
    }
  }

  /// Verifies with backend if the session is still active
  Future<bool> verifySession(int sessionId) async {
    try {
      final res = await _emergencyService.getSessionDetails(sessionId);
      if (res.data['success'] == true) {
        final session = res.data['data'];
        final status = session['status']?.toString();

        if (status == 'Closed' || status == 'Expired') {
          debugPrint('Session $sessionId has ended ($status). Clearing active state.');
          await clearActiveSession();
          return false;
        }

        // Merge updated coordinates if available
        if (state.activeSession != null) {
          final updated = Map<String, dynamic>.from(state.activeSession!);
          if (session['latitude'] != null) updated['latitude'] = session['latitude'];
          if (session['longitude'] != null) updated['longitude'] = session['longitude'];
          await _persistence.setActiveSessionData(jsonEncode(updated));
          state = state.copyWith(activeSession: updated);
        }
        return true;
      } else {
        debugPrint('Session $sessionId not found on server. Clearing active state.');
        await clearActiveSession();
        return false;
      }
    } catch (e) {
      debugPrint('Network error verifying session: $e');
      // On network failure, retain local active state so guardian doesn't lose access
      return state.hasActiveChat;
    }
  }

  /// Clears active emergency session
  Future<void> clearActiveSession() async {
    await _persistence.clearActiveSessionData();
    state = state.copyWith(clearActiveSession: true);
    debugPrint('Active emergency session cleared');
  }
}

final emergencyNotifierProvider = StateNotifierProvider<EmergencyNotifier, EmergencyState>((ref) {
  final emergencyService = ref.watch(emergencyServiceProvider);
  final persistence = ref.watch(persistenceServiceProvider);
  return EmergencyNotifier(emergencyService, persistence);
});

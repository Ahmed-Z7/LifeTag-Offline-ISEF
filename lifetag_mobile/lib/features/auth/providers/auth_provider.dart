import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../../core/persistence/persistence_service.dart';
import '../../../providers/providers.dart';
import '../services/auth_service.dart';

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? error;
  final String? fullName;

  AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.error,
    this.fullName,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    String? error,
    String? fullName,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      error: error, // Allow clearing error by passing null
      fullName: fullName ?? this.fullName,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;
  final PersistenceService _persistence;

  AuthNotifier(this._authService, this._persistence) : super(AuthState()) {
    _init();
  }

  void _init() {
    final token = _persistence.getToken();
    if (token != null) {
      state = AuthState(isAuthenticated: true);
      _updateFcmToken(); // Sync token on startup if logged in
    }

    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      final userId = _persistence.getUserId();
      if (userId != null && newToken.isNotEmpty) {
        try {
          await _authService.updateFcmToken(int.parse(userId), newToken);
        } catch (e) {
          print('Failed to sync refreshed FCM token: $e');
        }
      }
    });
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _authService.login(email, password);
      if (response.data['success'] == true) {
        final data = response.data['data'];
        await _persistence.setToken(data['token']);
        await _persistence.setUserId(data['id'].toString());
        
        state = state.copyWith(
          isAuthenticated: true,
          isLoading: false,
          fullName: data['fullName'],
        );
        _updateFcmToken();
      } else {
        state = state.copyWith(isLoading: false, error: response.data['message']);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Connection failed. Please check your internet.');
    }
  }

  Future<void> register(String fullName, String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _authService.register(fullName, email, password);
      if (response.data['success'] == true) {
        final data = response.data['data'];
        await _persistence.setToken(data['token']);
        await _persistence.setUserId(data['id'].toString());
        
        state = state.copyWith(
          isAuthenticated: true,
          isLoading: false,
          fullName: data['fullName'],
        );
        _updateFcmToken();
      } else {
        state = state.copyWith(isLoading: false, error: response.data['message']);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Registration failed. Network error.');
    }
  }

  Future<void> logout() async {
    await _persistence.clearAll();
    state = AuthState();
  }

  Future<void> _updateFcmToken() async {
    try {
      final userId = _persistence.getUserId();
      if (userId == null) return;

      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        print('GENERATED FCM TOKEN: $token');
        await _authService.updateFcmToken(int.parse(userId), token);
        print('FCM Token synced successfully for guardian ID: $userId');
      }
    } catch (e) {
      print('CRITICAL: Failed to sync FCM token: $e');
    }
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  final client = ref.watch(dioClientProvider);
  return AuthService(client);
});

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authService = ref.watch(authServiceProvider);
  final persistence = ref.watch(persistenceServiceProvider);
  return AuthNotifier(authService, persistence);
});

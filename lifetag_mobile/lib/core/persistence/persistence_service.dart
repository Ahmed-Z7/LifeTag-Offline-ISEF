import 'package:shared_preferences/shared_preferences.dart';

class PersistenceService {
  final SharedPreferences _prefs;
  static const String _tokenKey = 'auth_token';
  static const String _userIdKey = 'user_id';

  static const String _activeSessionKey = 'active_emergency_session_data';

  PersistenceService(this._prefs);

  Future<void> setToken(String token) async {
    await _prefs.setString(_tokenKey, token);
  }

  String? getToken() {
    return _prefs.getString(_tokenKey);
  }

  Future<void> setUserId(String userId) async {
    await _prefs.setString(_userIdKey, userId);
  }

  String? getUserId() {
    return _prefs.getString(_userIdKey);
  }

  Future<void> setActiveSessionData(String jsonString) async {
    await _prefs.setString(_activeSessionKey, jsonString);
  }

  String? getActiveSessionData() {
    return _prefs.getString(_activeSessionKey);
  }

  Future<void> clearActiveSessionData() async {
    await _prefs.remove(_activeSessionKey);
  }

  Future<void> clearAll() async {
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_userIdKey);
    await _prefs.remove(_activeSessionKey);
  }
}

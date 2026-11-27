import 'package:shared_preferences/shared_preferences.dart';

class TokenManager {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userKey = 'user_data';
  static const String _fcmTokenKey = 'fcm_device_token';
  static const String _registeredFcmTokenKey = 'registered_fcm_token';

  final SharedPreferences _prefs;

  TokenManager(this._prefs);

  Future<void> saveTokens({required String access, required String refresh}) async {
    await _prefs.setString(_accessTokenKey, access);
    await _prefs.setString(_refreshTokenKey, refresh);
  }

  Future<void> saveUser(String userJson) async {
    await _prefs.setString(_userKey, userJson);
  }

  String? getAccessToken() {
    return _prefs.getString(_accessTokenKey);
  }

  String? getRefreshToken() {
    return _prefs.getString(_refreshTokenKey);
  }
  
  String? getUserData() {
    return _prefs.getString(_userKey);
  }

  Future<void> saveFcmToken(String token) async {
    await _prefs.setString(_fcmTokenKey, token);
  }

  String? getFcmToken() {
    return _prefs.getString(_fcmTokenKey);
  }

  Future<void> saveRegisteredFcmToken(String token) async {
    await _prefs.setString(_registeredFcmTokenKey, token);
  }

  String? getRegisteredFcmToken() {
    return _prefs.getString(_registeredFcmTokenKey);
  }

  Future<void> clearRegisteredFcmToken() async {
    await _prefs.remove(_registeredFcmTokenKey);
  }

  Future<void> clearTokens() async {
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshTokenKey);
    await _prefs.remove(_userKey);
    await _prefs.remove(_registeredFcmTokenKey);
  }
  
  bool isLoggedIn() {
    return getAccessToken() != null;
  }
}

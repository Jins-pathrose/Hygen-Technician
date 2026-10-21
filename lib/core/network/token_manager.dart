import 'package:shared_preferences/shared_preferences.dart';

class TokenManager {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userKey = 'user_data';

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

  Future<void> clearTokens() async {
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshTokenKey);
    await _prefs.remove(_userKey);
  }
  
  bool isLoggedIn() {
    return getAccessToken() != null;
  }
}

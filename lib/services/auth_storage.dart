import 'package:shared_preferences/shared_preferences.dart';

class AuthStorage {
  static const String _keyUsername = 'username';
  static const String _keyPassword = 'password';
  static const String _keyFingerprintEnabled = 'fingerprint_enabled';
  static const String _keyFaceEnabled = 'face_enabled';
  static const String _keyWorkouts = 'workouts';

  static Future<void> saveUser({
    required String username,
    required String password,
    required bool fingerprintEnabled,
    required bool faceEnabled,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUsername, username);
    await prefs.setString(_keyPassword, password);
    await prefs.setBool(_keyFingerprintEnabled, fingerprintEnabled);
    await prefs.setBool(_keyFaceEnabled, faceEnabled);
  }

  static Future<String> getUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUsername) ?? 'Usuario';
  }

  static Future<bool> validateCredentials(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final savedUser = prefs.getString(_keyUsername);
    final savedPass = prefs.getString(_keyPassword);
    return savedUser == username && savedPass == password;
  }

  static Future<bool> isFingerprintEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyFingerprintEnabled) ?? false;
  }

  static Future<bool> isFaceEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyFaceEnabled) ?? false;
  }

  static Future<void> saveWorkout(String summary) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyWorkouts) ?? [];
    list.insert(0, summary);
    await prefs.setStringList(_keyWorkouts, list);
  }

  static Future<List<String>> getWorkouts() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyWorkouts) ?? [];
  }
}

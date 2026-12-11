import 'package:shared_preferences/shared_preferences.dart';

class LocalPrefsService {
  static late SharedPreferences _prefs;

  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserUid = 'user_uid';
  static const String _keyUserName = 'user_name';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserRole = 'user_role';
  static const String _keyOfflineCacheEnabled = 'offline_cache_enabled';

  /// Wajib dipanggil di main() sebelum runApp()
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static bool get isLoggedIn => _prefs.getBool(_keyIsLoggedIn) ?? false;
  static String get userUid => _prefs.getString(_keyUserUid) ?? '';
  static String get userName => _prefs.getString(_keyUserName) ?? 'User';
  static String get userEmail =>
      _prefs.getString(_keyUserEmail) ?? 'user@gmail.com';
  static String get userRole => _prefs.getString(_keyUserRole) ?? 'user';
  static bool get isAdmin => userRole == 'admin';
  static bool get isOfflineCacheEnabled =>
      _prefs.getBool(_keyOfflineCacheEnabled) ?? true;

  /// Simpan sesi saat berhasil login (Email/Password maupun Google)
  static Future<void> saveLoginSession({
    required String uid,
    required String name,
    required String email,
    String role = 'user',
  }) async {
    await _prefs.setBool(_keyIsLoggedIn, true);
    await _prefs.setString(_keyUserUid, uid);
    await _prefs.setString(_keyUserName, name);
    await _prefs.setString(_keyUserEmail, email);
    await _prefs.setString(_keyUserRole, role);
  }

  /// Perbarui nama tampilan saat diedit di halaman Profile
  static Future<void> updateUserName(String newName) async {
    await _prefs.setString(_keyUserName, newName);
  }

  /// Simpan pengaturan aktif/nonaktif pencatatan SQLite offline
  static Future<void> setOfflineCacheEnabled(bool enabled) async {
    await _prefs.setBool(_keyOfflineCacheEnabled, enabled);
  }

  /// Hapus sesi login saat tombol Keluar ditekan
  static Future<void> clearSession() async {
    await _prefs.setBool(_keyIsLoggedIn, false);
    await _prefs.remove(_keyUserUid);
    await _prefs.remove(_keyUserName);
    await _prefs.remove(_keyUserEmail);
    await _prefs.remove(_keyUserRole);
  }
}
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/core/network/supabase_config.dart';

class SettingsLocalDataSource {
  final SharedPreferences prefs;
  final SupabaseConfig supabaseConfig;

  const SettingsLocalDataSource(
    this.prefs, {
    this.supabaseConfig = SupabaseConfig.empty,
  });

  static const String _keyDarkMode = 'is_dark_mode';
  static const String _keyNotifications = 'notifications_enabled';
  static const String _keyLocalOnly = 'is_local_only';
  static const String _keyColorSchemeSeed = 'color_scheme_seed';
  static const String _legacyKeySupabaseUrl = 'supabase_url';
  static const String _legacyKeySupabaseAnonKey = 'supabase_anon_key';
  static const int defaultColorSchemeSeedValue = 0xFF6366F1;

  bool get isDarkMode => prefs.getBool(_keyDarkMode) ?? true;
  Future<void> setDarkMode(bool val) => prefs.setBool(_keyDarkMode, val);

  bool get notificationsEnabled => prefs.getBool(_keyNotifications) ?? true;
  Future<void> setNotificationsEnabled(bool val) =>
      prefs.setBool(_keyNotifications, val);

  bool get isLocalOnlyMode =>
      prefs.getBool(_keyLocalOnly) ?? supabaseConfig.startInLocalOnly;
  Future<void> setLocalOnlyMode(bool val) => prefs.setBool(_keyLocalOnly, val);

  int get colorSchemeSeedValue =>
      prefs.getInt(_keyColorSchemeSeed) ?? defaultColorSchemeSeedValue;
  Future<void> setColorSchemeSeedValue(int val) =>
      prefs.setInt(_keyColorSchemeSeed, val);

  Future<void> clearAll() async {
    await prefs.remove(_keyDarkMode);
    await prefs.remove(_keyNotifications);
    await prefs.remove(_keyLocalOnly);
    await prefs.remove(_keyColorSchemeSeed);
    await prefs.remove(_legacyKeySupabaseUrl);
    await prefs.remove(_legacyKeySupabaseAnonKey);
  }
}

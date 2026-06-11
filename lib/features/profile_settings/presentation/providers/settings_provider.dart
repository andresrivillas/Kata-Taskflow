import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskflow/core/network/supabase_config.dart';
import 'package:taskflow/core/network/supabase_manager.dart';
import 'package:taskflow/features/profile_settings/data/datasources/settings_local_datasource.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState {
  static const _unset = Object();

  final bool isDarkMode;
  final bool notificationsEnabled;
  final bool isLocalOnlyMode;
  final bool isSupabaseConnected;
  final Color colorSchemeSeed;
  final String? connectionError;

  const SettingsState({
    required this.isDarkMode,
    required this.notificationsEnabled,
    required this.isLocalOnlyMode,
    required this.isSupabaseConnected,
    required this.colorSchemeSeed,
    this.connectionError,
  });

  SettingsState copyWith({
    bool? isDarkMode,
    bool? notificationsEnabled,
    bool? isLocalOnlyMode,
    bool? isSupabaseConnected,
    Color? colorSchemeSeed,
    Object? connectionError = _unset,
  }) {
    return SettingsState(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isLocalOnlyMode: isLocalOnlyMode ?? this.isLocalOnlyMode,
      isSupabaseConnected: isSupabaseConnected ?? this.isSupabaseConnected,
      colorSchemeSeed: colorSchemeSeed ?? this.colorSchemeSeed,
      connectionError: connectionError == _unset
          ? this.connectionError
          : connectionError as String?,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  final SettingsLocalDataSource _dataSource;

  SettingsNotifier(this._dataSource)
    : super(
        SettingsState(
          isDarkMode: _dataSource.isDarkMode,
          notificationsEnabled: _dataSource.notificationsEnabled,
          isLocalOnlyMode: _dataSource.isLocalOnlyMode,
          isSupabaseConnected: SupabaseManager.instance.isInitialized,
          colorSchemeSeed: Color(_dataSource.colorSchemeSeedValue),
          connectionError: SupabaseManager.instance.connectionError,
        ),
      );

  Future<void> toggleDarkMode(bool enabled) async {
    await _dataSource.setDarkMode(enabled);
    state = state.copyWith(isDarkMode: enabled);
  }

  Future<void> toggleNotifications(bool enabled) async {
    await _dataSource.setNotificationsEnabled(enabled);
    state = state.copyWith(notificationsEnabled: enabled);
  }

  Future<void> toggleLocalOnlyMode(bool enabled) async {
    await _dataSource.setLocalOnlyMode(enabled);
    state = state.copyWith(isLocalOnlyMode: enabled);

    if (!enabled && !state.isSupabaseConnected) {
      await refreshSupabaseConnection();
    }
  }

  Future<void> updateColorSchemeSeed(Color color) async {
    await _dataSource.setColorSchemeSeedValue(color.toARGB32());
    state = state.copyWith(colorSchemeSeed: color);
  }

  Future<bool> refreshSupabaseConnection() async {
    state = state.copyWith(connectionError: null);

    final config = _dataSource.supabaseConfig;
    final success = await SupabaseManager.instance.initialize(
      config.url,
      config.publishableKey,
    );

    state = state.copyWith(
      isSupabaseConnected: success,
      connectionError: SupabaseManager.instance.connectionError,
    );

    return success;
  }

  Future<void> resetAll() async {
    await _dataSource.clearAll();
    state = SettingsState(
      isDarkMode: _dataSource.isDarkMode,
      notificationsEnabled: _dataSource.notificationsEnabled,
      isLocalOnlyMode: _dataSource.isLocalOnlyMode,
      isSupabaseConnected: SupabaseManager.instance.isInitialized,
      colorSchemeSeed: Color(_dataSource.colorSchemeSeedValue),
      connectionError: SupabaseManager.instance.connectionError,
    );
  }
}

final supabaseConfigProvider = Provider<SupabaseConfig>((ref) {
  return SupabaseConfig.empty;
});

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize SharedPreferences in main.dart first!');
});

final settingsDataSourceProvider = Provider<SettingsLocalDataSource>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final supabaseConfig = ref.watch(supabaseConfigProvider);
  return SettingsLocalDataSource(prefs, supabaseConfig: supabaseConfig);
});

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>(
  (ref) {
    final dataSource = ref.watch(settingsDataSourceProvider);
    return SettingsNotifier(dataSource);
  },
);

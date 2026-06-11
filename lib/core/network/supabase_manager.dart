import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:taskflow/core/network/supabase_config.dart';

class SupabaseManager {
  static SupabaseManager? _instance;
  static SupabaseManager get instance => _instance ??= SupabaseManager._();

  SupabaseManager._();

  bool _initialized = false;
  String? _url;
  String? _publishableKey;
  String? _connectionError;

  bool get isInitialized => _initialized;
  String? get connectionError => _connectionError;

  String? get currentUserId => client?.auth.currentUser?.id;

  SupabaseClient? get client {
    if (!_initialized) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<bool> initialize(String url, String publishableKey) async {
    final normalizedUrl = SupabaseConfig.normalizeProjectUrl(url);
    final normalizedKey = publishableKey.trim();

    if (normalizedUrl.isEmpty || normalizedKey.isEmpty) {
      _initialized = false;
      _connectionError =
          'Supabase is not configured. Check SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY in .env.';
      return false;
    }

    try {
      if (_initialized) {
        final matchesExistingClient =
            _url == normalizedUrl && _publishableKey == normalizedKey;
        if (!matchesExistingClient) {
          _connectionError =
              'Supabase was already initialized with a different project.';
        } else {
          _connectionError = null;
        }
        return matchesExistingClient;
      }

      if (!await _canReachSupabaseAuth(normalizedUrl, normalizedKey)) {
        _initialized = false;
        return false;
      }

      try {
        Supabase.instance.client;
        final matchesExistingClient =
            _url == null ||
            (_url == normalizedUrl && _publishableKey == normalizedKey);
        if (!matchesExistingClient) {
          _connectionError =
              'Supabase was already initialized with a different project.';
          return false;
        }

        _initialized = true;
        _url = normalizedUrl;
        _publishableKey = normalizedKey;
        _connectionError = null;
        return true;
      } catch (_) {}

      await Supabase.initialize(
        url: normalizedUrl,
        publishableKey: normalizedKey,
      );
      _initialized = true;
      _url = normalizedUrl;
      _publishableKey = normalizedKey;
      _connectionError = null;
      return true;
    } catch (e) {
      _initialized = false;
      _connectionError = 'Supabase initialization failed: $e';
      return false;
    }
  }

  void reset() {
    _initialized = false;
    _connectionError = null;
    _url = null;
    _publishableKey = null;
  }

  Future<bool> _canReachSupabaseAuth(String url, String publishableKey) async {
    final projectUri = Uri.tryParse(url);
    if (projectUri == null || !projectUri.hasScheme || projectUri.host.isEmpty) {
      _connectionError = 'SUPABASE_URL in .env is not a valid project URL.';
      return false;
    }

    if (projectUri.scheme != 'https' && projectUri.scheme != 'http') {
      _connectionError = 'SUPABASE_URL must start with http:// or https://.';
      return false;
    }

    final healthUri = Uri.parse('$url/auth/v1/health');

    try {
      final response = await http
          .get(healthUri, headers: {'apikey': publishableKey})
          .timeout(const Duration(seconds: 8));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _connectionError = null;
        return true;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        _connectionError =
            'Supabase rejected the publishable key in .env. Check SUPABASE_PUBLISHABLE_KEY.';
        return false;
      }

      _connectionError =
          'Supabase health check failed with HTTP ${response.statusCode}.';
      return false;
    } on TimeoutException {
      _connectionError = 'Supabase health check timed out.';
      return false;
    } catch (e) {
      _connectionError = 'Supabase health check failed: $e';
      return false;
    }
  }
}

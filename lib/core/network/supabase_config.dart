import 'package:flutter/services.dart' show rootBundle;

class SupabaseConfig {
  static const empty = SupabaseConfig(
    url: '',
    publishableKey: '',
    startInLocalOnly: true,
  );

  final String url;
  final String publishableKey;
  final bool startInLocalOnly;

  const SupabaseConfig({
    required this.url,
    required this.publishableKey,
    required this.startInLocalOnly,
  });

  bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  static Future<SupabaseConfig> loadFromEnvAsset() async {
    try {
      final content = await rootBundle.loadString('.env');
      return fromEnvContent(content);
    } catch (_) {
      return empty;
    }
  }

  static SupabaseConfig fromEnvContent(String content) {
    final env = _parseEnv(content);
    final url = normalizeProjectUrl(
      env['SUPABASE_URL'] ?? env['SUPABASE_REST_URL'] ?? '',
    );
    final publishableKey =
        env['SUPABASE_PUBLISHABLE_KEY'] ??
        env['SUPABASE_ANON_KEY'] ??
        env['APIKEY'] ??
        '';
    final startInLocalOnly =
        _parseBool(env['SUPABASE_START_IN_LOCAL_ONLY']) ?? !url.isNotEmpty;

    return SupabaseConfig(
      url: url,
      publishableKey: publishableKey.trim(),
      startInLocalOnly: startInLocalOnly,
    );
  }

  static String normalizeProjectUrl(String value) {
    var url = value.trim();
    if (url.isEmpty) return '';

    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }

    if (url.endsWith('/rest/v1')) {
      url = url.substring(0, url.length - '/rest/v1'.length);
    }

    return url;
  }

  static Map<String, String> _parseEnv(String content) {
    final env = <String, String>{};

    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      final separatorIndex = line.indexOf('=');
      if (separatorIndex == -1) continue;

      final key = line.substring(0, separatorIndex).trim();
      var value = line.substring(separatorIndex + 1).trim();

      if ((value.startsWith('"') && value.endsWith('"')) ||
          (value.startsWith("'") && value.endsWith("'"))) {
        value = value.substring(1, value.length - 1);
      }

      if (key.isNotEmpty) {
        env[key] = value;
      }
    }

    return env;
  }

  static bool? _parseBool(String? value) {
    if (value == null) return null;

    switch (value.trim().toLowerCase()) {
      case 'true':
      case '1':
      case 'yes':
        return true;
      case 'false':
      case '0':
      case 'no':
        return false;
      default:
        return null;
    }
  }
}

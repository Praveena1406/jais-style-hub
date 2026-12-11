import 'package:flutter/foundation.dart';

/// Supply API_BASE_URL to both release builds when the backend is hosted separately.
/// A same-origin web deployment may proxy /api and /uploads to the backend.
class AppConfig {
  static const String _configuredUrl = String.fromEnvironment('API_BASE_URL');
  static final String productionBaseUrl = kIsWeb
      ? '${Uri.base.origin}/api'
      : 'https://YOUR-RENDER-SERVICE.onrender.com/api';
  static const String _localBaseUrl = kIsWeb
      ? 'http://localhost:5000/api'
      : 'http://10.84.249.219:5000/api';
  static final String baseUrl = _configuredUrl.isNotEmpty
      ? _configuredUrl.replaceFirst(RegExp(r'/+$'), '')
      : (kReleaseMode ? productionBaseUrl : _localBaseUrl);
  static const Duration requestTimeout = Duration(seconds: 25);
}

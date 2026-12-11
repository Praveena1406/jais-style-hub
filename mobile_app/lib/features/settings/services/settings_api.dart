
import '../../../core/network/api_client.dart';

/// MEMBER 3 - Settings API
class SettingsApi {
  final _api = ApiClient.instance;

  Future<Map<String, dynamic>> fetchSettings() async {
    final response = await _api.get('/settings');

    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }

    throw Exception('Invalid settings response');
  }

  Future<Map<String, dynamic>> updateSettings(
    Map<String, dynamic> settings,
  ) async {
    final response = await _api.put(
      '/settings',
      body: settings,
    );

    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }

    throw Exception('Invalid settings update response');
  }
}

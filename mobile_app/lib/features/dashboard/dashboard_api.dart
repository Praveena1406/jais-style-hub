import '../../core/network/api_client.dart';

class DashboardApi {
  final _api = ApiClient.instance;
  Future<Map<String, dynamic>> fetchSummary() async =>
      Map<String, dynamic>.from(await _api.get('/dashboard/summary') as Map);
}

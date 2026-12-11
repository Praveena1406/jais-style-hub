import '../../core/network/api_client.dart';

class CustomerApi {
  final _api = ApiClient.instance;

  Future<List<Map<String, dynamic>>> fetchCustomers({String search = ''}) async {
    final data = await _api.get('/customers', query: {'search': search});
    return (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> saveCustomer(Map<String, dynamic> customer) async {
    await _api.post('/customers', body: customer);
  }

  Future<Map<String, dynamic>> bulkUpload(List<Map<String, dynamic>> customers) async =>
      Map<String, dynamic>.from(await _api.post('/customers/bulk', body: {'customers': customers}) as Map);
}

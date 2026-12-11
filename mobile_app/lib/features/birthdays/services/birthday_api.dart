
import '../../../core/network/api_client.dart';
import '../models/birthday_customer.dart';

/// MEMBER 3 - Birthday API service.
class BirthdayApi {
  final _api = ApiClient.instance;

  /// Fetch birthdays from backend.
  /// Supported ranges: 2days, weekly, monthly.
  Future<List<BirthdayCustomer>> fetchBirthdays(
    String range,
  ) async {
    final response = await _api.get(
      '/birthdays',
      query: {'range': range},
    );

    final List<dynamic> items = response as List<dynamic>;

    return items
        .map(
          (item) => BirthdayCustomer.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  /// Request a birthday wish.
  Future<dynamic> sendWish(int customerId) async {
    return await _api.post(
      '/birthdays/$customerId/send-wish',
    );
  }
}

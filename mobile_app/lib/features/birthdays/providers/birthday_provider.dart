
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/birthday_customer.dart';
import '../services/birthday_api.dart';
import '../../settings/services/settings_api.dart';

/// MEMBER 3 - Birthdays, Alerts & Settings
class BirthdayProvider extends ChangeNotifier {
  final BirthdayApi _api = BirthdayApi();
  final SettingsApi _settingsApi = SettingsApi();

  bool loading = false;
  String? error;

  String selectedRange = 'monthly';
  List<BirthdayCustomer> birthdays = [];

  Future<void> fetchBirthdays({String? range}) async {
    if (range != null) {
      selectedRange = range;
    }

    loading = true;
    error = null;
    notifyListeners();

    try {
      birthdays = await _api.fetchBirthdays(selectedRange);
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Open WhatsApp with the latest saved birthday message.
  Future<bool> sendWish(int customerId) async {
    try {
      final customer = birthdays.firstWhere(
        (item) => item.customerId == customerId,
      );

      final phone = (customer.phone ?? '').replaceAll(
        RegExp(r'[^0-9]'),
        '',
      );

      if (phone.isEmpty) {
        error = 'Customer phone number is missing';
        notifyListeners();
        return false;
      }

      final formattedPhone =
          phone.startsWith('91') ? phone : '91$phone';

      // Fetch the latest saved birthday message from Settings.
      final settings = await _settingsApi.fetchSettings();

      final template =
          (settings['wishMessageTemplate'] ?? 
                  'Happy Birthday {name}! Wishing you a wonderful year ahead.')
              .toString();

      // Replace customer name in the saved template.
      final wishMessage = template.replaceAll(
        '{name}',
        customer.name,
      );

      final message = Uri.encodeComponent(wishMessage);

      final whatsappUrl = Uri.parse(
        'https://wa.me/$formattedPhone?text=$message',
      );

      final opened = await launchUrl(
        whatsappUrl,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        error = 'Unable to open WhatsApp';
        notifyListeners();
      }

      return opened;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void changeRange(String range) {
    if (selectedRange != range) {
      fetchBirthdays(range: range);
    }
  }
}

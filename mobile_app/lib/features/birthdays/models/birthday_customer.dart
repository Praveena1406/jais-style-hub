
/// MEMBER 3 - Birthdays, Alerts & Settings
/// Customer birthday details from backend API.
class BirthdayCustomer {
  final int customerId;
  final String name;
  final String? phone;
  final String dob;
  final int daysLeft;
  final int turningAge;
  final bool isToday;

  BirthdayCustomer({
    required this.customerId,
    required this.name,
    this.phone,
    required this.dob,
    required this.daysLeft,
    required this.turningAge,
    required this.isToday,
  });

  factory BirthdayCustomer.fromJson(Map<String, dynamic> json) {
    return BirthdayCustomer(
      customerId: (json['customerId'] as num).toInt(),
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String?,
      dob: json['dob']?.toString() ?? '',
      daysLeft: (json['daysLeft'] as num?)?.toInt() ?? 0,
      turningAge: (json['turningAge'] as num?)?.toInt() ?? 0,
      isToday: json['isToday'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'name': name,
      'phone': phone,
      'dob': dob,
      'daysLeft': daysLeft,
      'turningAge': turningAge,
      'isToday': isToday,
    };
  }
}

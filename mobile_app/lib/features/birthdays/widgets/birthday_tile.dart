
import 'package:flutter/material.dart';
import '../models/birthday_customer.dart';

/// MEMBER 3 - Birthdays, Alerts & Settings
/// Displays one customer's birthday details.
class BirthdayTile extends StatelessWidget {
  final BirthdayCustomer customer;
  final VoidCallback onSendWish;

  const BirthdayTile({
    super.key,
    required this.customer,
    required this.onSendWish,
  });

  @override
  Widget build(BuildContext context) {
    final bool isUrgent = customer.daysLeft <= 2;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      color: const Color(0xFFFFFAF4),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isUrgent
              ? const Color(0xFFC49A45)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF6D263B),
                  child: Text(
                    customer.name.isNotEmpty
                        ? customer.name[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF533324),
                        ),
                      ),
                      Text(
                        customer.phone ?? 'Phone unavailable',
                      ),
                    ],
                  ),
                ),
                if (isUrgent)
                  const Chip(
                    label: Text('Upcoming'),
                    backgroundColor: Color(0xFFF3DFAE),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('DOB: ${customer.dob}'),
            Text('Turning age: ${customer.turningAge}'),
            const SizedBox(height: 8),
            Text(
              customer.isToday
                  ? 'Birthday Today! 🎂'
                  : 'Birthday in ${customer.daysLeft} days',
              style: const TextStyle(
                color: Color(0xFF6D263B),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onSendWish,
                icon: const Icon(Icons.card_giftcard),
                label: const Text('Send Wish'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6D263B),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

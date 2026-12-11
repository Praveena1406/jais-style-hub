import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/web_footer.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../services/settings_api.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _api = SettingsApi();

  final _limit = TextEditingController();
  final _reminderDays = TextEditingController();
  final _wishTemplate = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  

  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _limit.dispose();
    _reminderDays.dispose();
    _wishTemplate.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _api.fetchSettings();

      _limit.text = '${data['defaultStockLimit'] ?? 5}';
      _reminderDays.text =
          '${data['dobReminderDaysBefore'] ?? 2}';

      
      _wishTemplate.text =
          data['wishMessageTemplate'] ??
          'Happy Birthday {name}! Wishing you a wonderful year ahead.';

    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    final stockLimit = int.tryParse(_limit.text);
    final reminderDays = int.tryParse(_reminderDays.text);

    if (stockLimit == null || stockLimit < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid stock threshold'),
        ),
      );
      return;
    }

    if (reminderDays == null ||
        reminderDays < 0 ||
        reminderDays > 365) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter reminder days between 0 and 365'),
        ),
      );
      return;
    }

    if (_wishTemplate.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Birthday message cannot be empty'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await _api.updateSettings({
        'defaultStockLimit': stockLimit,
        'dobReminderDaysBefore': reminderDays,
        'wishMessageTemplate': _wishTemplate.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Settings'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: TextButton(
                    onPressed: _load,
                    child: Text('Retry · $_error'),
                  ),
                )
              : CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(18),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.burgundy,
                            Color(0xFF9B5262),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.white24,
                            radius: 25,
                            child: Icon(
                              Icons.storefront,
                              color: Colors.white,
                              size: 27,
                            ),
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Jai’s Style Hub',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Store management preferences',
                                  style: TextStyle(
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    _sectionTitle('INVENTORY'),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Low-stock threshold',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Show an alert when a product’s available stock reaches this quantity.',
                              style: TextStyle(color: Colors.black54),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _limit,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Default stock limit',
                                suffixText: 'units',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    _sectionTitle('BIRTHDAY REMINDERS'),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Reminder days before birthday',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Choose how many days before a customer birthday the store should receive a reminder.',
                              style: TextStyle(color: Colors.black54),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _reminderDays,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Days before',
                                suffixText: 'days',
                              ),
                            ),
                            const Divider(height: 28),
                            
                            const SizedBox(height: 10),
                            TextField(
                              controller: _wishTemplate,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                labelText: 'Birthday wish message',
                                hintText: 'Use {name} for customer name',
                                alignLabelWithHint: true,
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(
                          _saving ? 'Saving...' : 'Save settings',
                        ),
                      ),
                    ),
                        ]),
                      ),
                    ),
                    if (ResponsiveLayout.desktop(MediaQuery.sizeOf(context).width))
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: WebFooter(),
                        ),
                      ),
                  ],
                ),
    ));
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: AppColors.burgundy,
        letterSpacing: 1,
      ),
    );
  }
}

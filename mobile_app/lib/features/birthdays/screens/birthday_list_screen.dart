import '../../../core/widgets/responsive_layout.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/birthday_provider.dart';
import '../widgets/birthday_tile.dart';

class BirthdayListScreen extends StatefulWidget {
  const BirthdayListScreen({super.key});

  @override
  State<BirthdayListScreen> createState() =>
      _BirthdayListScreenState();
}

class _BirthdayListScreenState extends State<BirthdayListScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<BirthdayProvider>().fetchBirthdays();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(
        title: const Text('Birthdays'),
        backgroundColor: const Color(0xFF6D263B),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => context.read<BirthdayProvider>().fetchBirthdays(),
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Consumer<BirthdayProvider>(
        builder: (context, provider, child) {
          return Column(
            children: [
              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _filterButton(
                        provider,
                        '2 Days Before',
                        '2days',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _filterButton(
                        provider,
                        'Weekly',
                        'weekly',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _filterButton(
                        provider,
                        'Monthly',
                        'monthly',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (provider.loading)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (provider.error != null)
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 40,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            provider.error!,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () =>
                                provider.fetchBirthdays(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (provider.birthdays.isEmpty)
                const Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.cake_outlined,
                          size: 55,
                          color: Color(0xFFC49A45),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No upcoming birthdays found',
                          style: TextStyle(
                            fontSize: 16,
                            color: Color(0xFF533324),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: provider.fetchBirthdays,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: provider.birthdays.length,
                      itemBuilder: (context, index) {
                        final customer =
                            provider.birthdays[index];

                        return BirthdayTile(
                          customer: customer,
                          onSendWish: () async {
                            final success =
                                await provider.sendWish(
                              customer.customerId,
                            );

                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'WhatsApp opened. Please send the wish.'
                                      : 'Unable to open WhatsApp',
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ));
  }

  Widget _filterButton(
    BirthdayProvider provider,
    String label,
    String range,
  ) {
    final selected = provider.selectedRange == range;

    return ElevatedButton(
      onPressed: () => provider.changeRange(range),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 45),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        backgroundColor: selected
            ? const Color(0xFF6D263B)
            : const Color(0xFFFFFAF4),
        foregroundColor: selected
            ? Colors.white
            : const Color(0xFF533324),
        elevation: selected ? 2 : 0,
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

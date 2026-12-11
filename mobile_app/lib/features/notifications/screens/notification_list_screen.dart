import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/web_footer.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';
import '../../../core/theme/app_colors.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});
  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  String _filter = 'Unread';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<NotificationProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final unreadItems = provider.notifications.where((n) => !n.isRead).toList();
    final readItems = provider.notifications.where((n) => n.isRead).toList();
    final visibleItems = _filter == 'Unread' ? unreadItems : _filter == 'Read' ? readItems : provider.notifications;
    Widget body;
    if (provider.loading && provider.notifications.isEmpty) {
      body = _emptyWithFooter(const CircularProgressIndicator());
    } else if (provider.error != null && provider.notifications.isEmpty) {
      body = _emptyWithFooter(TextButton(onPressed: provider.load, child: Text('Retry: ${provider.error}')));
    } else if (provider.notifications.isEmpty) {
      body = _emptyWithFooter(const Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.notifications_none, size: 48, color: AppColors.burgundy),
        SizedBox(height: 8),
        Text("You're all caught up"),
      ]));
    } else if (visibleItems.isEmpty) {
      body = _emptyWithFooter(Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(_filter == 'Unread' ? Icons.mark_email_read_outlined : Icons.inbox_outlined, size: 44, color: AppColors.burgundy),
        const SizedBox(height: 8),
        Text(_filter == 'Unread' ? 'No unread alerts' : 'No ${_filter.toLowerCase()} alerts yet'),
      ]));
    } else {
      body = RefreshIndicator(
        onRefresh: provider.load,
        child: ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: visibleItems.length +
              (ResponsiveLayout.desktop(MediaQuery.sizeOf(context).width) ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (index == visibleItems.length) return const WebFooter();
            final item = visibleItems[index];
            final lowStock = item.type == 'low_stock';
            return Card(
              color: item.isRead ? Colors.white : AppColors.cream,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: lowStock ? Colors.orange.shade100 : AppColors.cream,
                  child: Icon(
                    lowStock ? Icons.inventory_2_outlined : Icons.notifications_active_outlined,
                    color: lowStock ? Colors.deepOrange : AppColors.burgundy,
                  ),
                ),
                title: Text(item.title, style: TextStyle(fontWeight: item.isRead ? FontWeight.w500 : FontWeight.bold)),
                subtitle: Text('${item.body}\n${item.createdAt.toLocal()}'),
                isThreeLine: true,
                trailing: item.isRead
                    ? const Icon(Icons.check, color: Colors.green)
                    : const Icon(Icons.circle, size: 9, color: AppColors.burgundy),
                onTap: item.isRead ? null : () => provider.markRead(item.id),
              ),
            );
          },
        ),
      );
    }

    return ResponsiveLayout(child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Alerts'),
        actions: [
          if (provider.unread > 0) TextButton(onPressed: provider.markAllRead, child: const Text('Mark all read')),
          IconButton(onPressed: provider.load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'Unread', label: Text('Unread (${provider.unread})'), icon: const Icon(Icons.mark_email_unread_outlined)),
                ButtonSegment(value: 'Read', label: Text('Read (${readItems.length})'), icon: const Icon(Icons.drafts_outlined)),
                ButtonSegment(value: 'All', label: Text('All (${provider.notifications.length})')),
              ],
              selected: {_filter},
              onSelectionChanged: (value) => setState(() => _filter = value.first),
            ),
          ),
          Expanded(child: body),
        ],
      ),
    ));
  }

  Widget _emptyWithFooter(Widget content) => ListView(children: [
        SizedBox(height: MediaQuery.sizeOf(context).height, child: Center(child: content)),
        if (ResponsiveLayout.desktop(MediaQuery.sizeOf(context).width))
          const WebFooter(),
      ]);
}

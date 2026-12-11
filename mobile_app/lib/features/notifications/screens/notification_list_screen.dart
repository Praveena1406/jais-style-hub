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
  final Set<String> _selectedIds = {};
  bool _selectionMode = false;
  bool _deleting = false;

  void _toggleSelectionMode() {
    setState(() {
      _selectionMode = !_selectionMode;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String id, bool? selected) {
    setState(() {
      if (selected == true) {
        _selectedIds.add(id);
      } else {
        _selectedIds.remove(id);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<NotificationProvider>().load());
  }

  Future<void> _deleteSelected() async {
    final ids = _selectedIds.toList();
    if (ids.isEmpty || _deleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete alerts?'),
        content: Text(
            'Delete ${ids.length} selected alert${ids.length == 1 ? '' : 's'}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await context.read<NotificationProvider>().deleteNotifications(ids);
      if (!mounted) return;
      setState(() {
        _selectedIds.clear();
        _selectionMode = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                '${ids.length} alert${ids.length == 1 ? '' : 's'} deleted')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete alerts: $error')),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final unreadItems = provider.notifications.where((n) => !n.isRead).toList();
    final readItems = provider.notifications.where((n) => n.isRead).toList();
    final visibleItems = _filter == 'Unread'
        ? unreadItems
        : _filter == 'Read'
            ? readItems
            : provider.notifications;
    final selectedVisibleCount =
        visibleItems.where((n) => _selectedIds.contains(n.id)).length;
    final allVisibleSelected =
        visibleItems.isNotEmpty && selectedVisibleCount == visibleItems.length;
    Widget body;
    if (provider.loading && provider.notifications.isEmpty) {
      body = _emptyWithFooter(const CircularProgressIndicator());
    } else if (provider.error != null && provider.notifications.isEmpty) {
      body = _emptyWithFooter(TextButton(
          onPressed: provider.load, child: Text('Retry: ${provider.error}')));
    } else if (provider.notifications.isEmpty) {
      body = _emptyWithFooter(
          const Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.notifications_none, size: 48, color: AppColors.burgundy),
        SizedBox(height: 8),
        Text("You're all caught up"),
      ]));
    } else if (visibleItems.isEmpty) {
      body = _emptyWithFooter(Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(
            _filter == 'Unread'
                ? Icons.mark_email_read_outlined
                : Icons.inbox_outlined,
            size: 44,
            color: AppColors.burgundy),
        const SizedBox(height: 8),
        Text(_filter == 'Unread'
            ? 'No unread alerts'
            : 'No ${_filter.toLowerCase()} alerts yet'),
      ]));
    } else {
      body = RefreshIndicator(
        onRefresh: provider.load,
        child: ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: visibleItems.length +
              (ResponsiveLayout.desktop(MediaQuery.sizeOf(context).width)
                  ? 1
                  : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (index == visibleItems.length) return const WebFooter();
            final item = visibleItems[index];
            final lowStock = item.type == 'low_stock';
            return Card(
              color: item.isRead ? Colors.white : AppColors.cream,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      lowStock ? Colors.orange.shade100 : AppColors.cream,
                  child: Icon(
                    lowStock
                        ? Icons.inventory_2_outlined
                        : Icons.notifications_active_outlined,
                    color: lowStock ? Colors.deepOrange : AppColors.burgundy,
                  ),
                ),
                title: Text(item.title,
                    style: TextStyle(
                        fontWeight:
                            item.isRead ? FontWeight.w500 : FontWeight.bold)),
                subtitle: Text('${item.body}\n${item.createdAt.toLocal()}'),
                isThreeLine: true,
                trailing: _selectionMode
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.isRead)
                            const Icon(Icons.check, color: Colors.green)
                          else
                            const Icon(Icons.circle,
                                size: 9, color: AppColors.burgundy),
                          Checkbox(
                            value: _selectedIds.contains(item.id),
                            onChanged: (selected) =>
                                _toggleSelection(item.id, selected),
                          ),
                        ],
                      )
                    : item.isRead
                        ? const Icon(Icons.check, color: Colors.green)
                        : const Icon(Icons.circle,
                            size: 9, color: AppColors.burgundy),
                onTap: _selectionMode
                    ? () => _toggleSelection(
                        item.id, !_selectedIds.contains(item.id))
                    : item.isRead
                        ? null
                        : () => provider.markRead(item.id),
              ),
            );
          },
        ),
      );
    }

    return ResponsiveLayout(
        child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Alerts'),
        actions: [
          if (provider.unread > 0 && !_selectionMode)
            TextButton(
                onPressed: provider.markAllRead,
                child: const Text('Mark all read')),
          if (provider.notifications.isNotEmpty)
            IconButton(
              tooltip: _selectionMode
                  ? 'Cancel selection'
                  : 'Select alerts to delete',
              onPressed: _toggleSelectionMode,
              icon: Icon(_selectionMode ? Icons.close : Icons.delete_outline),
            ),
          IconButton(onPressed: provider.load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(
                    value: 'Unread',
                    label: Text('Unread (${provider.unread})'),
                    icon: const Icon(Icons.mark_email_unread_outlined)),
                ButtonSegment(
                    value: 'Read',
                    label: Text('Read (${readItems.length})'),
                    icon: const Icon(Icons.drafts_outlined)),
                ButtonSegment(
                    value: 'All',
                    label: Text('All (${provider.notifications.length})')),
              ],
              selected: {_filter},
              onSelectionChanged: (value) => setState(() {
                _filter = value.first;
                _selectedIds.clear();
              }),
            ),
          ),
          if (_selectionMode && visibleItems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Checkbox(
                    tristate: true,
                    value: allVisibleSelected
                        ? true
                        : selectedVisibleCount > 0
                            ? null
                            : false,
                    onChanged: (_) => setState(() {
                      if (allVisibleSelected) {
                        _selectedIds.removeAll(visibleItems.map((n) => n.id));
                      } else {
                        _selectedIds.addAll(visibleItems.map((n) => n.id));
                      }
                    }),
                  ),
                  const Text('Select all'),
                  const Spacer(),
                  if (_selectedIds.isNotEmpty)
                    FilledButton.icon(
                      onPressed: _deleting ? null : _deleteSelected,
                      icon: _deleting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline),
                      label: Text('Delete (${_selectedIds.length})'),
                    ),
                ],
              ),
            ),
          Expanded(child: body),
        ],
      ),
    ));
  }

  Widget _emptyWithFooter(Widget content) => ListView(children: [
        SizedBox(
            height: MediaQuery.sizeOf(context).height,
            child: Center(child: content)),
        if (ResponsiveLayout.desktop(MediaQuery.sizeOf(context).width))
          const WebFooter(),
      ]);
}

import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';

class NotificationItem {
  final String title;
  final String message;
  final String time;
  final String category;
  final IconData icon;
  final String? route;
  bool isRead;
  bool isImportant;

  NotificationItem({
    required this.title,
    required this.message,
    required this.time,
    required this.category,
    required this.isRead,
    required this.isImportant,
    required this.icon,
    this.route,
  });
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const categories = [
    'All',
    'Unread',
    'Events',
    'Bookings',
    'Payments',
    'Attendees',
    'Team',
  ];

  String selectedCategory = 'All';
  String searchQuery = '';
  final _searchController = TextEditingController();

  final List<NotificationItem> notifications = [
    NotificationItem(
      title: 'New booking received',
      message: 'Chimuka booked 2 seats for Annual Tech Expo 2026.',
      time: '2 min ago',
      category: 'Bookings',
      isRead: false,
      isImportant: false,
      icon: Icons.confirmation_number_outlined,
      route: AppRoutes.bookings,
    ),
    NotificationItem(
      title: 'Payment received',
      message: '₹2,000 received from John Smith for TXN-2026-00125.',
      time: '1 hour ago',
      category: 'Payments',
      isRead: false,
      isImportant: false,
      icon: Icons.account_balance_wallet_outlined,
      route: AppRoutes.payments,
    ),
    NotificationItem(
      title: 'Event coming up',
      message: 'Tech Conference 2026 is coming soon. Review arrangements.',
      time: '3 hours ago',
      category: 'Events',
      isRead: false,
      isImportant: true,
      icon: Icons.event_outlined,
      route: AppRoutes.events,
    ),
    NotificationItem(
      title: 'New attendee registration',
      message: 'Kelly Jodine registered for Annual Tech Expo 2026.',
      time: '5 hours ago',
      category: 'Attendees',
      isRead: false,
      isImportant: false,
      icon: Icons.person_add_alt_1_outlined,
      route: AppRoutes.attendees,
    ),
    NotificationItem(
      title: 'Payment pending',
      message: 'BK-1026 has an unpaid balance of ₹3,500.',
      time: '8 hours ago',
      category: 'Payments',
      isRead: false,
      isImportant: true,
      icon: Icons.pending_actions_outlined,
      route: AppRoutes.payments,
    ),
    NotificationItem(
      title: 'Team member assigned',
      message: 'Anita Sharma was assigned to the registration desk.',
      time: 'Yesterday',
      category: 'Team',
      isRead: true,
      isImportant: false,
      icon: Icons.groups_outlined,
      route: AppRoutes.employees,
    ),
    NotificationItem(
      title: 'Event status updated',
      message: 'Music Festival is still a draft. Publish it to open registrations.',
      time: '2 days ago',
      category: 'Events',
      isRead: true,
      isImportant: false,
      icon: Icons.edit_calendar_outlined,
      route: AppRoutes.events,
    ),
  ];

  int get unreadCount => notifications.where((n) => !n.isRead).length;
  int get importantCount => notifications.where((n) => n.isImportant).length;

  List<NotificationItem> get visibleNotifications {
    final query = searchQuery.trim().toLowerCase();
    return notifications.where((n) {
      final categoryMatch = selectedCategory == 'All' ||
          (selectedCategory == 'Unread' && !n.isRead) ||
          n.category == selectedCategory;
      final searchMatch = query.isEmpty ||
          n.title.toLowerCase().contains(query) ||
          n.message.toLowerCase().contains(query) ||
          n.category.toLowerCase().contains(query);
      return categoryMatch && searchMatch;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _markAllRead() {
    setState(() {
      for (final item in notifications) {
        item.isRead = true;
      }
    });
    _toast('Everything is marked as read.');
  }

  void _openNotification(NotificationItem item) {
    setState(() => item.isRead = true);
    if (item.route != null) Navigator.pushNamed(context, item.route!);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _showCategoryPicker() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filter by category',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  )),
              const SizedBox(height: 12),
              ...categories.map((category) => ListTile(
                    title: Text(category),
                    leading: Icon(_categoryIcon(category),
                        color: context.accent),
                    trailing: selectedCategory == category
                        ? Icon(Icons.check_circle, color: context.accent)
                        : null,
                    onTap: () => Navigator.pop(sheetContext, category),
                  )),
            ],
          ),
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() => selectedCategory = result);
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Unread':
        return Icons.mark_email_unread_outlined;
      case 'Events':
        return Icons.event_outlined;
      case 'Bookings':
        return Icons.confirmation_number_outlined;
      case 'Payments':
        return Icons.payments_outlined;
      case 'Attendees':
        return Icons.people_outline;
      case 'Team':
        return Icons.groups_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = visibleNotifications;

    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        backgroundColor: context.bg,
        foregroundColor: context.textPrimary,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Notifications',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 21)),
            Text('Your latest activity and updates',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.normal,
                    color: context.textMuted)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: unreadCount == 0 ? null : _markAllRead,
            icon: const Icon(Icons.done_all_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _summaryTile(
                        icon: Icons.notifications_active_outlined,
                        label: 'Total',
                        value: notifications.length.toString(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _summaryTile(
                        icon: Icons.mark_email_unread_outlined,
                        label: 'Unread',
                        value: unreadCount.toString(),
                        accent: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _summaryTile(
                        icon: Icons.star_outline_rounded,
                        label: 'Priority',
                        value: importantCount.toString(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: context.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: context.outline),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => searchQuery = value),
                          style: TextStyle(color: context.textPrimary, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Search activity...',
                            hintStyle: TextStyle(color: context.textFaint),
                            prefixIcon: Icon(Icons.search, color: context.textMuted),
                            suffixIcon: searchQuery.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => searchQuery = '');
                                    },
                                    icon: const Icon(Icons.close, size: 18),
                                  ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: context.card,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: context.outline),
                      ),
                      child: IconButton(
                        tooltip: 'Choose category',
                        onPressed: _showCategoryPicker,
                        icon: Icon(Icons.tune_rounded, color: context.accent),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: categories.map((category) {
                      final selected = selectedCategory == category;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => selectedCategory = category),
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : context.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                          selectedColor: AppColors.primary,
                          backgroundColor: context.card,
                          side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : context.outline),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? _emptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 11),
                    itemBuilder: (_, index) => _notificationCard(items[index]),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          switch (index) {
            case 0:
              Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
              break;
            case 1:
              Navigator.pushNamed(context, AppRoutes.events);
              break;
            case 2:
              Navigator.pushNamed(context, AppRoutes.createEvent);
              break;
            case 3:
              Navigator.pushReplacementNamed(context, AppRoutes.profile);
              break;
          }
        },
        items: [
          const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined), label: 'Home'),
          const BottomNavigationBarItem(
              icon: Icon(Icons.event_outlined), label: 'Events'),
          BottomNavigationBarItem(
              icon: Icon(Icons.add_circle_rounded,
                  size: 36, color: context.accent),
              label: 'Create'),
          const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required String label,
    required String value,
    bool accent = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
            color: accent ? AppColors.primary.withValues(alpha: .35) : context.outline),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: context.accent),
          const SizedBox(height: 7),
          Text(value,
              style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(color: context.textMuted, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _notificationCard(NotificationItem item) {
    return Dismissible(
      key: ObjectKey(item),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        setState(() => notifications.remove(item));
        _toast('Notification deleted.');
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: InkWell(
        onTap: () => _openNotification(item),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: item.isRead ? context.card : context.tintSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: item.isRead
                  ? context.outline
                  : AppColors.primary.withValues(alpha: .32),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: context.cardAlt,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, color: context.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.textPrimary,
                                fontSize: 13,
                                fontWeight: item.isRead
                                    ? FontWeight.w600
                                    : FontWeight.w800,
                              )),
                        ),
                        if (!item.isRead) ...[
                          const SizedBox(width: 7),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(item.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.textMuted,
                            fontSize: 11,
                            height: 1.45)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: context.cardAlt,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(item.category,
                              style: TextStyle(
                                  color: context.accent,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 8),
                        Text(item.time,
                            style: TextStyle(
                                color: context.textFaint, fontSize: 9)),
                        const Spacer(),
                        if (item.isImportant)
                          const Icon(Icons.star_rounded,
                              color: Colors.orange, size: 17),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.more_vert, color: context.textMuted, size: 20),
                onSelected: (action) {
                  setState(() {
                    if (action == 'important') {
                      item.isImportant = !item.isImportant;
                    } else if (action == 'read') {
                      item.isRead = true;
                    } else if (action == 'delete') {
                      notifications.remove(item);
                    }
                  });
                  if (action == 'delete') _toast('Notification deleted.');
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'important',
                    child: Text(item.isImportant
                        ? 'Remove priority'
                        : 'Mark as priority'),
                  ),
                  const PopupMenuItem(
                      value: 'read', child: Text('Mark as read')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    final filtered = selectedCategory != 'All' || searchQuery.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                  color: context.tintSurface, shape: BoxShape.circle),
              child: Icon(Icons.notifications_none_rounded,
                  color: context.accent, size: 40),
            ),
            const SizedBox(height: 17),
            Text(filtered ? 'No results found' : 'You’re all caught up',
                style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 7),
            Text(
              filtered
                  ? 'Try changing your search or category.'
                  : 'New activity will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.textMuted, fontSize: 12),
            ),
            if (filtered)
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    searchQuery = '';
                    selectedCategory = 'All';
                  });
                },
                child: const Text('Clear filters'),
              ),
          ],
        ),
      ),
    );
  }
}

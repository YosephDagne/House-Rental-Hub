import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  final NotificationService? notificationService;

  const NotificationsScreen({super.key, this.notificationService});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationService _notificationService;
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _notificationService = widget.notificationService ?? NotificationService();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final res = await _notificationService.getNotifications();
    if (!mounted) return;

    if (res.isSuccess) {
      setState(() {
        _notifications = res.data ?? [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res.error ?? 'Failed to load notifications';
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    final res = await _notificationService.markAllAsRead();
    if (res.isSuccess && mounted) {
      setState(() {
        _notifications = _notifications
            .map((n) => NotificationModel(
                  id: n.id,
                  title: n.title,
                  body: n.body,
                  type: n.type,
                  isRead: true,
                  referenceId: n.referenceId,
                  referenceType: n.referenceType,
                  createdAt: n.createdAt,
                ))
            .toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications marked as read')),
      );
    }
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'NEW_INQUIRY':
        return Icons.mark_email_unread_rounded;
      case 'INQUIRY_REPLY':
      case 'INQUIRY_STATUS_CHANGED':
        return Icons.fact_check_rounded;
      case 'PROPERTY_APPROVED':
      case 'PROPERTY_VERIFIED':
      case 'ACCOUNT_VERIFIED':
        return Icons.verified_rounded;
      case 'PROPERTY_REJECTED':
      case 'PROPERTY_SUSPENDED':
        return Icons.cancel_outlined;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _getColorForType(String type) {
    switch (type) {
      case 'PROPERTY_APPROVED':
      case 'PROPERTY_VERIFIED':
      case 'ACCOUNT_VERIFIED':
        return AppColors.success;
      case 'PROPERTY_REJECTED':
      case 'PROPERTY_SUSPENDED':
        return AppColors.error;
      case 'NEW_INQUIRY':
      case 'INQUIRY_REPLY':
        return AppColors.primary;
      default:
        return AppColors.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (_notifications.any((n) => !n.isRead))
            TextButton.icon(
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Mark all read'),
              onPressed: _markAllAsRead,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppColors.error)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadNotifications, child: const Text('Retry')),
                    ],
                  ),
                )
              : _notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.notifications_none_rounded, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          const Text('No notifications yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          const Text('Updates on inquiries, viewings, and listings will appear here.', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadNotifications,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _notifications.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final n = _notifications[index];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: n.isRead
                                  ? (isDark ? AppColors.surfaceDark : Colors.white)
                                  : (isDark ? AppColors.primaryDark.withAlpha(40) : AppColors.primarySoft.withAlpha(80)),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: n.isRead
                                    ? (isDark ? AppColors.borderDark : AppColors.borderLight)
                                    : AppColors.primary.withAlpha(80),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _getColorForType(n.type).withAlpha(30),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _getIconForType(n.type),
                                    color: _getColorForType(n.type),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        n.title,
                                        style: TextStyle(
                                          fontWeight: n.isRead ? FontWeight.w600 : FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        n.body,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark ? Colors.white70 : AppColors.textSecondaryLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

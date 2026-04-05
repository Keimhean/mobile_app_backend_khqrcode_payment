import 'package:flutter/material.dart';

import '../models/user_notification.dart';
import '../services/user_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  static const routeName = '/notifications';

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final UserService _service = UserService();
  List<UserNotification> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final payload = await _service.getNotifications();
    if (!mounted) return;
    setState(() {
      _items = payload.notifications;
      _loading = false;
    });
  }

  Future<void> _markRead(UserNotification item) async {
    if (item.isRead) return;
    await _service.markNotificationRead(item.id);
    await _load();
  }

  Future<void> _markAll() async {
    await _service.markAllNotificationsRead();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: _markAll,
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 180),
                        Center(child: Text('No notifications')),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          color: item.isRead ? null : const Color(0xFFFFF8EE),
                          child: ListTile(
                            onTap: () => _markRead(item),
                            title: Text(item.title),
                            subtitle: Text(item.message),
                            trailing: item.isRead
                                ? const Icon(Icons.done, size: 18)
                                : const Icon(Icons.circle, size: 10, color: Color(0xFFD4622A)),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

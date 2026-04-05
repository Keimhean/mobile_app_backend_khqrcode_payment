import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:image_picker/image_picker.dart';

import '../data/mock_orders.dart';
import '../models/order.dart';
import '../models/user_notification.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../services/order_service.dart';
import '../services/user_service.dart';
import '../widgets/status_badge.dart';
import 'address_screen.dart';
import 'login_screen.dart';
import 'my_orders_screen.dart';
import 'notifications_screen.dart';
import 'payment_history_screen.dart';
import 'wishlist_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  static const routeName = '/profile';

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final OrderService _orderService = OrderService();
  final UserService _userService = UserService();
  List<Order> _orders = [];
  UserProfile? _profile;
  String _storeName = 'Profile';
  int _unreadNotifications = 0;
  bool _loading = true;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      _refreshOrdersOnly();
      _refreshNotificationCount();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshOrdersOnly() async {
    if (!mounted) return;
    try {
      final orders = await _orderService.getMyOrders();
      if (!mounted) return;
      setState(() {
        _orders = orders.isEmpty ? mockOrders : orders;
      });
    } catch (_) {}
  }

  Future<void> _refreshNotificationCount() async {
    if (!mounted) return;
    try {
      final payload = await _userService.getNotifications();
      if (!mounted) return;
      setState(() => _unreadNotifications = payload.unreadCount);
    } catch (_) {}
  }

  int get _paidCount =>
      _orders
          .where(
            (o) =>
                o.status == OrderStatus.paid ||
                o.status == OrderStatus.delivered,
          )
          .length;

  Future<void> _editProfile() async {
    final current = _profile ?? context.read<AuthProvider>().user;
    if (current == null) return;

    final nameCtrl = TextEditingController(text: current.name);
    final phoneCtrl = TextEditingController(text: current.phone ?? '');
    final photoCtrl = TextEditingController(text: current.photoUrl ?? '');
    final picker = ImagePicker();
    var uploadingPhoto = false;

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickAndUpload(ImageSource source) async {
              try {
                final picked = await picker.pickImage(
                  source: source,
                  imageQuality: 85,
                  maxWidth: 1024,
                );
                if (picked == null) return;
                setDialogState(() => uploadingPhoto = true);
                final uploadedUrl = await _userService.uploadProfilePhoto(
                  picked.path,
                );
                photoCtrl.text = uploadedUrl;
              } catch (_) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Photo upload failed.')),
                );
              } finally {
                if (context.mounted) {
                  setDialogState(() => uploadingPhoto = false);
                }
              }
            }

            return AlertDialog(
              title: const Text('Edit Profile'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Name'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: uploadingPhoto
                                ? null
                                : () => pickAndUpload(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: uploadingPhoto
                                ? null
                                : () => pickAndUpload(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Camera'),
                          ),
                        ),
                      ],
                    ),
                    if (uploadingPhoto)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: LinearProgressIndicator(),
                      ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: photoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Photo URL',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: uploadingPhoto
                      ? null
                      : () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: uploadingPhoto
                      ? null
                      : () => Navigator.pop(context, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (shouldSave != true) return;

    final nextName = nameCtrl.text.trim();
    if (nextName.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name is required.')),
      );
      return;
    }

    try {
      final updated = await _userService.updateProfile(
        name: nextName,
        phone: phoneCtrl.text.trim(),
        photoUrl: photoCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _profile = updated);
      context.read<AuthProvider>().setUser(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update profile.')),
      );
    }
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<dynamic>([
        _orderService.getMyOrders(),
        _userService.getProfile(),
        _userService.getNotifications(),
      ]);
      final orders = results[0] as List<Order>;
      final profile = results[1] as UserProfile;
      final notifications = results[2] as NotificationsPayload;
      if (!mounted) return;
      setState(() {
        _orders = orders.isEmpty ? mockOrders : orders;
        _profile = profile;
        _storeName = _userService.storeName;
        _unreadNotifications = notifications.unreadCount;
        _loading = false;
      });
    } catch (_) {
      final orders = await _orderService.getMyOrders();
      if (!mounted) return;
      setState(() {
        _orders = orders.isEmpty ? mockOrders : orders;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final user = _profile ?? auth.user;

    return Scaffold(
      appBar: AppBar(
        title: Text(_storeName),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () async {
              await context.read<AuthProvider>().logout();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                LoginScreen.routeName,
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  // Profile Header
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(
                        color: Color(0xFFEAEAEA),
                        width: 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: const Color(0xFFE2DDF6),
                            backgroundImage: (user?.photoUrl ?? '').isNotEmpty
                                ? NetworkImage(user!.photoUrl!)
                                : null,
                            child: (user?.photoUrl ?? '').isEmpty
                                ? const Icon(
                                    Icons.person_rounded,
                                    color: Color(0xFF6A54D8),
                                    size: 28,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.name ?? 'Guest',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w900,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user?.email ?? '-',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: const Color(0xFF777B85),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: _editProfile,
                            child: Text(
                              'Edit',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: const Color(0xFFD4622A),
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Stats Cards
                  Row(
                    children: [
                      Expanded(child: _statCard('${_orders.length}', 'Orders')),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _statCard('$_paidCount', 'Paid'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Menu Items
                  _menuItem(
                    context,
                    Icons.location_on_rounded,
                    'Manage Addresses',
                    onTap: () =>
                        Navigator.pushNamed(context, AddressScreen.routeName),
                  ),
                  _menuItem(
                    context,
                    Icons.receipt_long_rounded,
                    'KHQR Payment History',
                    onTap: () => Navigator.pushNamed(
                      context,
                      PaymentHistoryScreen.routeName,
                    ),
                  ),
                  _menuItem(
                    context,
                    Icons.notifications_rounded,
                    'Notifications',
                    badge: _unreadNotifications > 0
                        ? '$_unreadNotifications'
                        : null,
                    onTap: () => Navigator.pushNamed(
                      context,
                      NotificationsScreen.routeName,
                    ).then((_) => _refreshNotificationCount()),
                  ),
                  _menuItem(
                    context,
                    Icons.favorite_rounded,
                    'Wishlist',
                    onTap: () => Navigator.pushNamed(
                      context,
                      WishlistScreen.routeName,
                    ),
                  ),
                  _menuItem(
                    context,
                    Icons.security_rounded,
                    'Privacy & Security',
                  ),
                  _menuItem(
                    context,
                    Icons.help_rounded,
                    'Help & Support',
                  ),
                  const SizedBox(height: 16),
                  // Appearance Section
                  _appearanceSection(context, themeProvider),
                  const SizedBox(height: 20),
                  // My Orders Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'My Orders',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          MyOrdersScreen.routeName,
                        ),
                        child: Text(
                          'View All',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: const Color(0xFFD4622A),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Orders List
                  ..._orders.take(2).map(
                    (order) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(
                            color: Color(0xFFEAEAEA),
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFD9BE),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.shopping_bag_rounded,
                                          color: Color(0xFFD4622A),
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Order ${order.id}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          Text(
                                            '${order.items.length} item${order.items.length > 1 ? 's' : ''}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color:
                                                      const Color(0xFF777B85),
                                                ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  StatusBadge.order(order.status),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Mar 20, 2026',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: const Color(0xFF999CA5),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _statCard(String value, String label) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(
          color: Color(0xFFEAEAEA),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 24,
                color: Color(0xFF2A2B30),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF777B85),
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(
    BuildContext context,
    IconData icon,
    String title, {
    String? badge,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(
            color: Color(0xFFEAEAEA),
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                color: const Color(0xFF6A7180),
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (badge != null && badge.isNotEmpty)
                Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE74C3C),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFB7BCC8),
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _appearanceSection(
      BuildContext context, ThemeProvider themeProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Appearance',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Column(
          children: [
            _appearanceOption(
              context,
              'System',
              Icons.settings_suggest_rounded,
              themeProvider.themeMode == ThemeMode.system,
              () => themeProvider.setThemeMode(ThemeMode.system),
            ),
            const SizedBox(height: 10),
            _appearanceOption(
              context,
              'Light',
              Icons.light_mode_rounded,
              themeProvider.themeMode == ThemeMode.light,
              () => themeProvider.setThemeMode(ThemeMode.light),
            ),
            const SizedBox(height: 10),
            _appearanceOption(
              context,
              'Dark',
              Icons.dark_mode_rounded,
              themeProvider.themeMode == ThemeMode.dark,
              () => themeProvider.setThemeMode(ThemeMode.dark),
            ),
          ],
        ),
      ],
    );
  }

  Widget _appearanceOption(
    BuildContext context,
    String label,
    IconData icon,
    bool selected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? const Color(0xFFD4622A) : const Color(0xFFEAEAEA),
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: selected
                        ? const Color(0xFFD4622A)
                        : const Color(0xFFB7BCC8),
                    width: 2,
                  ),
                  shape: BoxShape.circle,
                ),
                child: selected
                    ? Container(
                        margin: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Color(0xFFD4622A),
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                icon,
                color: const Color(0xFF9CA0AA),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

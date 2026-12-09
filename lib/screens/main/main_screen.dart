import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/auth/auth_service.dart';
import '../../services/auth/session_expired.dart';
import '../../services/notifications/notification_service.dart';
import '../../services/socket/socket_service.dart';
import '../auth/session_expired_screen.dart';

import 'activity_screen.dart';
import 'home_screen.dart';

import 'notification_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int currentIndex = 0;
  int unread = 0;
  int _requestId = 0;
  StreamSubscription<SocketEvent>? subscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    subscription = SocketService.instance.events.listen((event) {
      refreshUnread();
      if (mounted && event.title != null) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(event.title!),
            action: SnackBarAction(
              label: 'Xem',
              onPressed: () {
                if (mounted) setState(() => currentIndex = 2);
              },
            ),
          ),
        );
      }
    });
    startSocket();
    refreshUnread();
  }

  Future<void> startSocket() async {
    final token = await AuthService().getAccessToken();
    if (mounted && token != null) SocketService.instance.connect(token);
  }

  Future<void> refreshUnread() async {
    final request = ++_requestId;
    try {
      final count = await NotificationService.unreadCount();
      if (mounted && request == _requestId) setState(() => unread = count);
    } on SessionExpired {
      if (mounted && request == _requestId) await showExpiredSession(context);
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      startSocket();
      refreshUnread();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    subscription?.cancel();
    SocketService.instance.disconnect();
    super.dispose();
  }

  final List<Widget> screens = const [
    HomeScreen(),
    ActivityListScreen(),
    NotificationScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: screens[currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            currentIndex = index;
          });
          refreshUnread();
        },
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Trang chủ',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event_rounded),
            label: 'Hoạt động',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text(unread > 99 ? '99+' : '$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unread > 0,
              label: Text(unread > 99 ? '99+' : '$unread'),
              child: const Icon(Icons.notifications_rounded),
            ),
            label: 'Thông báo',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Cá nhân',
          ),
        ],
      ),
    );
  }
}

import 'dart:ui';
import 'dart:async';

import '../../services/socket/socket_service.dart';

import 'package:flutter/material.dart';

import '../../models/activity_model.dart';
import '../../models/user_model.dart';
import '../../services/activities/activity_service.dart';
import '../../services/auth/auth_service.dart';
import '../../services/notifications/notification_service.dart';
import '../../themes/app_theme.dart';
import '../../widgets/common/activity_card.dart';
import '../../widgets/home/home_banner.dart';
import '../../widgets/home/home_header.dart';
import '../../widgets/home/section_header.dart';
import '../auth/session_expired_screen.dart';
import 'activity_detail_screen.dart';
import 'activity_screen.dart';
import 'notification_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Activity> _activities = [];
  UserModel? _user;
  bool _hasNotification = false;
  bool _isLoading = true;
  String? _error;

  StreamSubscription<SocketEvent>? subscription;
  @override
  void initState() {
    super.initState();
    subscription = SocketService.instance.events.listen((_) => refreshUnread());
    _loadUser();
    _loadActivities();
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  Future<void> refreshUnread() async {
    try {
      final count = await NotificationService.unreadCount();
      if (mounted) setState(() => _hasNotification = count > 0);
    } catch (_) {}
  }

  Future<void> _loadUser() async {
    final user = await AuthService().getUser();
    if (!mounted) return;
    setState(() => _user = user);
  }

  Future<void> _loadActivities() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await ActivityService.getOngoingActivities();
      final unread = await NotificationService.unreadCount();
      if (!mounted) return;
      setState(() {
        _activities = data;
        _hasNotification = unread > 0;
      });
    } on SessionExpired {
      if (mounted) await showExpiredSession(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Không thể tải hoạt động. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> openDetail(Activity activity) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityDetailScreen(activity: activity),
      ),
    );
    if (mounted) await _loadActivities();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadActivities,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: HomeHeader(
                          name: _user?.fullName ?? '',
                          studentId: _user?.studentCode ?? '',
                          hasNotification: _hasNotification,
                          onNotificationTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NotificationScreen(),
                              ),
                            );
                            if (mounted) await _loadActivities();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: HomeBanner(),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SectionHeader(
                    title: 'Hoạt động đang diễn ra',
                    onSeeAll: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ActivityListScreen(),
                        ),
                      );
                      if (mounted) await _loadActivities();
                    },
                  ),
                ),
                const SizedBox(height: 12),
                _buildOngoingList(
                  _activities
                      .where((a) => !a.startTime.isAfter(DateTime.now()))
                      .toList(),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SectionHeader(
                    title: 'Hoạt động sắp diễn ra',
                    onSeeAll: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ActivityListScreen(),
                        ),
                      );
                      if (mounted) await _loadActivities();
                    },
                  ),
                ),
                const SizedBox(height: 12),
                _buildOngoingList(
                  _activities
                      .where((a) => a.startTime.isAfter(DateTime.now()))
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOngoingList(List<Activity> items) {
    if (_isLoading) {
      return const SizedBox(
        height: 330,
        child: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    if (_error != null) {
      return SizedBox(
        height: 330,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                style: const TextStyle(color: AppTheme.secondaryTextColor),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loadActivities,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (items.isEmpty) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'Hiện chưa có hoạt động phù hợp',
            style: TextStyle(color: AppTheme.secondaryTextColor),
          ),
        ),
      );
    }

    return SizedBox(
      height: 330,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            final activity = items[index];
            return ActivityCard(
              activity: activity,
              onTap: () => openDetail(activity),
              onRegister: () => openDetail(activity),
            );
          },
        ),
      ),
    );
  }
}

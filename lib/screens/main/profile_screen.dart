import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/auth/auth_service.dart';
import '../../services/auth/session_expired.dart';
import '../auth/session_expired_screen.dart';
import '../auth/login_screen.dart';
import 'activity_screen.dart';
import 'settings_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? user;
  bool loading = true, busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await AuthService().fetchProfile();
      if (mounted) setState(() => user = value);
    } on SessionExpired {
      if (mounted) await showExpiredSession(context);
    } catch (e) {
      final cached = await AuthService().getUser();
      if (mounted)
        setState(() {
          user = cached;
          error = e.toString().replaceFirst('Exception: ', '');
        });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> logout() async {
    if (busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn muốn đăng xuất khỏi ứng dụng?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    final ok = await AuthService().logoutFromServer();
    if (!mounted) return;
    if (!ok)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã đăng xuất trên thiết bị; máy chủ chưa xác nhận.'),
        ),
      );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = user;
    return Scaffold(
      appBar: AppBar(title: const Text('Cá nhân')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (error != null)
                    Text(error!, style: const TextStyle(color: Colors.red)),
                  if (u != null) ...[
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.person_outline,
                              size: 34,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  u.fullName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Mã sinh viên: ${u.studentCode}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      child: Column(
                        children: [
                          const ListTile(
                            title: Text(
                              'Thông tin sinh viên',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          const ListTile(
                            title: Text('Khoa'),
                            subtitle: Text('Công nghệ thông tin'),
                          ),
                          ListTile(
                            title: const Text('Email'),
                            subtitle: Text(u.email),
                          ),
                          ListTile(
                            title: const Text('Điện thoại'),
                            subtitle: Text(u.phone),
                          ),
                        ],
                      ),
                    ),
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      child: ListTile(
                        leading: const Icon(Icons.edit_outlined),
                        title: const Text('Chỉnh sửa thông tin'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditProfileScreen(user: u),
                            ),
                          );
                          if (mounted) await load();
                        },
                      ),
                    ),
                  ],
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(Icons.event_available),
                      title: const Text('Hoạt động đã đăng ký'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const ActivityListScreen(registeredOnly: true),
                        ),
                      ),
                    ),
                  ),
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('Cài đặt'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                  ),
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: const Text(
                        'Đăng xuất',
                        style: TextStyle(color: Colors.red),
                      ),
                      onTap: busy ? null : logout,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

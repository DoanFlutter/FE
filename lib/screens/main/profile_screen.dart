import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth/auth_service.dart';
import '../auth/login_screen.dart';
import 'activity_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  Future<void> logout(BuildContext context) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Đăng xuất'), content: const Text('Bạn muốn đăng xuất khỏi ứng dụng?'), actions: [
      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Đăng xuất')),
    ]));
    if (yes != true) return;
    await AuthService().logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: FutureBuilder<UserModel?>(
    future: AuthService().getUser(),
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      final user = snapshot.data;
      if (user == null) return Center(child: FilledButton(onPressed: () => logout(context), child: const Text('Đăng nhập lại')));
      return ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: const Color(0xFF2563EB), borderRadius: BorderRadius.circular(16)), child: Row(children: [
          const CircleAvatar(radius: 30, backgroundColor: Colors.white, child: Icon(Icons.person_outline, size: 34, color: Color(0xFF2563EB))),
          const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.fullName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            Text('Mã sinh viên: ${user.studentCode}', style: const TextStyle(color: Colors.white)),
          ])),
        ])),
        const SizedBox(height: 16),
        Card(color: Colors.white, elevation: 0, child: Column(children: [
          const ListTile(title: Text('Thông tin sinh viên', style: TextStyle(fontWeight: FontWeight.bold))),
          const ListTile(title: Text('Khoa'), subtitle: Text('Công nghệ thông tin')),
          ListTile(title: const Text('Email'), subtitle: Text(user.email.isEmpty ? 'Chưa cập nhật' : user.email)),
          ListTile(title: const Text('Điện thoại'), subtitle: Text(user.phone.isEmpty ? 'Chưa cập nhật' : user.phone)),
        ])),
        Card(color: Colors.white, elevation: 0, child: ListTile(leading: const Icon(Icons.event_available), title: const Text('Hoạt động đã đăng ký'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityListScreen(registeredOnly: true))))),
        Card(color: Colors.white, elevation: 0, child: ListTile(leading: const Icon(Icons.person_outline), title: const Text('Thông tin tài khoản'), trailing: const Icon(Icons.chevron_right), onTap: () => showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('Thông tin tài khoản'), content: Text('Họ tên: ${user.fullName}\nMã SV: ${user.studentCode}\nEmail: ${user.email}\nVai trò: ${user.role}'), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng'))])))),
        Card(color: Colors.white, elevation: 0, child: ListTile(leading: const Icon(Icons.logout, color: Colors.red), title: const Text('Đăng xuất', style: TextStyle(color: Colors.red)), onTap: () => logout(context))),
      ]);
    },
  )));
}

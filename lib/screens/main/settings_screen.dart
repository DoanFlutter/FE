import 'package:flutter/material.dart';
import 'change_password_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cài đặt')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: ListTile(leading: const Icon(Icons.lock_outline), title: const Text('Đổi mật khẩu'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())))),
      const Card(child: ListTile(leading: Icon(Icons.language), title: Text('Ngôn ngữ'), subtitle: Text('Tiếng Việt'))),
      Card(child: ListTile(leading: const Icon(Icons.info_outline), title: const Text('Về ứng dụng'), trailing: const Icon(Icons.chevron_right), onTap: () => showAboutDialog(context: context, applicationName: 'Khoa Công nghệ thông tin', applicationVersion: '0.1.0', children: const [Text('Ứng dụng đăng ký hoạt động học thuật và hoạt động Đoàn dành cho sinh viên.')]))),
      const Card(child: ListTile(leading: Icon(Icons.notifications_outlined), title: Text('Thông báo'), subtitle: Text('Thông báo đăng ký được đồng bộ từ máy chủ.'))),
    ]),
  );
}

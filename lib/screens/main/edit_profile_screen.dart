import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/auth/auth_service.dart';
import '../../services/auth/session_expired.dart';
import '../auth/session_expired_screen.dart';

class EditProfileScreen extends StatefulWidget {
  final UserModel user;
  const EditProfileScreen({super.key, required this.user});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.user.fullName);
  late final email = TextEditingController(text: widget.user.email);
  late final phone = TextEditingController(text: widget.user.phone);
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await AuthService().updateProfile(
        name.text.trim(),
        email.text.trim(),
        phone.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } on SessionExpired {
      if (mounted) await showExpiredSession(context);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chỉnh sửa thông tin')),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            title: const Text('Mã sinh viên'),
            subtitle: Text(widget.user.studentCode),
          ),
          TextFormField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Họ và tên'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Nhập họ tên' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
            validator: (v) =>
                v == null ||
                    !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())
                ? 'Email không hợp lệ'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Điện thoại'),
            validator: (v) =>
                v == null || !RegExp(r'^[0-9+ ()-]{7,20}$').hasMatch(v.trim())
                ? 'Số điện thoại không hợp lệ'
                : null,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Đang lưu...' : 'Lưu thay đổi'),
          ),
        ],
      ),
    ),
  );
}

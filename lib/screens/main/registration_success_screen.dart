import 'package:flutter/material.dart';

class RegistrationSuccessScreen extends StatelessWidget {
  final String title;
  const RegistrationSuccessScreen({super.key, required this.title});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF10B981),
                size: 88,
              ),
              const SizedBox(height: 24),
              const Text(
                'Đăng ký thành công!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'Bạn đã đăng ký tham gia hoạt động "$title" thành công.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Xem chi tiết hoạt động'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Về danh sách hoạt động'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

import 'package:flutter/material.dart';

import '../../services/auth/auth_service.dart';
import '../../models/user_model.dart';
import '../main/main_screen.dart';
import '../admin/admin_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<UserModel?> session = getSession();
  Future<UserModel?> getSession() async {
    final auth = AuthService();
    if (!await auth.isLoggedIn()) return null;
    return auth.getUser();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<UserModel?>(
    future: session,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      if (user == null) return const LoginScreen();
      return user.role == 'admin' ? const AdminScreen() : const MainScreen();
    },
  );
}

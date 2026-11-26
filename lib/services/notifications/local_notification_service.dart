import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/notification_model.dart';
import '../auth/auth_service.dart';

class LocalNotificationService {
  static Future<String> _key() async {
    final user = await AuthService().getUser();
    if (user == null) throw StateError('Chưa đăng nhập');
    return 'notifications_${user.studentCode}';
  }
  static Future<List<NotificationModel>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(await _key());
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => NotificationModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }
  static Future<void> save(List<NotificationModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(await _key(), jsonEncode(items.map((e) => e.toJson()).toList()));
  }
  static Future<void> addRegistration(String title, {required bool cancel}) async {
    final items = await getAll();
    final now = DateTime.now();
    items.insert(0, NotificationModel(id: now.microsecondsSinceEpoch.toString(), title: cancel ? 'Hủy đăng ký thành công' : 'Đăng ký thành công', message: title, type: NotificationType.success, createdAt: now));
    await save(items);
  }
}

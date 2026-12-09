import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../constants/api.dart';
import '../../models/notification_model.dart';
import '../auth/auth_service.dart';
import '../auth/session_expired.dart';

class NotificationService {
  static Future<dynamic> _request(String path, {bool patch = false}) async {
    if (!await AuthService().isLoggedIn()) throw SessionExpired();
    final token = await AuthService().getAccessToken();
    if (token == null) throw SessionExpired();
    final uri = Uri.parse('${Api.notifications}$path');
    final headers = {'Authorization': 'Bearer $token'};
    final response = await (patch ? http.patch(uri, headers: headers) : http.get(uri, headers: headers)).timeout(const Duration(seconds: 10));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 200) throw Exception('Không thể xử lý thông báo');
    return jsonDecode(utf8.decode(response.bodyBytes))['data'];
  }
  static Future<List<NotificationModel>> getAll() async {
    final rows = await _request('') as List;
    return rows.map((e) => NotificationModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }
  static Future<int> unreadCount() async => (await _request('/unread-count'))['count'] as int;
  static Future<void> markRead(String id) async { await _request('/${Uri.encodeComponent(id)}/read', patch: true); }
  static Future<void> markAllRead() async { await _request('/read-all', patch: true); }
}

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../constants/api.dart';
import '../../models/activity_model.dart';
import '../auth/auth_service.dart';

class SessionExpired implements Exception {}

class ActivityService {
  static Future<Activity> getDetail(String id) async {
    if (!await AuthService().isLoggedIn()) throw SessionExpired();
    final token = await AuthService().getAccessToken();
    final response = await http.get(
      Uri.parse(Api.getActivityById.replaceAll('{id}', Uri.encodeComponent(id))),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 10));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode != 200) throw Exception('Không thể tải chi tiết hoạt động');
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    return Activity.fromJson(Map<String, dynamic>.from(body['data'] ?? body));
  }

  // Hai endpoint đăng ký cần đối chiếu router backend trước khi nghiệm thu.
  static Future<void> changeRegistration(String id, {required bool cancel}) async {
    if (!await AuthService().isLoggedIn()) throw SessionExpired();
    final token = await AuthService().getAccessToken();
    final response = await http.post(
      Uri.parse('${Api.baseUrl}/registers${cancel ? "/cancel" : ""}'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'activityId': id}),
    ).timeout(const Duration(seconds: 10));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Thao tác thất bại (${response.statusCode})';
      try { message = jsonDecode(utf8.decode(response.bodyBytes))['message']?.toString() ?? message; } catch (_) {}
      throw Exception(message);
    }
  }

  static Future<List<Activity>> getActivities({
    String? status,
    String? search,
    String? categoryId,
  }) async {
    if (!await AuthService().isLoggedIn()) throw SessionExpired();
    final token = await AuthService().getAccessToken();

    final params = <String, String>{
      if (status != null) 'status': status,
      if (search != null && search.isNotEmpty) 'search': search,
      if (categoryId != null) 'categoryId': categoryId,
    };

    final uri = Uri.parse(Api.getActivities)
        .replace(queryParameters: params.isEmpty ? null : params);

    final response = await http
        .get(
          uri,
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 401) {
      throw SessionExpired();
    }

    if (response.statusCode != 200) {
      throw Exception('Không thể tải hoạt động (${response.statusCode})');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final List list = decoded is List ? decoded : (decoded['data'] ?? []);

    return list
        .map((e) => Activity.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<Activity>> getOngoingActivities() =>
      getActivities(status: 'ongoing');

  static Future<List<Activity>> getCompletedActivities() =>
      getActivities(status: 'completed');

  static Future<List<Activity>> getCancelledActivities() =>
      getActivities(status: 'cancelled');
}

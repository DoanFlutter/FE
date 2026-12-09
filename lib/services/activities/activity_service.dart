import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../constants/api.dart';
import '../../models/activity_model.dart';
import '../../models/category_model.dart';
import '../auth/auth_service.dart';

import '../auth/session_expired.dart';
export '../auth/session_expired.dart';

class ActivityService {
  static Future<Map<String, String>> _headers() async {
    if (!await AuthService().isLoggedIn()) throw SessionExpired();
    final token = await AuthService().getAccessToken();
    if (token == null) throw SessionExpired();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  static dynamic _data(http.Response response) {
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Thao tác thất bại (${response.statusCode})';
      try {
        final raw = jsonDecode(utf8.decode(response.bodyBytes))['message'];
        const messages = {
          'Activity not found': 'Không tìm thấy hoạt động',
          'Activity is not available for registration':
              'Hoạt động không mở đăng ký',
          'Registration deadline has passed': 'Đã hết hạn đăng ký',
          'Already registered for this activity':
              'Bạn đã đăng ký hoạt động này',
          'Activity is full': 'Hoạt động đã đủ số lượng',
          'Registration not found': 'Không tìm thấy đăng ký',
          'Registration deadline must be before activity start time':
              'Hạn đăng ký không hợp lệ',
          'Internal server error': 'Máy chủ gặp lỗi. Vui lòng thử lại.',
        };
        message = messages[raw] ?? raw?.toString() ?? message;
      } catch (_) {}
      throw Exception(message);
    }
    return jsonDecode(utf8.decode(response.bodyBytes))['data'];
  }

  static Future<dynamic> _get(String url, [Map<String, String>? query]) async {
    final response = await http
        .get(
          Uri.parse(url).replace(queryParameters: query),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 10));
    return _data(response);
  }

  static Future<List<Category>> getCategories() async {
    final list = await _get(Api.categories) as List;
    return list
        .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<Activity> getDetail(String id) async {
    final raw = Map<String, dynamic>.from(
      await _get(
        Api.getActivityById.replaceAll('{id}', Uri.encodeComponent(id)),
      ),
    );
    return Activity.fromJson(raw);
  }

  static Future<List<Activity>> getMyActivities() async {
    final rows = await _get(Api.myRegisters) as List;
    final all = await getActivities();
    final ids = rows
        .where((r) => r['status'] == 'registered' && r['activity_id'] is Map)
        .map((r) => r['activity_id']['_id'].toString())
        .toSet();
    return all.where((a) => ids.contains(a.id)).toList();
  }

  static Future<void> changeRegistration(
    String id, {
    required bool cancel,
  }) async {
    final headers = await _headers();
    final response =
        await (cancel
                ? http.delete(
                    Uri.parse('${Api.registers}/${Uri.encodeComponent(id)}'),
                    headers: headers,
                  )
                : http.post(
                    Uri.parse(Api.registers),
                    headers: headers,
                    body: jsonEncode({'activity_id': id}),
                  ))
            .timeout(const Duration(seconds: 10));
    _data(response);
  }

  static Future<List<Activity>> getActivities({
    String? status,
    String? search,
    String? categoryId,
  }) async {
    final statuses = status == null
        ? ['ongoing', 'completed', 'cancelled']
        : [status];
    final result = <Activity>[];
    for (final value in statuses) {
      final list = await _get(Api.getActivities, {
        'status': value,
        if (search != null && search.isNotEmpty) 'search': search,
        if (categoryId != null && categoryId.isNotEmpty)
          'categoryId': categoryId,
      }) as List;
      result.addAll(
        list.map((e) => Activity.fromJson(Map<String, dynamic>.from(e))),
      );
    }
    result.sort((a, b) => a.startTime.compareTo(b.startTime));
    return result;
  }

  static Future<List<Activity>> getOngoingActivities() =>
      getActivities(status: 'ongoing');
  static Future<List<Activity>> getCompletedActivities() =>
      getActivities(status: 'completed');
  static Future<List<Activity>> getCancelledActivities() =>
      getActivities(status: 'cancelled');
}

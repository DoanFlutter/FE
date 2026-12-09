import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../../constants/api.dart';
import '../../models/activity_model.dart';
import '../../models/user_model.dart';
import '../auth/auth_service.dart';
import '../auth/session_expired.dart';

class Participant {
  final UserModel student;
  final DateTime registeredAt;
  const Participant({required this.student, required this.registeredAt});
  factory Participant.fromJson(Map<String, dynamic> json) => Participant(
    student: UserModel.fromJson(Map<String, dynamic>.from(json['student'])),
    registeredAt: DateTime.parse(json['registered_at']).toLocal(),
  );
}

class AdminActivityService {
  static Future<dynamic> request(String method, String path, [Map<String, dynamic>? body]) async {
    final auth = AuthService();
    if (!await auth.isLoggedIn()) throw SessionExpired();
    final token = await auth.getAccessToken();
    final req = http.Request(method, Uri.parse('${Api.getActivities}$path'));
    req.headers.addAll({'Authorization': 'Bearer $token', 'Content-Type': 'application/json'});
    if (body != null) req.body = jsonEncode(body);
    final client = http.Client();
    try {
      final response = await client.send(req).then(http.Response.fromStream).timeout(const Duration(seconds: 20));
      if (response.statusCode == 401) throw SessionExpired();
      if (response.statusCode == 403) throw Exception('Bạn không có quyền quản trị');
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(decoded['message'] ?? 'Không thể thực hiện yêu cầu');
      }
      return decoded['data'];
    } finally { client.close(); }
  }
  static Future<List<Activity>> getAll() async {
    final list = await request('GET', '') as List;
    return list.map((e) => Activity.fromJson(Map<String, dynamic>.from(e))).toList();
  }
  static Future<void> save(Map<String, dynamic> data, {String? id, Uint8List? imageBytes, String? imageName}) async {
    final method = id == null ? 'POST' : 'PUT';
    final path = id == null ? '' : '/${Uri.encodeComponent(id)}';
    if (imageBytes == null) { await request(method, path, data); return; }
    final auth = AuthService();
    if (!await auth.isLoggedIn()) throw SessionExpired();
    final token = await auth.getAccessToken();
    final req = http.MultipartRequest(method, Uri.parse('${Api.getActivities}$path'));
    req.headers['Authorization'] = 'Bearer $token';
    req.fields.addAll(data.map((key, value) => MapEntry(key, value.toString())));
    req.files.add(http.MultipartFile.fromBytes('image', imageBytes, filename: imageName ?? 'activity.jpg'));
    final client = http.Client();
    try {
      final response = await client.send(req).then(http.Response.fromStream).timeout(const Duration(seconds: 60));
      if (response.statusCode == 401) throw SessionExpired();
      if (response.statusCode == 403) throw Exception('Bạn không có quyền quản trị');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        String message = 'Không thể tải ảnh hoặc lưu hoạt động';
        try { message = jsonDecode(utf8.decode(response.bodyBytes))['message']?.toString() ?? message; } catch (_) {}
        throw Exception(message);
      }
    } finally { client.close(); }
  }
  static Future<List<Participant>> participants(String id) async {
    final list = await request('GET', '/${Uri.encodeComponent(id)}/participants') as List;
    return list.map((e) => Participant.fromJson(Map<String, dynamic>.from(e))).toList();
  }
}

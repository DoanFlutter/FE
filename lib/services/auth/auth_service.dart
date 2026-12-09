import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants/api.dart';
import '../../models/user_model.dart';
import 'session_expired.dart';
import '../socket/socket_service.dart';

class AuthService {
  static const String _tokenKey = 'accessToken';
  static const String _userKey = 'user';

  Future<String?> login(String studentCode, String password) async {
    try {
      final response = await http.post(
        Uri.parse(Api.login),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'student_code': studentCode,
          'password': password,
          'device': 'Flutter',
        }),
      ).timeout(const Duration(seconds: 10));

      final body = jsonDecode(utf8.decode(response.bodyBytes));

      if (response.statusCode == 200) {
        final data = body['data'];

        final prefs = await SharedPreferences.getInstance();

        await prefs.setString(_tokenKey, data['accessToken']);
        await prefs.setString(_userKey, jsonEncode(data['user']));

        return null;
      }

      if (response.statusCode == 401) {
        return body['message'] ?? 'Mã sinh viên hoặc mật khẩu không đúng';
      }

      return body['message'] ?? 'Đã xảy ra lỗi';
    } catch (error) {
      return 'Không thể kết nối đến máy chủ';
    }
  }

  Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<UserModel?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);

    if (raw == null) return null;

    try {
      return UserModel.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<bool> isLoggedIn() async {
    final token = await getAccessToken();

    if (token == null || token.isEmpty) {
      return false;
    }

    try {
      if (JwtDecoder.isExpired(token)) {
        await logout();
        return false;
      }
    } catch (_) {
      await logout();
      return false;
    }

    return true;
  }

  Future<UserModel> fetchProfile() async {
    final data = await _accountRequest('GET', Api.me);
    return _saveUser(data);
  }

  Future<UserModel> updateProfile(String name, String email, String phone) async {
    final data = await _accountRequest('PATCH', Api.me, {'full_name': name, 'email': email, 'phone': phone});
    return _saveUser(data);
  }

  Future<UserModel> _saveUser(dynamic data) async {
    final user = UserModel.fromJson(Map<String, dynamic>.from(data));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    return user;
  }

  Future<void> changePassword(String current, String next) async {
    await _accountRequest('POST', Api.changePassword, {'current_password': current, 'new_password': next});
    await logout();
  }

  Future<dynamic> _accountRequest(String method, String url, [Map<String, String>? body]) async {
    final token = await getAccessToken();
    final request = http.Request(method, Uri.parse(url));
    request.headers.addAll({'Authorization': 'Bearer $token', 'Content-Type': 'application/json'});
    if (body != null) request.body = jsonEncode(body);
    final client = http.Client();
    try {
      final response = await client.send(request).then(http.Response.fromStream).timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 401) throw SessionExpired();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        const messages = {'Incorrect password': 'Mật khẩu hiện tại không đúng', 'Invalid password': 'Mật khẩu không hợp lệ', 'Email already exists': 'Email đã tồn tại', 'Invalid profile information': 'Thông tin cá nhân không hợp lệ'};
        throw Exception(messages[decoded['message']] ?? 'Không thể thực hiện yêu cầu');
      }
      return decoded['data'];
    } finally { client.close(); }
  }

  Future<bool> logoutFromServer() async {
    bool success = false;
    try { await _accountRequest('POST', Api.logout); success = true; } catch (_) {}
    await logout();
    return success;
  }

  Future<void> logout() async {
    SocketService.instance.disconnect();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }
}

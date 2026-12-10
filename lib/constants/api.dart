class Api {
  static const String baseUrl = String.fromEnvironment('API_URL', defaultValue: 'http://192.168.1.11:5000/api');
  // static const String baseUrl = String.fromEnvironment(
  //   'API_URL',
  //   defaultValue: 'http://localhost:5000/api',
  // );
  // Auth
  static const String login = '$baseUrl/auth/login';
  static const String logout = '$baseUrl/auth/logout';
  static const String me = '$baseUrl/auth/me';
  static const String changePassword = '$baseUrl/auth/change-password';
  static const String categories = '$baseUrl/categories';
  static const String registers = '$baseUrl/registers';
  static const String myRegisters = '$registers/my';
  static const String notifications = '$baseUrl/notifications';
  // Activities
  static const String getActivityById = '$baseUrl/activities/{id}';
  static const String getActivities = '$baseUrl/activities';
}

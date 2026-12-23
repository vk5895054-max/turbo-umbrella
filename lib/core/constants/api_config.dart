class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'http://192.168.1.6:3000/api/v1';
  static const Duration connectTimeout = Duration(seconds: 30);
  static bool useDummyApi = false;
  static const bool enableLogs = true;
}
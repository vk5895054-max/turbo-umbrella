class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'http://129.121.134.247:3000/api/v1';
  static const Duration connectTimeout = Duration(seconds: 30);
  static bool useDummyApi = false;
  static const bool enableLogs = true;
}
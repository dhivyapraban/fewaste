class ApiConstants {
  // Configurable host IP (e.g. 192.168.1.X or 127.0.0.1 with adb reverse)
  static String customHost = "";

  static String get baseUrl {
    if (customHost.isNotEmpty) {
      if (customHost.startsWith("http")) {
        return customHost.endsWith("/api/v1") ? customHost : "$customHost/api/v1";
      }
      return "http://$customHost:8000/api/v1";
    }
    // 127.0.0.1:8000 works on Web, Desktop, and Physical Android via ADB port forwarding
    return "http://127.0.0.1:8000/api/v1";
  }

  static const String registerEndpoint = "/auth/register";
  static const String loginEndpoint = "/auth/login";
  static const String oauthEndpoint = "/auth/oauth";
  static const String meEndpoint = "/users/me";
  static const String themeEndpoint = "/users/theme";
  static const String nearbyVendorsEndpoint = "/vendors/nearby";
  static const String classifyEndpoint = "/inference/classify";
  static const String logsEndpoint = "/logs";
  static const String edgeLogsEndpoint = "/logs/edge";
}

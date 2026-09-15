class ApiConfig {
  ApiConfig._();

  static String baseUrl = '';

  /// Svaka app (mobile/desktop) ovo postavlja u svom main.dart kad kreira
  /// sopstveni SessionManager. Vraća true ako je sesija uspješno obnovljena.
  static Future<bool> Function()? onSessionExpired;
}

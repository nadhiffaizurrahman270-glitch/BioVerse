/// Konfigurasi alamat backend BioVerse.
///
/// Override saat build / run:
///   flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
///   flutter build web      --dart-define=API_BASE_URL=https://api.contoh.com/api/v1
class ApiConfig {
  const ApiConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// Client ID "Web application" Google (dipakai Android/iOS sebagai
  /// serverClientId agar idToken bisa diverifikasi backend). Opsional.
  static const String googleServerClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  /// Backend FastAPI pada home server.
  static const String _productionBaseUrl = 'https://api.ancode.my.id/api/v1';

  static const Duration timeout = Duration(seconds: 20);

  static String get baseUrl {
    final configured = _override.trim();
    if (configured.isEmpty) return _productionBaseUrl;
    return configured.endsWith('/')
        ? configured.substring(0, configured.length - 1)
        : configured;
  }

  static String get materiUrl => '$baseUrl/materi';
  static String get aiTutorUrl => '$baseUrl/ai/tutor';
}

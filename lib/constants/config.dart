/// Configuration constants for the app
class AppConfig {
  // Admin Configuration
  static const String adminEmail = 'admin@burkindiagro.bf';

  // Backend API (surchargeable au build/run, sans modifier le code) :
  //   flutter run  --dart-define=API_BASE_URL=http://192.168.X.X:3000/api
  //   flutter build apk --dart-define=API_BASE_URL=https://api.example.com/api
  // Défaut = localhost (émulateur / PC). Sur un téléphone physique, passer l'IP LAN du PC.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:3000/api',
  );

  // Pagination
  static const int defaultPageSize = 10;
  static const int maxPageSize = 50;

  // Cache
  static const Duration cacheExpiration = Duration(hours: 24);
  static const int maxCacheSize = 100;

  // Image Compression
  static const int imageQuality = 70;
  static const int maxImageWidth = 1920;
  static const int maxImageHeight = 1920;

  // Rate Limiting (milliseconds between requests)
  static const int searchDebounceMs = 500;
  static const int uploadThrottleMs = 2000;

  // Feature Flags
  static const bool enableAnalytics = true;
  static const bool enableOfflineMode = false;

  // App Metadata
  static const String appName = 'BURKINDI AGRO MAP';
  static const String appVersion = '1.0.0';
  static const String supportEmail = 'support@burkindiagro.bf';

  // Validation
  static const int minPasswordLength = 8;
  static const int maxTitleLength = 200;
  static const int maxDescriptionLength = 5000;
  static const int maxPhoneLength = 20;
  static const int maxLocationLength = 200;

  // Design Tokens (reference)
  static const String primaryColorHex = '#2D5016';
  static const String accentColorHex = '#E67E22';
}

class TuneAIConstants {
  static const String appName = 'TuneAI';

  // Default API configuration.
  // Production ACI endpoint (override at build: --dart-define=API_BASE_URL=...).
  // Local presets remain available in debug Settings for USB / emulator / LAN.
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://tuneai-api-3042.centralus.azurecontainer.io:8080/api',
  );

  /// Kept for older call sites / tests — same as [defaultApiBaseUrl].
  static const String defaultAndroidApiBaseUrl = defaultApiBaseUrl;

  static const String defaultAndroidEmulatorApiBaseUrl = 'http://10.0.2.2:5000/api';
  static const String defaultLocalApiBaseUrl = 'http://127.0.0.1:5000/api';
  static const String defaultUsbAndroidApiBaseUrl = 'http://127.0.0.1:5000/api';

  /// Azure Container Instances production API (website + mobile share this upstream).
  static const String productionApiBaseUrl =
      'http://tuneai-api-3042.centralus.azurecontainer.io:8080/api';

  /// Example LAN URL preset — change to your PC's current Wi‑Fi IP when needed.
  /// Debug Android builds allow cleartext to any host; release needs HTTPS or an explicit domain exception.
  static const String exampleLanApiBaseUrl = 'http://192.168.0.24:5000/api';

  /// True when [url] is a known local/dev host that should not override production by default.
  static bool isStaleLocalDevApiUrl(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final lower = url.trim().toLowerCase();
    return lower.contains('10.0.2.2') ||
        lower.contains('127.0.0.1') ||
        lower.contains('localhost');
  }

  /// Offline / tag fallback catalog aligned with backend TuningService styles.
  static const List<Map<String, String>> styleCatalog = [
    {'id': 'sport', 'name': 'Sport', 'tag': 'Performance', 'desc': 'Sharp body lines and performance stance'},
    {'id': 'luxury', 'name': 'Luxury VIP', 'tag': 'Executive', 'desc': 'Elegant chrome and refined details'},
    {'id': 'black_edition', 'name': 'Black Edition', 'tag': 'Stealth', 'desc': 'Murdered-out all-black styling'},
    {'id': 'racing', 'name': 'Time-Attack Racing', 'tag': 'Motorsport', 'desc': 'Track aero and race livery'},
    {'id': 'jdm', 'name': 'JDM Midnight', 'tag': 'Street', 'desc': 'Japanese night racer aesthetic'},
    {'id': 'stance', 'name': 'Stance & Camber', 'tag': 'Show', 'desc': 'Slammed fitment and stretched tires'},
    {'id': 'offroad', 'name': 'Off-Road Overland', 'tag': 'Adventure', 'desc': 'Lifted stance and rugged tires'},
    {'id': 'restomod', 'name': 'Vintage Restomod', 'tag': 'Heritage', 'desc': 'Classic lines with modern parts'},
    {'id': 'cyberpunk', 'name': 'Cyberpunk Neon', 'tag': 'Futuristic', 'desc': 'Neon accents and angular bodykit'},
    {'id': 'custom', 'name': 'Custom Vision', 'tag': 'Custom', 'desc': 'Prompt-driven custom modifications'},
  ];

  static const Map<String, List<String>> tuningPartsByCategory = {
    'Body Kit': [
      'Widebody',
      'Front Bumper',
      'Side Skirts',
      'Rear Diffuser',
    ],
    'Spoiler & Wing': [
      'GT Wing',
      'Ducktail Spoiler',
      'Roof Spoiler',
    ],
    'Wheels & Tires': [
      'Custom Forged Wheels',
      'Low Profile Tires',
      'Colored Brake Calipers',
    ],
  };
}

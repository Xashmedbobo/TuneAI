class TuneAIConstants {
  static const String appName = 'TuneAI';
  static const String appTagline = 'Design. Customize. Reimagine.';

  // Default API configuration.
  // Android (USB + emulator) uses loopback via `adb reverse tcp:5000 tcp:5000`.
  // Emulator-only alias without reverse: defaultAndroidEmulatorApiBaseUrl (10.0.2.2).
  // Windows / Chrome / iOS simulator: defaultLocalApiBaseUrl.
  // Override at build time: --dart-define=API_BASE_URL=http://192.168.x.x:5000/api
  static const String defaultAndroidApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:5000/api',
  );
  static const String defaultAndroidEmulatorApiBaseUrl = 'http://10.0.2.2:5000/api';
  static const String defaultLocalApiBaseUrl = 'http://127.0.0.1:5000/api';
  static const String defaultUsbAndroidApiBaseUrl = 'http://127.0.0.1:5000/api';
  /// Example LAN URL preset — change to your PC's current Wi‑Fi IP when needed.
  static const String exampleLanApiBaseUrl = 'http://192.168.0.24:5000/api';

  /// Offline fallback names — prefer API styles from TuningProvider when online.
  static const List<String> tuningStyles = [
    'Sport',
    'Luxury VIP',
    'Black Edition',
    'Time-Attack Racing',
    'JDM Midnight',
    'Stance & Camber',
    'Off-Road Overland',
    'Vintage Restomod',
    'Cyberpunk Neon',
    'Custom Vision',
  ];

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

  static const List<String> tuningParts = [
    'Widebody',
    'Front Bumper',
    'Side Skirts',
    'Rear Diffuser',
    'GT Wing',
    'Ducktail Spoiler',
    'Roof Spoiler',
    'Custom Forged Wheels',
    'Low Profile Tires',
    'Colored Brake Calipers',
  ];
}

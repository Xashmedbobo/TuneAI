class TuneAIConstants {
  static const String appName = 'TuneAI';
  static const String appTagline = 'AI-Powered Car Tuning Studio';

  // Default API configuration. Android emulator uses 10.0.2.2 to access host machine localhost.
  static const String defaultAndroidApiBaseUrl = 'http://10.0.2.2:5000/api';
  static const String defaultLocalApiBaseUrl = 'http://localhost:5000/api';

  static const List<String> tuningStyles = [
    'Cyberpunk Neon',
    'Widebody Time-Attack',
    'JDM Midnight Racer',
    'Off-Road Overland',
    'Vintage Restomod',
    'Stance & Air Suspension',
  ];

  static const List<String> tuningParts = [
    'Widebody Fenders',
    'Carbon Fiber Splitter',
    'GT Rear Wing',
    'Custom Forged Wheels',
    'Underglow & Headlights',
    'Custom Livery & Decals',
    'Vented Carbon Hood',
  ];
}

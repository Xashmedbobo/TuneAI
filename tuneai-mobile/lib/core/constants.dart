class TuneAIConstants {
  static const String appName = 'TuneAI';
  static const String appTagline = 'Design. Customize. Reimagine.';

  // Default API configuration.
  // - Physical Android over USB: `adb reverse tcp:5000 tcp:5000` then use 127.0.0.1:5000.
  // - Android emulator: 10.0.2.2 is the host-loopback alias (default below).
  // - Windows / Chrome / iOS simulator: 127.0.0.1:5000.
  static const String defaultAndroidApiBaseUrl = 'http://10.0.2.2:5000/api';
  static const String defaultLocalApiBaseUrl = 'http://127.0.0.1:5000/api';

  static const List<String> tuningStyles = [
    'Sport',
    'JDM',
    'Racing',
    'Luxury',
    'Offroad',
    'Classic',
  ];

  static const List<Map<String, String>> styleCatalog = [
    {'id': 'sport', 'name': 'Sport', 'tag': 'Aggressive lines', 'desc': 'Sharp body lines and performance stance'},
    {'id': 'jdm', 'name': 'JDM', 'tag': 'Street legend', 'desc': 'Japanese night racer aesthetic'},
    {'id': 'racing', 'name': 'Racing', 'tag': 'Track ready', 'desc': 'Motorsport aero and race livery'},
    {'id': 'luxury', 'name': 'Luxury', 'tag': 'Premium finish', 'desc': 'Elegant chrome and refined details'},
    {'id': 'offroad', 'name': 'Offroad', 'tag': 'Adventure', 'desc': 'Lifted stance and rugged tires'},
    {'id': 'classic', 'name': 'Classic', 'tag': 'Timeless', 'desc': 'Retro restomod character'},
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

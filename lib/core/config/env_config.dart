import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  static Future<void> load() async {
    await dotenv.load(fileName: '.env');
  }

  static String get appName => dotenv.maybeGet('APP_NAME') ?? 'Hom nay lam gi';
  static String get apiBaseUrl =>
      dotenv.maybeGet('API_BASE_URL') ?? 'http://10.0.2.2:8080';

  static double? get myLat {
    final value = dotenv.maybeGet('MY_LAT');
    return value != null ? double.tryParse(value) : null;
  }

  static double? get myLon {
    final value = dotenv.maybeGet('MY_LON');
    return value != null ? double.tryParse(value) : null;
  }
}

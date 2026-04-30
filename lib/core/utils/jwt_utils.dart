import 'dart:convert';

class JwtUtils {
  static bool isExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;

      final payloadPart = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(payloadPart));
      final payload = jsonDecode(decoded) as Map<String, dynamic>;
      final exp = payload['exp'];
      if (exp is! num) return true;

      final nowEpochSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return exp.toInt() <= nowEpochSeconds;
    } on FormatException {
      return true;
    } on ArgumentError {
      return true;
    }
  }
}

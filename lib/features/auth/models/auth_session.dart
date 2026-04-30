class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.tokenType,
    required this.phoneNumber,
  });

  final String accessToken;
  final String tokenType;
  final String phoneNumber;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['accessToken']?.toString() ?? '',
      tokenType: json['tokenType']?.toString() ?? 'Bearer',
      phoneNumber: json['phoneNumber']?.toString() ?? '',
    );
  }
}

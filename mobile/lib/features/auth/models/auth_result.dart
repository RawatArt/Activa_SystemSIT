class AuthResult {
  final String token;
  final bool isActivated;

  const AuthResult({
    required this.token,
    required this.isActivated,
  });

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      token: json['token'] as String,
      isActivated: json['is_activated'] as bool,
    );
  }
}

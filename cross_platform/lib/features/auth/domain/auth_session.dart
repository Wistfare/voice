class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    this.pictureUrl,
  });

  final String id;
  final String email;
  final String displayName;
  final Uri? pictureUrl;
}

class AuthSession {
  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final AuthUser user;
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
}

class PendingAuth {
  const PendingAuth({required this.state, required this.codeVerifier});

  final String state;
  final String codeVerifier;
}

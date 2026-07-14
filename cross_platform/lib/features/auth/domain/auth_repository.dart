import 'auth_session.dart';

abstract interface class AuthRepository {
  bool get isConfigured;

  Future<AuthSession?> restore();

  Future<Uri> begin({
    required String state,
    required String codeVerifier,
    required String codeChallenge,
  });

  Future<AuthSession> complete(Uri callback);

  Future<void> signOut();
}

class AuthSetupRequiredException implements Exception {
  const AuthSetupRequiredException(this.message);
  final String message;
}

class AuthFlowException implements Exception {
  const AuthFlowException(this.message);
  final String message;
}

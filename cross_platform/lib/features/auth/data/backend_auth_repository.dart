import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'package:voice/features/auth/domain/auth_repository.dart';
import 'package:voice/features/auth/domain/auth_session.dart';

class BackendConfiguration {
  const BackendConfiguration({
    this.apiBaseUrl = const String.fromEnvironment('VOICE_API_BASE_URL'),
  });

  final String apiBaseUrl;

  bool get isConfigured => Uri.tryParse(apiBaseUrl)?.hasScheme ?? false;

  Uri endpoint(String path) => Uri.parse(apiBaseUrl).resolve(path);
}

abstract interface class SessionStore {
  Future<AuthSession?> readSession();
  Future<void> writeSession(AuthSession session);
  Future<PendingAuth?> readPending();
  Future<void> writePending(PendingAuth pending);
  Future<void> clearPending();
  Future<void> clearAll();
}

class SecureSessionStore implements SessionStore {
  const SecureSessionStore(this._storage);

  final FlutterSecureStorage _storage;

  static const _sessionKey = 'voice.auth.session.v1';
  static const _pendingKey = 'voice.auth.pending.v1';

  @override
  Future<AuthSession?> readSession() async {
    try {
      final raw = await _storage.read(key: _sessionKey);
      return raw == null ? null : _sessionFromJson(_object(raw));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeSession(AuthSession session) => _storage.write(
    key: _sessionKey,
    value: jsonEncode(_sessionToJson(session)),
  );

  @override
  Future<PendingAuth?> readPending() async {
    try {
      final raw = await _storage.read(key: _pendingKey);
      if (raw == null) return null;
      final json = _object(raw);
      final state = json['state'];
      final verifier = json['code_verifier'];
      return state is String && verifier is String
          ? PendingAuth(state: state, codeVerifier: verifier)
          : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writePending(PendingAuth pending) => _storage.write(
    key: _pendingKey,
    value: jsonEncode({
      'state': pending.state,
      'code_verifier': pending.codeVerifier,
    }),
  );

  @override
  Future<void> clearPending() => _storage.delete(key: _pendingKey);

  @override
  Future<void> clearAll() async {
    await _storage.delete(key: _sessionKey);
    await _storage.delete(key: _pendingKey);
  }
}

class BackendAuthRepository implements AuthRepository {
  const BackendAuthRepository(this._configuration, this._client, this._store);

  final BackendConfiguration _configuration;
  final http.Client _client;
  final SessionStore _store;

  @override
  bool get isConfigured => _configuration.isConfigured;

  @override
  Future<AuthSession?> restore() async {
    final session = await _store.readSession();
    if (session == null) return null;
    if (session.expiresAt.isAfter(
      DateTime.now().add(const Duration(minutes: 1)),
    )) {
      return session;
    }
    if (!isConfigured) return null;
    try {
      final response = await _client.post(
        _configuration.endpoint('/v1/auth/refresh'),
        headers: _jsonHeaders,
        body: jsonEncode({'refresh_token': session.refreshToken}),
      );
      _requireSuccess(response, fallback: 'Your Voice session expired.');
      final refreshed = _sessionFromJson(_object(response.body));
      await _store.writeSession(refreshed);
      return refreshed;
    } catch (_) {
      await _store.clearAll();
      return null;
    }
  }

  @override
  Future<Uri> begin({
    required String state,
    required String codeVerifier,
    required String codeChallenge,
  }) async {
    if (!isConfigured) {
      throw const AuthSetupRequiredException(
        'Set VOICE_API_BASE_URL to connect Google login.',
      );
    }
    final response = await _client.post(
      _configuration.endpoint('/v1/auth/desktop/start'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'state': state,
        'code_challenge': codeChallenge,
        'return_uri': 'voice://auth/callback',
        'platform': defaultTargetPlatform.name,
      }),
    );
    _requireSuccess(response, fallback: 'Voice could not start Google login.');
    final url = Uri.tryParse(
      _object(response.body)['authorization_url'] as String? ?? '',
    );
    if (url == null || url.scheme != 'https') {
      throw const AuthFlowException('The login server returned an unsafe URL.');
    }
    await _store.writePending(
      PendingAuth(state: state, codeVerifier: codeVerifier),
    );
    return url;
  }

  @override
  Future<AuthSession> complete(Uri callback) async {
    if (callback.scheme != 'voice' ||
        callback.host != 'auth' ||
        callback.path != '/callback') {
      throw const AuthFlowException('Voice received an unknown login link.');
    }
    final pending = await _store.readPending();
    final state = callback.queryParameters['state'];
    final code = callback.queryParameters['code'];
    if (pending == null || state != pending.state || code == null) {
      throw const AuthFlowException(
        'The login handoff did not match this device.',
      );
    }
    final response = await _client.post(
      _configuration.endpoint('/v1/auth/desktop/exchange'),
      headers: _jsonHeaders,
      body: jsonEncode({'code': code, 'code_verifier': pending.codeVerifier}),
    );
    _requireSuccess(response, fallback: 'Voice could not finish Google login.');
    final session = _sessionFromJson(_object(response.body));
    await _store.writeSession(session);
    await _store.clearPending();
    return session;
  }

  @override
  Future<void> signOut() async {
    final session = await _store.readSession();
    if (session != null && isConfigured) {
      try {
        await _client.post(
          _configuration.endpoint('/v1/auth/logout'),
          headers: _jsonHeaders,
          body: jsonEncode({'refresh_token': session.refreshToken}),
        );
      } catch (_) {
        // Local sign-out must still succeed when the network is unavailable.
      }
    }
    await _store.clearAll();
  }

  static const _jsonHeaders = {'Content-Type': 'application/json'};

  static void _requireSuccess(
    http.Response response, {
    required String fallback,
  }) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    String message = fallback;
    try {
      final detail = _object(response.body)['detail'];
      if (detail is String && detail.isNotEmpty) message = detail;
    } catch (_) {}
    throw AuthFlowException(message);
  }
}

Map<String, Object?> _object(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, Object?>) {
    throw const AuthFlowException('Voice received invalid account data.');
  }
  return decoded;
}

AuthSession _sessionFromJson(Map<String, Object?> json) {
  final user = json['user'];
  if (user is! Map<String, Object?>) {
    throw const AuthFlowException('Voice received an invalid account.');
  }
  return AuthSession(
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
    expiresAt: DateTime.parse(json['expires_at'] as String),
    user: AuthUser(
      id: user['id'] as String,
      email: user['email'] as String,
      displayName: user['display_name'] as String? ?? '',
      pictureUrl: Uri.tryParse(user['picture_url'] as String? ?? ''),
    ),
  );
}

Map<String, Object?> _sessionToJson(AuthSession session) => {
  'access_token': session.accessToken,
  'refresh_token': session.refreshToken,
  'expires_at': session.expiresAt.toIso8601String(),
  'user': {
    'id': session.user.id,
    'email': session.user.email,
    'display_name': session.user.displayName,
    'picture_url': session.user.pictureUrl?.toString(),
  },
};

final backendConfigurationProvider = Provider<BackendConfiguration>(
  (ref) => const BackendConfiguration(),
  name: 'backendConfigurationProvider',
);

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => const SecureSessionStore(FlutterSecureStorage()),
  name: 'sessionStoreProvider',
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return BackendAuthRepository(
    ref.watch(backendConfigurationProvider),
    client,
    ref.watch(sessionStoreProvider),
  );
}, name: 'authRepositoryProvider');

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:voice/features/auth/data/backend_auth_repository.dart';
import 'package:voice/features/auth/domain/auth_repository.dart';
import 'package:voice/features/auth/domain/auth_session.dart';

class _MemorySessionStore implements SessionStore {
  AuthSession? session;
  PendingAuth? pending;

  @override
  Future<void> clearAll() async {
    session = null;
    pending = null;
  }

  @override
  Future<void> clearPending() async => pending = null;

  @override
  Future<PendingAuth?> readPending() async => pending;

  @override
  Future<AuthSession?> readSession() async => session;

  @override
  Future<void> writePending(PendingAuth value) async => pending = value;

  @override
  Future<void> writeSession(AuthSession value) async => session = value;
}

void main() {
  test(
    'browser handoff requires matching state and sends the PKCE verifier',
    () async {
      final store = _MemorySessionStore();
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/desktop/start')) {
          return http.Response(
            jsonEncode({
              'authorization_url':
                  'https://accounts.google.com/o/oauth2/v2/auth',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'access_token': 'access',
            'refresh_token': 'refresh',
            'expires_at': '2030-01-01T00:00:00Z',
            'user': {
              'id': 'user-1',
              'email': 'person@example.com',
              'display_name': 'Person',
            },
          }),
          200,
        );
      });
      final repository = BackendAuthRepository(
        const BackendConfiguration(apiBaseUrl: 'https://api.voice.app'),
        client,
        store,
      );

      await repository.begin(
        state: 'state___________________________________',
        codeVerifier: 'verifier______________________________________',
        codeChallenge: 'challenge_____________________________________',
      );
      await expectLater(
        repository.complete(
          Uri.parse('voice://auth/callback?state=wrong&code=one-time-code'),
        ),
        throwsA(isA<AuthFlowException>()),
      );
      final session = await repository.complete(
        Uri.parse(
          'voice://auth/callback?state=state___________________________________&code=one-time-code',
        ),
      );

      expect(session.user.email, 'person@example.com');
      expect(
        jsonDecode(requests.last.body)['code_verifier'],
        store.pending?.codeVerifier ??
            'verifier______________________________________',
      );
      expect(store.pending, isNull);
    },
  );
}

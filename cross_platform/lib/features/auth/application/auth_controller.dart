import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:voice/features/auth/data/backend_auth_repository.dart';
import 'package:voice/features/auth/domain/auth_repository.dart';
import 'package:voice/features/auth/domain/auth_session.dart';

enum AuthStatus {
  signedOut,
  openingBrowser,
  waitingForCallback,
  signedIn,
  error,
}

class AuthState {
  const AuthState({
    required this.status,
    required this.configured,
    this.session,
    this.message,
  });

  final AuthStatus status;
  final bool configured;
  final AuthSession? session;
  final String? message;

  bool get signedIn => session != null;
}

class AuthController extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final repository = ref.watch(authRepositoryProvider);
    final session = await repository.restore();
    return AuthState(
      status: session == null ? AuthStatus.signedOut : AuthStatus.signedIn,
      configured: repository.isConfigured,
      session: session,
    );
  }

  Future<bool> signIn() async {
    final current = state.value;
    if (current == null || current.status == AuthStatus.openingBrowser) {
      return false;
    }
    state = AsyncData(
      AuthState(
        status: AuthStatus.openingBrowser,
        configured: current.configured,
        session: current.session,
      ),
    );
    try {
      final verifier = _randomBase64Url(64);
      final challenge = base64UrlEncode(
        sha256.convert(utf8.encode(verifier)).bytes,
      ).replaceAll('=', '');
      final uri = await ref
          .read(authRepositoryProvider)
          .begin(
            state: _randomBase64Url(32),
            codeVerifier: verifier,
            codeChallenge: challenge,
          );
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        throw const AuthFlowException('Voice could not open your browser.');
      }
      state = AsyncData(
        AuthState(
          status: AuthStatus.waitingForCallback,
          configured: current.configured,
          session: current.session,
          message: 'Finish signing in with Google in your browser.',
        ),
      );
      return true;
    } on AuthSetupRequiredException catch (error) {
      _setError(error.message);
    } on AuthFlowException catch (error) {
      _setError(error.message);
    } catch (_) {
      _setError('Voice could not connect to the account server.');
    }
    return false;
  }

  Future<bool> handleLink(Uri uri) async {
    if (uri.scheme != 'voice' || uri.host != 'auth') return false;
    final current = state.value;
    if (current == null) return true;
    state = AsyncData(
      AuthState(
        status: AuthStatus.waitingForCallback,
        configured: current.configured,
        message: 'Securing your Voice session…',
      ),
    );
    try {
      final session = await ref.read(authRepositoryProvider).complete(uri);
      state = AsyncData(
        AuthState(
          status: AuthStatus.signedIn,
          configured: current.configured,
          session: session,
          message: 'Signed in as ${session.user.email}.',
        ),
      );
    } on AuthFlowException catch (error) {
      _setError(error.message);
    } catch (_) {
      _setError('Voice could not complete the secure login handoff.');
    }
    return true;
  }

  Future<void> signOut() async {
    final configured = state.value?.configured ?? false;
    await ref.read(authRepositoryProvider).signOut();
    state = AsyncData(
      AuthState(status: AuthStatus.signedOut, configured: configured),
    );
  }

  void _setError(String message) {
    final current = state.value;
    state = AsyncData(
      AuthState(
        status: AuthStatus.error,
        configured: current?.configured ?? false,
        session: current?.session,
        message: message,
      ),
    );
  }

  static String _randomBase64Url(int byteCount) {
    final random = Random.secure();
    final bytes = List<int>.generate(byteCount, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthState>(
  AuthController.new,
  name: 'authControllerProvider',
);

final authAccessTokenProvider = Provider<String?>((ref) {
  return ref.watch(authControllerProvider).value?.session?.accessToken;
}, name: 'authAccessTokenProvider');

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:voice/features/understanding/data/openai_compatible_understanding_repository.dart';
import 'package:voice/features/understanding/domain/understanding_models.dart';
import 'package:voice/features/understanding/domain/understanding_repository.dart';

abstract interface class UnderstandingSettingsStore {
  Future<UnderstandingConnection> read();
  Future<void> write(UnderstandingConnection value);
}

class SecureUnderstandingSettingsStore implements UnderstandingSettingsStore {
  const SecureUnderstandingSettingsStore(this._storage);

  final FlutterSecureStorage _storage;
  static const _key = 'voice.understanding.connection.v1';

  @override
  Future<UnderstandingConnection> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return const UnderstandingConnection();
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return const UnderstandingConnection();
      return UnderstandingConnection(
        mode: UnderstandingMode.values.firstWhere(
          (value) => value.name == json['mode'],
          orElse: () => UnderstandingMode.openAiCompatible,
        ),
        baseUrl: json['base_url'] as String? ?? 'http://127.0.0.1:11434/v1',
        model: json['model'] as String? ?? '',
        apiKey: json['api_key'] as String? ?? '',
      );
    } catch (_) {
      return const UnderstandingConnection();
    }
  }

  @override
  Future<void> write(UnderstandingConnection value) => _storage.write(
    key: _key,
    value: jsonEncode({
      'mode': value.mode.name,
      'base_url': value.baseUrl,
      'model': value.model,
      'api_key': value.apiKey,
    }),
  );
}

class UnderstandingSettingsState {
  const UnderstandingSettingsState({
    required this.connection,
    this.testing = false,
    this.availableModels = const [],
    this.message,
    this.connected = false,
  });

  final UnderstandingConnection connection;
  final bool testing;
  final List<String> availableModels;
  final String? message;
  final bool connected;

  UnderstandingSettingsState copyWith({
    UnderstandingConnection? connection,
    bool? testing,
    List<String>? availableModels,
    String? message,
    bool clearMessage = false,
    bool? connected,
  }) {
    return UnderstandingSettingsState(
      connection: connection ?? this.connection,
      testing: testing ?? this.testing,
      availableModels: availableModels ?? this.availableModels,
      message: clearMessage ? null : message ?? this.message,
      connected: connected ?? this.connected,
    );
  }
}

class UnderstandingSettingsController
    extends AsyncNotifier<UnderstandingSettingsState> {
  @override
  Future<UnderstandingSettingsState> build() async {
    final connection = await ref
        .watch(understandingSettingsStoreProvider)
        .read();
    return UnderstandingSettingsState(connection: connection);
  }

  Future<void> saveConnection(UnderstandingConnection connection) async {
    await ref.read(understandingSettingsStoreProvider).write(connection);
    state = AsyncData(UnderstandingSettingsState(connection: connection));
  }

  Future<bool> testConnection() async {
    final current = state.value;
    if (current == null || current.testing) return false;
    state = AsyncData(
      current.copyWith(testing: true, clearMessage: true, connected: false),
    );
    try {
      final models = await ref
          .read(understandingRepositoryProvider)
          .testConnection(current.connection);
      var connection = current.connection;
      if (connection.model.isEmpty && models.isNotEmpty) {
        connection = connection.copyWith(model: models.first);
        await ref.read(understandingSettingsStoreProvider).write(connection);
      }
      state = AsyncData(
        current.copyWith(
          connection: connection,
          testing: false,
          availableModels: models,
          connected: true,
          message: models.isEmpty
              ? 'Connected. Enter the model name you installed.'
              : 'Connected. ${models.length} model${models.length == 1 ? '' : 's'} available.',
        ),
      );
      return true;
    } on UnderstandingRequestException catch (error) {
      state = AsyncData(
        current.copyWith(
          testing: false,
          connected: false,
          message: error.message,
        ),
      );
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          testing: false,
          connected: false,
          message: 'Voice could not reach this model server.',
        ),
      );
    }
    return false;
  }
}

final understandingSettingsStoreProvider = Provider<UnderstandingSettingsStore>(
  (ref) => const SecureUnderstandingSettingsStore(FlutterSecureStorage()),
  name: 'understandingSettingsStoreProvider',
);

final understandingSettingsControllerProvider =
    AsyncNotifierProvider<
      UnderstandingSettingsController,
      UnderstandingSettingsState
    >(
      UnderstandingSettingsController.new,
      name: 'understandingSettingsControllerProvider',
    );

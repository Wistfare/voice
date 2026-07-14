import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:voice/features/auth/application/auth_controller.dart';
import 'package:voice/features/auth/data/backend_auth_repository.dart';
import 'package:voice/features/understanding/domain/understanding_models.dart';
import 'package:voice/features/understanding/domain/understanding_repository.dart';

class OpenAiCompatibleUnderstandingRepository
    implements UnderstandingRepository {
  const OpenAiCompatibleUnderstandingRepository(
    this._client,
    this._backend,
    this._accessToken,
  );

  final http.Client _client;
  final BackendConfiguration _backend;
  final String? _accessToken;

  @override
  Future<List<String>> testConnection(
    UnderstandingConnection connection,
  ) async {
    if (connection.mode == UnderstandingMode.off) return const [];
    if (connection.mode == UnderstandingMode.voiceCloud) {
      final response = await _client
          .get(
            _backend.endpoint('/v1/understanding/status'),
            headers: _headers(_accessToken),
          )
          .timeout(const Duration(seconds: 8));
      _requireSuccess(response);
      final json = _object(response.body);
      if (json['configured'] != true || json['entitled'] != true) {
        throw const UnderstandingRequestException(
          'Voice Cloud is not configured or this account is not entitled.',
        );
      }
      return const ['Voice Cloud'];
    }

    final endpoint = _endpoint(connection, '/models');
    final response = await _client
        .get(endpoint, headers: _headers(connection.apiKey))
        .timeout(const Duration(seconds: 8));
    _requireSuccess(response);
    final data = _object(response.body)['data'];
    if (data is! List<Object?>) return const [];
    return data
        .whereType<Map<String, Object?>>()
        .map((value) => value['id'])
        .whereType<String>()
        .toList();
  }

  @override
  Future<UnderstandingResult> analyze({
    required UnderstandingConnection connection,
    required String transcript,
    String? language,
    bool includeSummary = true,
  }) async {
    if (connection.mode == UnderstandingMode.off) {
      throw const UnderstandingRequestException('Note understanding is off.');
    }
    if (connection.mode == UnderstandingMode.voiceCloud) {
      final response = await _client
          .post(
            _backend.endpoint('/v1/understanding/notes'),
            headers: _headers(_accessToken),
            body: jsonEncode({
              'transcript': transcript,
              'language': language,
              'include_summary': includeSummary,
            }),
          )
          .timeout(const Duration(seconds: 45));
      _requireSuccess(response);
      return _result(_object(response.body));
    }

    if (connection.model.trim().isEmpty) {
      throw const UnderstandingRequestException('Choose a model first.');
    }
    final body = _chatBody(
      connection.model.trim(),
      transcript,
      language,
      includeSummary,
      schema: true,
    );
    var response = await _client
        .post(
          _endpoint(connection, '/chat/completions'),
          headers: _headers(connection.apiKey),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 45));
    if ({400, 404, 422}.contains(response.statusCode)) {
      body['response_format'] = {'type': 'json_object'};
      response = await _client
          .post(
            _endpoint(connection, '/chat/completions'),
            headers: _headers(connection.apiKey),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 45));
    }
    _requireSuccess(response);
    final content = _object(response.body)['choices'];
    if (content is! List<Object?> || content.isEmpty) {
      throw const UnderstandingRequestException(
        'The model returned no note analysis.',
      );
    }
    final choice = content.first;
    final message = choice is Map<String, Object?> ? choice['message'] : null;
    final raw = message is Map<String, Object?> ? message['content'] : null;
    if (raw is! String) {
      throw const UnderstandingRequestException(
        'The model returned an invalid note analysis.',
      );
    }
    final clean = _stripFence(raw);
    return _result(_object(clean));
  }

  Uri _endpoint(UnderstandingConnection connection, String suffix) {
    final raw = connection.baseUrl.trim();
    final base = Uri.tryParse(raw);
    if (base == null ||
        !base.hasScheme ||
        !{'http', 'https'}.contains(base.scheme)) {
      throw const UnderstandingRequestException(
        'Enter a valid HTTP or HTTPS OpenAI-compatible server URL.',
      );
    }
    final path = base.path.endsWith('/v1')
        ? base.path
        : '${base.path.replaceFirst(RegExp(r'/$'), '')}/v1';
    return base.replace(path: '$path$suffix', query: null, fragment: null);
  }

  static Map<String, Object?> _chatBody(
    String model,
    String transcript,
    String? language,
    bool includeSummary, {
    required bool schema,
  }) {
    return {
      'model': model,
      'temperature': 0.1,
      'messages': [
        {
          'role': 'system',
          'content':
              'Turn the transcript into a faithful voice note. Do not invent facts. '
              'Return JSON containing title, summary, paragraphs, topics, and action_items. '
              '${includeSummary ? 'Write a concise summary.' : 'Set summary to null.'}',
        },
        {
          'role': 'user',
          'content': 'Language hint: ${language ?? 'automatic'}\n\n$transcript',
        },
      ],
      'response_format': {
        'type': 'json_schema',
        'json_schema': {
          'name': 'voice_note_analysis',
          'strict': schema,
          'schema': _noteSchema,
        },
      },
    };
  }

  static Map<String, String> _headers(String? token) => {
    'Content-Type': 'application/json',
    if (token != null && token.trim().isNotEmpty)
      'Authorization': 'Bearer ${token.trim()}',
  };

  static void _requireSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    var message =
        'The model server rejected the request (${response.statusCode}).';
    try {
      final detail = _object(response.body)['detail'];
      if (detail is String) message = detail;
    } catch (_) {}
    throw UnderstandingRequestException(message);
  }
}

const _noteSchema = <String, Object?>{
  'type': 'object',
  'additionalProperties': false,
  'properties': {
    'title': {'type': 'string'},
    'summary': {
      'anyOf': [
        {'type': 'string'},
        {'type': 'null'},
      ],
    },
    'paragraphs': {
      'type': 'array',
      'items': {'type': 'string'},
    },
    'topics': {
      'type': 'array',
      'items': {'type': 'string'},
    },
    'action_items': {
      'type': 'array',
      'items': {'type': 'string'},
    },
  },
  'required': ['title', 'summary', 'paragraphs', 'topics', 'action_items'],
};

Map<String, Object?> _object(String source) {
  try {
    final decoded = jsonDecode(source);
    if (decoded is Map<String, Object?>) return decoded;
  } catch (_) {}
  throw const UnderstandingRequestException(
    'The model server returned invalid JSON.',
  );
}

UnderstandingResult _result(Map<String, Object?> json) {
  final title = json['title'];
  if (title is! String || title.trim().isEmpty) {
    throw const UnderstandingRequestException(
      'The model did not generate a title.',
    );
  }
  List<String> strings(String name) =>
      (json[name] as List<Object?>? ?? const []).whereType<String>().toList();
  return UnderstandingResult(
    title: title.trim(),
    summary: json['summary'] as String?,
    paragraphs: strings('paragraphs'),
    topics: strings('topics'),
    actionItems: strings('action_items'),
  );
}

String _stripFence(String source) {
  var clean = source.trim();
  if (clean.startsWith('```')) {
    clean = clean.substring(clean.indexOf('\n') + 1);
    clean = clean.substring(0, clean.lastIndexOf('```'));
  }
  return clean.trim();
}

final understandingRepositoryProvider = Provider<UnderstandingRepository>((
  ref,
) {
  final client = http.Client();
  ref.onDispose(client.close);
  return OpenAiCompatibleUnderstandingRepository(
    client,
    ref.watch(backendConfigurationProvider),
    ref.watch(authAccessTokenProvider),
  );
}, name: 'understandingRepositoryProvider');

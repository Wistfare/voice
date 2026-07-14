import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:voice/features/auth/data/backend_auth_repository.dart';
import 'package:voice/features/understanding/data/openai_compatible_understanding_repository.dart';
import 'package:voice/features/understanding/domain/understanding_models.dart';

void main() {
  test('discovers Ollama models through the OpenAI-compatible API', () async {
    final repository = OpenAiCompatibleUnderstandingRepository(
      MockClient((request) async {
        expect(request.url.toString(), 'http://127.0.0.1:11434/v1/models');
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 'qwen3:4b'},
            ],
          }),
          200,
        );
      }),
      const BackendConfiguration(),
      null,
    );

    final models = await repository.testConnection(
      const UnderstandingConnection(),
    );
    expect(models, ['qwen3:4b']);
  });

  test('validates generated title and note metadata', () async {
    final repository = OpenAiCompatibleUnderstandingRepository(
      MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, Object?>;
        expect(body['response_format'], isA<Map<String, Object?>>());
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'title': 'Plan the release',
                    'summary': 'A short release plan.',
                    'paragraphs': ['First paragraph.'],
                    'topics': ['release'],
                    'action_items': ['Choose a date.'],
                  }),
                },
              },
            ],
          }),
          200,
        );
      }),
      const BackendConfiguration(),
      null,
    );

    final result = await repository.analyze(
      connection: const UnderstandingConnection(model: 'qwen3:4b'),
      transcript: 'We need to choose a release date.',
    );
    expect(result.title, 'Plan the release');
    expect(result.actionItems, ['Choose a date.']);
  });
}

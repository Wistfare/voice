import 'package:flutter_test/flutter_test.dart';
import 'package:voice/features/library/domain/voice_note.dart';

void main() {
  group('VoiceNote', () {
    test('uses the generated LLM title when analysis is complete', () {
      final note = VoiceNote(
        id: 'note-1',
        transcript:
            'This transcript begins with words that should not be the title.',
        date: DateTime(2026, 7, 14),
        duration: const Duration(seconds: 18),
        analysis: const NoteAnalysis(
          status: AnalysisStatus.complete,
          title: 'Generated semantic title',
          summary: 'A generated summary.',
          modelId: 'metadata-model-v1',
        ),
      );

      expect(note.displayTitle, 'Generated semantic title');
      expect(note.analysis.summary, 'A generated summary.');
    });

    test('uses model-generated semantic paragraphs when available', () {
      final note = VoiceNote(
        id: 'semantic-paragraphs',
        transcript: 'A raw transcript without explicit paragraph breaks.',
        date: DateTime(2026),
        duration: const Duration(seconds: 3),
        analysis: const NoteAnalysis(
          status: AnalysisStatus.complete,
          title: 'A generated title',
          paragraphs: [
            'First semantic paragraph.',
            'Second semantic paragraph.',
          ],
        ),
      );

      expect(note.displayParagraphs, [
        'First semantic paragraph.',
        'Second semantic paragraph.',
      ]);
    });

    test('uses a short transcript fallback only while analysis is pending', () {
      final note = VoiceNote(
        id: 'note-2',
        transcript:
            'A temporary title until the language model finishes processing.',
        date: DateTime(2026, 7, 14),
        duration: const Duration(seconds: 12),
        analysis: const NoteAnalysis.pending(),
      );

      expect(note.displayTitle, 'A temporary title until the language');
    });

    test('links audio through typed local and remote references', () {
      const local = LocalAudioReference(path: '/notes/note-3.wav');
      const remote = RemoteAudioReference(assetId: 'audio_asset_123');

      expect(local.path, '/notes/note-3.wav');
      expect(remote.assetId, 'audio_asset_123');
      expect(local, isA<AudioReference>());
      expect(remote, isA<AudioReference>());
    });
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:voice/features/app/application/voice_app_controller.dart';
import 'package:voice/features/library/domain/voice_note.dart';
import 'package:voice/features/understanding/application/understanding_controller.dart';
import 'package:voice/features/understanding/data/openai_compatible_understanding_repository.dart';
import 'package:voice/features/understanding/domain/understanding_models.dart';
import 'package:voice/features/understanding/domain/understanding_repository.dart';

/// Orchestrates the post-transcription stage. Recording code saves the raw
/// transcript first, then calls this coordinator; generated metadata never
/// becomes the source of truth for the audio or transcript itself.
class NoteUnderstandingCoordinator {
  const NoteUnderstandingCoordinator(this._ref);

  final Ref _ref;

  Future<bool> analyze(VoiceNote note, {String? language}) async {
    final settings = await _ref.read(
      understandingSettingsControllerProvider.future,
    );
    final connection = settings.connection;
    if (connection.mode == UnderstandingMode.off) return false;

    final notes = _ref.read(voiceControllerProvider.notifier);
    notes.markAnalysisProcessing(note.id);
    try {
      final result = await _ref
          .read(understandingRepositoryProvider)
          .analyze(
            connection: connection,
            transcript: note.transcript,
            language: language,
          );
      notes.completeAnalysis(
        note.id,
        result,
        modelId: switch (connection.mode) {
          UnderstandingMode.voiceCloud => 'voice-cloud',
          UnderstandingMode.openAiCompatible => connection.model,
          UnderstandingMode.off => 'off',
        },
      );
      return true;
    } on UnderstandingRequestException catch (error) {
      notes.failAnalysis(note.id, error.message);
    } catch (_) {
      notes.failAnalysis(note.id, 'Note understanding failed.');
    }
    return false;
  }
}

final noteUnderstandingCoordinatorProvider =
    Provider<NoteUnderstandingCoordinator>(
      NoteUnderstandingCoordinator.new,
      name: 'noteUnderstandingCoordinatorProvider',
    );

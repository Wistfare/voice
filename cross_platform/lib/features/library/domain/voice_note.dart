/// A stable reference to the audio behind a note. The presentation layer never
/// guesses from a boolean; an audio repository resolves this reference.
sealed class AudioReference {
  const AudioReference({this.mimeType = 'audio/wav'});

  final String mimeType;
}

final class LocalAudioReference extends AudioReference {
  const LocalAudioReference({required this.path, super.mimeType});

  final String path;
}

final class RemoteAudioReference extends AudioReference {
  const RemoteAudioReference({required this.assetId, super.mimeType});

  /// An opaque backend id, never a public provider URL or secret-bearing URL.
  final String assetId;
}

enum AnalysisStatus { pending, processing, complete, failed }

/// Semantic metadata produced after transcription by the configured local or
/// remote language model. More fields can be added without changing note text.
class NoteAnalysis {
  const NoteAnalysis({
    required this.status,
    this.title,
    this.summary,
    this.paragraphs = const [],
    this.topics = const [],
    this.actionItems = const [],
    this.modelId,
    this.generatedAt,
    this.errorMessage,
  });

  const NoteAnalysis.pending() : this(status: AnalysisStatus.pending);

  final AnalysisStatus status;
  final String? title;
  final String? summary;
  final List<String> paragraphs;
  final List<String> topics;
  final List<String> actionItems;
  final String? modelId;
  final DateTime? generatedAt;
  final String? errorMessage;
}

class VoiceNote {
  const VoiceNote({
    required this.id,
    required this.transcript,
    required this.date,
    required this.duration,
    required this.analysis,
    this.audio,
    this.starred = false,
  });

  final String id;
  final String transcript;
  final DateTime date;

  /// Preserved even after retained audio is deleted, so note metadata remains
  /// accurate. [audio] is the link to the actual stored recording when present.
  final Duration duration;
  final AudioReference? audio;
  final NoteAnalysis analysis;
  final bool starred;

  VoiceNote copyWith({
    bool? starred,
    NoteAnalysis? analysis,
    AudioReference? audio,
  }) {
    return VoiceNote(
      id: id,
      transcript: transcript,
      date: date,
      duration: duration,
      audio: audio ?? this.audio,
      analysis: analysis ?? this.analysis,
      starred: starred ?? this.starred,
    );
  }

  /// The generated title is authoritative. This fallback exists only while the
  /// analysis job is pending or if that job fails.
  String get displayTitle {
    final generated = analysis.title?.trim();
    if (generated != null && generated.isNotEmpty) return generated;
    final words = transcript.trim().split(RegExp(r'\s+')).take(6).join(' ');
    final fallback = words.replaceFirst(RegExp(r'[.,!?;:]+$'), '').trim();
    return fallback.isEmpty ? 'Voice note' : fallback;
  }

  /// Paragraph boundaries come from the processed transcript. Layout does not
  /// invent semantic structure by grouping arbitrary sentences.
  List<String> get displayParagraphs {
    if (analysis.status == AnalysisStatus.complete &&
        analysis.paragraphs.isNotEmpty) {
      return analysis.paragraphs;
    }
    final paragraphs = transcript
        .split(RegExp(r'\n\s*\n'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    return paragraphs.isEmpty ? [transcript] : paragraphs;
  }

  int get wordCount => transcript.trim().split(RegExp(r'\s+')).length;

  String get durationLabel {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

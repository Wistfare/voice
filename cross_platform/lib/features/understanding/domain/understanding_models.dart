enum UnderstandingMode { off, openAiCompatible, voiceCloud }

class UnderstandingConnection {
  const UnderstandingConnection({
    this.mode = UnderstandingMode.openAiCompatible,
    this.baseUrl = 'http://127.0.0.1:11434/v1',
    this.model = '',
    this.apiKey = '',
  });

  final UnderstandingMode mode;
  final String baseUrl;
  final String model;
  final String apiKey;

  UnderstandingConnection copyWith({
    UnderstandingMode? mode,
    String? baseUrl,
    String? model,
    String? apiKey,
  }) {
    return UnderstandingConnection(
      mode: mode ?? this.mode,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      apiKey: apiKey ?? this.apiKey,
    );
  }
}

class UnderstandingResult {
  const UnderstandingResult({
    required this.title,
    this.summary,
    this.paragraphs = const [],
    this.topics = const [],
    this.actionItems = const [],
  });

  final String title;
  final String? summary;
  final List<String> paragraphs;
  final List<String> topics;
  final List<String> actionItems;
}

import 'understanding_models.dart';

abstract interface class UnderstandingRepository {
  Future<List<String>> testConnection(UnderstandingConnection connection);

  Future<UnderstandingResult> analyze({
    required UnderstandingConnection connection,
    required String transcript,
    String? language,
    bool includeSummary = true,
  });
}

class UnderstandingRequestException implements Exception {
  const UnderstandingRequestException(this.message);
  final String message;
}

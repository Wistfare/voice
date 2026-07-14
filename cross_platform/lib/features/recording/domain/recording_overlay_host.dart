abstract interface class RecordingOverlayHost {
  Future<void> showPreview();
  Future<void> show({
    required double audioLevel,
    required String partialTranscript,
  });
  Future<void> update({
    required double audioLevel,
    required String partialTranscript,
  });
  Future<void> hide();
}

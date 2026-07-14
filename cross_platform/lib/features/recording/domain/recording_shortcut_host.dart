enum RecordingShortcutEvent { start, stop, cancel }

class RecordingShortcutConfiguration {
  const RecordingShortcutConfiguration({
    required this.rightCommand,
    required this.functionKey,
    required this.playSounds,
  });

  final bool rightCommand;
  final bool functionKey;
  final bool playSounds;
}

abstract interface class RecordingShortcutHost {
  Stream<RecordingShortcutEvent> get events;

  Future<void> configure(RecordingShortcutConfiguration configuration);
  Future<void> dispose();
}

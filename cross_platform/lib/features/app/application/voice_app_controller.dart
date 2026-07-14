import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:voice/core/platform/device_capabilities.dart';
import 'package:voice/features/library/domain/voice_note.dart';
import 'package:voice/features/understanding/domain/understanding_models.dart';

enum VoiceDestination { library, settings, onboarding }

enum SettingsPage {
  account('Account'),
  general('General'),
  dictation('Dictation'),
  shortcuts('Shortcuts'),
  models('Models'),
  vocabulary('Vocabulary'),
  privacy('Privacy'),
  billing('Billing'),
  about('About');

  const SettingsPage(this.label);
  final String label;
}

class VoicePreferences {
  const VoicePreferences({
    this.launchAtLogin = true,
    this.rightCommand = true,
    this.functionKey = false,
    this.smartDetect = false,
    this.smartPunctuation = true,
    this.removeFillers = false,
    this.insertIntoApp = true,
    this.copyToClipboard = false,
    this.playSounds = false,
    this.cleanupEnabled = false,
    this.cleanupFixTypos = true,
    this.cleanupGrammar = false,
    this.preserveStyle = true,
    this.lowPower = false,
    this.storeAudio = true,
    this.saveHistory = true,
    this.language = 'English (US)',
    this.transcriptionMode = 'Live',
    this.engineMode = 'Local',
    this.cleanupQuality = 'Balanced',
    this.retention = 'After 14 days',
  });

  final bool launchAtLogin;
  final bool rightCommand;
  final bool functionKey;
  final bool smartDetect;
  final bool smartPunctuation;
  final bool removeFillers;
  final bool insertIntoApp;
  final bool copyToClipboard;
  final bool playSounds;
  final bool cleanupEnabled;
  final bool cleanupFixTypos;
  final bool cleanupGrammar;
  final bool preserveStyle;
  final bool lowPower;
  final bool storeAudio;
  final bool saveHistory;
  final String language;
  final String transcriptionMode;
  final String engineMode;
  final String cleanupQuality;
  final String retention;

  VoicePreferences copyWith({
    bool? launchAtLogin,
    bool? rightCommand,
    bool? functionKey,
    bool? smartDetect,
    bool? smartPunctuation,
    bool? removeFillers,
    bool? insertIntoApp,
    bool? copyToClipboard,
    bool? playSounds,
    bool? cleanupEnabled,
    bool? cleanupFixTypos,
    bool? cleanupGrammar,
    bool? preserveStyle,
    bool? lowPower,
    bool? storeAudio,
    bool? saveHistory,
    String? language,
    String? transcriptionMode,
    String? engineMode,
    String? cleanupQuality,
    String? retention,
  }) {
    return VoicePreferences(
      launchAtLogin: launchAtLogin ?? this.launchAtLogin,
      rightCommand: rightCommand ?? this.rightCommand,
      functionKey: functionKey ?? this.functionKey,
      smartDetect: smartDetect ?? this.smartDetect,
      smartPunctuation: smartPunctuation ?? this.smartPunctuation,
      removeFillers: removeFillers ?? this.removeFillers,
      insertIntoApp: insertIntoApp ?? this.insertIntoApp,
      copyToClipboard: copyToClipboard ?? this.copyToClipboard,
      playSounds: playSounds ?? this.playSounds,
      cleanupEnabled: cleanupEnabled ?? this.cleanupEnabled,
      cleanupFixTypos: cleanupFixTypos ?? this.cleanupFixTypos,
      cleanupGrammar: cleanupGrammar ?? this.cleanupGrammar,
      preserveStyle: preserveStyle ?? this.preserveStyle,
      lowPower: lowPower ?? this.lowPower,
      storeAudio: storeAudio ?? this.storeAudio,
      saveHistory: saveHistory ?? this.saveHistory,
      language: language ?? this.language,
      transcriptionMode: transcriptionMode ?? this.transcriptionMode,
      engineMode: engineMode ?? this.engineMode,
      cleanupQuality: cleanupQuality ?? this.cleanupQuality,
      retention: retention ?? this.retention,
    );
  }
}

class VoiceState {
  const VoiceState({
    required this.capabilities,
    required this.notes,
    this.destination = VoiceDestination.library,
    this.settingsPage = SettingsPage.general,
    this.selectedNoteId,
    this.recordingPreview = false,
    this.dictationActive = false,
    this.preferences = const VoicePreferences(),
    this.dictionary = const ['Wistfare', 'Nemotron', 'MLX'],
    this.replacements = const [('voice dot app', 'voice.app')],
  });

  final DeviceCapabilities capabilities;
  final List<VoiceNote> notes;
  final VoiceDestination destination;
  final SettingsPage settingsPage;
  final String? selectedNoteId;
  final bool recordingPreview;
  final bool dictationActive;
  final VoicePreferences preferences;
  final List<String> dictionary;
  final List<(String, String)> replacements;

  VoiceState copyWith({
    List<VoiceNote>? notes,
    VoiceDestination? destination,
    SettingsPage? settingsPage,
    String? selectedNoteId,
    bool clearSelectedNote = false,
    bool? recordingPreview,
    bool? dictationActive,
    VoicePreferences? preferences,
    List<String>? dictionary,
    List<(String, String)>? replacements,
  }) {
    return VoiceState(
      capabilities: capabilities,
      notes: notes ?? this.notes,
      destination: destination ?? this.destination,
      settingsPage: settingsPage ?? this.settingsPage,
      selectedNoteId: clearSelectedNote
          ? null
          : selectedNoteId ?? this.selectedNoteId,
      recordingPreview: recordingPreview ?? this.recordingPreview,
      dictationActive: dictationActive ?? this.dictationActive,
      preferences: preferences ?? this.preferences,
      dictionary: dictionary ?? this.dictionary,
      replacements: replacements ?? this.replacements,
    );
  }
}

class VoiceController extends Notifier<VoiceState> {
  @override
  VoiceState build() {
    final capabilities = ref.watch(deviceCapabilitiesProvider);
    return VoiceState(
      capabilities: capabilities,
      notes: _sampleNotes(),
      preferences: VoicePreferences(
        engineMode: capabilities.localTranscription ? 'Local' : 'Cloud',
      ),
    );
  }

  void showLibrary() =>
      state = state.copyWith(destination: VoiceDestination.library);

  void showSettings([SettingsPage page = SettingsPage.general]) {
    state = state.copyWith(
      destination: VoiceDestination.settings,
      settingsPage: page,
    );
  }

  void showOnboarding() =>
      state = state.copyWith(destination: VoiceDestination.onboarding);

  void selectSettings(SettingsPage page) =>
      state = state.copyWith(settingsPage: page);

  void selectNote(String id) => state = state.copyWith(selectedNoteId: id);

  void clearSelectedNote() => state = state.copyWith(clearSelectedNote: true);

  void toggleRecordingPreview() {
    state = state.copyWith(recordingPreview: !state.recordingPreview);
  }

  void startDictation() {
    if (state.dictationActive) return;
    state = state.copyWith(dictationActive: true, recordingPreview: false);
  }

  void stopDictation() {
    if (!state.dictationActive) return;
    state = state.copyWith(dictationActive: false);
  }

  void cancelDictation() => stopDictation();

  void toggleStar(String id) {
    final notes = [
      for (final note in state.notes)
        if (note.id == id) note.copyWith(starred: !note.starred) else note,
    ];
    state = state.copyWith(notes: notes);
  }

  void markAnalysisProcessing(String id) {
    _replaceAnalysis(id, const NoteAnalysis(status: AnalysisStatus.processing));
  }

  void completeAnalysis(
    String id,
    UnderstandingResult result, {
    required String modelId,
  }) {
    _replaceAnalysis(
      id,
      NoteAnalysis(
        status: AnalysisStatus.complete,
        title: result.title,
        summary: result.summary,
        paragraphs: result.paragraphs,
        topics: result.topics,
        actionItems: result.actionItems,
        modelId: modelId,
        generatedAt: DateTime.now(),
      ),
    );
  }

  void failAnalysis(String id, String message) {
    _replaceAnalysis(
      id,
      NoteAnalysis(status: AnalysisStatus.failed, errorMessage: message),
    );
  }

  void _replaceAnalysis(String id, NoteAnalysis analysis) {
    state = state.copyWith(
      notes: [
        for (final note in state.notes)
          if (note.id == id) note.copyWith(analysis: analysis) else note,
      ],
    );
  }

  void updatePreferences(
    VoicePreferences Function(VoicePreferences value) update,
  ) {
    state = state.copyWith(preferences: update(state.preferences));
  }

  void addDictionaryWord(String word) {
    final clean = word.trim();
    if (clean.isEmpty || state.dictionary.contains(clean)) return;
    state = state.copyWith(dictionary: [...state.dictionary, clean]);
  }

  void removeDictionaryWord(String word) {
    state = state.copyWith(
      dictionary: state.dictionary.where((item) => item != word).toList(),
    );
  }

  void addReplacement(String spoken, String written) {
    final left = spoken.trim();
    final right = written.trim();
    if (left.isEmpty || right.isEmpty) return;
    state = state.copyWith(
      replacements: [...state.replacements, (left, right)],
    );
  }
}

final voiceControllerProvider = NotifierProvider<VoiceController, VoiceState>(
  VoiceController.new,
  name: 'voiceControllerProvider',
);

/// Presentation facade. Widgets receive a read-only snapshot and send every
/// mutation through the Riverpod Notifier in the application layer.
class VoiceAppState {
  const VoiceAppState(this._state, this._controller);

  final VoiceState _state;
  final VoiceController _controller;

  DeviceCapabilities get capabilities => _state.capabilities;
  List<VoiceNote> get notes => _state.notes;
  VoiceDestination get destination => _state.destination;
  SettingsPage get settingsPage => _state.settingsPage;
  String? get selectedNoteId => _state.selectedNoteId;
  bool get recordingPreview => _state.recordingPreview;
  bool get dictationActive => _state.dictationActive;
  List<String> get dictionary => _state.dictionary;
  List<(String, String)> get replacements => _state.replacements;

  bool get launchAtLogin => _state.preferences.launchAtLogin;
  set launchAtLogin(bool value) =>
      _update((p) => p.copyWith(launchAtLogin: value));
  bool get rightCommand => _state.preferences.rightCommand;
  set rightCommand(bool value) =>
      _update((p) => p.copyWith(rightCommand: value));
  bool get functionKey => _state.preferences.functionKey;
  set functionKey(bool value) => _update((p) => p.copyWith(functionKey: value));
  bool get smartDetect => _state.preferences.smartDetect;
  set smartDetect(bool value) => _update((p) => p.copyWith(smartDetect: value));
  bool get smartPunctuation => _state.preferences.smartPunctuation;
  set smartPunctuation(bool value) =>
      _update((p) => p.copyWith(smartPunctuation: value));
  bool get removeFillers => _state.preferences.removeFillers;
  set removeFillers(bool value) =>
      _update((p) => p.copyWith(removeFillers: value));
  bool get insertIntoApp => _state.preferences.insertIntoApp;
  set insertIntoApp(bool value) =>
      _update((p) => p.copyWith(insertIntoApp: value));
  bool get copyToClipboard => _state.preferences.copyToClipboard;
  set copyToClipboard(bool value) =>
      _update((p) => p.copyWith(copyToClipboard: value));
  bool get playSounds => _state.preferences.playSounds;
  set playSounds(bool value) => _update((p) => p.copyWith(playSounds: value));
  bool get cleanupEnabled => _state.preferences.cleanupEnabled;
  set cleanupEnabled(bool value) =>
      _update((p) => p.copyWith(cleanupEnabled: value));
  bool get cleanupFixTypos => _state.preferences.cleanupFixTypos;
  set cleanupFixTypos(bool value) =>
      _update((p) => p.copyWith(cleanupFixTypos: value));
  bool get cleanupGrammar => _state.preferences.cleanupGrammar;
  set cleanupGrammar(bool value) =>
      _update((p) => p.copyWith(cleanupGrammar: value));
  bool get preserveStyle => _state.preferences.preserveStyle;
  set preserveStyle(bool value) =>
      _update((p) => p.copyWith(preserveStyle: value));
  bool get lowPower => _state.preferences.lowPower;
  set lowPower(bool value) => _update((p) => p.copyWith(lowPower: value));
  bool get storeAudio => _state.preferences.storeAudio;
  set storeAudio(bool value) => _update((p) => p.copyWith(storeAudio: value));
  bool get saveHistory => _state.preferences.saveHistory;
  set saveHistory(bool value) => _update((p) => p.copyWith(saveHistory: value));
  String get language => _state.preferences.language;
  set language(String value) => _update((p) => p.copyWith(language: value));
  String get transcriptionMode => _state.preferences.transcriptionMode;
  set transcriptionMode(String value) =>
      _update((p) => p.copyWith(transcriptionMode: value));
  String get engineMode => _state.preferences.engineMode;
  set engineMode(String value) => _update((p) => p.copyWith(engineMode: value));
  String get cleanupQuality => _state.preferences.cleanupQuality;
  set cleanupQuality(String value) =>
      _update((p) => p.copyWith(cleanupQuality: value));
  String get retention => _state.preferences.retention;
  set retention(String value) => _update((p) => p.copyWith(retention: value));

  void showLibrary() => _controller.showLibrary();
  void showSettings([SettingsPage page = SettingsPage.general]) =>
      _controller.showSettings(page);
  void showOnboarding() => _controller.showOnboarding();
  void selectSettings(SettingsPage page) => _controller.selectSettings(page);
  void selectNote(String id) => _controller.selectNote(id);
  void clearSelectedNote() => _controller.clearSelectedNote();
  void toggleStar(String id) => _controller.toggleStar(id);
  void toggleRecordingPreview() => _controller.toggleRecordingPreview();
  void startDictation() => _controller.startDictation();
  void stopDictation() => _controller.stopDictation();
  void cancelDictation() => _controller.cancelDictation();
  void setBool(void Function() mutation) => mutation();
  void addDictionaryWord(String word) => _controller.addDictionaryWord(word);
  void removeDictionaryWord(String word) =>
      _controller.removeDictionaryWord(word);
  void addReplacement(String spoken, String written) =>
      _controller.addReplacement(spoken, written);

  void _update(VoicePreferences Function(VoicePreferences value) update) {
    _controller.updatePreferences(update);
  }
}

final voiceAppProvider = Provider<VoiceAppState>((ref) {
  final state = ref.watch(voiceControllerProvider);
  final controller = ref.read(voiceControllerProvider.notifier);
  return VoiceAppState(state, controller);
}, name: 'voiceAppProvider');

List<VoiceNote> _sampleNotes() {
  final now = DateTime.now();
  return [
    VoiceNote(
      id: 'launch-plan',
      transcript:
          'The goal for the first release is to keep Voice simple and dependable. People should be able to hold one key, speak naturally, and see clean text appear exactly where they were working.\n\nThe local experience must remain private and fast, while the cloud option should feel like a seamless enhancement instead of a separate product.',
      date: now.subtract(const Duration(minutes: 18)),
      duration: const Duration(minutes: 1, seconds: 12),
      audio: const LocalAudioReference(path: 'samples/launch-plan.wav'),
      analysis: NoteAnalysis(
        status: AnalysisStatus.complete,
        title: 'A focused plan for the first Voice release',
        summary:
            'Keep the core dictation workflow dependable while presenting cloud processing as an optional enhancement.',
        topics: const ['release', 'product strategy', 'privacy'],
        modelId: 'voice-metadata-v1',
        generatedAt: now,
      ),
      starred: true,
    ),
    VoiceNote(
      id: 'design-review',
      transcript:
          'Review the new settings layout and make sure the most important choices are visible without adding unnecessary complexity. The typography should stay warm, calm, and easy to read.',
      date: now.subtract(const Duration(hours: 2, minutes: 34)),
      duration: const Duration(seconds: 42),
      audio: const LocalAudioReference(path: 'samples/design-review.wav'),
      analysis: NoteAnalysis(
        status: AnalysisStatus.complete,
        title: 'Settings design review',
        summary:
            'Prioritize essential choices and preserve the warm, readable visual system.',
        topics: const ['design', 'settings'],
        modelId: 'voice-metadata-v1',
        generatedAt: now,
      ),
    ),
    VoiceNote(
      id: 'follow-up',
      transcript:
          'Send a follow-up about the cross-platform prototype, including what works on Windows and Linux and what remains specific to the Mac.',
      date: now.subtract(const Duration(days: 1, hours: 3)),
      duration: const Duration(seconds: 24),
      audio: const RemoteAudioReference(assetId: 'prototype-follow-up-audio'),
      analysis: NoteAnalysis(
        status: AnalysisStatus.complete,
        title: 'Cross-platform prototype follow-up',
        topics: const ['Flutter', 'Windows', 'Linux', 'macOS'],
        modelId: 'voice-metadata-v1',
        generatedAt: now,
      ),
    ),
    VoiceNote(
      id: 'offline-note',
      transcript:
          'Offline mode should never require an account, and the application should clearly explain when transcription is happening locally.',
      date: now.subtract(const Duration(days: 3)),
      duration: const Duration(seconds: 18),
      analysis: const NoteAnalysis(
        status: AnalysisStatus.complete,
        title: 'Offline mode must remain account-free',
        topics: ['offline', 'privacy'],
        modelId: 'voice-metadata-v1',
      ),
    ),
  ];
}

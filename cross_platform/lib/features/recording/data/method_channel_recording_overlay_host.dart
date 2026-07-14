import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voice/features/recording/domain/recording_overlay_host.dart';

class MethodChannelRecordingOverlayHost implements RecordingOverlayHost {
  static const _channel = MethodChannel('voice/overlay_host');

  @override
  Future<void> showPreview() => _invoke('show', {
    'preview': true,
    'audioLevel': 0.35,
    'partialTranscript': 'margin changes',
  });

  @override
  Future<void> show({
    required double audioLevel,
    required String partialTranscript,
  }) => _invoke('show', {
    'preview': false,
    'audioLevel': audioLevel,
    'partialTranscript': partialTranscript,
  });

  @override
  Future<void> update({
    required double audioLevel,
    required String partialTranscript,
  }) => _invoke('update', {
    'preview': false,
    'audioLevel': audioLevel,
    'partialTranscript': partialTranscript,
  });

  @override
  Future<void> hide() => _invoke('hide');

  Future<void> _invoke(String method, [Map<String, Object>? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // macOS is implemented first. Windows and Linux will implement the same
      // host contract; iOS intentionally has no system-wide overlay.
    } on PlatformException {
      // Recording remains usable if the system overlay host cannot open.
    }
  }
}

final recordingOverlayHostProvider = Provider<RecordingOverlayHost>(
  (ref) => MethodChannelRecordingOverlayHost(),
  name: 'recordingOverlayHostProvider',
);

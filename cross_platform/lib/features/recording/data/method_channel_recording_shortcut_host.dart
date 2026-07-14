import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voice/features/recording/domain/recording_shortcut_host.dart';

class MethodChannelRecordingShortcutHost implements RecordingShortcutHost {
  MethodChannelRecordingShortcutHost() {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static const _channel = MethodChannel('voice/recording_shortcuts');
  final _events = StreamController<RecordingShortcutEvent>.broadcast();

  @override
  Stream<RecordingShortcutEvent> get events => _events.stream;

  @override
  Future<void> configure(RecordingShortcutConfiguration configuration) async {
    await _invoke('configure', {
      'rightCommand': configuration.rightCommand,
      'functionKey': configuration.functionKey,
      'playSounds': configuration.playSounds,
    });
  }

  @override
  Future<void> dispose() async {
    await _invoke('stopMonitoring');
    _channel.setMethodCallHandler(null);
    await _events.close();
  }

  Future<void> _handleMethodCall(MethodCall call) async {
    if (call.method != 'event' || _events.isClosed) return;
    final arguments = call.arguments;
    final type = arguments is Map ? arguments['type'] : null;
    final event = switch (type) {
      'start' => RecordingShortcutEvent.start,
      'stop' => RecordingShortcutEvent.stop,
      'cancel' => RecordingShortcutEvent.cancel,
      _ => null,
    };
    if (event != null) _events.add(event);
  }

  Future<void> _invoke(String method, [Map<String, Object>? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // macOS is implemented first. Other platforms can implement this same
      // contract without changing application or presentation state.
    } on PlatformException {
      // The app remains usable in-window if global monitoring is unavailable.
    }
  }
}

final recordingShortcutHostProvider = Provider<RecordingShortcutHost>((ref) {
  final host = MethodChannelRecordingShortcutHost();
  ref.onDispose(() => unawaited(host.dispose()));
  return host;
}, name: 'recordingShortcutHostProvider');

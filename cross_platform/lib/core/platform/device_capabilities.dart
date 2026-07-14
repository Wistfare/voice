import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Immutable result of platform and hardware probing. A native implementation
/// can override this provider once CPU, memory, model, and permission checks are
/// wired; presentation code remains platform-agnostic.
class DeviceCapabilities {
  const DeviceCapabilities({
    required this.platformName,
    required this.localTranscription,
    required this.cloudTranscription,
    required this.globalPushToTalk,
    required this.focusedTextInsertion,
  });

  factory DeviceCapabilities.detect() {
    if (Platform.isMacOS) {
      return const DeviceCapabilities(
        platformName: 'macOS',
        localTranscription: true,
        cloudTranscription: true,
        globalPushToTalk: true,
        focusedTextInsertion: true,
      );
    }
    if (Platform.isWindows) {
      return const DeviceCapabilities(
        platformName: 'Windows',
        localTranscription: false,
        cloudTranscription: true,
        globalPushToTalk: true,
        focusedTextInsertion: true,
      );
    }
    if (Platform.isLinux) {
      return const DeviceCapabilities(
        platformName: 'Linux',
        localTranscription: false,
        cloudTranscription: true,
        globalPushToTalk: true,
        focusedTextInsertion: false,
      );
    }
    return const DeviceCapabilities(
      platformName: 'iOS',
      localTranscription: false,
      cloudTranscription: true,
      globalPushToTalk: false,
      focusedTextInsertion: false,
    );
  }

  final String platformName;
  final bool localTranscription;
  final bool cloudTranscription;
  final bool globalPushToTalk;
  final bool focusedTextInsertion;
}

final deviceCapabilitiesProvider = Provider<DeviceCapabilities>(
  (ref) => DeviceCapabilities.detect(),
  name: 'deviceCapabilitiesProvider',
);

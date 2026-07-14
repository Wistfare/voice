import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import 'core/theme/voice_theme.dart';
import 'features/app/application/voice_app_controller.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/billing/application/billing_controller.dart';
import 'features/library/presentation/library_screen.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/recording/data/method_channel_recording_overlay_host.dart';
import 'features/recording/data/method_channel_recording_shortcut_host.dart';
import 'features/recording/domain/recording_shortcut_host.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'shared/presentation/widgets/recording_overlay.dart';

part 'overlay_main.dart';

void main() {
  runApp(const ProviderScope(child: VoiceApp()));
}

class VoiceApp extends StatelessWidget {
  const VoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voice',
      debugShowCheckedModeBanner: false,
      theme: buildVoiceTheme(),
      home: const VoiceRoot(),
    );
  }
}

class VoiceRoot extends ConsumerStatefulWidget {
  const VoiceRoot({super.key});

  @override
  ConsumerState<VoiceRoot> createState() => _VoiceRootState();
}

class _VoiceRootState extends ConsumerState<VoiceRoot>
    with WidgetsBindingObserver {
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;
  StreamSubscription<RecordingShortcutEvent>? _shortcutSubscription;
  late final RecordingShortcutHost _shortcutHost;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appLinks = AppLinks();
    _linkSubscription = _appLinks.uriLinkStream.listen(
      _handleAppLink,
      onError: (_) {},
    );
    _shortcutHost = ref.read(recordingShortcutHostProvider);
    _shortcutSubscription = _shortcutHost.events.listen(_handleShortcutEvent);
    unawaited(
      _configureShortcuts(ref.read(voiceControllerProvider).preferences),
    );
  }

  @override
  void dispose() {
    unawaited(_linkSubscription?.cancel());
    unawaited(_shortcutSubscription?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _handleShortcutEvent(RecordingShortcutEvent event) {
    final controller = ref.read(voiceControllerProvider.notifier);
    switch (event) {
      case RecordingShortcutEvent.start:
        controller.startDictation();
      case RecordingShortcutEvent.stop:
        controller.stopDictation();
      case RecordingShortcutEvent.cancel:
        controller.cancelDictation();
    }
  }

  Future<void> _configureShortcuts(VoicePreferences preferences) {
    return _shortcutHost.configure(
      RecordingShortcutConfiguration(
        rightCommand: preferences.rightCommand,
        functionKey: preferences.functionKey,
        playSounds: preferences.playSounds,
      ),
    );
  }

  Future<void> _handleAppLink(Uri uri) async {
    if (uri.scheme != 'voice') return;
    if (uri.host == 'auth') {
      await ref.read(authControllerProvider.notifier).handleLink(uri);
      ref.invalidate(billingControllerProvider);
      return;
    }
    if (uri.host == 'billing') {
      await ref.read(billingControllerProvider.notifier).refreshAfterCheckout();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        ref.read(billingControllerProvider.notifier).refreshAfterCheckout(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(voiceAppProvider);
    ref.listen<VoicePreferences>(
      voiceControllerProvider.select((value) => value.preferences),
      (previous, preferences) => unawaited(_configureShortcuts(preferences)),
    );
    ref.listen<(bool, bool)>(
      voiceControllerProvider.select(
        (value) => (value.recordingPreview, value.dictationActive),
      ),
      (previous, recording) {
        final host = ref.read(recordingOverlayHostProvider);
        final (preview, active) = recording;
        if (active) {
          unawaited(host.show(audioLevel: 0.05, partialTranscript: ''));
        } else if (preview) {
          unawaited(host.showPreview());
        } else {
          unawaited(host.hide());
        }
      },
    );
    ref.listen<AsyncValue<BillingState>>(billingControllerProvider, (
      previous,
      next,
    ) {
      final previousId = previous?.value?.notice?.id;
      final notice = next.value?.notice;
      if (notice == null || notice.id == previousId) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: VoiceColors.ink,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              content: Text(
                notice.title,
                style: VoiceText.inter(
                  12.5,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              action: SnackBarAction(
                label: 'Billing',
                textColor: VoiceColors.amber,
                onPressed: () => ref
                    .read(voiceControllerProvider.notifier)
                    .showSettings(SettingsPage.billing),
              ),
            ),
          );
      });
    });
    final content = switch (state.destination) {
      VoiceDestination.library => LibraryScreen(state: state),
      VoiceDestination.settings => SettingsScreen(state: state),
      VoiceDestination.onboarding => OnboardingScreen(state: state),
    };

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: KeyedSubtree(key: ValueKey(state.destination), child: content),
      ),
    );
  }
}

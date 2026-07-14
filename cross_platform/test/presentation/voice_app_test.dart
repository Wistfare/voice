import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice/features/understanding/application/understanding_controller.dart';
import 'package:voice/features/understanding/domain/understanding_models.dart';
import 'package:voice/main.dart';

class _MemoryUnderstandingStore implements UnderstandingSettingsStore {
  UnderstandingConnection value = const UnderstandingConnection();

  @override
  Future<UnderstandingConnection> read() async => value;

  @override
  Future<void> write(UnderstandingConnection next) async => value = next;
}

void main() {
  testWidgets('opens the shared settings and models experience', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          understandingSettingsStoreProvider.overrideWithValue(
            _MemoryUnderstandingStore(),
          ),
        ],
        child: const VoiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All Notes'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('How Voice lives on your macOS device.'), findsOneWidget);
    await tester.tap(find.text('Models').first);
    await tester.pumpAndSettle();

    expect(find.text('Voice Cloud'), findsOneWidget);
    expect(find.text('Nemotron ASR 3.5'), findsOneWidget);

    await tester.tap(find.text('Billing').first);
    await tester.pumpAndSettle();

    expect(find.text('Voice Local'), findsOneWidget);
    expect(find.text('See Cloud Pro'), findsOneWidget);

    await tester.tap(find.text('Plans').first);
    await tester.pumpAndSettle();
    expect(
      find.text('Keep local free. Pay only for the cloud.'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Choose monthly'));
    await tester.tap(find.text('Choose monthly'));
    await tester.pumpAndSettle();
    expect(find.text('Voice checkout'), findsOneWidget);
    expect(find.text('Continue to secure checkout'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice/shared/presentation/widgets/recording_overlay.dart';

void main() {
  test('overlay constants remain aligned with the Pencil recording frame', () {
    expect(RecordingOverlaySpec.designWidth, 1440);
    expect(RecordingOverlaySpec.maxHeight, 420);
    expect(RecordingOverlaySpec.screenHeightFraction, 0.45);
    expect(RecordingOverlaySpec.captionFontSize, 34);
    expect(RecordingOverlaySpec.attackSeconds, 0.09);
    expect(RecordingOverlaySpec.decaySeconds, 0.45);
  });

  testWidgets('production overlay shows only the newest two transcript words', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RecordingOverlay(
            previewAnimation: false,
            audioLevel: 0.7,
            partialTranscript: 'these are the final two words',
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.text('two'), findsOneWidget);
    expect(find.text('words'), findsOneWidget);
    expect(find.text('final'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

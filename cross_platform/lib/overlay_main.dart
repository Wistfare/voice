part of 'main.dart';

@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VoiceSystemOverlay());
}

class VoiceSystemOverlay extends StatefulWidget {
  const VoiceSystemOverlay({super.key});

  @override
  State<VoiceSystemOverlay> createState() => _VoiceSystemOverlayState();
}

class _VoiceSystemOverlayState extends State<VoiceSystemOverlay> {
  static const _channel = MethodChannel('voice/overlay_content');

  bool preview = true;
  double audioLevel = 0.05;
  String partialTranscript = '';

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'setData') return;
      final data = Map<Object?, Object?>.from(call.arguments as Map);
      if (!mounted) return;
      setState(() {
        preview = data['preview'] as bool? ?? false;
        audioLevel = (data['audioLevel'] as num?)?.toDouble() ?? 0.05;
        partialTranscript = data['partialTranscript'] as String? ?? '';
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _channel.invokeMethod<void>('ready');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Colors.transparent,
        child: RecordingOverlay(
          previewAnimation: preview,
          audioLevel: audioLevel,
          partialTranscript: partialTranscript,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:voice/core/theme/voice_theme.dart';
import 'package:voice/features/understanding/application/understanding_controller.dart';
import 'package:voice/features/understanding/domain/understanding_models.dart';
import 'package:voice/shared/presentation/widgets/voice_controls.dart';

class UnderstandingSettingsPanel extends ConsumerStatefulWidget {
  const UnderstandingSettingsPanel({super.key});

  @override
  ConsumerState<UnderstandingSettingsPanel> createState() =>
      _UnderstandingSettingsPanelState();
}

class _UnderstandingSettingsPanelState
    extends ConsumerState<UnderstandingSettingsPanel> {
  final baseUrl = TextEditingController();
  final model = TextEditingController();
  final apiKey = TextEditingController();
  UnderstandingMode? mode;
  bool initialized = false;

  @override
  void dispose() {
    baseUrl.dispose();
    model.dispose();
    apiKey.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(understandingSettingsControllerProvider);
    final state = value.value;
    if (state != null && !initialized) {
      initialized = true;
      mode = state.connection.mode;
      baseUrl.text = state.connection.baseUrl;
      model.text = state.connection.model;
      apiKey.text = state.connection.apiKey;
    }
    if (state == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: LinearProgressIndicator(color: VoiceColors.accent),
      );
    }
    final selectedMode = mode ?? state.connection.mode;
    final custom = selectedMode == UnderstandingMode.openAiCompatible;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('NOTE UNDERSTANDING'),
        Text(
          'Generate the title, paragraphs, summary, topics, and action items after transcription.',
          style: VoiceText.inter(12.5, color: VoiceColors.ink2, height: 1.5),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: VoiceColors.bg,
            border: Border.all(color: VoiceColors.line),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Understanding provider',
                          style: VoiceText.inter(13.5, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _modeDescription(selectedMode),
                          style: VoiceText.inter(12, color: VoiceColors.ink2),
                        ),
                      ],
                    ),
                  ),
                  SelectPill(
                    value: _modeLabel(selectedMode),
                    options: const ['Local / custom API', 'Voice Cloud', 'Off'],
                    onSelected: (label) => setState(() {
                      mode = switch (label) {
                        'Voice Cloud' => UnderstandingMode.voiceCloud,
                        'Off' => UnderstandingMode.off,
                        _ => UnderstandingMode.openAiCompatible,
                      };
                    }),
                  ),
                ],
              ),
              if (custom) ...[
                const SizedBox(height: 18),
                _Field(
                  label: 'Server URL',
                  hint: 'http://127.0.0.1:11434/v1',
                  controller: baseUrl,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Field(
                        label: 'Model',
                        hint: 'qwen3:4b',
                        controller: model,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Field(
                        label: 'API key (optional)',
                        hint: 'Stored in your system keychain',
                        controller: apiKey,
                        obscureText: true,
                      ),
                    ),
                  ],
                ),
                if (state.availableModels.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final available in state.availableModels.take(6))
                        ActionChip(
                          label: Text(
                            available,
                            style: VoiceText.inter(
                              11.5,
                              weight: FontWeight.w500,
                            ),
                          ),
                          onPressed: () =>
                              setState(() => model.text = available),
                          backgroundColor: VoiceColors.document,
                          side: const BorderSide(color: VoiceColors.line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  VoiceButton(label: 'Save', filled: true, onPressed: _save),
                  const SizedBox(width: 8),
                  VoiceButton(
                    label: state.testing ? 'Testing…' : 'Test connection',
                    icon: Icons.wifi_tethering_rounded,
                    onPressed: state.testing ? null : _test,
                  ),
                  const Spacer(),
                  if (state.connected) const StatusBadge('Connected'),
                ],
              ),
              if (state.message != null) ...[
                const SizedBox(height: 11),
                Text(
                  state.message!,
                  style: VoiceText.inter(
                    12,
                    color: state.connected
                        ? VoiceColors.green
                        : const Color(0xFF9B6A19),
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          custom
              ? 'Compatible with Ollama and other servers implementing OpenAI /v1/models and /v1/chat/completions. HTTP is intended for a server on this device; use HTTPS for remote hosts.'
              : 'Voice Cloud sends the transcript to the private Voice backend only after you sign in and subscribe.',
          style: VoiceText.inter(11.5, color: VoiceColors.ink3, height: 1.5),
        ),
      ],
    );
  }

  Future<void> _save() {
    return ref
        .read(understandingSettingsControllerProvider.notifier)
        .saveConnection(
          UnderstandingConnection(
            mode: mode ?? UnderstandingMode.openAiCompatible,
            baseUrl: baseUrl.text.trim(),
            model: model.text.trim(),
            apiKey: apiKey.text.trim(),
          ),
        );
  }

  Future<void> _test() async {
    await _save();
    await ref
        .read(understandingSettingsControllerProvider.notifier)
        .testConnection();
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    this.obscureText = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: VoiceText.inter(11.5, weight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          style: VoiceText.inter(12.5),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: VoiceText.inter(12, color: VoiceColors.ink3),
            isDense: true,
            filled: true,
            fillColor: VoiceColors.document,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: VoiceColors.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: VoiceColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: VoiceColors.accent),
            ),
          ),
        ),
      ],
    );
  }
}

String _modeLabel(UnderstandingMode mode) => switch (mode) {
  UnderstandingMode.openAiCompatible => 'Local / custom API',
  UnderstandingMode.voiceCloud => 'Voice Cloud',
  UnderstandingMode.off => 'Off',
};

String _modeDescription(UnderstandingMode mode) => switch (mode) {
  UnderstandingMode.openAiCompatible =>
    'Use a model you run or an API provider you choose.',
  UnderstandingMode.voiceCloud =>
    'Use the hosted, subscription-backed Voice model.',
  UnderstandingMode.off => 'Keep the raw transcript and fallback title only.',
};

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:voice/core/theme/voice_theme.dart';
import 'package:voice/features/app/application/voice_app_controller.dart';
import 'package:voice/features/auth/presentation/account_page.dart';
import 'package:voice/features/billing/application/billing_controller.dart';
import 'package:voice/features/billing/presentation/billing_page.dart';
import 'package:voice/features/understanding/presentation/understanding_settings_panel.dart';
import 'package:voice/shared/presentation/widgets/voice_controls.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.state, super.key});

  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        if (compact) {
          return Column(
            children: [
              _CompactSettingsNav(state: state),
              Expanded(child: _SettingsContent(state: state, compact: true)),
            ],
          );
        }
        return Row(
          children: [
            SizedBox(width: 236, child: _SettingsSidebar(state: state)),
            Expanded(child: _SettingsContent(state: state)),
          ],
        );
      },
    );
  }
}

class _SettingsSidebar extends StatelessWidget {
  const _SettingsSidebar({required this.state});

  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 36),
      decoration: const BoxDecoration(
        color: VoiceColors.pane,
        border: Border(right: BorderSide(color: VoiceColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: Row(
              children: [
                VoiceIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back to Library',
                  onPressed: state.showLibrary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Settings',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VoiceText.fraunces(21, letterSpacing: -0.3),
                  ),
                ),
              ],
            ),
          ),
          for (final page in SettingsPage.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
              child: _SettingsNavRow(
                page: page,
                active: page == state.settingsPage,
                onTap: () => state.selectSettings(page),
              ),
            ),
        ],
      ),
    );
  }
}

class _CompactSettingsNav extends StatelessWidget {
  const _CompactSettingsNav({required this.state});

  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      decoration: const BoxDecoration(
        color: VoiceColors.pane,
        border: Border(bottom: BorderSide(color: VoiceColors.line)),
      ),
      child: Row(
        children: [
          VoiceIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Back to Library',
            onPressed: state.showLibrary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final page in SettingsPage.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _SettingsNavRow(
                        page: page,
                        active: page == state.settingsPage,
                        onTap: () => state.selectSettings(page),
                        compact: true,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsNavRow extends ConsumerWidget {
  const _SettingsNavRow({
    required this.page,
    required this.active,
    required this.onTap,
    this.compact = false,
  });

  final SettingsPage page;
  final bool active;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = active ? VoiceColors.accent : VoiceColors.ink2;
    final checkoutPending =
        page == SettingsPage.billing &&
        ref.watch(billingCheckoutPendingProvider);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: EdgeInsets.fromLTRB(active ? 10 : 12, 9, 12, 9),
        decoration: BoxDecoration(
          color: active ? VoiceColors.selection : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border(
            left: BorderSide(
              color: active ? VoiceColors.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Icon(_iconForPage(page), size: 17, color: color),
            const SizedBox(width: 11),
            Text(
              page.label,
              style: VoiceText.inter(
                13.5,
                weight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? VoiceColors.ink : VoiceColors.ink2,
              ),
            ),
            if (checkoutPending) ...[
              const SizedBox(width: 8),
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: VoiceColors.amber,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({required this.state, this.compact = false});

  final VoiceAppState state;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: VoiceColors.document,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              compact ? 24 : 32,
              compact ? 24 : 32,
              32,
              22,
            ),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: VoiceColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.settingsPage.label,
                  style: VoiceText.fraunces(27, letterSpacing: -0.5),
                ),
                const SizedBox(height: 6),
                Text(
                  _subtitle(
                    state.settingsPage,
                    state.capabilities.platformName,
                  ),
                  style: VoiceText.inter(13, color: VoiceColors.ink2),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                compact ? 24 : 32,
                8,
                compact ? 24 : 32,
                28,
              ),
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: _pageBody(state),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _pageBody(VoiceAppState state) {
  return switch (state.settingsPage) {
    SettingsPage.account => const AccountPage(),
    SettingsPage.general => _GeneralPage(state: state),
    SettingsPage.dictation => _DictationPage(state: state),
    SettingsPage.shortcuts => _ShortcutsPage(state: state),
    SettingsPage.models => _ModelsPage(state: state),
    SettingsPage.vocabulary => _VocabularyPage(state: state),
    SettingsPage.privacy => _PrivacyPage(state: state),
    SettingsPage.billing => const BillingPage(),
    SettingsPage.about => _AboutPage(state: state),
  };
}

class _GeneralPage extends StatelessWidget {
  const _GeneralPage({required this.state});
  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    final desktop = state.capabilities.platformName != 'iOS';
    return Column(
      children: [
        const SectionLabel('STARTUP', top: 14),
        SettingsRow(
          title: 'Launch at login',
          description:
              'Start Voice automatically so dictation is always one key away.',
          trailing: VoiceSwitch(
            value: state.launchAtLogin,
            enabled: desktop,
            onChanged: (value) =>
                state.setBool(() => state.launchAtLogin = value),
          ),
        ),
        SettingsRow(
          title: desktop ? 'Menu bar / system tray icon' : 'App availability',
          description: desktop
              ? 'Keep Voice close without taking space in the Dock or taskbar.'
              : 'Open Voice to record, transcribe, copy, and share.',
          trailing: Text(
            desktop ? 'Always shown' : 'In-app',
            style: VoiceText.inter(12.5, color: VoiceColors.ink3),
          ),
        ),
        const SectionLabel('DEVICE'),
        SettingsRow(
          title: 'Current platform',
          description: 'Features adapt automatically to this device.',
          trailing: StatusBadge(state.capabilities.platformName),
        ),
      ],
    );
  }
}

class _DictationPage extends StatelessWidget {
  const _DictationPage({required this.state});
  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    final hotkey = state.capabilities.globalPushToTalk;
    return Column(
      children: [
        const SectionLabel('ACTIVATION', top: 14),
        SettingsRow(
          title: 'Push-to-talk key',
          description: hotkey
              ? 'Hold to dictate anywhere, release to insert.'
              : 'System-wide push-to-talk is not available on this device.',
          trailing: hotkey
              ? Row(
                  children: [
                    if (state.rightCommand) const Keycap('right ⌘'),
                    if (state.rightCommand && state.functionKey)
                      const SizedBox(width: 8),
                    if (state.functionKey) const Keycap('fn'),
                  ],
                )
              : const StatusBadge('In-app only', ok: false),
        ),
        SettingsRow(
          title: 'Activation mode',
          description: 'Hold to talk, or double-tap to continue hands-free.',
          trailing: Text(
            'Hold · 2×tap locks',
            style: VoiceText.inter(12.5, color: VoiceColors.ink2),
          ),
        ),
        const SectionLabel('TRANSCRIPTION'),
        SettingsRow(
          title: 'Processing mode',
          description: state.capabilities.localTranscription
              ? 'Choose private offline transcription or enhanced cloud models.'
              : 'Cloud transcription is used because the local engine is unavailable.',
          trailing: SelectPill(
            value: state.capabilities.localTranscription
                ? state.engineMode
                : 'Cloud',
            options: state.capabilities.localTranscription
                ? const ['Local', 'Cloud']
                : const ['Cloud'],
            onSelected: (value) =>
                state.setBool(() => state.engineMode = value),
          ),
        ),
        SettingsRow(
          title: 'Language',
          description: 'Primary language for transcription.',
          trailing: SelectPill(
            value: state.language,
            options: const [
              'English (US)',
              'English (UK)',
              'Français',
              'Español',
              'Auto-detect',
            ],
            onSelected: (value) => state.setBool(() => state.language = value),
          ),
        ),
        SettingsRow(
          title: 'Detect other languages',
          description:
              'Switch when you clearly begin speaking another language.',
          trailing: VoiceSwitch(
            value: state.smartDetect,
            onChanged: (value) =>
                state.setBool(() => state.smartDetect = value),
          ),
        ),
        SettingsRow(
          title: 'Model',
          description: 'The active model follows your processing mode.',
          trailing: Text(
            state.engineMode == 'Local' && state.capabilities.localTranscription
                ? 'Nemotron 3.5'
                : 'Voice Cloud',
            style: VoiceText.inter(
              12.5,
              weight: FontWeight.w500,
              color: VoiceColors.ink2,
            ),
          ),
        ),
        SettingsRow(
          title: 'Transcription mode',
          description:
              'Live shows words as you speak; deferred prioritizes long-form accuracy.',
          trailing: SelectPill(
            value: state.transcriptionMode,
            options: const ['Live', 'Deferred'],
            onSelected: (value) =>
                state.setBool(() => state.transcriptionMode = value),
          ),
        ),
        SettingsRow(
          title: 'Custom words',
          description:
              'Names, jargon, and phrases Voice should always get right.',
          trailing: VoiceButton(
            label: '${state.dictionary.length} words',
            onPressed: () => state.selectSettings(SettingsPage.vocabulary),
          ),
        ),
        SettingsRow(
          title: 'Smart punctuation',
          description: 'Add natural casing, commas, and sentence endings.',
          trailing: VoiceSwitch(
            value: state.smartPunctuation,
            onChanged: (value) =>
                state.setBool(() => state.smartPunctuation = value),
          ),
        ),
        SettingsRow(
          title: 'Remove filler words',
          description: 'Remove common hesitation sounds such as “um” and “uh”.',
          trailing: VoiceSwitch(
            value: state.removeFillers,
            onChanged: (value) =>
                state.setBool(() => state.removeFillers = value),
          ),
        ),
        const SectionLabel('OUTPUT'),
        SettingsRow(
          title: 'Insert into focused app',
          description: state.capabilities.focusedTextInsertion
              ? 'Type the final transcript where dictation began.'
              : 'Direct insertion is unavailable; Voice will copy the transcript instead.',
          trailing: VoiceSwitch(
            value:
                state.insertIntoApp && state.capabilities.focusedTextInsertion,
            enabled: state.capabilities.focusedTextInsertion,
            onChanged: (value) =>
                state.setBool(() => state.insertIntoApp = value),
          ),
        ),
        SettingsRow(
          title: 'Also copy to clipboard',
          description: 'Keep a copy ready to paste somewhere else.',
          trailing: VoiceSwitch(
            value: state.copyToClipboard,
            onChanged: (value) =>
                state.setBool(() => state.copyToClipboard = value),
          ),
        ),
        SettingsRow(
          title: 'Play sound on start & stop',
          trailing: VoiceSwitch(
            value: state.playSounds,
            onChanged: (value) => state.setBool(() => state.playSounds = value),
          ),
        ),
      ],
    );
  }
}

class _ShortcutsPage extends StatelessWidget {
  const _ShortcutsPage({required this.state});
  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    final enabled = state.capabilities.globalPushToTalk;
    return Column(
      children: [
        const SectionLabel('ACTIVATION', top: 14),
        SettingsRow(
          title: 'Right Command',
          description: 'The default hold-to-talk shortcut on macOS.',
          trailing: VoiceSwitch(
            value: state.rightCommand && enabled,
            enabled: enabled,
            onChanged: (value) =>
                state.setBool(() => state.rightCommand = value),
          ),
        ),
        SettingsRow(
          title: 'Function key',
          description: 'Use fn as an additional hold-to-talk key.',
          trailing: VoiceSwitch(
            value: state.functionKey && enabled,
            enabled: enabled,
            onChanged: (value) =>
                state.setBool(() => state.functionKey = value),
          ),
        ),
        SettingsRow(
          title: 'Hands-free toggle',
          description: 'Double-tap an activation key to keep recording.',
          trailing: Text(
            'Enabled',
            style: VoiceText.inter(12.5, color: VoiceColors.ink2),
          ),
        ),
        const SectionLabel('GLOBAL SHORTCUTS'),
        SettingsRow(
          title: 'Pause / resume',
          description: 'While dictating.',
          trailing: Row(
            children: const [Keycap('⌃'), SizedBox(width: 6), Keycap('Space')],
          ),
        ),
        SettingsRow(title: 'Cancel dictation', trailing: const Keycap('esc')),
        SettingsRow(
          title: 'Re-transcribe note',
          description: 'In the Library window.',
          trailing: Row(
            children: const [Keycap('⌘'), SizedBox(width: 6), Keycap('R')],
          ),
        ),
        SettingsRow(
          title: 'Complete dictation',
          description: 'While recording hands-free.',
          trailing: const Keycap('return'),
        ),
      ],
    );
  }
}

class _ModelsPage extends StatelessWidget {
  const _ModelsPage({required this.state});
  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    final local = state.capabilities.localTranscription;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('TRANSCRIPTION MODELS', top: 14),
        ModelCard(
          icon: Icons.memory_rounded,
          ember: local,
          title: 'Nemotron ASR 3.5',
          tag: 'LOCAL',
          subtitle: local
              ? 'On-device · 1.2 GB · private and offline'
              : 'Requires a compatible Apple Silicon Mac',
          trailing: local
              ? const StatusBadge('Installed')
              : const StatusBadge('Unavailable', ok: false),
        ),
        const SizedBox(height: 10),
        const ModelCard(
          icon: Icons.cloud_outlined,
          title: 'Voice Cloud',
          tag: 'PRO',
          subtitle: 'Enhanced transcription · ElevenLabs and selected models',
          trailing: StatusBadge('Available'),
        ),
        const UnderstandingSettingsPanel(),
        const SectionLabel('TEXT CLEANUP'),
        Text(
          local
              ? 'A small on-device language model can fix typos, grammar, and punctuation without your text leaving this Mac.'
              : 'Cloud cleanup can regenerate and polish a transcript while preserving your words and tone.',
          style: VoiceText.inter(12.5, color: VoiceColors.ink2, height: 1.5),
        ),
        const SizedBox(height: 14),
        ModelCard(
          icon: Icons.auto_fix_high_rounded,
          title: local ? 'Local cleanup model' : 'Voice Cleanup',
          subtitle: local
              ? 'Provider is selectable · benchmark before choosing a default'
              : 'Fast hosted cleanup · included with Cloud Pro',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (local) const StatusBadge('Evaluation', ok: false),
              if (local) const SizedBox(width: 10),
              VoiceSwitch(
                value: state.cleanupEnabled,
                onChanged: (value) =>
                    state.setBool(() => state.cleanupEnabled = value),
              ),
            ],
          ),
        ),
        SettingsRow(
          title: 'Cleanup quality',
          description:
              'Balance processing speed and context-aware corrections.',
          trailing: SelectPill(
            value: state.cleanupQuality,
            options: const ['Balanced', 'Best', 'Maximum'],
            onSelected: (value) =>
                state.setBool(() => state.cleanupQuality = value),
          ),
        ),
        SettingsRow(
          title: 'Fix spelling & typos',
          trailing: VoiceSwitch(
            value: state.cleanupFixTypos,
            onChanged: (value) =>
                state.setBool(() => state.cleanupFixTypos = value),
          ),
        ),
        SettingsRow(
          title: 'Grammar & punctuation',
          description: 'Tidy sentence structure, casing, and commas.',
          trailing: VoiceSwitch(
            value: state.cleanupGrammar,
            onChanged: (value) =>
                state.setBool(() => state.cleanupGrammar = value),
          ),
        ),
        SettingsRow(
          title: 'Preserve my style',
          description: 'Keep contractions, slang, and tone intact.',
          trailing: VoiceSwitch(
            value: state.preserveStyle,
            onChanged: (value) =>
                state.setBool(() => state.preserveStyle = value),
          ),
        ),
        const SectionLabel('COMPUTE'),
        SettingsRow(
          title: 'Processing unit',
          description: local
              ? 'Inference runs on the Apple GPU via Metal.'
              : 'Processing runs securely in Voice Cloud.',
          trailing: Text(
            local ? 'GPU · Metal' : 'Cloud',
            style: VoiceText.inter(12.5, color: VoiceColors.ink2),
          ),
        ),
        SettingsRow(
          title: 'Low-power mode',
          description: 'Use less energy at slightly higher latency.',
          trailing: VoiceSwitch(
            value: state.lowPower,
            enabled: local,
            onChanged: (value) => state.setBool(() => state.lowPower = value),
          ),
        ),
      ],
    );
  }
}

enum _VocabularyTab { dictionary, replacements, suggestions }

class _VocabularyPage extends StatefulWidget {
  const _VocabularyPage({required this.state});
  final VoiceAppState state;

  @override
  State<_VocabularyPage> createState() => _VocabularyPageState();
}

class _VocabularyPageState extends State<_VocabularyPage> {
  _VocabularyTab tab = _VocabularyTab.dictionary;
  final word = TextEditingController();
  final spoken = TextEditingController();
  final written = TextEditingController();

  @override
  void dispose() {
    word.dispose();
    spoken.dispose();
    written.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: VoiceColors.pane,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Wrap(
            spacing: 3,
            children: [
              _tabButton(
                _VocabularyTab.dictionary,
                'Dictionary',
                widget.state.dictionary.length,
              ),
              _tabButton(
                _VocabularyTab.replacements,
                'Replacements',
                widget.state.replacements.length,
              ),
              _tabButton(_VocabularyTab.suggestions, 'Suggestions', 2),
            ],
          ),
        ),
        if (tab == _VocabularyTab.dictionary) _dictionary(),
        if (tab == _VocabularyTab.replacements) _replacements(),
        if (tab == _VocabularyTab.suggestions) _suggestions(),
      ],
    );
  }

  Widget _tabButton(_VocabularyTab value, String label, int count) {
    final active = tab == value;
    return InkWell(
      onTap: () => setState(() => tab = value),
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? VoiceColors.document : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: active ? VoiceColors.line : Colors.transparent,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: VoiceText.inter(
                12.5,
                weight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Text(
                '$count',
                style: VoiceText.inter(
                  10.5,
                  weight: FontWeight.w600,
                  color: active ? VoiceColors.accent : VoiceColors.ink3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dictionary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        _input(
          controller: word,
          hint: 'Add a word or phrase…',
          icon: Icons.add_rounded,
          onSubmitted: (_) => _addWord(),
          suffix: VoiceButton(label: 'Add', onPressed: _addWord),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in widget.state.dictionary)
              _WordChip(
                label: item,
                onRemove: () => widget.state.removeDictionaryWord(item),
              ),
          ],
        ),
      ],
    );
  }

  Widget _replacements() {
    return Column(
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _input(controller: spoken, hint: 'When I say…'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: VoiceColors.ink3,
              ),
            ),
            Expanded(
              child: _input(
                controller: written,
                hint: 'Write…',
                onSubmitted: (_) => _addReplacement(),
              ),
            ),
            const SizedBox(width: 8),
            VoiceButton(label: 'Add', onPressed: _addReplacement),
          ],
        ),
        const SizedBox(height: 14),
        for (final replacement in widget.state.replacements)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: VoiceColors.line2)),
            ),
            child: Row(
              children: [
                Text(
                  replacement.$1,
                  style: VoiceText.inter(13, weight: FontWeight.w500),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 13,
                    color: VoiceColors.ink3,
                  ),
                ),
                Text(
                  replacement.$2,
                  style: VoiceText.inter(
                    13,
                    weight: FontWeight.w500,
                    color: VoiceColors.accent2,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _suggestions() {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: const [
          _SuggestionChip('Flutter'),
          _SuggestionChip('ElevenLabs'),
        ],
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    ValueChanged<String>? onSubmitted,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      onSubmitted: onSubmitted,
      style: VoiceText.inter(13),
      cursorColor: VoiceColors.accent,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: VoiceText.inter(13, color: VoiceColors.ink3),
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 17, color: VoiceColors.ink3),
        suffixIcon: suffix == null
            ? null
            : Padding(padding: const EdgeInsets.all(4), child: suffix),
        isDense: true,
        filled: true,
        fillColor: VoiceColors.bg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: VoiceColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: VoiceColors.accent),
        ),
      ),
    );
  }

  void _addWord() {
    widget.state.addDictionaryWord(word.text);
    word.clear();
  }

  void _addReplacement() {
    final left = spoken.text.trim();
    final right = written.text.trim();
    if (left.isEmpty || right.isEmpty) return;
    widget.state.addReplacement(left, right);
    spoken.clear();
    written.clear();
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({required this.label, required this.onRemove});
  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      decoration: BoxDecoration(
        color: VoiceColors.bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: VoiceColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: VoiceText.inter(12.5, weight: FontWeight.w500)),
          const SizedBox(width: 5),
          InkWell(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: VoiceColors.ink3,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: VoiceColors.selection,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x30E5483A)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.add_rounded, size: 14),
          const SizedBox(width: 5),
          Text(label, style: VoiceText.inter(12.5, weight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage({required this.state});
  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    final local = state.capabilities.localTranscription;
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0x14F0A05A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x30E5904D)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: emberGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  size: 21,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      local
                          ? 'You choose where processing happens'
                          : 'Cloud processing is always explicit',
                      style: VoiceText.inter(14.5, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      local
                          ? 'Local mode works fully offline. Cloud mode is clearly marked and only sends audio when you choose it.'
                          : 'Voice identifies when audio is sent to the server and keeps your local history under your control.',
                      style: VoiceText.inter(
                        12.5,
                        color: VoiceColors.ink2,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionLabel('DATA & HISTORY'),
        SettingsRow(
          title: 'Store audio with notes',
          description:
              'Keep the original recording so you can re-transcribe it later.',
          trailing: VoiceSwitch(
            value: state.storeAudio,
            onChanged: (value) => state.setBool(() => state.storeAudio = value),
          ),
        ),
        SettingsRow(
          title: 'Save transcription history',
          description: 'Keep a searchable history of everything you dictate.',
          trailing: VoiceSwitch(
            value: state.saveHistory,
            onChanged: (value) =>
                state.setBool(() => state.saveHistory = value),
          ),
        ),
        SettingsRow(
          title: 'Auto-delete recordings',
          description:
              'Old audio is removed automatically; transcripts are kept.',
          trailing: SelectPill(
            value: state.retention,
            options: const [
              'After 7 days',
              'After 14 days',
              'After 30 days',
              'After 90 days',
            ],
            onSelected: (value) => state.setBool(() => state.retention = value),
          ),
        ),
        SettingsRow(
          title: 'Clear all recordings',
          description:
              'Permanently delete every saved recording and transcript.',
          trailing: VoiceButton(
            label: 'Clear…',
            destructive: true,
            onPressed: () {},
          ),
        ),
        const SectionLabel('PERMISSIONS'),
        const SettingsRow(
          title: 'Microphone',
          description: 'Required to hear your voice.',
          trailing: StatusBadge('Allowed'),
        ),
        SettingsRow(
          title: 'Text insertion',
          description:
              'Lets Voice place text in the application you are using.',
          trailing: state.capabilities.focusedTextInsertion
              ? const StatusBadge('Available')
              : const StatusBadge('Clipboard only', ok: false),
        ),
      ],
    );
  }
}

class _AboutPage extends StatelessWidget {
  const _AboutPage({required this.state});
  final VoiceAppState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 26),
        Image.asset('assets/images/voice_icon.png', width: 84, height: 84),
        const SizedBox(height: 14),
        Text('Voice', style: VoiceText.fraunces(30, letterSpacing: -0.6)),
        const SizedBox(height: 5),
        Text(
          'Flutter prototype · 1.0.0',
          style: VoiceText.inter(12.5, color: VoiceColors.ink2),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          decoration: BoxDecoration(
            color: VoiceColors.greenSurface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '‹/›  Open source · github.com/Wistfare/voice',
            style: VoiceText.inter(
              12,
              weight: FontWeight.w600,
              color: VoiceColors.green,
            ),
          ),
        ),
        const SectionLabel('PROTOTYPE', top: 28),
        SettingsRow(
          title: 'Preview onboarding',
          description: 'Review the first-run experience in Flutter.',
          trailing: VoiceButton(label: 'Open', onPressed: state.showOnboarding),
        ),
        const SectionLabel('RESOURCES'),
        const SettingsRow(
          title: 'What’s new',
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: VoiceColors.ink3,
          ),
        ),
        const SettingsRow(
          title: 'Help & support',
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: VoiceColors.ink3,
          ),
        ),
        const SettingsRow(
          title: 'Acknowledgements',
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: VoiceColors.ink3,
          ),
        ),
        const SizedBox(height: 26),
        Text(
          'Made for every platform · © 2026 Wistfare',
          style: VoiceText.inter(12, color: VoiceColors.ink3),
        ),
      ],
    );
  }
}

String _subtitle(SettingsPage page, String platform) => switch (page) {
  SettingsPage.account => 'Optional identity for Voice Cloud and billing.',
  SettingsPage.general => 'How Voice lives on your $platform device.',
  SettingsPage.dictation =>
    'How Voice listens and turns your speech into text.',
  SettingsPage.shortcuts => 'Keys and gestures that control dictation.',
  SettingsPage.models => 'Local and remote models available on this device.',
  SettingsPage.vocabulary =>
    'Teach Voice the words and phrases it should always get right.',
  SettingsPage.privacy =>
    'Control where processing happens and what Voice keeps.',
  SettingsPage.billing =>
    'Manage Cloud Pro, secure checkout, invoices, and subscription status.',
  SettingsPage.about =>
    'Private local dictation with an optional Cloud Pro mode.',
};

IconData _iconForPage(SettingsPage page) => switch (page) {
  SettingsPage.account => Icons.person_outline_rounded,
  SettingsPage.general => Icons.tune_rounded,
  SettingsPage.dictation => Icons.mic_none_rounded,
  SettingsPage.shortcuts => Icons.keyboard_command_key_rounded,
  SettingsPage.models => Icons.memory_rounded,
  SettingsPage.vocabulary => Icons.menu_book_outlined,
  SettingsPage.privacy => Icons.shield_outlined,
  SettingsPage.billing => Icons.credit_card_outlined,
  SettingsPage.about => Icons.info_outline_rounded,
};

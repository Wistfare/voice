import 'package:flutter/material.dart';

import 'package:voice/core/theme/voice_theme.dart';
import 'package:voice/features/app/application/voice_app_controller.dart';
import 'package:voice/shared/presentation/widgets/voice_controls.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.state, super.key});

  final VoiceAppState state;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  double progress = 0.72;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: VoiceColors.bg,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 580),
        child: Container(
          decoration: BoxDecoration(
            color: VoiceColors.document,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: VoiceColors.line),
            boxShadow: [
              BoxShadow(
                color: VoiceColors.ink.withValues(alpha: 0.09),
                blurRadius: 40,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: 14,
                left: 14,
                child: VoiceIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Close onboarding',
                  onPressed: widget.state.showLibrary,
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: step == 0 ? _setup() : _ready(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _setup() {
    final local = widget.state.capabilities.localTranscription;
    return Padding(
      key: const ValueKey('setup'),
      padding: const EdgeInsets.fromLTRB(42, 48, 42, 34),
      child: Column(
        children: [
          const Spacer(),
          const _Orb(icon: Icons.graphic_eq_rounded, size: 94),
          const SizedBox(height: 26),
          Text('Voice', style: VoiceText.fraunces(30, letterSpacing: -0.6)),
          const SizedBox(height: 6),
          Text(
            local
                ? 'Real-time dictation, fully on your Mac.'
                : 'Real-time dictation, wherever you work.',
            textAlign: TextAlign.center,
            style: VoiceText.inter(13, color: VoiceColors.ink2),
          ),
          const SizedBox(height: 40),
          Text(
            'Getting things ready',
            style: VoiceText.fraunces(23, letterSpacing: -0.3),
          ),
          const SizedBox(height: 10),
          Text(
            local
                ? 'Setting up the on-device speech model so everything stays private and works offline.'
                : 'Checking this device and preparing a secure connection to Voice Cloud.',
            textAlign: TextAlign.center,
            style: VoiceText.inter(12.5, color: VoiceColors.ink2, height: 1.5),
          ),
          const SizedBox(height: 28),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: VoiceColors.line,
              valueColor: const AlwaysStoppedAnimation(VoiceColors.accent),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Preparing Voice',
                style: VoiceText.inter(11.5, color: VoiceColors.ink3),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: VoiceText.inter(
                  11.5,
                  weight: FontWeight.w600,
                  color: VoiceColors.ink2,
                ),
              ),
            ],
          ),
          const Spacer(),
          VoiceButton(
            label: 'Finish preview',
            filled: true,
            onPressed: () => setState(() {
              progress = 1;
              step = 1;
            }),
          ),
          const SizedBox(height: 14),
          Text(
            'This only happens once — no technical setup needed.',
            style: VoiceText.inter(11.5, color: VoiceColors.ink3),
          ),
        ],
      ),
    );
  }

  Widget _ready() {
    final hotkey = widget.state.capabilities.globalPushToTalk;
    return Padding(
      key: const ValueKey('ready'),
      padding: const EdgeInsets.fromLTRB(42, 54, 42, 36),
      child: Column(
        children: [
          const Spacer(),
          const _Orb(icon: Icons.check_rounded, size: 94),
          const SizedBox(height: 26),
          Text(
            'You’re all set',
            style: VoiceText.fraunces(27, letterSpacing: -0.4),
          ),
          const SizedBox(height: 9),
          Text(
            widget.state.capabilities.localTranscription
                ? 'Everything’s ready and can run entirely on your Mac.'
                : 'Voice Cloud is ready on this ${widget.state.capabilities.platformName} device.',
            textAlign: TextAlign.center,
            style: VoiceText.inter(12.5, color: VoiceColors.ink2, height: 1.5),
          ),
          const SizedBox(height: 34),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: VoiceColors.pane,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VoiceColors.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.mic_none_rounded, color: VoiceColors.accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    hotkey
                        ? 'Hold right ⌘ anywhere to dictate — or double-tap to record hands-free.'
                        : 'Open Voice, tap record, then copy or share your finished transcript.',
                    style: VoiceText.inter(
                      12.5,
                      color: VoiceColors.ink2,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          VoiceButton(
            label: 'Open Voice',
            filled: true,
            onPressed: widget.state.showLibrary,
          ),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.icon, required this.size});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: emberGradient,
        boxShadow: [
          BoxShadow(
            color: VoiceColors.accent.withValues(alpha: 0.24),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.38),
    );
  }
}

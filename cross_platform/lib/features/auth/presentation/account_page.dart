import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:voice/core/theme/voice_theme.dart';
import 'package:voice/features/auth/application/auth_controller.dart';
import 'package:voice/shared/presentation/widgets/voice_controls.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(authControllerProvider);
    final state = value.value;
    final session = state?.session;
    final busy =
        state?.status == AuthStatus.openingBrowser ||
        state?.status == AuthStatus.waitingForCallback;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('VOICE ACCOUNT', top: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: VoiceColors.bg,
            border: Border.all(color: VoiceColors.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: session == null
              ? _SignedOut(
                  configured: state?.configured ?? false,
                  busy: busy,
                  message: state?.message,
                  onSignIn: () =>
                      ref.read(authControllerProvider.notifier).signIn(),
                )
              : _SignedIn(
                  email: session.user.email,
                  displayName: session.user.displayName,
                  message: state?.message,
                  onSignOut: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                ),
        ),
        const SectionLabel('OFFLINE FIRST'),
        Text(
          'An account is optional. Local recording, transcription, notes, and a '
          'user-supplied model endpoint continue to work without signing in. '
          'Google login is only used for Voice Cloud and billing.',
          style: VoiceText.inter(12.5, color: VoiceColors.ink2, height: 1.55),
        ),
        const SectionLabel('SECURE HANDOFF'),
        const SettingsRow(
          title: 'System-browser login',
          description:
              'Google opens outside Voice. The app receives a short-lived one-time code protected by PKCE, never a Google token.',
          trailing: StatusBadge('Protected'),
        ),
      ],
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut({
    required this.configured,
    required this.busy,
    required this.onSignIn,
    this.message,
  });

  final bool configured;
  final bool busy;
  final Future<void> Function() onSignIn;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                'G',
                style: VoiceText.inter(
                  20,
                  weight: FontWeight.w700,
                  color: const Color(0xFF4285F4),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Connect Voice Cloud',
                    style: VoiceText.fraunces(20, letterSpacing: -0.2),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sign in to sync your subscription and use hosted models.',
                    style: VoiceText.inter(12.5, color: VoiceColors.ink2),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        VoiceButton(
          label: busy ? 'Waiting for browser…' : 'Continue with Google',
          icon: Icons.open_in_new_rounded,
          filled: true,
          onPressed: busy ? null : onSignIn,
        ),
        if (!configured || message != null) ...[
          const SizedBox(height: 12),
          Text(
            message ?? 'Cloud login is not configured in this build.',
            style: VoiceText.inter(
              12,
              color: configured ? VoiceColors.ink2 : const Color(0xFF9B6A19),
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

class _SignedIn extends StatelessWidget {
  const _SignedIn({
    required this.email,
    required this.displayName,
    required this.onSignOut,
    this.message,
  });

  final String email;
  final String displayName;
  final Future<void> Function() onSignOut;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final initial = (displayName.trim().isEmpty ? email : displayName)
        .characters
        .first
        .toUpperCase();
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: VoiceColors.selection,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: VoiceText.fraunces(22, color: VoiceColors.accent),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName.trim().isEmpty ? 'Voice account' : displayName,
                style: VoiceText.inter(14, weight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                email,
                style: VoiceText.inter(12.5, color: VoiceColors.ink2),
              ),
              if (message != null) ...[
                const SizedBox(height: 4),
                Text(
                  message!,
                  style: VoiceText.inter(11.5, color: VoiceColors.green),
                ),
              ],
            ],
          ),
        ),
        VoiceButton(label: 'Sign out', onPressed: onSignOut),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import 'package:voice/core/theme/voice_theme.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {this.top = 26, super.key});

  final String label;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: VoiceText.inter(
            10.5,
            weight: FontWeight.w700,
            color: VoiceColors.ink3,
            letterSpacing: 1.4,
          ),
        ),
      ),
    );
  }
}

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.title,
    required this.trailing,
    this.description = '',
    this.onTap,
    super.key,
  });

  final String title;
  final String description;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: VoiceColors.line2)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: VoiceText.inter(13.5, weight: FontWeight.w500),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: VoiceText.inter(
                        12,
                        color: VoiceColors.ink2,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 20),
            trailing,
          ],
        ),
      ),
    );
  }
}

class VoiceSwitch extends StatelessWidget {
  const VoiceSwitch({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
        onTap: enabled ? () => onChanged(!value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 38,
          height: 22,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: value ? VoiceColors.accent : const Color(0xFFD6D4CC),
            borderRadius: BorderRadius.circular(11),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 150),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SelectPill extends StatelessWidget {
  const SelectPill({
    required this.value,
    required this.options,
    required this.onSelected,
    super.key,
  });

  final String value;
  final List<String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: '',
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem(
            value: option,
            height: 36,
            child: Text(option, style: VoiceText.inter(12.5)),
          ),
      ],
      color: VoiceColors.document,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: VoiceColors.bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: VoiceColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: VoiceText.inter(13, weight: FontWeight.w500)),
            const SizedBox(width: 7),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: VoiceColors.ink3,
            ),
          ],
        ),
      ),
    );
  }
}

class VoiceButton extends StatelessWidget {
  const VoiceButton({
    required this.label,
    required this.onPressed,
    this.destructive = false,
    this.filled = false,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;
  final bool filled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final foreground = filled
        ? Colors.white
        : destructive
        ? VoiceColors.accent
        : VoiceColors.ink;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: filled
            ? VoiceColors.accent
            : destructive
            ? const Color(0xFFFBEDEB)
            : VoiceColors.bg,
        foregroundColor: foreground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: filled
                ? VoiceColors.accent
                : destructive
                ? const Color(0x38E5483A)
                : VoiceColors.line,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14), const SizedBox(width: 6)],
          Text(
            label,
            style: VoiceText.inter(
              13,
              weight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class Keycap extends StatelessWidget {
  const Keycap(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: VoiceColors.bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: VoiceColors.line),
      ),
      child: Text(label, style: VoiceText.inter(12.5, weight: FontWeight.w600)),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {this.ok = true, super.key});

  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final color = ok ? VoiceColors.green : const Color(0xFFB0832A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: ok ? VoiceColors.greenSurface : const Color(0xFFF7EFDC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_rounded : Icons.circle,
            size: ok ? 13 : 8,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: VoiceText.inter(12, weight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class VoiceIconButton extends StatelessWidget {
  const VoiceIconButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.color = VoiceColors.ink3,
    this.selected = false,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final button = IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 17, color: color),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      style: IconButton.styleFrom(
        backgroundColor: selected ? VoiceColors.selection : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class ModelCard extends StatelessWidget {
  const ModelCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.ember = false,
    this.tag,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final bool ember;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VoiceColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VoiceColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: ember ? null : VoiceColors.pane,
              gradient: ember ? emberGradient : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: ember ? Colors.white : VoiceColors.ink2,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: VoiceText.inter(14, weight: FontWeight.w600),
                      ),
                    ),
                    if (tag != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: VoiceColors.pane,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          tag!,
                          style: VoiceText.inter(
                            10.5,
                            weight: FontWeight.w600,
                            color: VoiceColors.ink3,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: VoiceText.inter(12.5, color: VoiceColors.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          trailing,
        ],
      ),
    );
  }
}

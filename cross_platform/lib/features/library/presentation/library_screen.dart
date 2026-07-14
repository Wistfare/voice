import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:voice/core/theme/voice_theme.dart';
import 'package:voice/features/app/application/voice_app_controller.dart';
import 'package:voice/features/library/domain/voice_note.dart';
import 'package:voice/shared/presentation/widgets/voice_controls.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({required this.state, super.key});

  final VoiceAppState state;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VoiceNote> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return widget.state.notes;
    return widget.state.notes
        .where((note) => note.transcript.toLowerCase().contains(query))
        .toList();
  }

  VoiceNote? get _selected {
    final filtered = _filtered;
    if (filtered.isEmpty) return null;
    final selectedId = widget.state.selectedNoteId;
    return filtered.cast<VoiceNote?>().firstWhere(
      (note) => note?.id == selectedId,
      orElse: () => filtered.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        if (compact && widget.state.selectedNoteId != null) {
          return NoteDetail(
            note: _selected,
            state: widget.state,
            compact: true,
          );
        }
        if (compact) {
          return _sidebar(compact: true);
        }
        return Row(
          children: [
            SizedBox(width: 322, child: _sidebar()),
            Expanded(
              child: NoteDetail(note: _selected, state: widget.state),
            ),
          ],
        );
      },
    );
  }

  Widget _sidebar({bool compact = false}) {
    final selected = _selected;
    return Container(
      decoration: const BoxDecoration(
        color: VoiceColors.pane,
        border: Border(right: BorderSide(color: VoiceColors.line)),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 18 : 18,
              compact ? 20 : 40,
              12,
              12,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'All Notes',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: VoiceText.fraunces(21, letterSpacing: -0.3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_filtered.length}',
                        style: VoiceText.inter(
                          13,
                          weight: FontWeight.w500,
                          color: VoiceColors.ink3,
                        ),
                      ),
                    ],
                  ),
                ),
                VoiceIconButton(
                  icon: Icons.graphic_eq_rounded,
                  tooltip: 'Preview recording overlay',
                  color: widget.state.recordingPreview
                      ? VoiceColors.accent
                      : VoiceColors.ink3,
                  selected: widget.state.recordingPreview,
                  onPressed: widget.state.toggleRecordingPreview,
                ),
                VoiceIconButton(
                  icon: Icons.settings_outlined,
                  tooltip: 'Settings',
                  onPressed: widget.state.showSettings,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: VoiceText.inter(13),
              cursorColor: VoiceColors.accent,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search',
                hintStyle: VoiceText.inter(13, color: VoiceColors.ink3),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 17,
                  color: VoiceColors.ink3,
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 34),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 10,
                ),
                filled: true,
                fillColor: VoiceColors.document,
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
                  borderSide: const BorderSide(
                    color: VoiceColors.accent,
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _filtered.isEmpty
                ? Center(
                    child: Text(
                      'No matches for “${_searchController.text}”.',
                      style: VoiceText.inter(12.5, color: VoiceColors.ink3),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 12),
                    children: _buildGroupedNotes(selected),
                  ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGroupedNotes(VoiceNote? selected) {
    final widgets = <Widget>[];
    String? previous;
    for (final note in _filtered) {
      final group = _groupLabel(note.date);
      if (group != previous) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Text(
              group,
              style: VoiceText.inter(
                10.5,
                weight: FontWeight.w700,
                color: VoiceColors.ink3,
                letterSpacing: 1.3,
              ),
            ),
          ),
        );
        previous = group;
      }
      widgets.add(
        _NoteRow(
          note: note,
          active: note.id == selected?.id,
          onTap: () => widget.state.selectNote(note.id),
        ),
      );
    }
    return widgets;
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({
    required this.note,
    required this.active,
    required this.onTap,
  });

  final VoiceNote note;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(active ? 14 : 16, 13, 16, 13),
        decoration: BoxDecoration(
          color: active ? VoiceColors.selection : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: active ? VoiceColors.accent : Colors.transparent,
              width: 2,
            ),
            bottom: active
                ? BorderSide.none
                : const BorderSide(color: VoiceColors.line2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    note.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VoiceText.fraunces(15.5, letterSpacing: -0.2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  _shortTime(note.date),
                  style: VoiceText.inter(11.5, color: VoiceColors.ink3),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              note.transcript,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: VoiceText.inter(
                12.5,
                color: VoiceColors.ink2,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'VOICE NOTE',
              style: VoiceText.inter(
                10,
                weight: FontWeight.w600,
                color: VoiceColors.ink3,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NoteDetail extends StatefulWidget {
  const NoteDetail({
    required this.note,
    required this.state,
    this.compact = false,
    super.key,
  });

  final VoiceNote? note;
  final VoiceAppState state;
  final bool compact;

  @override
  State<NoteDetail> createState() => _NoteDetailState();
}

class _NoteDetailState extends State<NoteDetail> {
  bool copied = false;
  bool playing = false;
  double progress = 0.27;
  double rate = 1;

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    if (note == null) {
      return Container(
        color: VoiceColors.document,
        alignment: Alignment.center,
        child: Text(
          'Select a note',
          style: VoiceText.fraunces(16, color: VoiceColors.ink3),
        ),
      );
    }
    return Container(
      color: VoiceColors.document,
      child: Column(
        children: [
          _toolbar(note),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                widget.compact ? 24 : 40,
                8,
                widget.compact ? 24 : 40,
                28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 632),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: VoiceColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              _metaLine(note),
                              style: VoiceText.inter(
                                11,
                                weight: FontWeight.w600,
                                color: VoiceColors.ink3,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        note.displayTitle,
                        style: VoiceText.fraunces(
                          widget.compact ? 29 : 33,
                          letterSpacing: -0.6,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 26),
                      for (final paragraph in note.displayParagraphs) ...[
                        Text(
                          paragraph,
                          style: VoiceText.fraunces(
                            widget.compact ? 18 : 19,
                            weight: FontWeight.w400,
                            color: const Color(0xFF34332E),
                            height: 1.7,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: 19),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          _audioBar(note),
        ],
      ),
    );
  }

  Widget _toolbar(VoiceNote note) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        widget.compact ? 12 : 20,
        widget.compact ? 12 : 34,
        20,
        4,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (widget.compact) ...[
            VoiceIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'All notes',
              onPressed: widget.state.clearSelectedNote,
            ),
            const Spacer(),
          ],
          VoiceIconButton(
            icon: note.starred ? Icons.star_rounded : Icons.star_border_rounded,
            color: note.starred ? VoiceColors.accent : VoiceColors.ink3,
            tooltip: 'Star',
            onPressed: () => widget.state.toggleStar(note.id),
          ),
          VoiceIconButton(
            icon: copied ? Icons.check_rounded : Icons.copy_outlined,
            color: copied ? VoiceColors.accent : VoiceColors.ink3,
            tooltip: 'Copy transcript',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: note.transcript));
              if (!mounted) return;
              setState(() => copied = true);
              await Future<void>.delayed(const Duration(milliseconds: 1200));
              if (mounted) setState(() => copied = false);
            },
          ),
          VoiceIconButton(
            icon: Icons.ios_share_outlined,
            tooltip: 'Share',
            onPressed: () {},
          ),
          VoiceIconButton(
            icon: Icons.more_horiz_rounded,
            tooltip: 'More',
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _audioBar(VoiceNote note) {
    if (note.audio == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: VoiceColors.line)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.graphic_eq_rounded,
              size: 15,
              color: VoiceColors.ink3,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Audio cleared after 14 days — transcript kept.',
                style: VoiceText.inter(12, color: VoiceColors.ink3),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 20 : 40,
        vertical: 15,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: VoiceColors.line)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => setState(() => playing = !playing),
            style: IconButton.styleFrom(
              backgroundColor: VoiceColors.accent,
              foregroundColor: Colors.white,
              minimumSize: const Size(32, 32),
              maximumSize: const Size(32, 32),
              padding: EdgeInsets.zero,
            ),
            icon: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 17,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                activeTrackColor: VoiceColors.accent,
                inactiveTrackColor: VoiceColors.line,
                thumbColor: VoiceColors.accent,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: SliderComponentShape.noOverlay,
              ),
              child: Slider(
                value: progress,
                onChanged: (value) => setState(() => progress = value),
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (!widget.compact)
            Text(
              '${_progressTime(note.duration, progress)} / ${note.durationLabel}',
              style: VoiceText.inter(
                12.5,
                weight: FontWeight.w500,
                color: VoiceColors.ink2,
              ),
            ),
          const SizedBox(width: 12),
          InkWell(
            borderRadius: BorderRadius.circular(7),
            onTap: () => setState(
              () => rate = rate == 1
                  ? 1.5
                  : rate == 1.5
                  ? 2
                  : 1,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: VoiceColors.pane,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                '${rate.toStringAsFixed(rate == 1 ? 0 : 1)}×',
                style: VoiceText.inter(
                  11.5,
                  weight: FontWeight.w600,
                  color: VoiceColors.ink2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _groupLabel(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final value = DateTime(date.year, date.month, date.day);
  final difference = today.difference(value).inDays;
  if (difference == 0) return 'TODAY';
  if (difference == 1) return 'YESTERDAY';
  if (difference < 6) return _weekdays[date.weekday - 1].toUpperCase();
  return '${_months[date.month - 1].toUpperCase()} ${date.day}';
}

String _shortTime(DateTime date) {
  final difference = DateTime.now().difference(date);
  if (difference.inHours < 24 && DateTime.now().day == date.day) {
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
  if (difference.inHours < 48) {
    return _weekdays[date.weekday - 1].substring(0, 3);
  }
  return '${_months[date.month - 1]} ${date.day}';
}

String _metaLine(VoiceNote note) {
  final now = DateTime.now();
  final isToday =
      now.year == note.date.year &&
      now.month == note.date.month &&
      now.day == note.date.day;
  final day = isToday
      ? 'TODAY'
      : '${_months[note.date.month - 1].toUpperCase()} ${note.date.day}';
  final time =
      '${note.date.hour}:${note.date.minute.toString().padLeft(2, '0')}';
  return 'VOICE NOTE · $day $time · ${note.durationLabel} · ${note.wordCount} WORDS';
}

String _progressTime(Duration duration, double progress) {
  final seconds = (duration.inSeconds * progress).round();
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

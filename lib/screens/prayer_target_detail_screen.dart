import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../theme/app_theme.dart';
import '../models/prayer_target.dart';
import '../models/prayer_session.dart';
import '../providers/prayer_provider.dart';

class PrayerTargetDetailScreen extends StatefulWidget {
  final PrayerTarget target;
  final bool startLogging;

  const PrayerTargetDetailScreen({
    super.key,
    required this.target,
    this.startLogging = false,
  });

  @override
  State<PrayerTargetDetailScreen> createState() =>
      _PrayerTargetDetailScreenState();
}

class _PrayerTargetDetailScreenState extends State<PrayerTargetDetailScreen> {
  late PrayerTargetItem _item;
  List<PrayerSession> _sessions = [];
  bool _loading = true;
  bool _groupMembersExpanded = false;
  List<ContactInfo> _groupMembers = [];

  // Timer state
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _timerRunning = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    if (widget.startLogging) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startTimer());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final p = context.read<PrayerProvider>();
    await p.loadTargets();
    _item = p.items.firstWhere(
      (i) => i.target.id == widget.target.id,
      orElse: () => PrayerTargetItem(
        target: widget.target,
        displayName: 'Loading...',
        totalMinutes: 0,
      ),
    );
    _sessions = await p.getSessionsForTarget(widget.target.id);

    if (_item.target.type == 'group' && _item.target.linkedGroupId != null) {
      _groupMembers = await p.getGroupMembers(_item.target.linkedGroupId!);
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _startTimer() {
    if (_timerRunning) return;
    setState(() {
      _timerRunning = true;
      _elapsedSeconds = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSeconds++);
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() => _timerRunning = false);
  }

  void _stopTimer() {
    _timer?.cancel();
    final elapsed = _elapsedSeconds;
    setState(() {
      _timerRunning = false;
      _elapsedSeconds = 0;
    });
    _showTimerCompleteDialog(elapsed);
  }

  void _showTimerCompleteDialog(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Log Prayer Time',
          style: GoogleFonts.fraunces(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              minutes > 0
                  ? '${minutes}m ${seconds}s'
                  : '${seconds}s',
              style: GoogleFonts.fraunces(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesCtrl,
              decoration: InputDecoration(
                hintText: 'Add notes (optional)',
                hintStyle: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppTheme.textSecondary.withValues(alpha: 0.6),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.divider),
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
              ),
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppTheme.textPrimary,
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Discard',
                style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _logSession(
                minutes > 0 ? minutes : 1,
                notes: notesCtrl.text.trim().isEmpty
                    ? null
                    : notesCtrl.text.trim(),
              );
            },
            child: Text('Save',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _showManualLogDialog() {
    final hoursCtrl = TextEditingController();
    final minutesCtrl = TextEditingController(text: '5');
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Log Prayer Time',
          style: GoogleFonts.fraunces(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: hoursCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Hours',
                      labelStyle: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.divider),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                    ),
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: minutesCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Minutes',
                      labelStyle: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.divider),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                    ),
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              decoration: InputDecoration(
                hintText: 'Add notes (optional)',
                hintStyle: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppTheme.textSecondary.withValues(alpha: 0.6),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.divider),
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
              ),
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppTheme.textPrimary,
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              final hrs = int.tryParse(hoursCtrl.text) ?? 0;
              final mins = int.tryParse(minutesCtrl.text) ?? 0;
              final total = hrs * 60 + mins;
              if (total < 1) return;
              Navigator.pop(ctx);
              _logSession(total,
                  notes: notesCtrl.text.trim().isEmpty
                      ? null
                      : notesCtrl.text.trim());
            },
            child: Text('Save',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _logSession(int minutes, {String? notes}) async {
    final p = context.read<PrayerProvider>();
    await p.logSession(widget.target.id, minutes, notes: notes);
    if (!mounted) return;
    _refresh();
  }

  String _formatMinutes(int total) {
    if (total < 60) return '${total}m';
    final hours = total ~/ 60;
    final mins = total % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }

  String _formatTimer(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String _formatSessionDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays > 6) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    }
    return timeago.format(dt);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Prayer Target')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(_item.displayName)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _StatsHeader(
            displayName: _item.displayName,
            totalMinutes: _item.totalMinutes,
            lastPrayedDate: _item.lastPrayedDate,
            formatMinutes: _formatMinutes,
          ),
          const SizedBox(height: 8),
          if (_timerRunning || _elapsedSeconds > 0)
            _TimerSection(
              timerText: _formatTimer(_elapsedSeconds),
              running: _timerRunning,
              onPause: _pauseTimer,
              onStop: _stopTimer,
            )
          else
            _LogActions(
              onManualLog: _showManualLogDialog,
              onStartTimer: _startTimer,
            ),
          const SizedBox(height: 8),
          if (_item.target.type == 'group' && _groupMembers.isNotEmpty)
            _GroupMembersSection(
              members: _groupMembers,
              expanded: _groupMembersExpanded,
              onToggle: () =>
                  setState(() => _groupMembersExpanded = !_groupMembersExpanded),
            ),
          const SizedBox(height: 8),
          _SessionHistory(
            sessions: _sessions,
            formatMinutes: _formatMinutes,
            formatDate: _formatSessionDate,
          ),
        ],
      ),
    );
  }
}

class _StatsHeader extends StatelessWidget {
  final String displayName;
  final int totalMinutes;
  final String? lastPrayedDate;
  final String Function(int) formatMinutes;

  const _StatsHeader({
    required this.displayName,
    required this.totalMinutes,
    this.lastPrayedDate,
    required this.formatMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        children: [
          Material(
            color: AppTheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
              child: Column(
                children: [
                  Text(
                    'Total Time Prayed',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatMinutes(totalMinutes),
                    style: GoogleFonts.fraunces(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  if (lastPrayedDate != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Last prayed ${timeago.format(DateTime.parse(lastPrayedDate!))}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimerSection extends StatelessWidget {
  final String timerText;
  final bool running;
  final VoidCallback onPause;
  final VoidCallback onStop;

  const _TimerSection({
    required this.timerText,
    required this.running,
    required this.onPause,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        color: AppTheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                timerText,
                style: GoogleFonts.fraunces(
                  fontSize: 42,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          running ? AppTheme.accent : AppTheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                    icon: Icon(running ? Icons.pause : Icons.play_arrow,
                        size: 18),
                    label: Text(running ? 'Pause' : 'Resume',
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600)),
                    onPressed: running ? onPause : onPause,
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.error,
                      side: BorderSide(color: AppTheme.error.withValues(alpha: 0.3)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                    icon: const Icon(Icons.stop, size: 18),
                    label: Text('Stop',
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600)),
                    onPressed: onStop,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogActions extends StatelessWidget {
  final VoidCallback onManualLog;
  final VoidCallback onStartTimer;

  const _LogActions({
    required this.onManualLog,
    required this.onStartTimer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: BorderSide(
                    color: AppTheme.primaryLight.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text('Log Time',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
              onPressed: onManualLog,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.timer_outlined, size: 18),
              label: Text('Start Timer',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              onPressed: onStartTimer,
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupMembersSection extends StatelessWidget {
  final List<ContactInfo> members;
  final bool expanded;
  final VoidCallback onToggle;

  const _GroupMembersSection({
    required this.members,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        elevation: 0.3,
        shadowColor: Colors.black.withValues(alpha: 0.04),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.group, size: 18, color: AppTheme.accent),
                    const SizedBox(width: 8),
                    Text(
                      'Group Members (${members.length})',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: AppTheme.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            if (expanded)
              ...members.map((m) => Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                    child: Row(
                      children: [
                        const SizedBox(width: 26),
                        Icon(Icons.person, size: 16,
                            color: AppTheme.textSecondary),
                        const SizedBox(width: 8),
                        Text(
                          m.fullName,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

class _SessionHistory extends StatelessWidget {
  final List<PrayerSession> sessions;
  final String Function(int) formatMinutes;
  final String Function(String) formatDate;

  const _SessionHistory({
    required this.sessions,
    required this.formatMinutes,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Text(
              'Session History',
              style: GoogleFonts.fraunces(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          if (sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No sessions logged yet',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            )
          else
            ...sessions.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    elevation: 0.3,
                    shadowColor: Colors.black.withValues(alpha: 0.04),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.self_improvement,
                                size: 18, color: AppTheme.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  formatMinutes(s.durationMinutes),
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                if (s.notes != null &&
                                    s.notes!.isNotEmpty)
                                  Text(
                                    s.notes!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            formatDate(s.date),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

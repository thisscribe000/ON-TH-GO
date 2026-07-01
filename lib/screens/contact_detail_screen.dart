import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../theme/app_theme.dart';
import '../models/contact.dart';
import '../models/note_entry.dart';
import '../models/follow_up.dart';
import '../providers/contact_provider.dart';
import '../providers/followup_provider.dart';
import '../providers/prayer_provider.dart';
import '../data/db_helper.dart';
import 'contact_form_screen.dart';
import 'prayer_target_detail_screen.dart';

class ContactDetailScreen extends StatefulWidget {
  final Contact contact;

  const ContactDetailScreen({super.key, required this.contact});

  @override
  State<ContactDetailScreen> createState() => _ContactDetailScreenState();
}

class _ContactDetailScreenState extends State<ContactDetailScreen> {
  final _db = DBHelper.instance;
  final _noteController = TextEditingController();

  List<NoteEntry> _notes = [];
  FollowUp? _pendingFollowUp;
  bool _loading = true;
  bool _testimonyExpanded = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final data = await _db.getContactWithNotes(widget.contact.id);
    final followUp =
        await _db.getPendingFollowUpForContact(widget.contact.id);
    if (!mounted) return;
    setState(() {
      _notes = data?['notes'] as List<NoteEntry>? ?? [];
      _pendingFollowUp = followUp;
      _loading = false;
    });
  }

  Future<void> _addNote() async {
    final text = _noteController.text.trim();
    if (text.isEmpty) return;
    _noteController.clear();
    final provider = context.read<ContactProvider>();
    final note = await provider.addNote(widget.contact.id, text);
    if (!mounted) return;
    setState(() {
      _notes.insert(0, note);
    });
  }

  Future<void> _setNextCall() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: AppTheme.primary,
              ),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: AppTheme.primary,
              ),
        ),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;

    final dueDate = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    final messenger = ScaffoldMessenger.of(context);
    final followUpProvider = context.read<FollowUpProvider>();
    await followUpProvider.createFollowUp(
      widget.contact.id,
      widget.contact.fullName,
      dueDate,
    );

    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Follow-up scheduled')),
    );
    _refresh();
  }

  Future<void> _showFollowUpSheet() async {
    final followUp = _pendingFollowUp;
    if (followUp == null) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Follow-Up',
              style: GoogleFonts.fraunces(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Scheduled for ${_formatDateTime(followUp.dueDate)}',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primary,
                  side: BorderSide(color: AppTheme.primaryLight.withValues(alpha: 0.4)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.check_circle_outline, size: 20),
                label: const Text('Mark as Done'),
                onPressed: () {
                  Navigator.pop(ctx);
                  _markFollowUpDone();
                },
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.accent,
                  side: BorderSide(color: AppTheme.accent.withValues(alpha: 0.3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.calendar_today, size: 20),
                label: const Text('Reschedule'),
                onPressed: () {
                  Navigator.pop(ctx);
                  _rescheduleFollowUp();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markFollowUpDone() async {
    final followUp = _pendingFollowUp;
    if (followUp == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<FollowUpProvider>();
    await provider.markDone(followUp.id);
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Follow-up marked as done')),
    );
    _refresh();
  }

  Future<void> _rescheduleFollowUp() async {
    final followUp = _pendingFollowUp;
    if (followUp == null) return;

    final date = await showDatePicker(
      context: context,
      initialDate:
          DateTime.tryParse(followUp.dueDate) ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: AppTheme.primary,
              ),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: AppTheme.primary,
              ),
        ),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;

    final dueDate = DateTime(
      date.year, date.month, date.day, time.hour, time.minute,
    );

    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<FollowUpProvider>();
    await provider.reschedule(
      followUp.id,
      widget.contact.fullName,
      dueDate,
    );
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Follow-up rescheduled')),
    );
    _refresh();
  }

  Future<void> _deleteContact() async {
    final navigator = Navigator.of(context);
    final provider = context.read<ContactProvider>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Delete Contact',
          style: GoogleFonts.fraunces(
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        content: Text(
          'Are you sure you want to delete ${widget.contact.fullName}? This action cannot be undone.',
          style: GoogleFonts.inter(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: GoogleFonts.inter(
                color: AppTheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await provider.deleteContact(widget.contact.id);
    if (!mounted) return;
    navigator.pop();
  }

  Future<void> _callPhone() async {
    final phone = widget.contact.phone;
    if (phone == null || phone.isEmpty) return;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  String _formatDateTime(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  String _formatRelativeTime(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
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

  Contact _refreshed() {
    final provider = context.read<ContactProvider>();
    return provider.allContacts.firstWhere(
      (c) => c.id == widget.contact.id,
      orElse: () => widget.contact,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _refreshed();

    return Scaffold(
      appBar: AppBar(
        title: Text(c.fullName),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  if (_pendingFollowUp != null)
                    _FollowUpBanner(
                      followUp: _pendingFollowUp!,
                      onTap: _showFollowUpSheet,
                      formatDate: _formatDateTime,
                    ),
                  _HeaderSection(
                    contact: c,
                    onCallTap: c.phone != null && c.phone!.isNotEmpty
                        ? _callPhone
                        : null,
                  ),
                  const SizedBox(height: 8),
                  _QuickActions(
                    onEdit: () => _openEditForm(context),
                    onSetNextCall: _setNextCall,
                    onLogPrayer: () async {
                      final p = context.read<PrayerProvider>();
                      final target = await p.getOrCreateTargetForContact(
                          widget.contact.id);
                      if (!mounted) return;
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PrayerTargetDetailScreen(
                              target: target, startLogging: true),
                        ),
                      );
                      _refresh();
                    },
                    onDelete: _deleteContact,
                  ),
                  const SizedBox(height: 8),
                  if (c.testimony != null && c.testimony!.isNotEmpty)
                    _TestimonySection(
                      testimony: c.testimony!,
                      expanded: _testimonyExpanded,
                      onToggle: () =>
                          setState(() => _testimonyExpanded = !_testimonyExpanded),
                    ),
                  _NotesSection(
                    notes: _notes,
                    controller: _noteController,
                    onSend: _addNote,
                    formatRelativeTime: _formatRelativeTime,
                  ),
                ],
              ),
            ),
    );
  }

  void _openEditForm(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final result = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => ContactFormScreen(contact: _refreshed()),
      ),
    );
    if (result == true && mounted) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Contact updated')),
        );
      setState(() {});
    }
  }
}

class _FollowUpBanner extends StatelessWidget {
  final FollowUp followUp;
  final VoidCallback onTap;
  final String Function(String) formatDate;

  const _FollowUpBanner({
    required this.followUp,
    required this.onTap,
    required this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        color: AppTheme.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.notifications_outlined,
                  size: 20,
                  color: AppTheme.accent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Next call: ${formatDate(followUp.dueDate)}',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderSection extends StatelessWidget {
  final Contact contact;
  final VoidCallback? onCallTap;

  const _HeaderSection({
    required this.contact,
    this.onCallTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            contact.fullName,
            style: GoogleFonts.fraunces(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          if (contact.phone != null && contact.phone!.isNotEmpty)
            GestureDetector(
              onTap: onCallTap,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.call_outlined,
                    size: 16,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    contact.phone!,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          if (contact.whereMet != null ||
              contact.dateMet != null) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (contact.whereMet != null && contact.whereMet!.isNotEmpty)
                  'Met at ${contact.whereMet}',
                if (contact.dateMet != null)
                  _formatDate(contact.dateMet!),
              ].join(' · '),
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _StatusChip(
                  label: contact.bornAgainStatus, type: 'bornAgain'),
              _StatusChip(
                  label: contact.filledWithSpirit, type: 'spirit'),
              _StatusChip(
                  label: contact.followUpStatus, type: 'followUp'),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final String type;

  const _StatusChip({required this.label, required this.type});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _colors();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }

  (Color, Color) _colors() {
    switch (type) {
      case 'bornAgain':
        switch (label) {
          case 'Yes':
            return (AppTheme.primary, AppTheme.primaryLight.withValues(alpha: 0.2));
          case 'No':
            return (AppTheme.error, AppTheme.error.withValues(alpha: 0.12));
          case 'Recommitted':
            return (AppTheme.accent, AppTheme.accent.withValues(alpha: 0.15));
          default:
            return (AppTheme.textSecondary, AppTheme.divider);
        }
      case 'spirit':
        switch (label) {
          case 'Yes':
            return (AppTheme.primary, AppTheme.primaryLight.withValues(alpha: 0.2));
          case 'No':
            return (AppTheme.error, AppTheme.error.withValues(alpha: 0.12));
          case 'Praying for it':
            return (const Color(0xFF7B6E4E), AppTheme.accent.withValues(alpha: 0.15));
          default:
            return (AppTheme.textSecondary, AppTheme.divider);
        }
      case 'followUp':
        switch (label) {
          case 'New':
            return (const Color(0xFF7B6E4E), AppTheme.accent.withValues(alpha: 0.15));
          case 'Contacted':
            return (AppTheme.primary, AppTheme.primaryLight.withValues(alpha: 0.2));
          case 'Following Up':
            return (const Color(0xFF5C7A8A), const Color(0xFF5C7A8A).withValues(alpha: 0.12));
          case 'Integrated':
            return (AppTheme.primary, AppTheme.primaryLight.withValues(alpha: 0.25));
          case 'Lost':
            return (AppTheme.error, AppTheme.error.withValues(alpha: 0.12));
          default:
            return (AppTheme.textSecondary, AppTheme.divider);
        }
      default:
        return (AppTheme.textSecondary, AppTheme.divider);
    }
  }
}

class _QuickActions extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onSetNextCall;
  final VoidCallback onLogPrayer;
  final VoidCallback onDelete;

  const _QuickActions({
    required this.onEdit,
    required this.onSetNextCall,
    required this.onLogPrayer,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ActionButton(
            icon: Icons.edit_outlined,
            label: 'Edit',
            onTap: onEdit,
          ),
          _ActionButton(
            icon: Icons.schedule_outlined,
            label: 'Set Next Call',
            onTap: onSetNextCall,
          ),
          _ActionButton(
            icon: Icons.self_improvement_outlined,
            label: 'Log Prayer',
            onTap: onLogPrayer,
          ),
          _ActionButton(
            icon: Icons.delete_outline,
            label: 'Delete',
            onTap: onDelete,
            color: AppTheme.error,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppTheme.primary;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: fg),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TestimonySection extends StatelessWidget {
  final String testimony;
  final bool expanded;
  final VoidCallback onToggle;

  const _TestimonySection({
    required this.testimony,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Testimony',
              style: GoogleFonts.fraunces(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            elevation: 0.5,
            shadowColor: Colors.black.withValues(alpha: 0.06),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: testimony.length > 150 ? onToggle : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expanded
                          ? testimony
                          : testimony.length > 150
                              ? '${testimony.substring(0, 150)}...'
                              : testimony,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        height: 1.5,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (testimony.length > 150)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          expanded ? 'Show less' : 'Read more',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotesSection extends StatefulWidget {
  final List<NoteEntry> notes;
  final TextEditingController controller;
  final VoidCallback onSend;
  final String Function(String) formatRelativeTime;

  const _NotesSection({
    required this.notes,
    required this.controller,
    required this.onSend,
    required this.formatRelativeTime,
  });

  @override
  State<_NotesSection> createState() => _NotesSectionState();
}

class _NotesSectionState extends State<_NotesSection> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Notes & Follow-Up History',
              style: GoogleFonts.fraunces(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            elevation: 0.5,
            shadowColor: Colors.black.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      decoration: InputDecoration(
                        hintText: 'Add a note...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppTheme.textSecondary.withValues(alpha: 0.6),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppTheme.textPrimary,
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 3,
                      minLines: 1,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.send_rounded,
                      color: AppTheme.primary,
                    ),
                    onPressed: widget.onSend,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.notes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No notes yet — add your first update above',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            )
          else
            ...widget.notes.map((note) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _NoteTile(
                    note: note,
                    relativeTime: widget.formatRelativeTime(note.createdAt),
                  ),
                )),
        ],
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  final NoteEntry note;
  final String relativeTime;

  const _NoteTile({
    required this.note,
    required this.relativeTime,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(12),
      elevation: 0.3,
      shadowColor: Colors.black.withValues(alpha: 0.04),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              note.text,
              style: GoogleFonts.inter(
                fontSize: 14,
                height: 1.4,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              relativeTime,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

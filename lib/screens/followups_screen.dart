import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/contact_provider.dart';
import '../providers/followup_provider.dart';
import '../widgets/footprint_mark.dart';
import 'contact_detail_screen.dart';

class FollowupsScreen extends StatefulWidget {
  const FollowupsScreen({super.key});

  @override
  State<FollowupsScreen> createState() => _FollowupsScreenState();
}

class _FollowupsScreenState extends State<FollowupsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openDetail(BuildContext context, String contactId) {
    final provider = context.read<ContactProvider>();
    final contact = provider.allContacts
        .where((c) => c.id == contactId)
        .firstOrNull;
    if (contact == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContactDetailScreen(contact: contact),
      ),
    );
  }

  Future<void> _markDone(FollowUpItem item) async {
    final provider = context.read<FollowUpProvider>();
    await provider.markDone(item.followUp.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.contactName} marked as done'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _reschedule(FollowUpItem item) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(item.followUp.dueDate) ??
          DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme
              .copyWith(primary: AppTheme.primary),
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
          colorScheme: Theme.of(ctx).colorScheme
              .copyWith(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;

    final dueDate = DateTime(
      date.year, date.month, date.day, time.hour, time.minute,
    );

    final provider = context.read<FollowUpProvider>();
    await provider.reschedule(
      item.followUp.id,
      item.contactName,
      dueDate,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Follow-up rescheduled')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Follow-Ups'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.accent,
          labelStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Completed'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _UpcomingTab(
            onMarkDone: _markDone,
            onReschedule: _reschedule,
            onTapContact: (id) => _openDetail(context, id),
          ),
          _CompletedTab(onTapContact: (id) => _openDetail(context, id)),
        ],
      ),
    );
  }
}

class _UpcomingTab extends StatelessWidget {
  final Future<void> Function(FollowUpItem) onMarkDone;
  final Future<void> Function(FollowUpItem) onReschedule;
  final void Function(String) onTapContact;

  const _UpcomingTab({
    required this.onMarkDone,
    required this.onReschedule,
    required this.onTapContact,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FollowUpProvider>();
    final items = provider.pendingItems;
    if (items.isEmpty) {
      return _emptyState(
        "You're all caught up — no follow-ups due",
      );
    }

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekEnd = todayStart.add(const Duration(days: 7));

    final overdue = <FollowUpItem>[];
    final today = <FollowUpItem>[];
    final thisWeek = <FollowUpItem>[];
    final later = <FollowUpItem>[];

    for (final item in items) {
      final dt = DateTime.tryParse(item.followUp.dueDate);
      if (dt == null) {
        later.add(item);
        continue;
      }
      final dayStart = DateTime(dt.year, dt.month, dt.day);
      if (dayStart.isBefore(todayStart)) {
        overdue.add(item);
      } else if (dayStart.isAtSameMomentAs(todayStart)) {
        today.add(item);
      } else if (dayStart.isBefore(weekEnd) || dayStart.isAtSameMomentAs(weekEnd)) {
        thisWeek.add(item);
      } else {
        later.add(item);
      }
    }

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        if (overdue.isNotEmpty) ...[
          _SectionHeader('Overdue', AppTheme.error),
          ...overdue.map((item) => _FollowUpCard(
                item: item,
                overdue: true,
                onMarkDone: () => onMarkDone(item),
                onReschedule: () => onReschedule(item),
                onTap: () => onTapContact(item.followUp.contactId),
              )),
        ],
        if (today.isNotEmpty) ...[
          _SectionHeader('Today', AppTheme.primary),
          ...today.map((item) => _FollowUpCard(
                item: item,
                overdue: false,
                onMarkDone: () => onMarkDone(item),
                onReschedule: () => onReschedule(item),
                onTap: () => onTapContact(item.followUp.contactId),
              )),
        ],
        if (thisWeek.isNotEmpty) ...[
          _SectionHeader('This Week', AppTheme.primary),
          ...thisWeek.map((item) => _FollowUpCard(
                item: item,
                overdue: false,
                onMarkDone: () => onMarkDone(item),
                onReschedule: () => onReschedule(item),
                onTap: () => onTapContact(item.followUp.contactId),
              )),
        ],
        if (later.isNotEmpty) ...[
          _SectionHeader('Later', AppTheme.textSecondary),
          ...later.map((item) => _FollowUpCard(
                item: item,
                overdue: false,
                onMarkDone: () => onMarkDone(item),
                onReschedule: () => onReschedule(item),
                onTap: () => onTapContact(item.followUp.contactId),
              )),
        ],
      ],
    );
  }

  Widget _emptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FootprintMark(size: 56, opacity: 0.35),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 15,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletedTab extends StatelessWidget {
  final void Function(String) onTapContact;

  const _CompletedTab({required this.onTapContact});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FollowUpProvider>();
    final items = provider.completedItems;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FootprintMark(size: 56, opacity: 0.35),
              const SizedBox(height: 16),
              Text(
                'No completed follow-ups yet',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: items.map((item) {
        final dt = DateTime.tryParse(item.followUp.dueDate);
        final dateStr = dt != null
            ? '${dt.day}/${dt.month}/${dt.year}'
            : item.followUp.dueDate;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Material(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          elevation: 0.3,
          shadowColor: Colors.black.withValues(alpha: 0.04),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onTapContact(item.followUp.contactId),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.check_circle,
                      size: 20, color: AppTheme.primary.withValues(alpha: 0.5)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.contactName,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textPrimary
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateStr,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.textSecondary
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      }).toList(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final Color color;

  const _SectionHeader(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(
        label,
        style: GoogleFonts.fraunces(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _FollowUpCard extends StatelessWidget {
  final FollowUpItem item;
  final bool overdue;
  final VoidCallback onMarkDone;
  final VoidCallback onReschedule;
  final VoidCallback onTap;

  const _FollowUpCard({
    required this.item,
    required this.overdue,
    required this.onMarkDone,
    required this.onReschedule,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dt = DateTime.tryParse(item.followUp.dueDate);
    final dateStr = dt != null ? _formatDateLabel(dt) : item.followUp.dueDate;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: overdue
            ? AppTheme.error.withValues(alpha: 0.06)
            : AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        elevation: 0.4,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.contactName,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: overdue
                              ? AppTheme.error
                              : AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_outlined,
                            size: 14,
                            color: overdue
                                ? AppTheme.error
                                : AppTheme.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            dateStr,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: overdue
                                  ? AppTheme.error
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      if (item.followUp.note != null &&
                          item.followUp.note!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.followUp.note!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.textSecondary
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      icon: Icon(Icons.check_circle_outline,
                          size: 22,
                          color: AppTheme.primary),
                      onPressed: onMarkDone,
                      tooltip: 'Mark done',
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      icon: Icon(Icons.calendar_month_outlined,
                          size: 22,
                          color: AppTheme.accent),
                      onPressed: onReschedule,
                      tooltip: 'Reschedule',
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateDay = DateTime(dt.year, dt.month, dt.day);

    if (dateDay.isAtSameMomentAs(today)) {
      return 'Today, ${_formatTime(dt)}';
    }
    if (dateDay
        .isAtSameMomentAs(today.add(const Duration(days: 1)))) {
      return 'Tomorrow, ${_formatTime(dt)}';
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}, ${_formatTime(dt)}';
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour:$min $ampm';
  }
}

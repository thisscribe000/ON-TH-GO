import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../theme/app_theme.dart';
import '../main.dart';
import '../providers/contact_provider.dart';
import '../providers/followup_provider.dart';
import '../providers/prayer_provider.dart';
import '../data/db_helper.dart';
import '../models/note_entry.dart';
import '../widgets/footprint_mark.dart';
import 'contact_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<_NoteWithContact> _recentNotes = [];
  bool _notesLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecentNotes();
  }

  Future<void> _loadRecentNotes() async {
    try {
      final rows = await DBHelper.instance.getRecentNotes(5);
      if (!mounted) return;
      setState(() {
        _recentNotes = rows.map((r) => _NoteWithContact(
          note: NoteEntry.fromMap(r),
          contactName: r['contactName'] as String? ?? 'Unknown',
        )).toList();
        _notesLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _notesLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const FootprintMark(size: 22, opacity: 1.0, color: AppTheme.primary),
            const SizedBox(width: 8),
            Text(_greeting()),
          ],
        ),
      ),
      body: Consumer3<ContactProvider, FollowUpProvider, PrayerProvider>(
        builder: (ctx, contacts, followUps, prayer, _) {
          final now = DateTime.now();
          final todayStr = now.toIso8601String().substring(0, 10);

          final dueToday = followUps.pendingItems.where((i) {
            final d = i.followUp.dueDate.substring(0, 10);
            return d == todayStr;
          }).toList();

          final overdue = followUps.pendingItems.where((i) {
            final d = i.followUp.dueDate.substring(0, 10);
            return d.compareTo(todayStr) < 0;
          }).toList();

          final newThisMonth = contacts.allContacts.where((c) {
            try {
              final created = DateTime.parse(c.createdAt);
              return created.month == now.month && created.year == now.year;
            } catch (_) {
              return false;
            }
          }).length;

          return RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                contacts.loadContacts(),
                followUps.loadFollowUps(),
                prayer.loadTargets(),
                _loadRecentNotes(),
              ]);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _StatsGrid(
                  totalContacts: contacts.allContacts.length,
                  dueToday: dueToday.length,
                  prayerMinutes: prayer.thisWeekMinutes,
                  newThisMonth: newThisMonth,
                ),
                const SizedBox(height: 20),
                _NeedsAttentionSection(
                  overdue: overdue,
                  dueToday: dueToday,
                ),
                const SizedBox(height: 20),
                _RecentActivitySection(
                  notes: _recentNotes,
                  loading: _notesLoading,
                ),
                const SizedBox(height: 20),
                _QuickActions(onAction: _handleQuickAction),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _handleQuickAction(String action) {
    switch (action) {
      case 'add_contact':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ContactFormScreen()),
        );
      case 'follow_ups':
        _switchTab(1);
      case 'prayer':
        _switchTab(3);
      case 'log_note':
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Go to a contact to log a note'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
    }
  }

  void _switchTab(int targetIndex) {
    appShellKey.currentState?.switchToTab(targetIndex);
  }
}

class _StatsGrid extends StatelessWidget {
  final int totalContacts;
  final int dueToday;
  final int prayerMinutes;
  final int newThisMonth;

  const _StatsGrid({
    required this.totalContacts,
    required this.dueToday,
    required this.prayerMinutes,
    required this.newThisMonth,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'At a Glance',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _StatCard(
              icon: Icons.people,
              label: 'Contacts',
              value: '$totalContacts',
              color: AppTheme.primary,
            )),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(
              icon: Icons.notifications_active,
              label: 'Due Today',
              value: '$dueToday',
              color: dueToday > 0 ? AppTheme.accent : AppTheme.primaryLight,
            )),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _StatCard(
              icon: Icons.favorite,
              label: 'Prayer (Week)',
              value: '${prayerMinutes}m',
              color: AppTheme.primary,
            )),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(
              icon: Icons.person_add,
              label: 'New (Month)',
              value: '$newThisMonth',
              color: AppTheme.primary,
            )),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Fraunces',
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _NeedsAttentionSection extends StatelessWidget {
  final List<FollowUpItem> overdue;
  final List<FollowUpItem> dueToday;

  const _NeedsAttentionSection({
    required this.overdue,
    required this.dueToday,
  });

  @override
  Widget build(BuildContext context) {
    final items = [...overdue, ...dueToday];
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Needs Attention',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${items.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...items.take(5).map((item) => _NeedsAttentionTile(item: item)),
        if (items.length > 5)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '+${items.length - 5} more',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

class _NeedsAttentionTile extends StatelessWidget {
  final FollowUpItem item;

  const _NeedsAttentionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final due = DateTime.parse(item.followUp.dueDate);
    final now = DateTime.now();
    final isOverdue = due.isBefore(now) &&
        !(due.year == now.year && due.month == now.month && due.day == now.day);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOverdue
                ? AppTheme.error.withValues(alpha: 0.2)
                : AppTheme.accent.withValues(alpha: 0.2),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              isOverdue ? Icons.warning_amber_rounded : Icons.schedule,
              size: 18,
              color: isOverdue ? AppTheme.error : AppTheme.accent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.contactName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isOverdue ? 'Overdue' : 'Due today',
                    style: TextStyle(
                      fontSize: 12,
                      color: isOverdue ? AppTheme.error : AppTheme.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivitySection extends StatelessWidget {
  final List<_NoteWithContact> notes;
  final bool loading;

  const _RecentActivitySection({
    required this.notes,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox(
        height: 80,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          notes.isEmpty ? 'Recent Activity' : 'Recent Activity',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (notes.isEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                const FootprintMark(size: 32, opacity: 0.35),
                const SizedBox(height: 6),
                const Text(
                  'No notes yet. Add a note when visiting a contact.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          )
        else
          ...notes.map((n) => _RecentNoteTile(note: n)),
      ],
    );
  }
}

class _RecentNoteTile extends StatelessWidget {
  final _NoteWithContact note;

  const _RecentNoteTile({required this.note});

  @override
  Widget build(BuildContext context) {
    DateTime? created;
    try {
      created = DateTime.parse(note.note.createdAt);
    } catch (_) {}

    final preview = note.note.text.length > 80
        ? '${note.note.text.substring(0, 80)}...'
        : note.note.text;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.person, size: 16, color: AppTheme.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        note.contactName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      if (created != null)
                        Text(
                          timeago.format(created),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    preview,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final ValueChanged<String> onAction;

  const _QuickActions({required this.onAction});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _ActionButton(
              icon: Icons.person_add,
              label: 'Add Contact',
              onTap: () => onAction('add_contact'),
            )),
            const SizedBox(width: 10),
            Expanded(child: _ActionButton(
              icon: Icons.calendar_today,
              label: 'Follow-Ups',
              onTap: () => onAction('follow_ups'),
            )),
            const SizedBox(width: 10),
            Expanded(child: _ActionButton(
              icon: Icons.favorite,
              label: 'Prayer',
              onTap: () => onAction('prayer'),
            )),
            Expanded(child: _ActionButton(
              icon: Icons.note_add,
              label: 'Log Note',
              onTap: () => onAction('log_note'),
            )),
          ],
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primary, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteWithContact {
  final NoteEntry note;
  final String contactName;
  _NoteWithContact({required this.note, required this.contactName});
}

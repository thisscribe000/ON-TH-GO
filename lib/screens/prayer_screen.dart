import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../theme/app_theme.dart';
import '../models/group.dart';
import '../providers/contact_provider.dart';
import '../providers/prayer_provider.dart';
import '../data/db_helper.dart';
import '../widgets/footprint_mark.dart';
import 'prayer_target_detail_screen.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PrayerProvider>().loadTargets();
    });
  }

  void _showNewTargetSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'New Prayer Target',
              style: GoogleFonts.fraunces(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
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
                icon: const Icon(Icons.person_outline, size: 20),
                label: Text('For a Contact',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
                onPressed: () {
                  Navigator.pop(ctx);
                  _pickContact();
                },
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.accent,
                  side:
                      BorderSide(color: AppTheme.accent.withValues(alpha: 0.3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.group_outlined, size: 20),
                label: Text('For a Group',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
                onPressed: () {
                  Navigator.pop(ctx);
                  _pickGroup();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickContact() {
    final contacts = context.read<ContactProvider>().allContacts;
    if (contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add some contacts first')),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final searchCtrl = TextEditingController();
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final query = searchCtrl.text.toLowerCase();
            final filtered = query.isEmpty
                ? contacts
                : contacts
                    .where((c) => c.fullName.toLowerCase().contains(query))
                    .toList();
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search contacts...',
                      hintStyle: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppTheme.textSecondary.withValues(alpha: 0.6),
                      ),
                      prefixIcon: Icon(Icons.search,
                          size: 20, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppTheme.divider),
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppTheme.textPrimary,
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: math.min(contacts.length * 52.0 + 8, 280),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (c, i) =>
                          const Divider(height: 1),
                      itemBuilder: (cx, i) {
                        final c = filtered[i];
                        return ListTile(
                          dense: true,
                          title: Text(c.fullName,
                              style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: AppTheme.textPrimary)),
                          trailing: Icon(Icons.chevron_right,
                              size: 18, color: AppTheme.textSecondary),
                          onTap: () {
                            Navigator.pop(ctx);
                            _navigateToTargetForContact(c.id);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _navigateToTargetForContact(String contactId) async {
    final provider = context.read<PrayerProvider>();
    final target = await provider.getOrCreateTargetForContact(contactId);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PrayerTargetDetailScreen(target: target),
      ),
    );
    if (mounted) provider.loadTargets();
  }

  Future<void> _navigateToTargetForGroup(String groupId) async {
    final provider = context.read<PrayerProvider>();
    final target = await provider.getOrCreateTargetForGroup(groupId);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PrayerTargetDetailScreen(target: target),
      ),
    );
    if (mounted) provider.loadTargets();
  }

  void _pickGroup() async {
    final existingGroups = await DBHelper.instance.queryAll('groups');
    final allGroups = existingGroups.map((m) => Group.fromMap(m)).toList();

    final result = await showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final nameCtrl = TextEditingController();
        final selectedMembers = <String>{};
        final contacts = context.read<ContactProvider>().allContacts;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24,
                  MediaQuery.of(ctx).viewInsets.bottom + 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    alignment: Alignment.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Select or Create Group',
                    style: GoogleFonts.fraunces(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (allGroups.isNotEmpty) ...[
                    SizedBox(
                      height: math.min(allGroups.length * 48.0 + 8, 200),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: allGroups.length + 1,
                        separatorBuilder: (c, i) =>
                            const Divider(height: 1),
                        itemBuilder: (cx, i) {
                          if (i < allGroups.length) {
                            final g = allGroups[i];
                            return ListTile(
                              dense: true,
                              title: Text(g.name,
                                  style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: AppTheme.textPrimary)),
                              trailing: Icon(Icons.chevron_right,
                                  size: 18,
                                  color: AppTheme.textSecondary),
                              onTap: () => Navigator.pop(ctx, g.id),
                            );
                          }
                          return ListTile(
                            dense: true,
                            leading: Icon(Icons.add,
                                size: 20, color: AppTheme.primary),
                            title: Text('Create New Group',
                                style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: AppTheme.primary)),
                            onTap: () => setSheetState(() {}),
                          );
                        },
                      ),
                    ),
                    const Divider(height: 2),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      hintText: 'Group name',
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
                        fontSize: 14, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Optional: add members',
                    style: GoogleFonts.inter(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: math.min(contacts.length * 40.0 + 8, 200),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: contacts.length,
                      separatorBuilder: (c, i) =>
                          const Divider(height: 1),
                      itemBuilder: (cx, i) {
                        final c = contacts[i];
                        final selected = selectedMembers.contains(c.id);
                        return CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          title: Text(c.fullName,
                              style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: AppTheme.textPrimary)),
                          value: selected,
                          onChanged: (v) {
                            setSheetState(() {
                              if (v == true) {
                                selectedMembers.add(c.id);
                              } else {
                                selectedMembers.remove(c.id);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        Navigator.pop(ctx, {
                          'name': name,
                          'members': selectedMembers.toList(),
                        });
                      },
                      child: Text('Create Group',
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (result == null) return;

    if (result is String) {
      await _navigateToTargetForGroup(result);
    } else if (result is Map) {
      final provider = context.read<PrayerProvider>();
      final name = result['name'] as String;
      final members = result['members'] as List<String>;
      final group = await provider.createGroupWithMembers(name, members);
      if (!mounted) return;
      await _navigateToTargetForGroup(group.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PrayerProvider>();
    final items = provider.items;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer'),
      ),
      body: items.isEmpty && provider.allTimeMinutes == 0
          ? _emptyState()
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                _SummaryCard(
                  thisWeekMinutes: provider.thisWeekMinutes,
                  allTimeMinutes: provider.allTimeMinutes,
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.add, size: 20),
                    label: Text('New Prayer Target',
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600)),
                    onPressed: _showNewTargetSheet,
                  ),
                ),
                const SizedBox(height: 4),
                ...items.map((item) => _PrayerTargetCard(
                      item: item,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PrayerTargetDetailScreen(
                                target: item.target),
                          ),
                        );
                        if (mounted) provider.loadTargets();
                      },
                      onLogPrayer: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PrayerTargetDetailScreen(
                                target: item.target,
                                startLogging: true),
                          ),
                        );
                        if (mounted) provider.loadTargets();
                      },
                    )),
              ],
            ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FootprintMark(size: 64, opacity: 0.35),
            const SizedBox(height: 16),
            Text(
              'No prayer targets yet',
              style: GoogleFonts.fraunces(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start by adding someone to pray for',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
              icon: const Icon(Icons.add, size: 20),
              label: Text('Add Prayer Target',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              onPressed: _showNewTargetSheet,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int thisWeekMinutes;
  final int allTimeMinutes;

  const _SummaryCard({
    required this.thisWeekMinutes,
    required this.allTimeMinutes,
  });

  String _formatMinutes(int total) {
    if (total < 60) return '${total}m';
    final hours = total ~/ 60;
    final mins = total % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Material(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(Icons.self_improvement,
                  size: 28, color: AppTheme.primary),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This Week',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    _formatMinutes(thisWeekMinutes),
                    style: GoogleFonts.fraunces(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'All Time',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    _formatMinutes(allTimeMinutes),
                    style: GoogleFonts.fraunces(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary.withValues(alpha: 0.7),
                    ),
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

class _PrayerTargetCard extends StatelessWidget {
  final PrayerTargetItem item;
  final VoidCallback onTap;
  final VoidCallback onLogPrayer;

  const _PrayerTargetCard({
    required this.item,
    required this.onTap,
    required this.onLogPrayer,
  });

  String _formatMinutes(int total) {
    if (total < 60) return '${total}m';
    final hours = total ~/ 60;
    final mins = total % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }

  String _formatLastPrayed(String? iso) {
    if (iso == null) return 'Never prayed';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return 'Never prayed';
    return timeago.format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final isGroup = item.target.type == 'group';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: AppTheme.surface,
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
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isGroup
                        ? AppTheme.accent.withValues(alpha: 0.15)
                        : AppTheme.primaryLight.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isGroup ? Icons.group : Icons.person,
                    size: 20,
                    color: isGroup ? AppTheme.accent : AppTheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            item.displayName,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          if (isGroup) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('group',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.accent,
                                  )),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.timer_outlined,
                              size: 12, color: AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            _formatMinutes(item.totalMinutes),
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Icon(Icons.schedule_outlined,
                              size: 12, color: AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            _formatLastPrayed(item.lastPrayedDate),
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  height: 32,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor:
                          AppTheme.primaryLight.withValues(alpha: 0.15),
                      foregroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: onLogPrayer,
                    child: Text('Log',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

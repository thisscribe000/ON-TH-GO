import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../models/contact.dart';
import '../providers/contact_provider.dart';
import '../widgets/footprint_mark.dart';
import 'contact_detail_screen.dart';
import 'contact_form_screen.dart';
import 'export_screen.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  bool _showSearch = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'All';

  static const _statuses = ['All', 'New', 'Contacted', 'Following Up', 'Integrated', 'Lost'];

  List<Contact> _filteredContacts(List<Contact> all) {
    var result = all;
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      result = result
          .where((c) => c.fullName.toLowerCase().contains(query))
          .toList();
    }
    if (_statusFilter != 'All') {
      result = result.where((c) => c.followUpStatus == _statusFilter).toList();
    }
    return result;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ContactProvider>();
    final contacts = _filteredContacts(provider.allContacts);

    return Scaffold(
      appBar: AppBar(
        title: _showSearch
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search contacts...',
                  border: InputBorder.none,
                  isDense: true,
                ),
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: AppTheme.textPrimary,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              )
            : const Text('Contacts'),
        actions: [
          IconButton(
            icon: Icon(Icons.download_outlined),
            tooltip: 'Export',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const ExportScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterChips(
            statuses: _statuses,
            selected: _statusFilter,
            onSelected: (v) => setState(() => _statusFilter = v),
          ),
          Expanded(
            child: contacts.isEmpty
                ? _EmptyState(onAdd: () => _openForm(context))
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 80),
                    itemCount: contacts.length,
                    itemBuilder: (_, i) => _ContactCard(
                      contact: contacts[i],
                      onTap: () => _openDetail(context, contacts[i]),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openForm(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ContactFormScreen()),
    );
    if (result == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Contact saved')),
      );
    }
  }

  void _openDetail(BuildContext context, Contact contact) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContactDetailScreen(contact: contact),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  final List<String> statuses;
  final String selected;
  final ValueChanged<String> onSelected;

  const _FilterChips({
    required this.statuses,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: statuses.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final status = statuses[i];
          final isSelected = selected == status;
          return GestureDetector(
            onTap: () => onSelected(status),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryLight.withValues(alpha: 0.2)
                    : AppTheme.divider.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final Contact contact;
  final VoidCallback onTap;

  const _ContactCard({required this.contact, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        elevation: 0.5,
        shadowColor: Colors.black.withValues(alpha: 0.06),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        contact.fullName,
                        style: GoogleFonts.fraunces(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    if (contact.whereMet != null && contact.whereMet!.isNotEmpty)
                      Text(
                        contact.whereMet!,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (contact.phone != null && contact.phone!.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(Icons.call_outlined,
                          size: 13, color: AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        contact.phone!,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
                Row(
                  children: [
                    _StatusChip(
                      label: contact.bornAgainStatus,
                      getColors: _bornAgainColors,
                    ),
                    const SizedBox(width: 8),
                    _StatusChip(
                      label: contact.followUpStatus,
                      getColors: _followUpColors,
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
}

class _StatusChip extends StatelessWidget {
  final String label;
  final (Color, Color) Function(String) getColors;

  const _StatusChip({required this.label, required this.getColors});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = getColors(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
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
}

(Color, Color) _bornAgainColors(String status) {
  switch (status) {
    case 'Yes':
      return (AppTheme.primary, AppTheme.primaryLight.withValues(alpha: 0.2));
    case 'No':
      return (AppTheme.error, AppTheme.error.withValues(alpha: 0.12));
    case 'Recommitted':
      return (AppTheme.accent, AppTheme.accent.withValues(alpha: 0.15));
    default:
      return (AppTheme.textSecondary, AppTheme.divider);
  }
}

(Color, Color) _followUpColors(String status) {
  switch (status) {
    case 'New':
      return (const Color(0xFF7B6E4E), const Color(0xFFC9A24B).withValues(alpha: 0.15));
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
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FootprintMark(size: 64, opacity: 0.35),
            const SizedBox(height: 16),
            Text(
              'No contacts yet',
              style: GoogleFonts.fraunces(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start your first conversation and\ntrack your ministry contacts',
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
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Contact'),
            ),
          ],
        ),
      ),
    );
  }
}

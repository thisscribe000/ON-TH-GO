import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../theme/app_theme.dart';
import '../models/contact.dart';
import '../data/db_helper.dart';
import '../providers/contact_provider.dart';

class _FieldOption {
  final String key;
  final String label;
  final bool isWide;
  const _FieldOption(this.key, this.label, this.isWide);
}

const _fieldOptions = [
  _FieldOption('fullName', 'Full Name', false),
  _FieldOption('phone', 'Phone', false),
  _FieldOption('whereMet', 'Where Met', false),
  _FieldOption('dateMet', 'Date Met', false),
  _FieldOption('bornAgainStatus', 'Born Again Status', false),
  _FieldOption('filledWithSpirit', 'Filled With Spirit', false),
  _FieldOption('followUpStatus', 'Follow-Up Status', false),
  _FieldOption('testimony', 'Testimony', true),
  _FieldOption('nextFollowUpDate', 'Next Follow-Up Date', false),
  _FieldOption('createdAt', 'Date Added', false),
];

enum SelectionMode { all, byFollowUp, byBornAgain, individual }

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  SelectionMode _selectionMode = SelectionMode.all;
  final Set<String> _selectedStatusValues = {};
  final Set<String> _selectedContactIds = {};
  final Set<String> _selectedFields =
      _fieldOptions.map((f) => f.key).toSet();
  bool _includeNotes = false;
  bool _includePrayer = false;
  String _contactSearchQuery = '';
  bool _exporting = false;

  List<Contact> _getFilteredContacts(List<Contact> all) {
    switch (_selectionMode) {
      case SelectionMode.all:
        return all;
      case SelectionMode.byFollowUp:
        if (_selectedStatusValues.isEmpty) return [];
        return all.where((c) => _selectedStatusValues.contains(c.followUpStatus)).toList();
      case SelectionMode.byBornAgain:
        if (_selectedStatusValues.isEmpty) return [];
        return all.where((c) => _selectedStatusValues.contains(c.bornAgainStatus)).toList();
      case SelectionMode.individual:
        if (_contactSearchQuery.isEmpty) {
          return all.where((c) => _selectedContactIds.contains(c.id)).toList();
        }
        final q = _contactSearchQuery.toLowerCase();
        return all
            .where((c) =>
                _selectedContactIds.contains(c.id) &&
                c.fullName.toLowerCase().contains(q))
            .toList();
    }
  }

  int _getSelectedCount(List<Contact> all) {
    switch (_selectionMode) {
      case SelectionMode.all:
        return all.length;
      case SelectionMode.byFollowUp:
      case SelectionMode.byBornAgain:
        if (_selectedStatusValues.isEmpty) return 0;
        return _getFilteredContacts(all).length;
      case SelectionMode.individual:
        return _selectedContactIds.length;
    }
  }

  bool _canExport(List<Contact> all) {
    return _getSelectedCount(all) > 0 && _selectedFields.isNotEmpty;
  }

  Future<void> _export(List<Contact> all) async {
    setState(() => _exporting = true);
    try {
      final contacts = _getFilteredContacts(all);
      if (contacts.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No contacts to export')),
          );
        }
        setState(() => _exporting = false);
        return;
      }

      final contactIds = contacts.map((c) => c.id).toList();

      Map<String, String?> latestNotes = {};
      Map<String, int> noteCounts = {};
      if (_includeNotes) {
        final db = await DBHelper.instance.database;
        final placeholders = contactIds.map((_) => '?').join(',');
        final noteMaps = await db.rawQuery(
          'SELECT contactId, text, createdAt FROM note_entries '
          'WHERE contactId IN ($placeholders) ORDER BY createdAt DESC',
          contactIds,
        );
        final countMaps = await db.rawQuery(
          'SELECT contactId, COUNT(*) as count FROM note_entries '
          'WHERE contactId IN ($placeholders) GROUP BY contactId',
          contactIds,
        );
        final seen = <String>{};
        for (final m in noteMaps) {
          final cid = m['contactId'] as String;
          if (!seen.contains(cid)) {
            seen.add(cid);
            latestNotes[cid] = m['text'] as String?;
          }
        }
        for (final m in countMaps) {
          final cid = m['contactId'] as String;
          noteCounts[cid] = (m['count'] as int?) ?? 0;
        }
      }

      Map<String, int> prayerMinutes = {};
      if (_includePrayer) {
        final db = await DBHelper.instance.database;
        final placeholders = contactIds.map((_) => '?').join(',');
        final prayerMaps = await db.rawQuery(
          'SELECT pt.linkedContactId, COALESCE(SUM(ps.durationMinutes), 0) as total '
          'FROM prayer_targets pt '
          'LEFT JOIN prayer_sessions ps ON ps.prayerTargetId = pt.id '
          'WHERE pt.linkedContactId IN ($placeholders) '
          'GROUP BY pt.linkedContactId',
          contactIds,
        );
        for (final m in prayerMaps) {
          final cid = m['linkedContactId'] as String;
          prayerMinutes[cid] = (m['total'] as int?) ?? 0;
        }
      }

      final excel = Excel.createExcel();
      final sheet = excel['ON THE GO Contacts'];
      sheet.setDefaultColumnWidth(18);

      final orderedKeys = _fieldOptions
          .where((f) => _selectedFields.contains(f.key))
          .map((f) => f.key)
          .toList();
      final orderedLabels = _fieldOptions
          .where((f) => _selectedFields.contains(f.key))
          .map((f) => f.label)
          .toList();
      final orderedWidths = _fieldOptions
          .where((f) => _selectedFields.contains(f.key))
          .map((f) => f.isWide ? 40.0 : 18.0)
          .toList();

      List<String> headerLabels = [...orderedLabels];
      if (_includeNotes) {
        headerLabels.addAll(['Latest Note', 'Total Notes']);
      }
      if (_includePrayer) {
        headerLabels.add('Total Time Prayed');
      }

      for (var col = 0; col < headerLabels.length; col++) {
        final cell =
            sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0));
        cell.value = TextCellValue(headerLabels[col]);
        cell.cellStyle = CellStyle(bold: true);
      }

      for (var i = 0; i < orderedWidths.length; i++) {
        if (orderedWidths[i] > 18) {
          sheet.setColumnWidth(i, orderedWidths[i]);
        }
      }

      for (var row = 0; row < contacts.length; row++) {
        final c = contacts[row];
        final values = orderedKeys.map((key) {
          return _getFieldValue(c, key);
        }).toList();

        if (_includeNotes) {
          values.add(latestNotes[c.id] ?? '');
          values.add('${noteCounts[c.id] ?? 0}');
        }
        if (_includePrayer) {
          final mins = prayerMinutes[c.id] ?? 0;
          values.add(mins > 0 ? _formatPrayerMinutes(mins) : '');
        }

        for (var col = 0; col < values.length; col++) {
          final cell = sheet.cell(
              CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row + 1));
          cell.value = TextCellValue(values[col]);
        }
      }

      final fileBytes = excel.save();
      if (fileBytes == null) throw Exception('Excel generation failed');

      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/ON_THE_GO_Export_$dateStr.xlsx';
      final file = File(filePath);
      await file.writeAsBytes(fileBytes);

      await Share.shareXFiles(
        [XFile(filePath)],
        text: 'ON THE GO Export ($dateStr)',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Exported ${contacts.length} contacts'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Export failed, please try again'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  String _getFieldValue(Contact c, String key) {
    switch (key) {
      case 'fullName':
        return c.fullName;
      case 'phone':
        return c.phone ?? '';
      case 'whereMet':
        return c.whereMet ?? '';
      case 'dateMet':
        return _formatDate(c.dateMet);
      case 'bornAgainStatus':
        return c.bornAgainStatus;
      case 'filledWithSpirit':
        return c.filledWithSpirit;
      case 'followUpStatus':
        return c.followUpStatus;
      case 'testimony':
        return c.testimony ?? '';
      case 'nextFollowUpDate':
        return _formatDate(c.nextFollowUpDate);
      case 'createdAt':
        return _formatDate(c.createdAt);
      default:
        return '';
    }
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatPrayerMinutes(int total) {
    if (total < 60) return '${total}m';
    final hours = total ~/ 60;
    final mins = total % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ContactProvider>();
    final all = provider.allContacts;
    final selectedCount = _getSelectedCount(all);
    final canExport = _canExport(all);

    return Scaffold(
      appBar: AppBar(title: const Text('Export Contacts')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _SelectionSection(
            selectionMode: _selectionMode,
            onModeChanged: (mode) =>
                setState(() => _selectionMode = mode),
          ),
          if (_selectionMode == SelectionMode.byFollowUp ||
              _selectionMode == SelectionMode.byBornAgain)
            _StatusFilterSection(
              isFollowUp: _selectionMode == SelectionMode.byFollowUp,
              selected: _selectedStatusValues,
              onToggle: (v) {
                setState(() {
                  if (_selectedStatusValues.contains(v)) {
                    _selectedStatusValues.remove(v);
                  } else {
                    _selectedStatusValues.add(v);
                  }
                });
              },
            ),
          if (_selectionMode == SelectionMode.individual)
            _IndividualSelectionSection(
              contacts: all,
              selectedIds: _selectedContactIds,
              searchQuery: _contactSearchQuery,
              onSearchChanged: (v) =>
                  setState(() => _contactSearchQuery = v),
              onToggle: (id) {
                setState(() {
                  if (_selectedContactIds.contains(id)) {
                    _selectedContactIds.remove(id);
                  } else {
                    _selectedContactIds.add(id);
                  }
                });
              },
            ),
          const Divider(indent: 16, endIndent: 16),
          _FieldsSection(
            selectedFields: _selectedFields,
            onToggle: (key) {
              setState(() {
                if (_selectedFields.contains(key)) {
                  _selectedFields.remove(key);
                } else {
                  _selectedFields.add(key);
                }
              });
            },
            onSelectAll: () => setState(() {
              _selectedFields
                  .addAll(_fieldOptions.map((f) => f.key));
            }),
            onDeselectAll: () => setState(() => _selectedFields.clear()),
          ),
          const Divider(indent: 16, endIndent: 16),
          _TogglesSection(
            includeNotes: _includeNotes,
            includePrayer: _includePrayer,
            onNotesChanged: (v) =>
                setState(() => _includeNotes = v),
            onPrayerChanged: (v) =>
                setState(() => _includePrayer = v),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              selectedCount == 0
                  ? 'No contacts match your selection'
                  : '$selectedCount contact${selectedCount == 1 ? '' : 's'} will be exported',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: selectedCount == 0
                    ? AppTheme.error
                    : AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: canExport
                      ? AppTheme.primary
                      : AppTheme.divider,
                  disabledBackgroundColor: AppTheme.divider,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed:
                    canExport && !_exporting ? () => _export(all) : null,
                icon: _exporting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.download, size: 22),
                label: Text(
                    _exporting ? 'Generating...' : 'Export to Excel',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600, fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionSection extends StatelessWidget {
  final SelectionMode selectionMode;
  final ValueChanged<SelectionMode> onModeChanged;

  const _SelectionSection({
    required this.selectionMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Text(
              'Select Contacts',
              style: GoogleFonts.fraunces(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          ...SelectionMode.values.map((mode) {
            final label = switch (mode) {
              SelectionMode.all => 'All Contacts',
              SelectionMode.byFollowUp => 'By Follow-Up Status',
              SelectionMode.byBornAgain => 'By Born Again Status',
              SelectionMode.individual => 'Select Individually',
            };
            return RadioListTile<SelectionMode>(
              dense: true,
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              title: Text(label,
                  style: GoogleFonts.inter(
                      fontSize: 14, color: AppTheme.textPrimary)),
              value: mode,
              groupValue: selectionMode,
              activeColor: AppTheme.primary,
              onChanged: (v) {
                if (v != null) onModeChanged(v);
              },
            );
          }),
        ],
      ),
    );
  }
}

class _StatusFilterSection extends StatelessWidget {
  final bool isFollowUp;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  const _StatusFilterSection({
    required this.isFollowUp,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final statuses = isFollowUp
        ? ['New', 'Contacted', 'Following Up', 'Integrated', 'Lost']
        : ['Yes', 'No', 'Recommitted', 'Unknown'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: statuses.map((s) {
          final isSelected = selected.contains(s);
          return FilterChip(
            label: Text(s,
                style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w400)),
            selected: isSelected,
            onSelected: (_) => onToggle(s),
            selectedColor: AppTheme.primaryLight.withValues(alpha: 0.2),
            checkmarkColor: AppTheme.primary,
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _IndividualSelectionSection extends StatefulWidget {
  final List<Contact> contacts;
  final Set<String> selectedIds;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onToggle;

  const _IndividualSelectionSection({
    required this.contacts,
    required this.selectedIds,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onToggle,
  });

  @override
  State<_IndividualSelectionSection> createState() =>
      _IndividualSelectionSectionState();
}

class _IndividualSelectionSectionState
    extends State<_IndividualSelectionSection> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.searchQuery.toLowerCase();
    final filtered = q.isEmpty
        ? widget.contacts
        : widget.contacts
            .where((c) => c.fullName.toLowerCase().contains(q))
            .toList();

    final allFilteredSelected = filtered.isNotEmpty &&
        filtered.every((c) => widget.selectedIds.contains(c.id));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Search contacts...',
              hintStyle: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppTheme.textSecondary.withValues(alpha: 0.6)),
              prefixIcon: Icon(Icons.search,
                  size: 18, color: AppTheme.textSecondary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: AppTheme.divider),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              isDense: true,
            ),
            style: GoogleFonts.inter(
                fontSize: 13, color: AppTheme.textPrimary),
            onChanged: widget.onSearchChanged,
          ),
          if (filtered.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact),
                onPressed: () {
                  if (allFilteredSelected) {
                    for (final c in filtered) {
                      if (widget.selectedIds.contains(c.id)) {
                        widget.onToggle(c.id);
                      }
                    }
                  } else {
                    for (final c in filtered) {
                      if (!widget.selectedIds.contains(c.id)) {
                        widget.onToggle(c.id);
                      }
                    }
                  }
                },
                child: Text(
                  allFilteredSelected ? 'Deselect all' : 'Select all',
                  style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.primary),
                ),
              ),
            ),
          SizedBox(
            height: (filtered.length * 44.0).clamp(0, 220),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final c = filtered[i];
                final checked = widget.selectedIds.contains(c.id);
                return CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  title: Text(c.fullName,
                      style: GoogleFonts.inter(
                          fontSize: 13, color: AppTheme.textPrimary)),
                  value: checked,
                  activeColor: AppTheme.primary,
                  onChanged: (_) => widget.onToggle(c.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldsSection extends StatelessWidget {
  final Set<String> selectedFields;
  final ValueChanged<String> onToggle;
  final VoidCallback onSelectAll;
  final VoidCallback onDeselectAll;

  const _FieldsSection({
    required this.selectedFields,
    required this.onToggle,
    required this.onSelectAll,
    required this.onDeselectAll,
  });

  @override
  Widget build(BuildContext context) {
    final allSelected =
        _fieldOptions.every((f) => selectedFields.contains(f.key));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  'Select Fields',
                  style: GoogleFonts.fraunces(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact),
                onPressed: allSelected ? onDeselectAll : onSelectAll,
                child: Text(
                  allSelected ? 'Deselect All' : 'Select All',
                  style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.primary),
                ),
              ),
            ],
          ),
          ..._fieldOptions.map((f) {
            final checked = selectedFields.contains(f.key);
            return CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              title: Row(
                children: [
                  Text(f.label,
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppTheme.textPrimary)),
                  if (f.isWide) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.info_outline,
                        size: 14, color: AppTheme.textSecondary),
                  ],
                ],
              ),
              value: checked,
              activeColor: AppTheme.primary,
              onChanged: (_) => onToggle(f.key),
            );
          }),
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 2),
            child: Text(
              'Testimony field may make columns wide in Excel',
              style: GoogleFonts.inter(
                  fontSize: 11, color: AppTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _TogglesSection extends StatelessWidget {
  final bool includeNotes;
  final bool includePrayer;
  final ValueChanged<bool> onNotesChanged;
  final ValueChanged<bool> onPrayerChanged;

  const _TogglesSection({
    required this.includeNotes,
    required this.includePrayer,
    required this.onNotesChanged,
    required this.onPrayerChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 4),
            child: Text(
              'Optional Columns',
              style: GoogleFonts.fraunces(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            title: Text('Include Notes Summary',
                style: GoogleFonts.inter(
                    fontSize: 14, color: AppTheme.textPrimary)),
            subtitle: Text('Latest note + total count per contact',
                style: GoogleFonts.inter(
                    fontSize: 11, color: AppTheme.textSecondary)),
            value: includeNotes,
            activeColor: AppTheme.primary,
            onChanged: onNotesChanged,
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            title: Text('Include Prayer Summary',
                style: GoogleFonts.inter(
                    fontSize: 14, color: AppTheme.textPrimary)),
            subtitle: Text('Total time prayed per contact',
                style: GoogleFonts.inter(
                    fontSize: 11, color: AppTheme.textSecondary)),
            value: includePrayer,
            activeColor: AppTheme.primary,
            onChanged: onPrayerChanged,
          ),
        ],
      ),
    );
  }
}

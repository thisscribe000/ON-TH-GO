import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../theme/app_theme.dart';
import '../models/contact.dart';
import '../providers/contact_provider.dart';

class ContactFormScreen extends StatefulWidget {
  final Contact? contact;

  const ContactFormScreen({super.key, this.contact});

  @override
  State<ContactFormScreen> createState() => _ContactFormScreenState();
}

class _ContactFormScreenState extends State<ContactFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = const Uuid();

  late final bool _isEditing;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _whereMetController;
  late final TextEditingController _testimonyController;
  late final TextEditingController _initialNoteController;

  DateTime? _dateMet;
  String _bornAgainStatus = 'Unknown';
  String _filledWithSpirit = 'Unknown';
  String _followUpStatus = 'New';

  bool _modified = false;

  static const _bornAgainOptions = ['Unknown', 'Yes', 'No', 'Recommitted'];
  static const _spiritOptions = ['Unknown', 'Yes', 'No', 'Praying for it'];
  static const _followUpOptions = [
    'New',
    'Contacted',
    'Following Up',
    'Integrated',
    'Lost',
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.contact;
    _isEditing = c != null;

    _nameController = TextEditingController(text: c?.fullName ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _whereMetController = TextEditingController(text: c?.whereMet ?? '');
    _testimonyController = TextEditingController(text: c?.testimony ?? '');
    _initialNoteController = TextEditingController();

    if (c != null) {
      _dateMet = c.dateMet != null ? DateTime.tryParse(c.dateMet!) : null;
      _bornAgainStatus = c.bornAgainStatus;
      _filledWithSpirit = c.filledWithSpirit;
      _followUpStatus = c.followUpStatus;
    } else {
      _dateMet = DateTime.now();
    }

    _nameController.addListener(_markModified);
    _phoneController.addListener(_markModified);
    _whereMetController.addListener(_markModified);
    _testimonyController.addListener(_markModified);
    _initialNoteController.addListener(_markModified);
  }

  void _markModified() {
    if (!_modified) setState(() => _modified = true);
  }

  void _setBornAgain(String v) {
    if (v != _bornAgainStatus) {
      setState(() {
        _bornAgainStatus = v;
        _modified = true;
      });
    }
  }

  void _setSpirit(String v) {
    if (v != _filledWithSpirit) {
      setState(() {
        _filledWithSpirit = v;
        _modified = true;
      });
    }
  }

  void _setFollowUp(String v) {
    if (v != _followUpStatus) {
      setState(() {
        _followUpStatus = v;
        _modified = true;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _whereMetController.dispose();
    _testimonyController.dispose();
    _initialNoteController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (!_modified) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Discard changes?',
          style: GoogleFonts.fraunces(
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        content: Text(
          'You have unsaved changes that will be lost.',
          style: GoogleFonts.inter(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Keep Editing',
              style: GoogleFonts.inter(
                color: AppTheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Discard',
              style: GoogleFonts.inter(
                color: AppTheme.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateMet ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppTheme.primary,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _dateMet = picked;
        _modified = true;
      });
    }
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<ContactProvider>();
    final now = DateTime.now().toIso8601String();
    final dateMetStr = _dateMet != null ? _formatDate(_dateMet!) : null;

    if (_isEditing) {
      final updated = widget.contact!.copyWith(
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        whereMet: _whereMetController.text.trim().isEmpty
            ? null
            : _whereMetController.text.trim(),
        dateMet: dateMetStr,
        bornAgainStatus: _bornAgainStatus,
        filledWithSpirit: _filledWithSpirit,
        testimony: _testimonyController.text.trim().isEmpty
            ? null
            : _testimonyController.text.trim(),
        followUpStatus: _followUpStatus,
        updatedAt: now,
      );
      await provider.updateContact(updated);
      if (mounted) Navigator.pop(context, true);
    } else {
      final contact = Contact(
        id: _uuid.v4(),
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        whereMet: _whereMetController.text.trim().isEmpty
            ? null
            : _whereMetController.text.trim(),
        dateMet: dateMetStr,
        bornAgainStatus: _bornAgainStatus,
        filledWithSpirit: _filledWithSpirit,
        testimony: _testimonyController.text.trim().isEmpty
            ? null
            : _testimonyController.text.trim(),
        followUpStatus: _followUpStatus,
        source: 'manual',
        createdAt: now,
        updatedAt: now,
      );
      await provider.addContact(contact);

      final initialNote = _initialNoteController.text.trim();
      if (initialNote.isNotEmpty) {
        await provider.addNote(contact.id, initialNote);
      }
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_modified,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final shouldPop = await _onWillPop();
        if (shouldPop) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Edit Contact' : 'Add Contact'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              _FieldLabel('Full Name'),
              const SizedBox(height: 4),
              TextFormField(
                controller: _nameController,
                decoration: _inputDec('e.g. Samuel Adebayo'),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              _FieldLabel('Phone Number'),
              const SizedBox(height: 4),
              TextFormField(
                controller: _phoneController,
                decoration: _inputDec('e.g. +234 801 234 5678'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              _FieldLabel('Where Met'),
              const SizedBox(height: 4),
              TextFormField(
                controller: _whereMetController,
                decoration: _inputDec('e.g. Market outreach, Wuse'),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),
              _FieldLabel('Date Met'),
              const SizedBox(height: 4),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: _inputDec('').copyWith(
                    suffixIcon: const Icon(Icons.calendar_today, size: 18),
                  ),
                  child: Text(
                    _dateMet != null ? _formatDate(_dateMet!) : 'Select date',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: _dateMet != null
                          ? AppTheme.textPrimary
                          : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _SectionDivider('Spiritual Status'),
              const SizedBox(height: 12),
              _FieldLabel('Born Again Status'),
              const SizedBox(height: 6),
              _SegmentedRow(
                options: _bornAgainOptions,
                selected: _bornAgainStatus,
                onSelected: _setBornAgain,
              ),
              const SizedBox(height: 16),
              _FieldLabel('Filled With Spirit'),
              const SizedBox(height: 6),
              _SegmentedRow(
                options: _spiritOptions,
                selected: _filledWithSpirit,
                onSelected: _setSpirit,
              ),
              const SizedBox(height: 16),
              _FieldLabel('Follow-Up Status'),
              const SizedBox(height: 6),
              _SegmentedRow(
                options: _followUpOptions,
                selected: _followUpStatus,
                onSelected: _setFollowUp,
              ),
              const SizedBox(height: 24),
              _SectionDivider('Notes'),
              const SizedBox(height: 12),
              _FieldLabel('Testimony'),
              const SizedBox(height: 4),
              TextFormField(
                controller: _testimonyController,
                decoration: _inputDec('Share what God has done...'),
                maxLines: 3,
                minLines: 3,
                textCapitalization: TextCapitalization.sentences,
              ),
              if (!_isEditing) ...[
                const SizedBox(height: 16),
                _FieldLabel('Initial Note / Comment'),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _initialNoteController,
                  decoration: _inputDec('First note about this contact...'),
                  maxLines: 2,
                  minLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ],
            ],
          ),
        ),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: SafeArea(
            top: false,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _save,
              child: Text(
                _isEditing ? 'Update Contact' : 'Save Contact',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(
          fontSize: 15,
          color: AppTheme.textSecondary.withValues(alpha: 0.6),
        ),
        filled: true,
        fillColor: AppTheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.error),
        ),
      );
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppTheme.textSecondary,
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  final String label;
  const _SectionDivider(this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.fraunces(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Divider(color: AppTheme.divider, thickness: 1),
        ),
      ],
    );
  }
}

class _SegmentedRow extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const _SegmentedRow({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: options.map((opt) {
        final isSelected = opt == selected;
        return GestureDetector(
          onTap: () => onSelected(opt),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.primary
                  : AppTheme.divider.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              opt,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

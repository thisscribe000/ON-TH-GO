import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/contact.dart';
import '../models/note_entry.dart';
import '../models/follow_up.dart';
import '../data/db_helper.dart';

class ContactProvider extends ChangeNotifier {
  final _db = DBHelper.instance;
  final _uuid = const Uuid();

  List<Contact> _allContacts = [];
  List<Contact> get allContacts => _allContacts;

  Future<void> loadContacts() async {
    try {
      final maps = await _db.queryAll('contacts');
      _allContacts = maps.map((m) => Contact.fromMap(m)).toList();
    } catch (e) {
      debugPrint('ContactProvider.loadContacts error: $e');
    }
    notifyListeners();
  }

  Future<void> addContact(Contact contact) async {
    try {
      await _db.insert('contacts', contact.toMap());
      _allContacts.add(contact);
    } catch (e) {
      debugPrint('ContactProvider.addContact error: $e');
    }
    notifyListeners();
  }

  Future<void> updateContact(Contact contact) async {
    try {
      await _db.update('contacts', contact.toMap(), contact.id);
      final index = _allContacts.indexWhere((c) => c.id == contact.id);
      if (index != -1) {
        _allContacts[index] = contact;
      }
    } catch (e) {
      debugPrint('ContactProvider.updateContact error: $e');
    }
    notifyListeners();
  }

  Future<void> deleteContact(String id) async {
    try {
      await _db.delete('contacts', id);
      _allContacts.removeWhere((c) => c.id == id);
    } catch (e) {
      debugPrint('ContactProvider.deleteContact error: $e');
    }
    notifyListeners();
  }

  Future<NoteEntry> addNote(String contactId, String text) async {
    final now = DateTime.now().toIso8601String();
    final note = NoteEntry(
      id: _uuid.v4(),
      contactId: contactId,
      text: text,
      createdAt: now,
    );
    try {
      await _db.insert('note_entries', note.toMap());
    } catch (e) {
      debugPrint('ContactProvider.addNote error: $e');
    }
    notifyListeners();
    return note;
  }

  Future<FollowUp> addFollowUp(FollowUp followUp) async {
    try {
      await _db.insert('follow_ups', followUp.toMap());
    } catch (e) {
      debugPrint('ContactProvider.addFollowUp error: $e');
    }
    notifyListeners();
    return followUp;
  }

  Future<void> updateFollowUpStatus(String id, String status) async {
    try {
      await _db.update('follow_ups', {'status': status}, id);
    } catch (e) {
      debugPrint('ContactProvider.updateFollowUpStatus error: $e');
    }
    notifyListeners();
  }

  Future<void> updateFollowUpDueDate(String id, String dueDate) async {
    try {
      await _db.update('follow_ups', {'dueDate': dueDate}, id);
    } catch (e) {
      debugPrint('ContactProvider.updateFollowUpDueDate error: $e');
    }
    notifyListeners();
  }
}

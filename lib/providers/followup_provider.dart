import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/follow_up.dart';
import '../data/db_helper.dart';
import '../services/notification_service.dart';

class FollowUpItem {
  final FollowUp followUp;
  final String contactName;
  final ContactInfo? contact;

  FollowUpItem({
    required this.followUp,
    required this.contactName,
    this.contact,
  });
}

class ContactInfo {
  final String id;
  final String fullName;
  ContactInfo({required this.id, required this.fullName});
}

class FollowUpProvider extends ChangeNotifier {
  final _db = DBHelper.instance;
  final _notifications = NotificationService.instance;
  final _uuid = const Uuid();

  List<FollowUpItem> _items = [];

  List<FollowUpItem> get pendingItems =>
      _items.where((i) => i.followUp.status == 'pending').toList();

  List<FollowUpItem> get completedItems =>
      _items.where((i) => i.followUp.status == 'done').toList();

  Future<void> loadFollowUps() async {
    try {
      final maps = await _db.getAllFollowUpsWithContact();
      _items = maps.map((m) {
        final followUp = FollowUp.fromMap(m);
        final contactName = (m['contactName'] as String?) ?? 'Unknown';
        final contactId = m['contactId'] as String? ?? '';
        return FollowUpItem(
          followUp: followUp,
          contactName: contactName,
          contact: ContactInfo(id: contactId, fullName: contactName),
        );
      }).toList();
    } catch (e) {
      debugPrint('FollowUpProvider.loadFollowUps error: $e');
    }
    notifyListeners();
  }

  Future<FollowUp> createFollowUp(
      String contactId, String contactName, DateTime dueDate) async {
    final now = DateTime.now().toIso8601String();
    final followUp = FollowUp(
      id: _uuid.v4(),
      contactId: contactId,
      dueDate: dueDate.toIso8601String(),
      createdAt: now,
    );
    try {
      await _db.insert('follow_ups', followUp.toMap());
      await _notifications.scheduleFollowUpReminder(
        followUp.id,
        dueDate,
        contactName,
      );
      _items.add(FollowUpItem(
        followUp: followUp,
        contactName: contactName,
        contact: ContactInfo(id: contactId, fullName: contactName),
      ));
    } catch (e) {
      debugPrint('FollowUpProvider.createFollowUp error: $e');
    }
    notifyListeners();
    return followUp;
  }

  Future<void> markDone(String followUpId) async {
    try {
      await _db.update('follow_ups', {'status': 'done'}, followUpId);
      await _notifications.cancelReminder(followUpId);

      final index = _items.indexWhere((i) => i.followUp.id == followUpId);
      if (index != -1) {
        final updated = _items[index].followUp.copyWith(status: 'done');
        _items[index] = FollowUpItem(
          followUp: updated,
          contactName: _items[index].contactName,
          contact: _items[index].contact,
        );
      }
    } catch (e) {
      debugPrint('FollowUpProvider.markDone error: $e');
    }
    notifyListeners();
  }

  Future<void> reschedule(
      String followUpId, String contactName, DateTime newDate) async {
    try {
      final dueDateStr = newDate.toIso8601String();
      await _db.update('follow_ups', {'dueDate': dueDateStr}, followUpId);

      await _notifications.cancelReminder(followUpId);
      await _notifications.scheduleFollowUpReminder(
        followUpId,
        newDate,
        contactName,
      );

      final index = _items.indexWhere((i) => i.followUp.id == followUpId);
      if (index != -1) {
        final updated = _items[index].followUp.copyWith(dueDate: dueDateStr);
        _items[index] = FollowUpItem(
          followUp: updated,
          contactName: _items[index].contactName,
          contact: _items[index].contact,
        );
      }
    } catch (e) {
      debugPrint('FollowUpProvider.reschedule error: $e');
    }
    notifyListeners();
  }
}

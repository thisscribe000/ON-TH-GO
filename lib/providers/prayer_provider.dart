import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/prayer_target.dart';
import '../models/prayer_session.dart';
import '../models/group.dart';
import '../data/db_helper.dart';

class PrayerTargetItem {
  final PrayerTarget target;
  final String displayName;
  final int totalMinutes;
  final String? lastPrayedDate;
  final List<String>? groupMemberIds;

  PrayerTargetItem({
    required this.target,
    required this.displayName,
    required this.totalMinutes,
    this.lastPrayedDate,
    this.groupMemberIds,
  });
}

class PrayerProvider extends ChangeNotifier {
  final _db = DBHelper.instance;
  final _uuid = const Uuid();

  List<PrayerTargetItem> _items = [];
  int _thisWeekMinutes = 0;
  int _allTimeMinutes = 0;

  List<PrayerTargetItem> get items => _items;
  int get thisWeekMinutes => _thisWeekMinutes;
  int get allTimeMinutes => _allTimeMinutes;

  Future<void> loadTargets() async {
    try {
      final maps = await _db.getAllPrayerTargetsWithInfo();
      final items = <PrayerTargetItem>[];

      for (final m in maps) {
        final target = PrayerTarget.fromMap(m);
        final contactName = m['contactName'] as String?;
        final groupName = m['groupName'] as String?;
        final displayName = contactName ?? groupName ?? 'Unknown';
        final totalMinutes = m['totalMinutes'] as int? ?? 0;
        final lastPrayedDate = m['lastPrayedDate'] as String?;

        List<String>? memberIds;
        if (target.linkedGroupId != null) {
          memberIds = await _db.getGroupMemberIds(target.linkedGroupId!);
        }

        items.add(PrayerTargetItem(
          target: target,
          displayName: displayName,
          totalMinutes: totalMinutes,
          lastPrayedDate: lastPrayedDate,
          groupMemberIds: memberIds,
        ));
      }

      _items = items;
      _thisWeekMinutes = await _db.getThisWeekPrayerMinutes();
      _allTimeMinutes = await _db.getAllTimePrayerMinutes();
    } catch (e) {
      debugPrint('PrayerProvider.loadTargets error: $e');
    }
    notifyListeners();
  }

  Future<PrayerTarget> getOrCreateTargetForContact(String contactId) async {
    try {
      final existing = await _db.queryWhere(
        'prayer_targets',
        'linkedContactId',
        contactId,
      );
      if (existing.isNotEmpty) {
        return PrayerTarget.fromMap(existing.first);
      }
      final now = DateTime.now().toIso8601String();
      final target = PrayerTarget(
        id: _uuid.v4(),
        type: 'contact',
        linkedContactId: contactId,
        createdAt: now,
      );
      await _db.insert('prayer_targets', target.toMap());
      await loadTargets();
      return target;
    } catch (e) {
      debugPrint('PrayerProvider.getOrCreateTargetForContact error: $e');
      rethrow;
    }
  }

  Future<PrayerTarget> getOrCreateTargetForGroup(String groupId) async {
    try {
      final existing = await _db.queryWhere(
        'prayer_targets',
        'linkedGroupId',
        groupId,
      );
      if (existing.isNotEmpty) {
        return PrayerTarget.fromMap(existing.first);
      }
      final now = DateTime.now().toIso8601String();
      final target = PrayerTarget(
        id: _uuid.v4(),
        type: 'group',
        linkedGroupId: groupId,
        createdAt: now,
      );
      await _db.insert('prayer_targets', target.toMap());
      await loadTargets();
      return target;
    } catch (e) {
      debugPrint('PrayerProvider.getOrCreateTargetForGroup error: $e');
      rethrow;
    }
  }

  Future<PrayerSession> logSession(
    String prayerTargetId,
    int durationMinutes, {
    String? notes,
    DateTime? date,
  }) async {
    final now = DateTime.now().toIso8601String();
    final session = PrayerSession(
      id: _uuid.v4(),
      prayerTargetId: prayerTargetId,
      date: (date ?? DateTime.now()).toIso8601String(),
      durationMinutes: durationMinutes,
      notes: notes,
      createdAt: now,
    );
    try {
      await _db.insert('prayer_sessions', session.toMap());
      await loadTargets();
    } catch (e) {
      debugPrint('PrayerProvider.logSession error: $e');
    }
    return session;
  }

  Future<List<PrayerSession>> getSessionsForTarget(String targetId) async {
    try {
      return _db.getSessionsForTarget(targetId);
    } catch (e) {
      debugPrint('PrayerProvider.getSessionsForTarget error: $e');
      return [];
    }
  }

  Future<Group> createGroupWithMembers(
      String name, List<String> contactIds) async {
    final now = DateTime.now().toIso8601String();
    final group = Group(
      id: _uuid.v4(),
      name: name,
      createdAt: now,
    );
    try {
      await _db.insert('groups', group.toMap());
      for (final contactId in contactIds) {
        await _db.addGroupMember(group.id, contactId);
      }
    } catch (e) {
      debugPrint('PrayerProvider.createGroupWithMembers error: $e');
    }
    return group;
  }

  Future<List<ContactInfo>> getGroupMembers(String groupId) async {
    try {
      final ids = await _db.getGroupMemberIds(groupId);
      final contacts = <ContactInfo>[];
      for (final id in ids) {
        final maps = await _db.queryWhere('contacts', 'id', id);
        if (maps.isNotEmpty) {
          contacts.add(ContactInfo(
            id: id,
            fullName: maps.first['fullName'] as String,
          ));
        }
      }
      return contacts;
    } catch (e) {
      debugPrint('PrayerProvider.getGroupMembers error: $e');
      return [];
    }
  }
}

class ContactInfo {
  final String id;
  final String fullName;
  ContactInfo({required this.id, required this.fullName});
}

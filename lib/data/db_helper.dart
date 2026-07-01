import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/contact.dart';
import '../models/note_entry.dart';
import '../models/follow_up.dart';
import '../models/prayer_session.dart';

class DBHelper {
  DBHelper._();
  static final DBHelper instance = DBHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'on_the_go.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE contacts (
        id TEXT PRIMARY KEY,
        fullName TEXT NOT NULL,
        phone TEXT,
        whereMet TEXT,
        dateMet TEXT,
        bornAgainStatus TEXT NOT NULL DEFAULT 'Unknown',
        filledWithSpirit TEXT NOT NULL DEFAULT 'Unknown',
        testimony TEXT,
        followUpStatus TEXT NOT NULL DEFAULT 'New',
        groupId TEXT,
        source TEXT NOT NULL DEFAULT 'manual',
        linkedPhoneContactId TEXT,
        nextFollowUpDate TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (groupId) REFERENCES groups(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE note_entries (
        id TEXT PRIMARY KEY,
        contactId TEXT NOT NULL,
        text TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (contactId) REFERENCES contacts(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE follow_ups (
        id TEXT PRIMARY KEY,
        contactId TEXT NOT NULL,
        dueDate TEXT NOT NULL,
        note TEXT,
        recurring INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pending',
        createdAt TEXT NOT NULL,
        FOREIGN KEY (contactId) REFERENCES contacts(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE groups (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE prayer_targets (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        linkedContactId TEXT,
        linkedGroupId TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (linkedContactId) REFERENCES contacts(id) ON DELETE SET NULL,
        FOREIGN KEY (linkedGroupId) REFERENCES groups(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE prayer_sessions (
        id TEXT PRIMARY KEY,
        prayerTargetId TEXT NOT NULL,
        date TEXT NOT NULL,
        durationMinutes INTEGER NOT NULL,
        notes TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (prayerTargetId) REFERENCES prayer_targets(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE group_members (
        groupId TEXT NOT NULL,
        contactId TEXT NOT NULL,
        PRIMARY KEY (groupId, contactId),
        FOREIGN KEY (groupId) REFERENCES groups(id) ON DELETE CASCADE,
        FOREIGN KEY (contactId) REFERENCES contacts(id) ON DELETE CASCADE
      )
    ''');

    if (kDebugMode) {
      final tables = await db
          .rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
      debugPrint('DBHelper: tables created — '
          '${tables.map((t) => t['name']).join(', ')}');
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS group_members (
          groupId TEXT NOT NULL,
          contactId TEXT NOT NULL,
          PRIMARY KEY (groupId, contactId),
          FOREIGN KEY (groupId) REFERENCES groups(id) ON DELETE CASCADE,
          FOREIGN KEY (contactId) REFERENCES contacts(id) ON DELETE CASCADE
        )
      ''');
    }
    if (kDebugMode) {
      debugPrint('DBHelper: upgraded from v$oldVersion to v$newVersion');
    }
  }

  Future<int> insert(String table, Map<String, dynamic> values) async {
    final db = await database;
    return await db.insert(table, values);
  }

  Future<int> update(String table, Map<String, dynamic> values, String id) async {
    final db = await database;
    return await db.update(table, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> delete(String table, String id) async {
    final db = await database;
    return await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> queryAll(String table) async {
    final db = await database;
    return await db.query(table);
  }

  Future<List<Map<String, dynamic>>> queryWhere(
      String table, String column, dynamic value) async {
    final db = await database;
    return await db.query(table, where: '$column = ?', whereArgs: [value]);
  }

  Future<Map<String, dynamic>?> getContactWithNotes(String contactId) async {
    final db = await database;
    final contactMaps = await db.query(
      'contacts',
      where: 'id = ?',
      whereArgs: [contactId],
    );
    if (contactMaps.isEmpty) return null;

    final contact = contactMaps.first;

    final noteMaps = await db.query(
      'note_entries',
      where: 'contactId = ?',
      whereArgs: [contactId],
      orderBy: 'createdAt DESC',
    );

    final notes = noteMaps.map((m) => NoteEntry.fromMap(m)).toList();

    return {
      'contact': Contact.fromMap(contact),
      'notes': notes,
    };
  }

  Future<List<FollowUp>> getFollowUpsDue() async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    final maps = await db.query(
      'follow_ups',
      where: 'status = ? AND dueDate <= ?',
      whereArgs: ['pending', now],
      orderBy: 'dueDate ASC',
    );

    return maps.map((m) => FollowUp.fromMap(m)).toList();
  }

  Future<List<Map<String, dynamic>>> getAllFollowUpsWithContact() async {
    final db = await database;
    return db.rawQuery('''
      SELECT f.*, c.fullName AS contactName
      FROM follow_ups f
      LEFT JOIN contacts c ON c.id = f.contactId
      ORDER BY f.dueDate ASC
    ''');
  }

  Future<FollowUp?> getPendingFollowUpForContact(String contactId) async {
    final db = await database;
    final maps = await db.query(
      'follow_ups',
      where: 'contactId = ? AND status = ?',
      whereArgs: [contactId, 'pending'],
      orderBy: 'dueDate ASC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return FollowUp.fromMap(maps.first);
  }

  Future<int> getPrayerTotalMinutes(String prayerTargetId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(durationMinutes), 0) AS total FROM prayer_sessions '
      'WHERE prayerTargetId = ?',
      [prayerTargetId],
    );
    return result.first['total'] as int;
  }

  Future<List<Map<String, dynamic>>> getAllPrayerTargetsWithInfo() async {
    final db = await database;
    return db.rawQuery('''
      SELECT pt.*,
        c.fullName AS contactName,
        g.name AS groupName,
        COALESCE(ps.totalMinutes, 0) AS totalMinutes,
        ps.lastDate AS lastPrayedDate
      FROM prayer_targets pt
      LEFT JOIN contacts c ON c.id = pt.linkedContactId
      LEFT JOIN groups g ON g.id = pt.linkedGroupId
      LEFT JOIN (
        SELECT prayerTargetId,
          SUM(durationMinutes) AS totalMinutes,
          MAX(date) AS lastDate
        FROM prayer_sessions
        GROUP BY prayerTargetId
      ) ps ON ps.prayerTargetId = pt.id
      ORDER BY ps.lastDate DESC
    ''');
  }

  Future<List<PrayerSession>> getSessionsForTarget(String targetId) async {
    final db = await database;
    final maps = await db.query(
      'prayer_sessions',
      where: 'prayerTargetId = ?',
      whereArgs: [targetId],
      orderBy: 'date DESC',
    );
    return maps.map((m) => PrayerSession.fromMap(m)).toList();
  }

  Future<int> getThisWeekPrayerMinutes() async {
    final db = await database;
    final weekAgo = DateTime.now()
        .subtract(const Duration(days: 7))
        .toIso8601String();
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(durationMinutes), 0) AS total FROM prayer_sessions '
      'WHERE date >= ?',
      [weekAgo],
    );
    return result.first['total'] as int;
  }

  Future<int> getAllTimePrayerMinutes() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(durationMinutes), 0) AS total FROM prayer_sessions',
    );
    return result.first['total'] as int;
  }

  Future<void> addGroupMember(String groupId, String contactId) async {
    final db = await database;
    await db.insert('group_members', {
      'groupId': groupId,
      'contactId': contactId,
    });
  }

  Future<List<String>> getGroupMemberIds(String groupId) async {
    final db = await database;
    final maps = await db.query(
      'group_members',
      where: 'groupId = ?',
      whereArgs: [groupId],
    );
    return maps.map((m) => m['contactId'] as String).toList();
  }

  Future<List<Map<String, dynamic>>> getRecentNotes(int limit) async {
    final db = await database;
    return db.rawQuery('''
      SELECT n.*, c.fullName AS contactName
      FROM note_entries n
      LEFT JOIN contacts c ON c.id = n.contactId
      ORDER BY n.createdAt DESC
      LIMIT ?
    ''', [limit]);
  }
}

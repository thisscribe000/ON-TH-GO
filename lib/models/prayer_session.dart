class PrayerSession {
  final String id;
  final String prayerTargetId;
  final String date;
  final int durationMinutes;
  final String? notes;
  final String createdAt;

  PrayerSession({
    required this.id,
    required this.prayerTargetId,
    required this.date,
    required this.durationMinutes,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'prayerTargetId': prayerTargetId,
        'date': date,
        'durationMinutes': durationMinutes,
        'notes': notes,
        'createdAt': createdAt,
      };

  factory PrayerSession.fromMap(Map<String, dynamic> map) => PrayerSession(
        id: map['id'] as String,
        prayerTargetId: map['prayerTargetId'] as String,
        date: map['date'] as String,
        durationMinutes: map['durationMinutes'] as int,
        notes: map['notes'] as String?,
        createdAt: map['createdAt'] as String,
      );
}

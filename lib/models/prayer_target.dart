class PrayerTarget {
  final String id;
  final String type;
  final String? linkedContactId;
  final String? linkedGroupId;
  final String createdAt;

  PrayerTarget({
    required this.id,
    required this.type,
    this.linkedContactId,
    this.linkedGroupId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'linkedContactId': linkedContactId,
        'linkedGroupId': linkedGroupId,
        'createdAt': createdAt,
      };

  factory PrayerTarget.fromMap(Map<String, dynamic> map) => PrayerTarget(
        id: map['id'] as String,
        type: map['type'] as String,
        linkedContactId: map['linkedContactId'] as String?,
        linkedGroupId: map['linkedGroupId'] as String?,
        createdAt: map['createdAt'] as String,
      );
}

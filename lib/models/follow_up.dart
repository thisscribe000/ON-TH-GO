class FollowUp {
  final String id;
  final String contactId;
  final String dueDate;
  final String? note;
  final int recurring;
  final String status;
  final String createdAt;

  FollowUp({
    required this.id,
    required this.contactId,
    required this.dueDate,
    this.note,
    this.recurring = 0,
    this.status = 'pending',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'contactId': contactId,
        'dueDate': dueDate,
        'note': note,
        'recurring': recurring,
        'status': status,
        'createdAt': createdAt,
      };

  factory FollowUp.fromMap(Map<String, dynamic> map) => FollowUp(
        id: map['id'] as String,
        contactId: map['contactId'] as String,
        dueDate: map['dueDate'] as String,
        note: map['note'] as String?,
        recurring: map['recurring'] as int? ?? 0,
        status: map['status'] as String? ?? 'pending',
        createdAt: map['createdAt'] as String,
      );

  FollowUp copyWith({
    String? id,
    String? contactId,
    String? dueDate,
    String? note,
    int? recurring,
    String? status,
    String? createdAt,
  }) =>
      FollowUp(
        id: id ?? this.id,
        contactId: contactId ?? this.contactId,
        dueDate: dueDate ?? this.dueDate,
        note: note ?? this.note,
        recurring: recurring ?? this.recurring,
        status: status ?? this.status,
        createdAt: createdAt ?? this.createdAt,
      );
}

class Contact {
  final String id;
  final String fullName;
  final String? phone;
  final String? whereMet;
  final String? dateMet;
  final String bornAgainStatus;
  final String filledWithSpirit;
  final String? testimony;
  final String followUpStatus;
  final String? groupId;
  final String source;
  final String? linkedPhoneContactId;
  final String? nextFollowUpDate;
  final String createdAt;
  final String updatedAt;

  Contact({
    required this.id,
    required this.fullName,
    this.phone,
    this.whereMet,
    this.dateMet,
    this.bornAgainStatus = 'Unknown',
    this.filledWithSpirit = 'Unknown',
    this.testimony,
    this.followUpStatus = 'New',
    this.groupId,
    this.source = 'manual',
    this.linkedPhoneContactId,
    this.nextFollowUpDate,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'fullName': fullName,
        'phone': phone,
        'whereMet': whereMet,
        'dateMet': dateMet,
        'bornAgainStatus': bornAgainStatus,
        'filledWithSpirit': filledWithSpirit,
        'testimony': testimony,
        'followUpStatus': followUpStatus,
        'groupId': groupId,
        'source': source,
        'linkedPhoneContactId': linkedPhoneContactId,
        'nextFollowUpDate': nextFollowUpDate,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Contact.fromMap(Map<String, dynamic> map) => Contact(
        id: map['id'] as String,
        fullName: map['fullName'] as String,
        phone: map['phone'] as String?,
        whereMet: map['whereMet'] as String?,
        dateMet: map['dateMet'] as String?,
        bornAgainStatus: map['bornAgainStatus'] as String? ?? 'Unknown',
        filledWithSpirit: map['filledWithSpirit'] as String? ?? 'Unknown',
        testimony: map['testimony'] as String?,
        followUpStatus: map['followUpStatus'] as String? ?? 'New',
        groupId: map['groupId'] as String?,
        source: map['source'] as String? ?? 'manual',
        linkedPhoneContactId: map['linkedPhoneContactId'] as String?,
        nextFollowUpDate: map['nextFollowUpDate'] as String?,
        createdAt: map['createdAt'] as String,
        updatedAt: map['updatedAt'] as String,
      );

  Contact copyWith({
    String? id,
    String? fullName,
    String? phone,
    String? whereMet,
    String? dateMet,
    String? bornAgainStatus,
    String? filledWithSpirit,
    String? testimony,
    String? followUpStatus,
    String? groupId,
    String? source,
    String? linkedPhoneContactId,
    String? nextFollowUpDate,
    String? createdAt,
    String? updatedAt,
  }) =>
      Contact(
        id: id ?? this.id,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        whereMet: whereMet ?? this.whereMet,
        dateMet: dateMet ?? this.dateMet,
        bornAgainStatus: bornAgainStatus ?? this.bornAgainStatus,
        filledWithSpirit: filledWithSpirit ?? this.filledWithSpirit,
        testimony: testimony ?? this.testimony,
        followUpStatus: followUpStatus ?? this.followUpStatus,
        groupId: groupId ?? this.groupId,
        source: source ?? this.source,
        linkedPhoneContactId:
            linkedPhoneContactId ?? this.linkedPhoneContactId,
        nextFollowUpDate: nextFollowUpDate ?? this.nextFollowUpDate,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

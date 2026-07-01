class NoteEntry {
  final String id;
  final String contactId;
  final String text;
  final String createdAt;

  NoteEntry({
    required this.id,
    required this.contactId,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'contactId': contactId,
        'text': text,
        'createdAt': createdAt,
      };

  factory NoteEntry.fromMap(Map<String, dynamic> map) => NoteEntry(
        id: map['id'] as String,
        contactId: map['contactId'] as String,
        text: map['text'] as String,
        createdAt: map['createdAt'] as String,
      );
}

class Group {
  final String id;
  final String name;
  final String createdAt;

  Group({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'createdAt': createdAt,
      };

  factory Group.fromMap(Map<String, dynamic> map) => Group(
        id: map['id'] as String,
        name: map['name'] as String,
        createdAt: map['createdAt'] as String,
      );
}

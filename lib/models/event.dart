class Event {
  final int? id;
  final String title;
  final String type;
  final String date;
  final String? location;
  final String? notes;
  final int? userId;

  Event({
    this.id,
    required this.title,
    required this.type,
    required this.date,
    this.location,
    this.notes,
    this.userId,
  });

  Event copyWith({
    int? id,
    String? title,
    String? type,
    String? date,
    String? location,
    String? notes,
    int? userId,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      date: date ?? this.date,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'type': type,
      'event_date': date,
      'location': location,
      'notes': notes,
      'user_id': userId,
    };
  }

  factory Event.fromMap(Map<String, dynamic> map) {
    final rawId = map['id'];
    final rawUserId = map['user_id'];

    return Event(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? ''),
      title: (map['title'] ?? '').toString(),
      type: (map['type'] ?? 'Événement').toString(),
      date: (map['event_date'] ?? '').toString(),
      location: map['location']?.toString(),
      notes: map['notes']?.toString(),
      userId: rawUserId is int
          ? rawUserId
          : int.tryParse(rawUserId?.toString() ?? ''),
    );
  }
}

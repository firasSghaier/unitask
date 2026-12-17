class Task {
  final int? id;
  final String title;
  final String? description;
  final String? subject;
  final String dueDate;
  final String priority;
  final bool isCompleted;
  final int userId;

  Task({
    this.id,
    required this.title,
    this.description,
    this.subject,
    required this.dueDate,
    this.priority = 'Medium',
    this.isCompleted = false,
    required this.userId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'subject': subject,
      'due_date': dueDate,
      'priority': priority,
      'is_completed': isCompleted ? 1 : 0,
'user_id': userId,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String?,
      subject: map['subject'] as String?,
      dueDate: map['due_date'] as String,
      priority: (map['priority'] as String?) ?? 'Medium',
      isCompleted: (map['is_completed'] as int?) == 1,
      userId: map['user_id']! as int,
    );
  }

  Task copyWith({
    int? id,
    String? title,
    String? description,
    String? subject,
    String? dueDate,
    String? priority,
    bool? isCompleted,
    int? userId,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      subject: subject ?? this.subject,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      userId: userId ?? this.userId,
    );
  }
}
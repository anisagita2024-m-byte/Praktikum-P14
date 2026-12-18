class Meeting {
  final int? id; 
  final String title;
  final String description;
  final String location;
  final DateTime dateTime;
  final int reminderMinutes;
  final bool done;
  final bool weekly; 

  const Meeting({
    this.id,
    required this.title,
    this.description = '',
    this.location = '',
    required this.dateTime,
    this.reminderMinutes = 15,
    this.done = false,
    this.weekly = false,
  });

  DateTime get reminderAt =>
      dateTime.subtract(Duration(minutes: reminderMinutes));

  bool get isToday {
    final n = DateTime.now();
    return dateTime.year == n.year &&
        dateTime.month == n.month &&
        dateTime.day == n.day;
  }

  Meeting copyWith({int? id, bool? done, bool? weekly}) => Meeting(
        id: id ?? this.id,
        title: title,
        description: description,
        location: location,
        dateTime: dateTime,
        reminderMinutes: reminderMinutes,
        done: done ?? this.done,
        weekly: weekly ?? this.weekly,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'location': location,
        'dateTime': dateTime.toIso8601String(),
        'reminderMinutes': reminderMinutes,
        'done': done,
        'weekly': weekly,
      };

  factory Meeting.fromMap(int id, Map m) => Meeting(
        id: id,
        title: m['title'] as String,
        description: m['description'] as String,
        location: m['location'] as String,
        dateTime: DateTime.parse(m['dateTime'] as String),
        reminderMinutes: m['reminderMinutes'] as int,
        done: m['done'] as bool,
        weekly: (m['weekly'] as bool?) ?? false,
      );
}
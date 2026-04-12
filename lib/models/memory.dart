class Memory {
  final int? id;
  final String title;
  final String note;
  final String imagePath; // local file path on device
  final int rating; // 1–5 stars
  final String date; // stored as ISO string

  Memory({
    this.id,
    required this.title,
    required this.note,
    required this.imagePath,
    required this.rating,
    required this.date,
  });

  // Convert to/from SQLite row
  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'note': note,
    'imagePath': imagePath,
    'rating': rating,
    'date': date,
  };

  factory Memory.fromMap(Map<String, dynamic> m) => Memory(
    id: m['id'],
    title: m['title'],
    note: m['note'],
    imagePath: m['imagePath'],
    rating: m['rating'],
    date: m['date'],
  );
}

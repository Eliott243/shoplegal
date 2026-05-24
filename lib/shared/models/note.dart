class Note {
  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.updatedAt,
    required this.tags,
  });

  final String id;
  final String title;
  final String content;
  final DateTime updatedAt;
  final List<String> tags;
}

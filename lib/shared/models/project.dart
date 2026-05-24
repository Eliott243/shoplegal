class Project {
  const Project({
    required this.id,
    required this.title,
    required this.clientName,
    required this.status,
    required this.dueDate,
    required this.priority,
  });

  final String id;
  final String title;
  final String clientName;
  final ProjectStatus status;
  final DateTime? dueDate;
  final ProjectPriority priority;
}

enum ProjectStatus { backlog, inProgress, review, completed }

enum ProjectPriority { low, medium, high, urgent }

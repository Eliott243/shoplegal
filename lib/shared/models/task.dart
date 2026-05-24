class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.projectId,
    required this.priority,
    required this.deadline,
    required this.tags,
    required this.assignee,
    required this.completed,
  });

  final String id;
  final String title;
  final String projectId;
  final TaskPriority priority;
  final DateTime? deadline;
  final List<String> tags;
  final String? assignee;
  final bool completed;
}

enum TaskPriority { none, low, medium, high, urgent }

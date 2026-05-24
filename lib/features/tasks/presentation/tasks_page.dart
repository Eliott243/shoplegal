import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/data/mock_data.dart';
import '../../../shared/models/task.dart';
import '../../../shared/widgets/app_badge.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/page_scaffold.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  late List<TaskItem> _tasks;

  @override
  void initState() {
    super.initState();
    _tasks = List.from(MockData.tasks);
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat.MMMd();

    return PageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppPageHeader(
            title: 'Tasks',
            subtitle: '${_tasks.where((t) => !t.completed).length} open tasks',
            actions: [
              const AppSearchField(hint: 'Search tasks...'),
              const SizedBox(width: AppSpacing.md),
              AppButton(
                label: 'Add Task',
                icon: Icons.add_rounded,
                onPressed: () {},
              ),
            ],
          ),
          ..._tasks.asMap().entries.map((e) {
            final task = e.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _TaskRow(
                task: task,
                dateFormat: dateFormat,
                onToggle: () {
                  setState(() {
                    final idx = _tasks.indexWhere((t) => t.id == task.id);
                    _tasks[idx] = TaskItem(
                      id: task.id,
                      title: task.title,
                      projectId: task.projectId,
                      priority: task.priority,
                      deadline: task.deadline,
                      tags: task.tags,
                      assignee: task.assignee,
                      completed: !task.completed,
                    );
                  });
                },
              )
                  .animate()
                  .fadeIn(delay: (e.key * 30).ms),
            );
          }),
        ],
      ),
    );
  }
}

class _TaskRow extends StatefulWidget {
  const _TaskRow({
    required this.task,
    required this.dateFormat,
    required this.onToggle,
  });

  final TaskItem task;
  final DateFormat dateFormat;
  final VoidCallback onToggle;

  @override
  State<_TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends State<_TaskRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final task = widget.task;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: _hovered
              ? (isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : AppColors.primary.withValues(alpha: 0.02))
              : (isDark ? const Color(0xFF111827) : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: widget.onToggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: task.completed
                      ? AppColors.accent
                      : Colors.transparent,
                  border: Border.all(
                    color: task.completed
                        ? AppColors.accent
                        : Theme.of(context).dividerColor,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: task.completed
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Text(
                task.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  decoration:
                      task.completed ? TextDecoration.lineThrough : null,
                  color: task.completed
                      ? Theme.of(context).hintColor
                      : null,
                ),
              ),
            ),
            ...task.tags.map(
              (t) => Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: AppBadge(label: t),
              ),
            ),
            if (task.deadline != null) ...[
              Icon(Icons.schedule_rounded,
                  size: 14, color: Theme.of(context).hintColor),
              const SizedBox(width: 4),
              Text(
                widget.dateFormat.format(task.deadline!),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
            const SizedBox(width: AppSpacing.lg),
            _PriorityIndicator(priority: task.priority),
          ],
        ),
      ),
    );
  }
}

class _PriorityIndicator extends StatelessWidget {
  const _PriorityIndicator({required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    if (priority == TaskPriority.none) return const SizedBox.shrink();

    final (color, icon) = switch (priority) {
      TaskPriority.urgent => (AppColors.danger, Icons.flag_rounded),
      TaskPriority.high => (AppColors.warning, Icons.flag_rounded),
      TaskPriority.medium => (AppColors.accent, Icons.flag_outlined),
      _ => (AppColors.textSecondaryLight, Icons.flag_outlined),
    };

    return Icon(icon, size: 16, color: color);
  }
}

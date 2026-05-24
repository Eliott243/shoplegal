import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/data/mock_data.dart';
import '../../../shared/models/project.dart';
import '../../../shared/widgets/app_badge.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/page_scaffold.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  late List<Project> _projects;

  @override
  void initState() {
    super.initState();
    _projects = List.from(MockData.projects);
  }

  static const _columns = [
    (ProjectStatus.backlog, 'Backlog'),
    (ProjectStatus.inProgress, 'In Progress'),
    (ProjectStatus.review, 'Review'),
    (ProjectStatus.completed, 'Completed'),
  ];

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      maxWidth: 1600,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppPageHeader(
            title: 'Projects',
            subtitle: 'Kanban board for all client projects',
            actions: [
              AppButton(
                label: 'New Project',
                icon: Icons.add_rounded,
                onPressed: () {},
              ),
            ],
          ),
          SizedBox(
            height: 520,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _columns.map((col) {
                final items =
                    _projects.where((p) => p.status == col.$1).toList();
                return SizedBox(
                  width: 280,
                  child: _KanbanColumn(
                    title: col.$2,
                    status: col.$1,
                    projects: items,
                    onAccept: (project) {
                      setState(() {
                        final idx = _projects.indexWhere((p) => p.id == project.id);
                        if (idx >= 0) {
                          _projects[idx] = Project(
                            id: project.id,
                            title: project.title,
                            clientName: project.clientName,
                            status: col.$1,
                            dueDate: project.dueDate,
                            priority: project.priority,
                          );
                        }
                      });
                    },
                  ),
                );
              }).toList(),
            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({
    required this.title,
    required this.status,
    required this.projects,
    required this.onAccept,
  });

  final String title;
  final ProjectStatus status;
  final List<Project> projects;
  final void Function(Project) onAccept;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DragTarget<Project>(
      onAcceptWithDetails: (d) => onAccept(d.data),
      builder: (context, candidate, rejected) {
        final isHighlighted = candidate.isNotEmpty;
        return Container(
          margin: const EdgeInsets.only(right: AppSpacing.md),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isHighlighted
                ? AppColors.accent.withValues(alpha: 0.05)
                : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
            borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            border: Border.all(
              color: isHighlighted
                  ? AppColors.accent.withValues(alpha: 0.3)
                  : (isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${projects.length}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: ListView(
                  children: projects
                      .map((p) => _ProjectCard(project: p))
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return LongPressDraggable<Project>(
      data: project,
      feedback: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 200,
          child: _CardContent(project: project, dragging: true),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.4,
        child: _CardContent(project: project),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: _CardContent(project: project),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

class _CardContent extends StatelessWidget {
  const _CardContent({required this.project, this.dragging = false});

  final Project project;
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111827) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: dragging
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 16,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(project.title,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          const SizedBox(height: AppSpacing.sm),
          Text(project.clientName,
              style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: AppSpacing.sm),
          AppBadge(
            label: _priorityLabel(project.priority),
            variant: _priorityVariant(project.priority),
          ),
        ],
      ),
    );
  }

  String _priorityLabel(ProjectPriority p) => switch (p) {
        ProjectPriority.urgent => 'Urgent',
        ProjectPriority.high => 'High',
        ProjectPriority.medium => 'Medium',
        ProjectPriority.low => 'Low',
      };

  BadgeVariant _priorityVariant(ProjectPriority p) => switch (p) {
        ProjectPriority.urgent => BadgeVariant.danger,
        ProjectPriority.high => BadgeVariant.warning,
        ProjectPriority.medium => BadgeVariant.accent,
        ProjectPriority.low => BadgeVariant.default_,
      };
}

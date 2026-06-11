import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskflow/core/theme.dart';
import 'package:taskflow/core/widgets/glass_card.dart';
import 'package:taskflow/features/tasks/domain/entities/task_model.dart';
import 'package:taskflow/features/tasks/presentation/providers/tasks_provider.dart';
import 'package:taskflow/features/tasks/presentation/screens/task_form_screen.dart';

class TaskListScreen extends ConsumerWidget {
  const TaskListScreen({super.key});

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return AppTheme.secondary;
      case TaskPriority.medium:
        return AppTheme.warning;
      case TaskPriority.high:
        return AppTheme.danger;
    }
  }

  void _showFilterBottomSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return const _FilterBottomSheet();
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksState = ref.watch(tasksProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    final subtitleColor = isDark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;
    final activeTasksList = tasksState.filteredTasks;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            color: primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              onChanged: (val) => ref
                                  .read(tasksProvider.notifier)
                                  .updateSearchQuery(val),
                              decoration: const InputDecoration(
                                hintText: 'Search tasks...',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                fillColor: Colors.transparent,
                              ),
                            ),
                          ),
                          if (tasksState.searchQuery.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                ref
                                    .read(tasksProvider.notifier)
                                    .updateSearchQuery('');
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: () => _showFilterBottomSheet(context, ref),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: AppTheme.glassDecoration(
                        isDark: isDark,
                        borderRadius: 12,
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color:
                            (tasksState.selectedStatus != 'All' ||
                                tasksState.selectedPriority != 'All')
                            ? primary
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children:
                    [
                      'All',
                      'Work',
                      'Personal',
                      'Health',
                      'Shopping',
                      'Others',
                    ].map((cat) {
                      final isSelected = tasksState.selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              ref
                                  .read(tasksProvider.notifier)
                                  .updateCategoryFilter(cat);
                            }
                          },
                          selectedColor: primary.withValues(
                            alpha: 0.15,
                          ),
                          labelStyle: TextStyle(
                            color: isSelected ? primary : null,
                            fontWeight: isSelected ? FontWeight.bold : null,
                          ),
                          checkmarkColor: primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: tasksState.isLoading
                  ? Center(
                      child: CircularProgressIndicator(color: primary),
                    )
                  : activeTasksList.isEmpty
                  ? _buildEmptyState(context, tasksState, subtitleColor, ref)
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: activeTasksList.length,
                      itemBuilder: (context, index) {
                        final task = activeTasksList[index];
                        final priorityColor = _getPriorityColor(task.priority);

                        return Dismissible(
                          key: Key(task.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            decoration: BoxDecoration(
                              color: AppTheme.danger.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.delete_sweep_rounded,
                              color: AppTheme.danger,
                              size: 28,
                            ),
                          ),
                          onDismissed: (direction) async {
                            await ref
                                .read(tasksProvider.notifier)
                                .deleteTask(task.id);
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('"${task.title}" deleted'),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  textColor: primary,
                                  onPressed: () {
                                    ref
                                        .read(tasksProvider.notifier)
                                        .restoreTask(task);
                                  },
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color:
                                      (isDark
                                              ? AppTheme.darkBorder
                                              : AppTheme.lightBorder)
                                          .withValues(alpha: 0.5),
                                ),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                leading: InkWell(
                                  onTap: () => ref
                                      .read(tasksProvider.notifier)
                                      .toggleTaskCompletion(task.id),
                                  borderRadius: BorderRadius.circular(100),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: task.isCompleted
                                            ? AppTheme.secondary
                                            : (isDark
                                                  ? AppTheme.darkTextSecondary
                                                  : AppTheme
                                                        .lightTextSecondary),
                                        width: 2,
                                      ),
                                      color: task.isCompleted
                                          ? AppTheme.secondary.withValues(
                                              alpha: 0.2,
                                            )
                                          : Colors.transparent,
                                    ),
                                    child: Icon(
                                      task.isCompleted
                                          ? Icons.check_rounded
                                          : null,
                                      size: 16,
                                      color: AppTheme.secondary,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  task.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: task.isCompleted
                                        ? subtitleColor
                                        : null,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (task.description.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        task.description,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: subtitleColor,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.calendar_month_outlined,
                                          size: 14,
                                          color: subtitleColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          task.formattedDueDate,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: task.isOverdue
                                                ? AppTheme.danger
                                                : subtitleColor,
                                            fontWeight: task.isOverdue
                                                ? FontWeight.bold
                                                : null,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          width: 4,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: subtitleColor,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          task.category,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: subtitleColor,
                                          ),
                                        ),
                                        if (task.syncState !=
                                            SyncState.synced) ...[
                                          const SizedBox(width: 8),
                                          const Icon(
                                            Icons.cloud_upload_outlined,
                                            size: 14,
                                            color: AppTheme.warning,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: priorityColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    task.priority.name.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: priorityColor,
                                    ),
                                  ),
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          TaskFormScreen(editTask: task),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    TasksState state,
    Color subtitleColor,
    WidgetRef ref,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    final hasActiveFilters =
        state.searchQuery.isNotEmpty ||
        state.selectedCategory != 'All' ||
        state.selectedStatus != 'All' ||
        state.selectedPriority != 'All';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasActiveFilters
                  ? Icons.youtube_searched_for_rounded
                  : Icons.checklist_rounded,
              size: 72,
              color: primary.withValues(alpha: 0.2),
            ),
            const SizedBox(height: 16),
            Text(
              hasActiveFilters
                  ? 'No results match filters'
                  : 'Task list is empty',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              hasActiveFilters
                  ? 'Try relaxing search keyword or filter settings.'
                  : 'Start adding tasks to see them in this panel!',
              style: TextStyle(color: subtitleColor, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            if (hasActiveFilters) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () =>
                    ref.read(tasksProvider.notifier).resetFilters(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text(
                  'Reset Filters',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary.withValues(alpha: 0.1),
                  foregroundColor: primary,
                  elevation: 0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterBottomSheet extends ConsumerWidget {
  const _FilterBottomSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksState = ref.watch(tasksProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(24),
      customColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filter Tasks',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  ref.read(tasksProvider.notifier).resetFilters();
                  Navigator.of(context).pop();
                },
                child: const Text('Reset All'),
              ),
            ],
          ),
          const SizedBox(height: 20),

          const Text(
            'Completion Status',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['All', 'Pending', 'Completed'].map((status) {
              final isSelected = tasksState.selectedStatus == status;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(status),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        ref
                            .read(tasksProvider.notifier)
                            .updateStatusFilter(status);
                      }
                    },
                    selectedColor: primary.withValues(alpha: 0.15),
                    labelStyle: TextStyle(
                      color: isSelected ? primary : null,
                      fontWeight: isSelected ? FontWeight.bold : null,
                    ),
                    checkmarkColor: primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          const Text(
            'Priority Level',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['All', 'Low', 'Medium', 'High'].map((p) {
              final isSelected =
                  tasksState.selectedPriority.toLowerCase() == p.toLowerCase();
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(p),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        ref
                            .read(tasksProvider.notifier)
                            .updatePriorityFilter(p);
                      }
                    },
                    selectedColor: primary.withValues(alpha: 0.15),
                    labelStyle: TextStyle(
                      color: isSelected ? primary : null,
                      fontWeight: isSelected ? FontWeight.bold : null,
                    ),
                    checkmarkColor: primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),

          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Apply Filters',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
